---
date: 2026-12-14
source: cursor
branch: 005-golden-smoke
feature: 005-batches-worker-moderation
---

# Golden smoke uses Pip's signed portrait

## What changed
- Commit `d7478e2` on `005-golden-smoke`, PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/31, rebased onto main after PR #30 (`7dc9891`).
- `scripts/batch_smoke.py` uploads the G01 bake-off master portrait (`eval/output/portraits`, harness cache key) to `s3://tomale-images-dev/images/_smoke/{run}/pip.png` with SSO profile `tomale-dev`, reads `xano-to-signer-hmac` without printing it, and sets `reference_image_url` to the one-hour dev signer CloudFront URL. The style sample stays the style reference only.
- Draft moderation record and keyword-list joining from the earlier uncommitted smoke work are in the same commit.

## Decisions
- Cursor kept the upload and the secret read on profile `tomale-dev` in `eu-west-2`, and looked up the signer function URL instead of hard-coding it.
- The lazy STS startup fix was not implemented. `build_deps` still calls `assume_writer` before the worker listens.

## Open questions / blockers
- Kyle runs the smoke. The script was not executed.

## Next
- Wait for the GitHub `test` check on PR 31. The lazy assume-role change is still outstanding.
