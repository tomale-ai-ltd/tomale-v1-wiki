---
date: 2026-12-10
source: cursor
branch: 004-feature-004-aws
feature: 004-feature-004-aws
---

# 004 analysis fixes and signer MVP

## What changed
- Applied the eight analyze findings in `specs/004-feature-004-aws/` (spec, tasks, research, data-model). Re-ran analyze: no remaining findings, no constitution conflict.
- Implemented Setup, Foundational and US1 only (T001–T017): `hmac_sign.py`, signer package, unit and contract tests, `scripts/build_signer_zip.sh`, `scripts/signer_smoke.py`. Existing HMAC test files were not edited. The zip script's install step repeats the arm64 platform flags; a local build wrote `dist/signer.zip` (gitignored) with `manylinux_2_28_aarch64` / `manylinux2014_aarch64` wheels and no boto3.
- `uv run pytest`: 220 passed. `uv run ruff check .` clean. Redocly accepted `contracts/signer.openapi.yaml`. No Terraform, no AWS calls, no commit.

## Decisions
- Cursor chose Secrets Manager id `cloudfront-url-signing-key` for the CloudFront private key. The brief only names `xano-to-signer-hmac`. T024 now uses that id.
- A method other than POST returns HTTP 405 and signs nothing.
- Kyle's instruction: drop the spec sentence that allowed logging viewer IP. The research `record_fields` list is unchanged and does not include `c-ip`.

## Open questions / blockers
- None for the signer unit tests. Dev smoke still waits on Kyle's secrets, the public PEM, and the Lambda quota note already in the plan.

## Next
- US2 (bucket and CloudFront modules) when Kyle asks. Agents still do not `terraform apply`.
