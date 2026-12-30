resource "google_artifact_registry_repository" "docker" {
  for_each = var.repositories

  project       = var.project_id
  repository_id = each.key
  location      = each.value.location
  format        = "DOCKER"
  mode          = "STANDARD_REPOSITORY"
  description   = each.value.description
  labels        = each.value.labels
  kms_key_name  = each.value.kms_key_name

  docker_config {
    immutable_tags = each.value.immutable_tags
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "runtime" {
  for_each = var.service_accounts

  project      = var.project_id
  account_id   = each.key
  display_name = each.value.display_name
  description  = each.value.description
  disabled     = each.value.disabled

  lifecycle {
    prevent_destroy = true
  }
}
