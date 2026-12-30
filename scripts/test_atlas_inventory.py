"""Check the source-derived inventory is still non-active and internally consistent."""
import json
from pathlib import Path
import unittest


class AtlasInventoryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = Path(__file__).resolve().parents[1] / "inventory" / "atlas.json"
        cls.inventory = json.loads(path.read_text(encoding="utf-8"))

    def test_candidate_only(self):
        self.assertIsNone(self.inventory["project_id"])
        self.assertFalse(self.inventory["provenance"]["live_verified"])
        self.assertTrue(all(not grant["verified"] for grant in self.inventory["iam_candidates"]))
        self.assertTrue(all(api["enabled"] is None for api in self.inventory["api_candidates"]))

    def test_resource_relationships(self):
        accounts = self.inventory["service_accounts"]
        registries = self.inventory["artifact_registry"]
        for name, service in self.inventory["cloud_run"].items():
            self.assertIn(name, registries)
            self.assertIn(service["runtime_account"], accounts)
            self.assertEqual(service["adoption"], "deferred")
        for grant in self.inventory["iam_candidates"]:
            if "account" in grant:
                self.assertIn(grant["account"], accounts)
            if grant["scope"] == "artifact_registry":
                self.assertIn(grant["target"], registries)
            if grant["scope"] == "service_account":
                self.assertIn(grant["target"], accounts)


if __name__ == "__main__":
    unittest.main()
