---
date: 2026-12-14
source: cursor
branch: 005-batches-worker-moderation
feature: 005-batches-worker-moderation
---

# Pull request guards for the job-bucket roles and the callback URL

## What changed
- Job-bucket custom roles now require `resource.name.startsWith('projects/_/buckets/tomale-image-jobs-')`, with the documented resource-type clause so project-level create and list still succeed. A unit test locks the condition.
- Dev `callback_url` stays empty. Terraform sets the sink from the deterministic gateway Cloud Run URL when the sink flag is on. Prod stays empty until Session A. The worker returns 503 and does not call a provider when the URL is empty.
- Hosts are in tfvars: `xano_file_host` is `api.tomale.ai`; CloudFront is `d3534gub1wyzml.cloudfront.net` in dev and `d2ykcsnqk52vag.cloudfront.net` in prod.
- Four commits on `005-batches-worker-moderation`. Pull request https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/28. Not merged. Not applied.

## Decisions
- The IAM condition follows the attribute-reference example: non-bucket resources pass, bucket IAM only matches the jobs prefix. A bare `resource.name` check would deny bucket create and list.
- The callback URL uses the deterministic Cloud Run form `https://image-gateway-PROJECT_NUMBER.REGION.run.app`, so the worker does not have to reference the gateway resource (that reference cycles with the worker URL).
- Secret versions are generated per project with `openssl rand -hex 32` and are never printed. The two values differ.

## Open questions / blockers
- Kyle applies bootstrap in both projects, then adds the two secret versions.
- T041 stays open until Kyle runs the red-team set after the dev deploy.

## Next
- GitHub `test` is green, and the Terraform checks passed after a job-bucket checkov skip. Do not merge from this session.
