# Adopt existing resources

Start with the [existing production backend and private configuration](production-plan.md#local-production-plan). Import and state changes require explicit owner approval.

1. Run `bash scripts/inventory.sh PROJECT_ID REGION` from the repo root using an authorized identity. Check the target resource and its actual configuration privately. The [historical inventory](atlas-adoption.md) can guide the check.
2. Add only the verified settings to the private inputs. Use stable resource addresses and back up the existing state before importing. Keep private inputs, state and plan files outside Git.
3. Import under the intended production backend. Check the full baseline after each import. Reconcile any difference before continuing.

For example, from `environments/production` with the approved backend initialized:

```sh
terraform import -var-file="$INPUTS/production.tfvars.json" 'module.foundation.google_artifact_registry_repository.docker["example"]' 'projects/PROJECT_ID/locations/REGION/repositories/example'
terraform plan -var-file="$INPUTS/production.tfvars.json" -out="$INPUTS/baseline.tfplan"
set -o pipefail
terraform show -json "$INPUTS/baseline.tfplan" | python3 ../../scripts/check_plan.py
```

Set `INPUTS` to the absolute path of the private directory. The baseline verifies the configured resources and rejects managed changes or drift.

For Docker repositories, preserve an absent Docker settings block using `immutable_tags = null`. Use a boolean for an explicit block. For APIs and IAM, select enabled APIs and verified direct, unconditional role members. Keep inherited grants and secret payloads outside the import.

## Recover the bootstrap root

Production uses a pre-existing, versioned GCS bucket. The [bootstrap root](../bootstrap) manages the bucket in separate local state. Retrieve its private inputs and state copy from the recovery bucket. Review the [cloud recovery notes](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/olympus.md#cloud-recovery) before any recovery operation.

Review the exact project, bucket and state with the owner before creating, importing or restoring anything. If production state is missing, recover the intended state before running a change plan. Refresh the recovery copies after approved changes to the bootstrap inputs or state.

## Update the provider lock

When changing the Google provider pin, run `terraform providers lock -platform=linux_amd64 -platform=windows_amd64` in each independently initialized directory. These are `bootstrap`, `environments/production`, `modules/access` and `modules/foundation`. Verify the signer and review the lock changes before committing. CI uses the committed locks in read-only mode.
