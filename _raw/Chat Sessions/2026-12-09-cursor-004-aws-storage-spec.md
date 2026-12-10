---
date: 2026-12-09
source: cursor
branch: 004-feature-004-aws
feature: 004-feature-004-aws
---

# Spec for AWS image storage (feature 004)

## What changed
- Branch `004-feature-004-aws` in `tomale-image-gateway`, from the brief `Project/Plan/image-pipeline/004-aws-storage-brief.md`.
- Added `specs/004-feature-004-aws/spec.md` and `checklists/requirements.md`. No code, no Terraform, no vault edits beyond this note.

## Decisions
- Cursor chose a 64 KiB signer body limit and error code `PAYLOAD_TOO_LARGE`, because 50 keys of 512 characters cannot fit the gateway's 16 KiB cap. HMAC itself matches the gateway.
- Cursor chose all-or-nothing signing: one bad key, a duplicate, or an extra JSON field returns `400` and no URLs.
- Cursor chose a deploy-role exception limited to `images/_smoke/*` so the dev smoke can upload and delete while story prefixes stay write-only for `gateway-image-writer`.
- Cursor set signer code under `src/tomale_image_gateway/signer/` and audiences `https://tomale.ai/aws/dev` and `https://tomale.ai/aws/prod`. Reserved concurrency is not fixed at 10 for the first apply: Kyle, 09/12, both accounts' Lambda quota is 10 and an increase to 1000 is requested. Apply omits reserved concurrency until that lands, then the tfvar is 10.
- The optional region SCP is a policy JSON for Kyle to apply. It is not a gate on dev smoke. Accounts, Identity Center and gross-spend budgets stay as Kyle left them on 09/12.

## Open questions / blockers
- None for the spec. Planning must confirm the Google web-identity claim names, the OAC bucket policy, canned-policy signing and S3 lockfiles against current AWS docs, and stop if they disagree.

## Next
- `/speckit.tasks` on `004-feature-004-aws`.

## Plan (same session)
- Added `plan.md`, `research.md`, `data-model.md`, `quickstart.md`, `contracts/README.md`, and root `contracts/signer.openapi.yaml`. Updated the spec where the plan changed a requirement. Cursor context file updated by the specify script.
- CloudFront standard logging v2, field list excludes `cs-uri-query` and `cs(Cookie)`. Checkov `CKV_AWS_86`, `CKV_AWS_68` and `CKV_AWS_374` are skipped on the distribution with comments. No WAF, no geo restriction.
- Function URL auth NONE needs both `lambda:InvokeFunctionUrl` and `lambda:InvokeFunction` (AWS docs, October 2025). AWS provider `>= 6.52.0` adds both. Do not add them twice.
- Signer zip uses `manylinux_2_28_aarch64` (Lambda's tag for Python 3.13 on Amazon Linux 2023), with `manylinux2014_aarch64` only as a pip fallback. No macOS or x86_64 wheels.
- Archive rule for the Google trust on `gateway-image-writer` requires `isPublic=false`. The signer's public finding stays active. GitHub OIDC roles get the same kind of rule.
- Google trust mapping matches the brief: `aud` and `sub` are the runtime SA unique id, `oaud` is `https://tomale.ai/aws/<env>`. No custom OIDC provider. Live assume-role is still feature 005.
- Log bucket: 90-day object expiry, Block Public Access, TLS-only, SSE-S3, same access posture as the image bucket.
- `hmac_sign.py` re-exports `verify_hmac` from the gateway module. Existing HMAC tests are not edited and must pass unchanged.
- Tasks written to `specs/004-feature-004-aws/tasks.md` (39 tasks). Next is `/speckit.analyze`, then implement. MVP is the signer unit tests, before any Terraform apply.
