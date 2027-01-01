# Olympus

Olympus manages Google Cloud infrastructure for Nyx, Janus and Praxis. It tracks Cloud Run runtime settings, image repositories, service accounts, API enablement and selected IAM grants. The app repositories release container images. [Atlas](https://github.com/DonalGeraghty/atlas-docs/blob/main/infrastructure/olympus.md) records verified production coverage and history.

## Change a setting

Edit the service's Terraform file for [Nyx](environments/production/nyx.tf), [Janus](environments/production/janus.tf) or [Praxis](environments/production/praxis.tf). These files hold CPU, memory, scaling and probes. The private inputs contain production identifiers, image references, private settings and secret references. Actual credentials belong in Secret Manager.

Run a [production plan](docs/production-plan.md) to review the change. GitHub runs a read-only check daily and on manual dispatch. An authorized operator applies reviewed changes separately.

## Find what you need

| Task | Reference |
| --- | --- |
| Plan, apply or reconnect from another machine | [Production operations](docs/production-plan.md) |
| Import existing resources or recover the state bucket | [Adoption and bootstrap](docs/adoption.md) |
| Check who owns a resource | [Infrastructure ownership](docs/ownership.md) |

Use Terraform 1.12.2 to match CI. The [validation workflow](.github/workflows/validate.yml) checks formatting, provider schemas, mocked plans, Python tests and Trivy misconfigurations. It uses [synthetic inputs](tests/security.tfvars.example) and runs without cloud credentials.
