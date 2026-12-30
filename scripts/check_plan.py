"""Reject any managed-resource change in an adoption baseline plan.

Run with terraform show -json PLAN piped through stdin. Never print plan data.
This is a baseline checker, not an apply authorization mechanism.
"""
import json
import sys


def baseline_errors(plan):
    if not isinstance(plan, dict):
        return ["Expected a JSON plan object."]
    if (
        str(plan.get("format_version", "")).split(".")[0] != "1"
        or not plan.get("terraform_version")
        or not isinstance(plan.get("planned_values"), dict)
        or plan.get("complete") is not True
        or plan.get("errored") is not False
    ):
        return ["Plan is not a complete, successful supported Terraform plan."]
    errors = []
    for field in ("resource_changes", "resource_drift"):
        changes = plan.get(field, [])
        if not isinstance(changes, list):
            return ["Invalid resource change list."]
        for resource in changes:
            if not isinstance(resource, dict):
                return ["Invalid resource change entry."]
            change = resource.get("change")
            if not isinstance(change, dict):
                return ["Invalid change object."]
            mode = resource.get("mode")
            actions = change.get("actions")
            if mode not in ("managed", "data") or not isinstance(actions, list):
                return ["Invalid change mode or actions."]
            if mode == "managed" and (
                actions != ["no-op"]
                or change.get("importing") is not None
                or resource.get("previous_address") is not None
            ):
                errors.append(f"{field}: a managed resource would change.")
            elif mode == "data" and actions not in (["no-op"], ["read"]):
                errors.append(f"{field}: unexpected data-source change.")
    return errors


def main():
    try:
        plan = json.load(sys.stdin)
        errors = baseline_errors(plan)
    except (ValueError, TypeError):
        errors = ["Could not parse a supported Terraform JSON plan."]
    if errors:
        print("Baseline rejected: " + " ".join(errors), file=sys.stderr)
        return 1
    print("Baseline passed: no managed-resource changes or recorded drift.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
