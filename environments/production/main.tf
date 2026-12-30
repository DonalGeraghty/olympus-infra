provider "google" {
  project                         = var.project_id
  region                          = var.region
  add_terraform_attribution_label = false
}

module "foundation" {
  source = "../../modules/foundation"

  project_id       = var.project_id
  repositories     = var.repositories
  service_accounts = var.service_accounts
}

module "access" {
  source = "../../modules/access"

  project_id = var.project_id
  access     = var.access
}

output "repository_ids" {
  value = module.foundation.repository_ids
}

output "service_account_emails" {
  value = module.foundation.service_account_emails
}
