# Olympus Infrastructure

Infrastructure as Code for the Nyx, Janus and Praxis ecosystem. [Atlas](https://github.com/DonalGeraghty/atlas-docs) owns cross-project architecture; Olympus owns infrastructure configuration and its tests.

## Status — initial adoption foundation

Existing Google Cloud production resources are **not Terraform-managed yet**. This repository does not deploy applications, provision cloud resources on merge, or contain real credentials. The implementation covers an independently bootstrapped state bucket, opt-in Artifact Registry and user-managed service account resources, enabled APIs and additive IAM members. Before adopting any existing resource, inspect it privately, import it, and obtain a no-change plan. Configuration is initially empty by default.

| Directory | Purpose |
| --- | --- |
| bootstrap/ | Separate Terraform root for a protected state bucket |
| modules/foundation/ | Reusable Docker registry and service-account resources |
| modules/access/ | Opt-in API enablement and individual scoped IAM members |
| inventory/ | Atlas-derived non-active candidate inventory |
| environments/production/ | GCS-backed composition for the existing project |
| scripts/ | Read-only inventory and strict baseline plan checker |
| docs/ | Adoption procedure, ownership and next phases |

## Start here

1. Read [Atlas-derived candidate inventory](docs/atlas-adoption.md), [adoption guide](docs/adoption.md) and [ownership boundaries](docs/ownership.md).
2. Run the read-only inventory against the intended project using an authorized identity. Do not copy production output into the public repository.
3. Review the bootstrap state bucket plan separately; only create/import it after explicit approval.
4. Initialize the production GCS backend, select and import matching resources in small batches, and require a no-change plan.
5. Keep application release workflows unchanged until an explicit ownership handoff.

Local tooling: Terraform 1.12.2, Google provider 7.30.0, Google Cloud CLI for inventory, Python 3 for the plan guard. Use Application Default Credentials locally, never JSON service-account keys committed to Git. CI is offline with respect to Google Cloud: formatting, provider schema validation, mocked Terraform tests, and plan-guard tests. No automated plan against live resources or apply workflow exists yet.

See the [Atlas roadmap](https://github.com/DonalGeraghty/atlas-docs/blob/main/roadmap.md) for the longer-term Terraform and Kubernetes plan.
