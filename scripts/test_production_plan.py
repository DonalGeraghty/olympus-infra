import base64
import contextlib
import io
import json
import os
from pathlib import Path
import subprocess
import unittest
from unittest.mock import patch

import production_plan as planner


def fixture():
    inputs = {"access": {}}
    for key, (resource, count) in planner.GROUPS.items():
        group = inputs if resource.startswith("foundation.") else inputs["access"]
        keys = [f"private-example-{i}" for i in range(count)]
        group[key] = keys if key == "enabled_apis" else dict.fromkeys(keys, {})
    return inputs


def baseline(inputs):
    return {
        "format_version": "1.2", "terraform_version": "1.12.2",
        "planned_values": {}, "complete": True, "errored": False,
        "resource_changes": [
            {"address": address, "mode": "managed", "change": {"actions": ["no-op"]}}
            for address in planner.expected_addresses(inputs)
        ],
    }


class ProductionPlanTests(unittest.TestCase):
    def test_inventory(self):
        inputs = fixture()
        expected = planner.expected_addresses(inputs)
        self.assertEqual(len(expected), 34)
        self.assertIn('module.access.google_project_iam_member.project["private-example-0"]', expected)
        plan = baseline(inputs)
        self.assertTrue(planner.verify(plan, expected))
        plan["resource_changes"][0]["address"] = "unexpected"
        self.assertFalse(planner.verify(plan, expected))
        self.assertFalse(planner.verify(dict(plan, resource_changes=[]), expected))
        inputs["access"]["enabled_apis"][0] = inputs["access"]["enabled_apis"][1]
        with self.assertRaises(ValueError):
            planner.expected_addresses(inputs)

    def test_output_changes_and_metadata_drift(self):
        inputs = fixture()
        expected = planner.expected_addresses(inputs)
        plan = baseline(inputs)
        self.assertFalse(planner.verify(dict(plan, output_changes={"x": {"actions": ["update"]}}), expected))
        drift = [{"mode": "managed", "change": {"actions": ["update"]}}]
        self.assertFalse(planner.verify(dict(plan, resource_drift=drift), expected))

    def test_cloud_run_services_are_required_when_selected(self):
        inputs = fixture()
        original_plan = baseline(inputs)
        self.assertEqual(len(planner.expected_addresses(dict(inputs, praxis=None))), 34)
        inputs["praxis"] = {"image": "example.invalid/praxis:release"}
        expected = planner.expected_addresses(inputs)
        self.assertEqual(len(expected), 35)
        self.assertIn("google_cloud_run_v2_service.praxis[0]", expected)
        self.assertFalse(planner.verify(original_plan, expected))
        self.assertTrue(planner.verify(baseline(inputs), expected))
        inputs["nyx"] = {"image": "example.invalid/nyx:release"}
        expected = planner.expected_addresses(inputs)
        self.assertEqual(len(expected), 36)
        self.assertIn("google_cloud_run_v2_service.nyx[0]", expected)
        self.assertTrue(planner.verify(baseline(inputs), expected))
        before_janus = baseline(inputs)
        inputs["janus"] = {"image": "example.invalid/janus:release"}
        expected = planner.expected_addresses(inputs)
        self.assertEqual(len(expected), 37)
        self.assertIn("google_cloud_run_v2_service.janus[0]", expected)
        self.assertFalse(planner.verify(before_janus, expected))

    def test_plan_only_and_private_output(self):
        inputs = fixture()
        env = {
            "OLYMPUS_BUCKET": "private-example-bucket",
            "OLYMPUS_INPUTS_B64": base64.b64encode(json.dumps(inputs).encode()).decode(),
            "TF_CLI_ARGS_plan": "-refresh=false",
            "TF_LOG": "TRACE",
        }
        for init_code, plan_code, status in [(0, 0, 0), (0, 2, 1), (0, 1, 1), (1, 0, 1)]:
            results = [
                subprocess.CompletedProcess([], code, b"private-example", b"private-example")
                for code in (init_code, plan_code)
            ]
            results.append(subprocess.CompletedProcess([], 0, json.dumps(baseline(inputs)).encode()))
            output = io.StringIO()
            with patch.dict(os.environ, env, clear=True), patch.object(
                planner, "terraform", side_effect=results
            ) as mock, contextlib.redirect_stdout(output):
                self.assertEqual(planner.main(), status)
            self.assertNotIn("private-example", output.getvalue())
            calls = [call.args for call in mock.call_args_list]
            self.assertEqual([args[1] for args in calls],
                             ["init"] if init_code else ["init", "plan"] if plan_code else ["init", "plan", "show"])
            child_env = calls[0][0]
            self.assertFalse(set(child_env).intersection(env))
            self.assertFalse(Path(child_env["TF_DATA_DIR"]).parent.exists())
            if not init_code:
                self.assertIn("-lock=false", calls[1])
                self.assertIn("-detailed-exitcode", calls[1])

    def test_absent_inputs_stop_before_terraform(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(planner, "terraform") as mock:
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(planner.main(), 1)
            mock.assert_not_called()
