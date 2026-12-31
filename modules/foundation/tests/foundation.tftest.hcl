mock_provider "google" {}

run "nothing_is_managed_by_default" {
  command = plan

  variables {
    project_id = "example-project"
  }

  assert {
    condition     = length(google_artifact_registry_repository.docker) == 0 && length(google_service_account.runtime) == 0
    error_message = "Adoption must be opt-in."
  }
}

run "preserve_absent_docker_config" {
  command = plan

  variables {
    project_id = "example-project"
    repositories = {
      existing = {
        location       = "europe-west1"
        immutable_tags = null
      }
    }
  }

  assert {
    condition     = length(google_artifact_registry_repository.docker["existing"].docker_config) == 0
    error_message = "A verified absent Docker configuration must stay absent."
  }
}

run "explicit_resources_only" {
  command = plan

  variables {
    project_id = "example-project"
    repositories = {
      nyx = {
        location       = "europe-west1"
        immutable_tags = false
      }
      janus-api = {
        location       = "europe-west1"
        immutable_tags = true
      }
    }
    service_accounts = {
      nyx-ui-runtime = {
        display_name = "Example frontend"
      }
    }
  }

  assert {
    condition     = length(google_artifact_registry_repository.docker) == 2 && length(google_service_account.runtime) == 1
    error_message = "Only selected resources should be managed."
  }

  assert {
    condition     = google_artifact_registry_repository.docker["nyx"].format == "DOCKER" && !google_artifact_registry_repository.docker["nyx"].docker_config[0].immutable_tags
    error_message = "Nyx must be able to move its latest tag when configured that way."
  }

  assert {
    condition     = google_artifact_registry_repository.docker["janus-api"].docker_config[0].immutable_tags
    error_message = "An explicitly selected immutable-tag policy must be preserved."
  }

  assert {
    condition     = google_service_account.runtime["nyx-ui-runtime"].account_id == "nyx-ui-runtime" && !google_service_account.runtime["nyx-ui-runtime"].disabled
    error_message = "Service identities must match the specified configuration."
  }
}
