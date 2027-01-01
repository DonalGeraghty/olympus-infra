# Infrastructure ownership

| Resource | Current owner | Olympus adoption |
| --- | --- | --- |
| Artifact Registry Docker repositories | Existing GCP resources | First opt-in import |
| Named user-managed service account objects | Existing GCP resources | First opt-in import; no IAM or keys |
| GCS state bucket | New bootstrap root, subject to approval | Separate state and access boundary |
| Cloud Run images/revisions | Nyx, Janus, Praxis release workflows | Remain with application repos |
| Cloud Run runtime configuration and invocation IAM | Olympus tracks Nyx and Praxis runtime settings. Janus runtime settings remain outside Terraform. Selected IAM members are managed separately. | Verify field ownership and secret references before imports |
| IAM and API enablement | Existing manually provisioned configuration | Opt-in access module for direct additive members and confirmed enabled APIs; audit before import |
| Federation | Existing manually provisioned configuration | Inventory only; provider/trust configuration deferred |
| Firestore, indexes, KMS and secrets | Existing cloud resources | Defer; protect against deletion and keep payloads out of state |
| Scheduler, monitoring | Existing cloud resources or unverified | Inspect actual setup before modeling |
| Kubernetes | Not implemented | Separate later experiment; Cloud Run remains production |

Atlas documents architecture and operational decisions; Olympus contains Terraform implementation. See [Atlas cloud deployment](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/cloud-deployment.md).

Application workflows for Nyx, Janus and Praxis update only the image. Review field ownership and move sensitive settings to Secret Manager references before adopting additional services. Terraform state can contain literal environment values.

A lifecycle prevent_destroy rule helps while a resource declaration exists; removing the declaration, manipulating state or changing provider deletion behavior can bypass that protection. Always require plan review, least privilege and independent backups for critical resources. Never treat a successful CI job as proof of production health.

### Praxis pilot

The [opt-in Praxis definition](../environments/production/praxis.tf) models the runtime identity, scaling, container settings and startup probe. The release workflow continues updating the image. Terraform preserves the image, build metadata and deployment client metadata on existing services. The creation image in the private configuration must remain available for recovery.

Praxis is in the verified 35-resource production baseline. The public input still defaults to null. The private production configuration selects the service and the read-only planner verifies its address.

### Nyx pilot

The [opt-in Nyx definition](../environments/production/nyx.tf) models runtime identity, scaling, container settings and both HTTP probes. The [image-only release workflow](https://github.com/DonalGeraghty/nyx-ui/blob/0e3faca02bc092148bffa94dc37d36a44af2ae83/.github/workflows/deploy-gcp.yml) passed its production image update and health check. A comparison of runtime settings before and after the release found no differences.

The production input defaults to null. The isolated import passed a zero-change plan. Keep the current private inputs active until the production import is approved. Refresh the private input and recovery copies after verifying the new baseline.
### Janus pilot

The [opt-in Janus definition](../environments/production/janus.tf) models the runtime identity, scaling, container settings and startup probe. It requires a Secret Manager reference for the signing key. Optional credentials may be empty or use a reference. The image and build metadata remain with the application release process.

The isolated import passed with no changes. The production input still defaults to null. An approved production import and a verified baseline must precede changes to the encrypted planner inputs and private recovery copy.
