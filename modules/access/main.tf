# Only verified existing services are selected; do not disable an API on removal.
resource "google_project_service" "enabled" {
  for_each = var.access.enabled_apis

  project                    = var.project_id
  service                    = each.value
  disable_on_destroy         = false
  disable_dependent_services = false

  lifecycle {
    prevent_destroy = true
  }
}

# Additive members only. No authoritative policy/binding resources or keys.
resource "google_project_iam_member" "project" {
  for_each = var.access.project_roles

  project = var.project_id
  role    = each.value.role
  member  = each.value.member

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account_iam_member" "account" {
  for_each = var.access.service_account_roles

  service_account_id = "projects/${var.project_id}/serviceAccounts/${each.value.account_id}@${var.project_id}.iam.gserviceaccount.com"
  role               = each.value.role
  member             = each.value.member

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_artifact_registry_repository_iam_member" "registry" {
  for_each = var.access.registry_roles

  project    = var.project_id
  location   = each.value.location
  repository = each.value.repository
  role       = each.value.role
  member     = each.value.member

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_cloud_run_v2_service_iam_member" "run" {
  for_each = var.access.run_roles

  project  = var.project_id
  location = each.value.location
  name     = each.value.name
  role     = each.value.role
  member   = each.value.member

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_kms_crypto_key_iam_member" "key" {
  for_each = var.access.kms_roles

  crypto_key_id = each.value.crypto_key_id
  role          = each.value.role
  member        = each.value.member

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_secret_manager_secret_iam_member" "secret" {
  for_each = var.access.secret_roles

  project   = var.project_id
  secret_id = each.value.secret_id
  role      = each.value.role
  member    = each.value.member

  lifecycle {
    prevent_destroy = true
  }
}
