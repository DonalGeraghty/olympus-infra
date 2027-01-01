# Infrastructure ownership

| Area | Owner |
| --- | --- |
| Nyx, Janus and Praxis Cloud Run runtime settings | Olympus |
| Images and releases for the three apps | Application repositories |
| Tracked Artifact Registry repositories and user-managed service accounts | Olympus foundation module |
| Tracked API enablement records and individual IAM members | Olympus access module |
| State bucket | Separate Olympus bootstrap root |
| Secret payloads | Secret Manager |
| Cross-project architecture and production verification history | Atlas |

Application releases update the container image. Olympus preserves the release-managed image and build metadata on existing services. Keep a usable creation image in the private inputs for recovery. Janus uses a pinned Secret Manager reference for its signing key.

Firestore, KMS keys, secret objects, federation configuration and Scheduler are outside the current Terraform modules. The access module tracks selected permissions on some of these resources.

See [verified production coverage](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/olympus.md) and [production operations](production-plan.md).
