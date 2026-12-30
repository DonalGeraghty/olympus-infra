output "repository_ids" {
  description = "Artifact Registry resource IDs."
  value       = { for name, repo in google_artifact_registry_repository.docker : name => repo.id }
}

output "service_account_emails" {
  description = "User-managed service account addresses."
  value       = { for name, account in google_service_account.runtime : name => account.email }
}
