mock_provider "google" {}

run "state_bucket_is_protected" {
  command = plan

  variables {
    project_id        = "example-project"
    state_bucket_name = "example-unique-olympus-state-bucket"
  }

  assert {
    condition     = google_storage_bucket.state.uniform_bucket_level_access && google_storage_bucket.state.public_access_prevention == "enforced"
    error_message = "State storage must not be public."
  }

  assert {
    condition     = google_storage_bucket.state.versioning[0].enabled && !google_storage_bucket.state.force_destroy
    error_message = "State bucket must be versioned and reject force deletion."
  }
}
