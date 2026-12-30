import unittest

from check_plan import baseline_errors


def plan(*changes):
    return {
        "format_version": "1.2",
        "terraform_version": "1.12.2",
        "complete": True,
        "errored": False,
        "planned_values": {},
        "resource_changes": list(changes),
    }


def change(actions, mode="managed", **extra):
    return {"mode": mode, "change": {"actions": actions, **extra}}


class BaselineTests(unittest.TestCase):
    def test_no_changes(self):
        self.assertEqual(baseline_errors(plan()), [])
        self.assertEqual(baseline_errors(plan(change(["no-op"]))), [])
        self.assertEqual(baseline_errors(plan(change(["read"], "data"))), [])

    def test_mutations(self):
        for actions in (["create"], ["update"], ["delete"], ["delete", "create"], ["create", "delete"], ["forget"]):
            with self.subTest(actions=actions):
                self.assertTrue(baseline_errors(plan(change(actions))))

    def test_incomplete_or_invalid(self):
        for invalid in ({}, [], {**plan(), "complete": False}, {**plan(), "errored": True}, plan({"mode": "managed"})):
            with self.subTest(invalid=invalid):
                self.assertTrue(baseline_errors(invalid))

    def test_import_moves_and_drift(self):
        self.assertTrue(baseline_errors(plan(change(["no-op"], importing={"id": "example"}))))
        self.assertTrue(baseline_errors(plan({**change(["no-op"]), "previous_address": "old"})))
        self.assertTrue(baseline_errors({**plan(), "resource_drift": [change(["update"])]}))


if __name__ == "__main__":
    unittest.main()
