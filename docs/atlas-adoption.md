# Atlas-derived adoption starting point

Reviewed 2026-12-30 against [Atlas](https://github.com/DonalGeraghty/atlas-docs/blob/76d91fc5aee0128e6d113a5d8ee109515402015b/infrastructure/google-cloud.md) and the three application release workflows. The [machine-readable candidate inventory](../inventory/atlas.json) is a source-derived snapshot, not an authoritative live cloud inventory. Its immutable source links distinguish workflow settings from owner-reported infrastructure; null means unknown. No project ID, credential, secret value or raw policy is stored here.

## Candidate groups

| Group | Documented candidate | Terraform status |
| --- | --- | --- |
| Artifact Registry | nyx, janus-api, praxis-mcp in europe-west1 | Foundation module; inspect exact settings then import |
| Named service accounts | github-deployer, janus-api, minerva-sheets-reader, nyx-ui-runtime, praxis-mcp-runtime | Foundation module; verify metadata then import |
| API enablement | Service catalogue-derived API names | Access module; only import confirmed enabled APIs |
| IAM | Documented additive role/member and target relationships | Access module; verify direct binding, member and condition before import |
| Cloud Run | Three service names and workflow/report-derived settings | Inventory only; ownership and secret migration must precede import |
| WIF | Restricted GitHub issuer/owner/main/repository identity design | Inventory only; exact pool, provider and trust mapping unverified |
| KMS and Secret Manager | Existing Janus key ring/key and Praxis credential reference names | IAM-only module; resource objects/metadata deferred |
| Firestore | Janus account data | Deferred; verify database location, indexes, backups and deletion protection |
| Scheduler | Historical reminder job | Deferred; no secret header or target credentials in Terraform |
| Monitoring and billing | Capabilities described in Atlas | Deferred; actual setup unverified |

## Preparing private configuration

Use [the candidate tfvars template](../environments/production/atlas-adoption.tfvars.example) as a reference and the inventory to narrow the live checks. It is intentionally not an active Terraform variables file; unknown settings are not replaced with guessed defaults. Select only confirmed resources and fill all settings in a private `terraform.tfvars`. Keep the initial production defaults empty.

Resource identity and IAM scope are particularly important: the Nyx and Janus deployments currently set runtime configuration as well as images, Praxis updates its image only, and the Nyx workflow pushes a moving latest tag. Keep the existing app ownership and do not assume tag policy. For secret access, use the actual Secret Manager **secret ID** privately, not the environment variable name unless confirmed matching. Never read or import payloads. Treat the previously reported default compute Editor grant, Janus Viewer grant and any retired account names as audit items, not desired Terraform resources.

The access module supports individual non-authoritative IAM members on projects, service accounts, Artifact Registry, Cloud Run, KMS keys and secrets. It does not configure WIF itself, manage IAM conditions or whole policy bindings, or grant public/owner/editor access. Any conditional grants, inherited permissions, shared authoritative policy management, or unidentified principals must be addressed before importing. If any target differs from the inventory, correct the private configuration; do not apply a change to force it to match Atlas.

See [adoption guide](adoption.md) for private read-only checks, separate state bootstrap, explicit import approval and mandatory no-change plan. CI runs only mock plans, so successful validation cannot prove actual resource existence or permission correctness.
