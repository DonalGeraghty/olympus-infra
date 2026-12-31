# Incremental adoption runbook

This is a procedure, not authorization to change production. The examples below use placeholders. Do not run mutation steps until explicitly approved for the exact resource/project and state location.

## 1. Inventory (read only)

Start from the [Atlas-derived candidate inventory](atlas-adoption.md) and its pinned sources. Use an existing authorized read-only identity. Confirm the project and region from the console, inspect the application workflows and [Atlas inventory](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/google-cloud.md). Run:

```bash
bash scripts/inventory.sh PROJECT_ID europe-west1
```

The script lists selected metadata, not effective IAM or all regional resources; a permission failure stops the script. Privately inspect individual repository descriptions, Docker mode and tag policies, KMS, cleanup/scanning settings, and service-account display names, descriptions and disabled states. Inventory other regions, IAM roles/federation, Firestore protection/indexes, billing and scheduler separately. Never publish raw inventory or secret values.

For each registry, inspect the presence of the Docker configuration block as well as the tag policy. Set `immutable_tags = null` only for a verified absent block. Use `false` or `true` for an explicit block. Leave unverified repositories out of the map entirely.

## 2. Bootstrap remote state (separate approval)

Bootstrap uses a separate local state initially. Choose an approved globally unique bucket and project; do not reuse an application data bucket. The GCS backend requires a pre-existing bucket and provides locking; this configuration enables versioning, uniform access, public access prevention and non-forced deletion.

```bash
cd bootstrap
cp bootstrap.tfvars.example terraform.tfvars
# Fill verified project, bucket and location locally.
terraform init
terraform plan -out=bootstrap.tfplan
```

Review this private plan. If a suitable bucket already exists, confirm ownership and settings, then import it instead of creating it; use `terraform import google_storage_bucket.state BUCKET_NAME` only with approval. For a new bucket, apply only the exact reviewed plan after explicit approval. Retain bootstrap state in encrypted restricted storage; agree on durable backup or a separately managed backend before any further changes. Grant least-privilege bucket access outside this initial code; do not allow public access or commit credentials.

Terraform state can contain sensitive values even when output is marked sensitive. Backend bucket keys, state, plan files (binary or JSON) and all actual tfvars stay out of public GitHub and CI logs. GCS object versioning is recovery support, not a substitute for access controls or tested backups.

## 3. Initialize the production adoption root

```bash
cd environments/production # from repo root
cp backend.tfbackend.example backend.tfbackend
cp production.tfvars.example terraform.tfvars
# Fill the approved bucket and actual project in the private files.
terraform init -backend-config=backend.tfbackend
```

Do not initialize with a local fallback for production. Never copy a state file between environments without a reviewed migration. Use the same backend prefix consistently. Before an import, securely back up current state if it exists and keep its contents private.

CI checks the committed provider locks with `-lockfile=readonly`. When changing the provider pin, run `terraform providers lock -platform=linux_amd64 -platform=windows_amd64` in each independently initialized directory (bootstrap, environments/production, modules/access and modules/foundation). Verify the provider signer and review lockfile changes before committing. The module locks cover standalone tests. The production root selects providers for its child modules.

## 4. Import one existing resource at a time

Populate the corresponding map with the exact settings discovered in step 1. The non-active [Atlas candidate tfvars](../environments/production/atlas-adoption.tfvars.example) contains names and illustrative scoped grants; transfer only individually verified settings. Do not copy production metadata into public Git; keep the local configuration private until sanitized. Example only, after verifying the named resources:

```bash
terraform import 'module.foundation.google_artifact_registry_repository.docker["nyx"]' \
  'projects/PROJECT_ID/locations/europe-west1/repositories/nyx'

terraform import 'module.foundation.google_service_account.runtime["janus-api"]' \
  'projects/PROJECT_ID/serviceAccounts/janus-api@PROJECT_ID.iam.gserviceaccount.com'
```

Use one stable address per existing resource. Import modifies Terraform state, not the resource; approval is still required. If the private inventory identifies unsupported settings, extend the module and tests first. Do not rely on defaults or ignore all drift; Nyx pushes a mutable latest tag today.

Generate a baseline plan, inspect it privately and require zero managed-resource changes:

```bash
terraform plan -out=baseline.tfplan
set -o pipefail
terraform show -json baseline.tfplan | python3 ../../scripts/check_plan.py
```

A green gate is a no-change baseline for **configured** resources only, not a complete inventory. If it reports create/update/delete/replacement or drift, stop and reconcile configuration with observed reality; do not apply the change to make it match the code. Review human-readable plan and state privately. Do not post JSON to GitHub. Repeat after each batch, and record sanitized evidence in Atlas.

## 5. Access adoption (separate approval)

After foundation baseline, import confirmed API enablement and direct unconditional individual IAM members through `module.access`. Never import inherited permissions as direct grants. For example, an enabled API uses the ID `PROJECT_ID/run.googleapis.com` at `module.access.google_project_service.enabled["run.googleapis.com"]`. For IAM imports, consult the provider's resource-specific import format; verify target and role/member identity first. The module uses only additive member resources, rejects public and broad owner/editor grants, and leaves APIs enabled on deletion. Conditional grants and WIF provider configuration are deferred; do not use guessed principal-set values. Require the same no-change baseline before continuing.

## 6. Subsequent phases

- Adopt the access module above, then model a dedicated infrastructure identity and repository-specific federation only after inventory and approval. Avoid authoritative whole-policy IAM resources.
- Design Cloud Run image/configuration ownership before adding its resources. Preserve Firestore, KMS, Secret Manager metadata, Scheduler and live access policies; never manage secret payloads in state.
- Add protected workflow-dispatch plan/apply with short-lived WIF, reviewed plan artifact handling and manual environment approval once state and ownership are ready. Keep PR validation unprivileged; no automatic apply on main.
- Add drift checks and rollback/recovery exercises; take particular care with stateful services.
- Keep Kubernetes experimental until separately approved.

References: [GCS backend](https://developer.hashicorp.com/terraform/language/backend/gcs), [registry import](https://registry.terraform.io/providers/hashicorp/google/7.30.0/docs/resources/artifact_registry_repository), [service account import](https://registry.terraform.io/providers/hashicorp/google/7.30.0/docs/resources/google_service_account), [mocked tests](https://developer.hashicorp.com/terraform/language/tests/mocking), [plan JSON sensitivity](https://developer.hashicorp.com/terraform/cli/commands/show).
