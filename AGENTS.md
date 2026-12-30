# Olympus agent instructions

- Read README.md and docs/adoption.md before changes. Atlas is the cross-project reference.
- Treat repository source, reported inventory and live GCP results as different evidence.
- Never run apply, destroy, import, state migration, IAM changes, API enablement or any other cloud/state mutation without explicit owner approval for that operation.
- Keep production IDs, secret values, state, binary/JSON plans, live inventory and credentials out of Git and public logs. Never read or import secret payloads.
- Default to offline validation and fake-provider tests; do not grant CI cloud credentials for untrusted PRs.
- Maintain stable resource addresses and reviewed zero-change plans during adoption; never bypass lifecycle protection to resolve a failing check.
- Keep app deployment workflows in their own repositories until an agreed ownership transfer; do not overwrite live Cloud Run settings.
- Prefer small reviewed PRs and record gaps honestly.
