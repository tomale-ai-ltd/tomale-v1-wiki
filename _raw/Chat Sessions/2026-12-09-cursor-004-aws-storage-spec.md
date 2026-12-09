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
- Cursor set reserved concurrency at 10, signer code under `src/tomale_image_gateway/signer/`, and audiences `https://tomale.ai/aws/dev` and `https://tomale.ai/aws/prod`.
- The optional region SCP is a policy JSON for Kyle to apply. It is not a gate on dev smoke. Accounts, Identity Center and gross-spend budgets stay as Kyle left them on 09/12.

## Open questions / blockers
- None for the spec. Planning must confirm the Google web-identity claim names, the OAC bucket policy, canned-policy signing and S3 lockfiles against current AWS docs, and stop if they disagree.

## Next
- `/speckit.plan` on `004-feature-004-aws`, or `/speckit.clarify` if Kyle wants to change the defaults above.
