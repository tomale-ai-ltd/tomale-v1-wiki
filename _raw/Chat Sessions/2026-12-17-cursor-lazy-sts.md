---
date: 2026-12-17
source: cursor
branch: fix/lazy-sts
feature: 005 image worker
---

# Worker assumes the writer role on first use

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/35, commit `cf551ec`. GitHub `test` passed in 1m29s.
- `build_deps` no longer calls STS. S3 and Rekognition share one botocore session that assumes `gateway-image-writer` on the first signed request and renews before expiry.
- An AWS or STS failure returns 503 while attempts remain and `error_retry` ("AWS is not available") on the last attempt. The exception text is not logged or sent.
- `scripts/container_start_check.sh` no longer starts a token or STS stand-in. After the worker returns 503 it reads every packaged data file, including `load_pricing`.

## Decisions
- Cursor kept the existing web-identity fetcher and attached it as deferred refreshable credentials, so startup does not fetch a Google ID token.
- Refresh uses botocore's advisory window (15 minutes before expiry). Both clients hold the same credential object.
- AWS failures follow the same retry shape as a transient provider error: leave the claim while attempts remain, finish as `error_retry` on the last attempt.

## Open questions / blockers
- None. No resource changes. Writer-role trust is unchanged.

## Next
- Kyle rebases and merges. Deploy dev then rolls a new worker revision. Prod stays on the promote workflow.
