# Daily and manual production plans

[Production Terraform plan](../.github/workflows/production-plan.yml) requests a daily check at **07:17 UTC** on `main`. Check the Actions history for the latest completed job and its resource count. A skipped or missing run provides no evidence. Drift fails the job. No separate notification channel is configured.

The owner can also select **Run workflow** on **main** outside any import, state maintenance or deployment window. There are no inputs. If a scheduled check overlaps maintenance, repeat it manually afterward.

GitHub can delay scheduled jobs and can disable schedules in inactive public repositories. Keep the owner as the schedule actor. If a run is skipped after a cron or default branch change, check the actor and re-enable the schedule as the owner. See [GitHub schedule behavior](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule).

## What it checks

The [runner](../scripts/production_plan.py) initializes the existing GCS backend with a read-only provider lockfile, refreshes the production plan and checks the exact set of managed addresses derived from private inputs. Group counts in `GROUPS` guard against missing configuration. When the private input selects Praxis, the checker also requires its Cloud Run service address. The job fails on changes, drift, incomplete plans, missing resources or output changes. It never applies a plan.

The planner cannot write a state lock, so it uses `-lock=false`. Workflow concurrency serializes GitHub checks only. Discard a result if another operator changed state during the check. The result is a point-in-time comparison of configured resources. It cannot certify effective IAM or application health.

## Access and inputs

- The `production-plan` environment permits only the `main` branch. Both schedule and manual dispatch require the owner as actor and triggering actor. The job has repository contents read and OIDC token issuance permissions. Pull requests use the separate validation workflow.
- The dedicated federation provider checks the repository and owner IDs, actor ID, event, ref, workflow path and environment. The planner uses short-lived credentials. Its custom roles cover resource and policy metadata, object listing on the state bucket and reading the production state object. No secret payload access or infrastructure write permission is needed.
- The environment secrets `OLYMPUS_PROVIDER`, `OLYMPUS_PLANNER` and `OLYMPUS_BUCKET` identify the federation provider, planner account and backend. `OLYMPUS_INPUTS_B64` holds the complete private production variables JSON encoded as base64 for transport. Base64 provides no confidentiality. Store it only as an encrypted environment secret. Never include secret payloads, keys or Terraform state.
- When adoption changes, review the expected counts, update the private input snapshot and run a fresh check. Restrict changes to main, workflows, scripts, Terraform and provider locks. Environment branch restrictions alone cannot protect inputs against malicious code merged into main.

## Investigating failures

Terraform output, provider diagnostics, configuration values and plan files stay out of public logs and artifacts. The temporary directory is removed at exit. Keep debug logging off.

1. For a skipped job or authentication error, verify the dispatch owner, branch, environment rules and federation condition. Check the planner bindings before changing permissions.
2. For initialization errors, confirm the provider lockfile, existing backend and state read access. For inventory errors, reconcile the private snapshot with the last approved imports.
3. For drift or changes, reproduce a fresh plan privately with the [adoption guide](adoption.md). Check metadata changes as well as policy members. Never bypass the guard or reuse a CI plan for apply. Any state correction needs separate approval.

References include [GitHub OIDC claims](https://docs.github.com/en/actions/reference/security/oidc), [Google deployment pipeline federation](https://cloud.google.com/iam/docs/workload-identity-federation-with-deployment-pipelines) and the [Terraform GCS backend](https://developer.hashicorp.com/terraform/language/backend/gcs).
