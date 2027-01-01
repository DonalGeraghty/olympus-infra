"""Production drift check. Never expose Terraform output to public CI."""

import base64
import json
import os
from pathlib import Path
import subprocess
import tempfile

from check_plan import baseline_errors


ROOT = Path(__file__).resolve().parents[1] / "environments" / "production"
# Update these counts in review alongside changes to the private input snapshot.
GROUPS = {
    "repositories": ("foundation.google_artifact_registry_repository.docker", 3),
    "service_accounts": ("foundation.google_service_account.runtime", 5),
    "enabled_apis": ("access.google_project_service.enabled", 12),
    "registry_roles": ("access.google_artifact_registry_repository_iam_member.registry", 3),
    "run_roles": ("access.google_cloud_run_v2_service_iam_member.run", 3),
    "service_account_roles": ("access.google_service_account_iam_member.account", 4),
    "project_roles": ("access.google_project_iam_member.project", 1),
    "kms_roles": ("access.google_kms_crypto_key_iam_member.key", 1),
    "secret_roles": ("access.google_secret_manager_secret_iam_member.secret", 2),
}


def expected_addresses(inputs):
    addresses = set()
    for key, (resource, count) in GROUPS.items():
        group = inputs if resource.startswith("foundation.") else inputs["access"]
        items = group[key]
        kind = list if key == "enabled_apis" else dict
        if not isinstance(items, kind) or len(items) != count or len(set(items)) != count:
            raise ValueError("Unexpected inventory")
        for name in items:
            addresses.add(f"module.{resource}[{json.dumps(name, ensure_ascii=False)}]")
    for service in ("praxis", "nyx", "janus"):
        settings = inputs.get(service)
        if settings is not None:
            if not isinstance(settings, dict) or not settings:
                raise ValueError("Invalid Cloud Run configuration")
            addresses.add(f"google_cloud_run_v2_service.{service}[0]")
    return addresses


def verify(plan, expected):
    if not expected or baseline_errors(plan) or plan.get("resource_drift"):
        return False
    managed = [r["address"] for r in plan["resource_changes"] if r["mode"] == "managed"]
    return (len(managed) == len(expected) and set(managed) == expected
            and all(c["actions"] == ["no-op"] for c in plan.get("output_changes", {}).values()))


def terraform(env, *args):
    return subprocess.run(
        ["terraform", *args], cwd=ROOT, env=env, stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=240, check=False,
    )


def run(folder):
    bucket = os.environ["OLYMPUS_BUCKET"]
    raw = base64.b64decode(os.environ["OLYMPUS_INPUTS_B64"], validate=True)
    expected = expected_addresses(json.loads(raw))
    if not bucket:
        raise ValueError("Missing backend")
    variables = folder / "production.tfvars.json"
    variables.write_bytes(raw)
    plan = folder / "baseline.tfplan"
    env = {k: v for k, v in os.environ.items()
           if not k.startswith(("OLYMPUS_", "TF_", "TERRAFORM_"))}
    env.update(TF_DATA_DIR=str(folder / "data"), TF_IN_AUTOMATION="1",
               TF_WORKSPACE="default", CHECKPOINT_DISABLE="1")
    init = terraform(env, "init", "-input=false", "-lockfile=readonly",
                     f"-backend-config=bucket={bucket}", "-backend-config=prefix=olympus/production")
    if init.returncode:
        return "Backend or provider initialization failed.", 0
    # This identity cannot create a lock. Never reuse this snapshot for apply.
    result = terraform(env, "plan", "-input=false", "-lock=false", "-detailed-exitcode",
                       f"-var-file={variables}", f"-out={plan}")
    if result.returncode == 2:
        return "Terraform proposed changes. Review a fresh plan privately.", 0
    if result.returncode:
        return "Terraform refresh or planning failed.", 0
    shown = terraform(env, "show", "-json", str(plan))
    if shown.returncode or not verify(json.loads(shown.stdout), expected):
        return "Baseline rejected. Check inventory and drift privately.", 0
    return None, len(expected)


def main():
    try:
        with tempfile.TemporaryDirectory() as tmp:
            failure, count = run(Path(tmp))
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError):
        failure = "Production check failed. Verify configuration and access privately."
        count = 0
    message = failure or f"Verified {count} managed resources. No changes or drift."
    print(message)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
            print(message, file=summary)
    return int(bool(failure))


if __name__ == "__main__":
    raise SystemExit(main())
