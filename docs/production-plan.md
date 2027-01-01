# Production operations

## GitHub plan

[Production Terraform plan](../.github/workflows/production-plan.yml) requests a daily check at **07:17 UTC** on `main`. The owner can also use **Run workflow** on `main`. Check that the job ran and reported the expected count. A failed check can mean Terraform found a difference, the inventory is incomplete or the planner could not read production.

The workflow uses a read-only federated identity. It checks the full expected addresses using the private inputs and reports a short result. Terraform output and saved plans stay private. The workflow runs without a state lock, so repeat checks that overlap state maintenance. GitHub can delay scheduled runs. See [GitHub schedule behavior](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule).

The main-only `production-plan` environment holds `OLYMPUS_PROVIDER`, `OLYMPUS_PLANNER`, `OLYMPUS_BUCKET` and the private variables in `OLYMPUS_INPUTS_B64`. Keep the encrypted input and [expected addresses](../scripts/production_plan.py) aligned with approved imports. For a skipped job or authentication error, check the actor, branch, environment rules and federation condition before changing permissions.

## Local production plan

From another machine, clone Olympus and sign in to Google Cloud with authorized Application Default Credentials. Download `production.tfvars.json` and `production.tfbackend` from the [private recovery bucket](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/olympus.md#cloud-recovery) to a directory outside the checkout. The backend file connects Terraform to the existing state bucket.

From `environments/production`, set the path to those private files and run:

```powershell
$OlympusInputs = 'C:\path\to\private\inputs'
$OlympusPlan = Join-Path $OlympusInputs 'production.tfplan'

terraform init -lockfile=readonly "-backend-config=$OlympusInputs/production.tfbackend"
if ($LASTEXITCODE -ne 0) { throw 'Backend initialization failed' }
terraform plan "-var-file=$OlympusInputs/production.tfvars.json" "-out=$OlympusPlan"
```

Review the plan locally. If the backend is missing or the plan proposes anything unexpected, stop and investigate. Keep the saved plan outside Git.

## Apply an approved change

Obtain explicit approval for the exact saved plan. An authorized operator can then run:

```powershell
terraform apply "$OlympusPlan"
```

A saved plan applies without an interactive prompt. Verify the affected service and run a fresh plan afterward. GitHub has no apply workflow. For an import or state recovery, use the [adoption guide](adoption.md).
