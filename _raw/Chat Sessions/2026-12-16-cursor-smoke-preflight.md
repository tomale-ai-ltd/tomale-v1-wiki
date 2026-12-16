---
date: 2026-12-16
source: cursor
branch: fix/smoke-preflight
feature: 005-feature-005-image-pipeline
---

# Smoke script fails fast on stale credentials and deletes its upload

## What changed
- `scripts/batch_smoke.py` on `fix/smoke-preflight` (`b8c0ebf`), PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/33. GitHub `test` check passed.
- Preflight runs first: a Google ADC token refresh, then `sts get-caller-identity` on profile `tomale-dev`. Failure prints `Run: gcloud auth application-default login` or `Run: aws sso login --sso-session tomale` and exits 2. No traceback and no 60s Secret Manager retry.
- The gateway HMAC and `xano-to-signer-hmac` are read before Pip's portrait is uploaded. The run prefix `images/_smoke/{stamp}/` is deleted in a `finally`.
- Unit tests in `tests/unit/test_batch_smoke_preflight.py`. The live smoke was not run.

## Decisions
- Cursor chose a token refresh for the Google check so a stale ADC fails immediately, and disabled retry on the later Secret Manager read.
- First apply: no resource changes. No Terraform.

## Open questions / blockers
- Two objects from the failed 2026-12-16 smokes are still in `s3://tomale-images-dev`: `images/_smoke/1797424468478/pip.png` and `images/_smoke/1797424561356/pip.png`. This PR only deletes the current run.

## Next
- Kyle refreshes Google ADC, then re-runs the dev smoke. Do not merge until he asks.
