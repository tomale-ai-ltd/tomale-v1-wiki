---
date: 2026-12-16
source: cursor
branch: fix/smoke-preflight
feature: 005-feature-005-image-pipeline
---

# Smoke preflight, one Xano redirect, and job error lines

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/33 on `fix/smoke-preflight`. Commits `b8c0ebf` and `63830d5`. GitHub `test` passed, and the dev and prod Terraform checks passed.
- Preflight runs first: a Google ADC token refresh, then `sts get-caller-identity` on profile `tomale-dev`. Failure prints `Run: gcloud auth application-default login` or `Run: aws sso login --sso-session tomale` and exits 2. No traceback and no 60s Secret Manager retry.
- The gateway HMAC and `xano-to-signer-hmac` are read before Pip's portrait is uploaded. The run prefix `images/_smoke/{stamp}/` is deleted in a `finally`.
- The worker follows one redirect when the original host is `api.tomale.ai` and the target is HTTPS under `XANO_STORAGE_REDIRECT_PREFIX`. Dev and prod tfvars set that to `https://storage.googleapis.com/xpbq-4o0r-3vrp.e2.xano.io/`. A second hop, another bucket, another host, or HTTP is refused. The log has host and path only.
- The sink logs `error_code` and `error_message`. The smoke prints them next to the job status, and reads the ledger when the sink line does not have them.
- The live smoke was not run. No Terraform apply.

## Decisions
- Cursor chose a token refresh for the Google check so a stale ADC fails immediately, and disabled retry on the later Secret Manager read.
- Kyle approved the redirect fix. First apply: config only, no new resources. The worker env var creates a new Cloud Run revision, not a new resource.
- Redirects are followed only from the Xano file host, not from CloudFront.

## Open questions / blockers
- Two objects from the failed 2026-12-16 smokes are still in `s3://tomale-images-dev`: `images/_smoke/1797424468478/pip.png` and `images/_smoke/1797424561356/pip.png`. This PR only deletes the current run.
- The new env var is not on the running worker until Kyle applies dev.

## Next
- Kyle refreshes Google ADC, applies the worker env in dev, then re-runs the smoke. Do not merge until he asks.
