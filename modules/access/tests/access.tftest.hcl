mock_provider "google" {}

run "empty_by_default" {
  command = plan

  variables {
    project_id = "example-project"
  }

  assert {
    condition     = length(google_project_service.enabled) + length(google_project_iam_member.project) + length(google_service_account_iam_member.account) + length(google_artifact_registry_repository_iam_member.registry) + length(google_cloud_run_v2_service_iam_member.run) + length(google_kms_crypto_key_iam_member.key) + length(google_secret_manager_secret_iam_member.secret) == 0
    error_message = "No API or IAM grant may be configured by default."
  }
}

run "explicit_scopes_and_non_disabling_api" {
  command = plan

  variables {
    project_id = "example-project"
    access = {
      enabled_apis = ["run.googleapis.com"]
      project_roles = {
        firestore = {
          role   = "roles/datastore.user"
          member = "serviceAccount:janus@example-project.iam.gserviceaccount.com"
        }
      }
      service_account_roles = {
        reader = {
          account_id = "sheets-reader"
          role       = "roles/iam.serviceAccountTokenCreator"
          member     = "serviceAccount:janus@example-project.iam.gserviceaccount.com"
        }
      }
      registry_roles = {
        writer = {
          location   = "europe-west1"
          repository = "nyx"
          role       = "roles/artifactregistry.writer"
          member     = "serviceAccount:deployer@example-project.iam.gserviceaccount.com"
        }
      }
      run_roles = {
        deploy = {
          location = "europe-west1"
          name     = "praxis-mcp"
          role     = "roles/run.developer"
          member   = "serviceAccount:deployer@example-project.iam.gserviceaccount.com"
        }
      }
      kms_roles = {
        encryption = {
          crypto_key_id = "projects/example-project/locations/europe-west1/keyRings/example/cryptoKeys/example"
          role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
          member        = "serviceAccount:janus@example-project.iam.gserviceaccount.com"
        }
      }
      secret_roles = {
        access = {
          secret_id = "example-secret"
          role      = "roles/secretmanager.secretAccessor"
          member    = "serviceAccount:praxis@example-project.iam.gserviceaccount.com"
        }
      }
    }
  }

  assert {
    condition     = !google_project_service.enabled["run.googleapis.com"].disable_on_destroy && !google_project_service.enabled["run.googleapis.com"].disable_dependent_services
    error_message = "API adoption must not disable services on removal."
  }

  assert {
    condition     = google_service_account_iam_member.account["reader"].service_account_id == "projects/example-project/serviceAccounts/sheets-reader@example-project.iam.gserviceaccount.com" && google_artifact_registry_repository_iam_member.registry["writer"].repository == "nyx" && google_cloud_run_v2_service_iam_member.run["deploy"].name == "praxis-mcp"
    error_message = "IAM must target the explicitly selected resource."
  }

  assert {
    condition     = google_project_iam_member.project["firestore"].role == "roles/datastore.user" && google_kms_crypto_key_iam_member.key["encryption"].role == "roles/cloudkms.cryptoKeyEncrypterDecrypter" && google_secret_manager_secret_iam_member.secret["access"].secret_id == "example-secret"
    error_message = "Adoption must preserve the specified role and target."
  }
}

run "reject_broad_public_grants" {
  command = plan

  variables {
    project_id = "example-project"
    access = {
      project_roles = {
        unsafe = {
          role   = "roles/editor"
          member = "allUsers"
        }
      }
    }
  }

  expect_failures = [var.access]
}
