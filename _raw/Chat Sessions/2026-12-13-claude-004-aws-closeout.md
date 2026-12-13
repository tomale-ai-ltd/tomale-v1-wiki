---
date: 2026-12-13
source: claude
feature: 004 AWS image storage (IP-08 AWS half) — close-out
---

# 004 close-out: AWS storage, signer and gateway trust live in dev and prod

Gateway repo `main` at PR #27. Dev deploy green including the signed-image smoke (signed 200 image/png; unsigned, direct bucket and tampered all 403) and the Access Analyzer archive step. Prod promoted 13/12 (run 49115131026 re-dispatched after #27) with image `image-gateway@sha256:9263507471ac…`; green.

## What differed from the brief
- Account setup (09/12): centralised root access instead of member-root MFA; Identity Center access added on the management account (root can't run root-access checks). Budgets `tomale-image-{dev,prod}-gross`.
- GitHub uses **immutable OIDC subjects**: `repo:tomale-ai-ltd@216031825/tomale-image-gateway@1473323999:…`. AWS trusts use that prefix (ADR-011). GCP WIF unaffected (checks `repository`).
- Dev deploy trust is `environment:development` (the job runs in that environment; its branch policy allows only `main`). Prod is `environment:production`.
- `github-deploy` has `ReadOnlyAccess` plus scoped writes, with denies: private-key `GetSecretValue`; object bytes except the state bucket and `images/_smoke/*`. `github-plan` denies image and log object reads.
- Secrets `xano-to-signer-hmac` and `cloudfront-url-signing-key` live in bootstrap (set by Kyle before the first deploy); separate key pairs per env.
- CloudFront's default certificate forces TLSv1 as minimum (FR-012 deviation, ADR-011). CloudFront v2 logs omit query string, cookies and viewer IP; log bucket 90-day expiry.
- Bootstrap AWS uses local state in workspaces `dev`/`prod` with `allowed_account_ids`.

## Lessons
- IAM gaps only show on a real apply: audit every resource's documented permissions before the first apply (PR #25 did it in one pass).
- Several workflow bugs (YAML quoting, missing uv in prod, analyzer ARN) — actionlint now in CI.

## Follow-ups
- [ ] Kyle: confirm both SNS subscription emails (eu-west-2, us-east-1) in each account.
- [ ] Prod Lambda quota → 1000 (pending); then set `signer_reserved_concurrency = 10` in prod tfvars.
- [ ] Pin `astral-sh/setup-uv` to a SHA in both workflows.
- [ ] Back up `infra/aws/bootstrap/terraform.tfstate.d/` outside the repo (with the GCP bootstrap backup).
- [ ] Optional: apply `infra/aws/scp-eu-west-2.json` in the management account.
- [ ] Optional: prod signer check with `scripts/signer_smoke.py` (Kyle).
- [ ] 005 uses outputs: bucket, CloudFront domain, signer URL, writer role ARN, audience `https://tomale.ai/aws/<env>`, key-pair id. Session A stores keys and calls the signer.
