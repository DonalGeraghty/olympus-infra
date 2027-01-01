# Olympus Infrastructure

Infrastructure as Code for the Nyx, Janus and Praxis ecosystem. [Atlas](https://github.com/DonalGeraghty/atlas-docs) owns cross-project architecture; Olympus owns infrastructure configuration and its tests.

## Status — incremental adoption

See [Atlas](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/olympus.md) for verified production coverage. The committed defaults select no resources. Always use the complete private configuration with the existing production state. Merging code does not deploy applications or apply infrastructure changes.

| Directory | Purpose |
| --- | --- |
| bootstrap/ | Separate Terraform root for a protected state bucket |
| modules/foundation/ | Reusable Docker registry and service-account resources |
| modules/access/ | Opt-in API enablement and individual scoped IAM members |
| inventory/ | Atlas-derived non-active candidate inventory |
| environments/production/ | GCS-backed composition for the existing project |
| scripts/ | Read-only inventory and strict baseline plan checker |
| docs/ | Adoption procedure, ownership and next phases |

## Change Cloud Run settings

Edit the service you want to change in [Nyx](environments/production/nyx.tf), [Janus](environments/production/janus.tf) or [Praxis](environments/production/praxis.tf). Each file holds the service's CPU, memory, scaling, request limits and health probes. Janus model defaults and the Praxis authorization mode also live here. Run a plan to preview any change.

The private inputs select the services and supply production identifiers, image references, sensitive configuration and secret references. Actual credentials belong in Secret Manager. Existing private snapshots may still contain copies of settings moved into the repo. Terraform uses the values in the service files for those settings.

## Start here

1. Read [Atlas-derived candidate inventory](docs/atlas-adoption.md), [adoption guide](docs/adoption.md) and [ownership boundaries](docs/ownership.md).
2. Run the read-only inventory against the intended project using an authorized identity. Do not copy production output into the public repository.
3. Review the bootstrap state bucket plan separately; only create/import it after explicit approval.
4. Initialize the production GCS backend, select and import matching resources in small batches, and require a no-change plan.
5. Keep application release workflows unchanged until an explicit ownership handoff.

Local tooling includes Terraform 1.12.2, Google provider 7.30.0, Google Cloud CLI for inventory and Python 3 for the plan guard. Use Application Default Credentials locally. PR validation runs formatting, provider schema checks, mocked Terraform tests and Python tests without Google Cloud credentials.

The [daily and manual production plan](docs/production-plan.md) uses a separate read-only identity. There is no apply workflow.

## Terraform security scan

The [validation workflow](.github/workflows/validate.yml) runs a separate Trivy job on pull requests, pushes to main and manual validation. It verifies the pinned binary checksum and fails on high or critical Terraform misconfigurations. Update the version and checksum together when refreshing the scanner and its bundled checks.

The [synthetic inputs](tests/security.tfvars.example) exercise opt-in module paths without cloud credentials or production values. Static checks can miss grants whose target resource is absent from the configuration. Continue reviewing live policies separately.

To reproduce the CI check in a clean checkout with Trivy 0.77.0 and an empty cache, run

```sh
trivy config --misconfig-scanners terraform --skip-check-update --tf-exclude-downloaded-modules --tf-vars tests/security.tfvars.example --severity HIGH,CRITICAL --exit-code 1 .
```

See the [Atlas roadmap](https://github.com/DonalGeraghty/atlas-docs/blob/main/roadmap.md) for the longer-term Terraform and Kubernetes plan.
