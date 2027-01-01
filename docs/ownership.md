# Infrastructure ownership

| Resource | Current owner | Olympus adoption |
| --- | --- | --- |
| Artifact Registry Docker repositories | Existing GCP resources | First opt-in import |
| Named user-managed service account objects | Existing GCP resources | First opt-in import; no IAM or keys |
| GCS state bucket | New bootstrap root, subject to approval | Separate state and access boundary |
| Cloud Run images/revisions | Nyx, Janus, Praxis release workflows | Remain with application repos |
| Cloud Run runtime configuration and invocation IAM | Existing service configuration and app workflows | Defer until explicit field ownership and secret migration |
| IAM and API enablement | Existing manually provisioned configuration | Opt-in access module for direct additive members and confirmed enabled APIs; audit before import |
| Federation | Existing manually provisioned configuration | Inventory only; provider/trust configuration deferred |
| Firestore, indexes, KMS and secrets | Existing cloud resources | Defer; protect against deletion and keep payloads out of state |
| Scheduler, monitoring | Existing cloud resources or unverified | Inspect actual setup before modeling |
| Kubernetes | Not implemented | Separate later experiment; Cloud Run remains production |

Atlas documents architecture and operational decisions; Olympus contains Terraform implementation. See [Atlas cloud deployment](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/cloud-deployment.md).

Cloud Run ownership is especially important: Nyx and Janus currently deploy images **and** runtime settings; Praxis updates its image only. Importing Cloud Run prematurely could overwrite current settings or place plaintext environment variables in state. Do not import its services, secrets, or IAM until reviewed. Migrate plaintext runtime configuration to Secret Manager references before Terraform takes ownership where necessary, then refactor release workflows to update image only and agree which fields Terraform ignores.

A lifecycle prevent_destroy rule helps while a resource declaration exists; removing the declaration, manipulating state or changing provider deletion behavior can bypass that protection. Always require plan review, least privilege and independent backups for critical resources. Never treat a successful CI job as proof of production health.

### Praxis pilot

The [opt-in Praxis definition](../environments/production/praxis.tf) models the runtime identity, scaling, container settings and startup probe. The release workflow continues updating the image. Terraform preserves the image, build metadata and deployment client metadata on existing services. The creation image in the private configuration must remain available for recovery.

The production input defaults to null. The isolated pilot passed a zero-change plan using local state. Before production adoption, coordinate the approved import, private input update and planner changes. The planner must include the new expected address and have permission to read the Cloud Run service. Verify the local plan and the GitHub check after the handoff. Keep the 34-resource configuration active until then.
