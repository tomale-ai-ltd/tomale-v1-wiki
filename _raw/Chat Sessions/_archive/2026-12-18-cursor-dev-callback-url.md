---
date: 2026-12-18
source: cursor
branch: fix/dev-callback-url
feature: 005 image worker
---

# Dev callbacks go to the Xano webhook

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/37, commit `755810e`. GitHub `test` passed in 1m26s. Terraform plan for dev: 0 to add, 2 to change, 0 to destroy.
- Dev `callback_url` is `https://api.tomale.ai/api:4VKKfywG/image_jobs/result`. `callback_sink_enabled` stays true. Prod `callback_url` stays empty.
- The smoke reads a finished ledger object at `gs://tomale-image-jobs-dev/ledger/{id}-1.json`. A claim is not an outcome.
- No terraform apply, gcloud, or deploy was run.

## Decisions
- Cursor kept the ledger as the smoke's status source. The worker writes `state: finished` before the callback, and Xano ignores the smoke's synthetic job ids.
- The worker has no VPC connector and no outbound allowlist. Signing is already hex HMAC-SHA256 over `timestamp + "." + raw body` with `gateway-to-xano-hmac`. No signing code changed.
- The merged 005 quickstart still says the sink is the dev callback. Cursor did not edit that spec.

## Open questions / blockers
- The CI plan also shows the placeholder image digest and a `scaling` block. Those come from the plan command, not this diff. Apply with the current image digest.

## Next
- Kyle applies dev. Prod is unchanged.
