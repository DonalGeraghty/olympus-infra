#!/usr/bin/env bash
# Read-only metadata inspection; output stays private.
set -euo pipefail

project="${1:?Usage: bash scripts/inventory.sh PROJECT_ID [REGION]}"
region="${2:-europe-west1}"

section() {
  printf '\n## %s\n' "$1"
}

section "Cloud Run services"
gcloud run services list --project="$project" --region="$region" \
  --format='table(metadata.name,status.latestReadyRevisionName)'

section "Artifact Registry"
gcloud artifacts repositories list --project="$project" --location="$region" \
  --format='table(name,format,mode)'

section "User-managed service accounts"
gcloud iam service-accounts list --project="$project" \
  --format='table(email,displayName,disabled)'

section "Enabled APIs"
gcloud services list --enabled --project="$project" --format='table(config.name)'

section "Firestore databases"
gcloud firestore databases list --project="$project" --format='table(name,locationId,type)'

section "Secret Manager metadata (no values)"
gcloud secrets list --project="$project" --format='table(name,createTime)'

section "Cloud Scheduler jobs"
gcloud scheduler jobs list --project="$project" --location="$region" \
  --format='table(name,state,schedule)'

section "Federation pools"
gcloud iam workload-identity-pools list --project="$project" --location=global \
  --format='table(name,state)'

printf '\nInventory is not an IAM audit; inspect selected resource settings privately.\n'
