---
date: 2026-12-10
source: cursor
branch: 004-feature-004-aws
feature: 004-feature-004-aws
---

# 004 signer cache fix and AWS Terraform

## What changed
- Applied the eight analyze findings in `specs/004-feature-004-aws/` (spec, tasks, research, data-model). Re-ran analyze: no remaining findings, no constitution conflict.
- Implemented T001–T040 on `004-feature-004-aws`. No commit, no `terraform apply`, no AWS API calls.
- Signer: `get_runtime()` now stores the Runtime on the module, so Lambda reuses one `SecretCache`. The PEM is parsed once per load or 600s refresh, not once per URL. `tests/unit/test_signer_sign.py` calls `handler()` twice without `set_runtime` and asserts one fetch and one parse.
- Terraform under `infra/aws/`: image bucket, log bucket, CloudFront v2 logs, signer, bootstrap, writer role, analyzer, dev and prod envs. `terraform fmt`, `init -backend=false` and `validate` succeeded for bootstrap, dev and prod (AWS provider 6.75.0). tflint 0.55.1 bundled rules clean. Checkov: dev 0 failed (32 skipped), bootstrap 0 failed (9 skipped). Skips beyond CKV_AWS_86/68/374 are commented on the resource: default-certificate TLS, no WAF, no custom cert, no CMK, no cross-region replica, function URL auth NONE, log bucket not versioned.
- `uv run pytest`: 227 passed. `uv run ruff check .` clean. Redocly accepted `contracts/signer.openapi.yaml` (info-license warning only).
- CI workflows extended, not replaced: PR builds the zip then fmt/validate/tflint/checkov and read-only plans; empty AWS repository variables skip the plan with a notice. Dev deploy applies, smokes, then `ApplyArchiveRule`. Prod apply stays on `promote-prod.yaml` after the GCP apply. Smoke prints status codes only.
- GCP runtime module now outputs `unique_id`. ADR 011, threat model, `infra/aws/scp-eu-west-2.json` and `infra/aws/README.md` written. Existing HMAC test files were not edited.

## Decisions
- Cursor chose Secrets Manager id `cloudfront-url-signing-key`. The brief only names `xano-to-signer-hmac`.
- A method other than POST returns HTTP 405 and signs nothing.
- Kyle's instruction: drop the spec sentence that allowed logging viewer IP. The research `record_fields` list does not include `c-ip`.
- Default CloudFront certificate forces security policy TLSv1. `minimum_protocol_version` is left unset. TLS 1.2 as a minimum needs a custom certificate, which is out of scope.
- Log delivery omits the `s3:x-amz-acl` condition. BucketOwnerEnforced disables ACLs, so the CloudFront example condition would make delivery fail. SourceAccount and SourceArn stay.
- `signer_reserved_concurrency` is null in both tfvars while the Lambda quota is 10. Set it to 10 only after the quota is 1000. Never 0.
- `runtime_unique_id` is the placeholder `REPLACE_WITH_GCP_RUNTIME_UNIQUE_ID`. The public PEM files are not in the repo. Kyle adds both before the first plan.

## Open questions / blockers
- Dev smoke waits on the two secret values, the committed public PEM, the numeric runtime unique id, and alarm-email confirmation for kyle@tomale.ai.

## Next
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/22. Commit `8f4aa38` trusts the immutable GitHub OIDC subject and pins `configure-aws-credentials` to `7474bc4690e29a8392af63c5b98e7449536d5c3a`. Not merged.
- AWS plan jobs on run 48563485514 failed before `terraform plan` because the trust expected a name-based `sub` and the repo uses immutable subjects. Bootstrap is already applied in both accounts.
- Kyle re-applies bootstrap in both workspaces so the trust matches `repo:tomale-ai-ltd@216031825/tomale-image-gateway@1473323999:`. Dev: `cd infra/aws/bootstrap`, `AWS_PROFILE=tomale-dev`, `terraform workspace select dev`, `terraform plan -var-file=dev.tfvars`, `terraform apply -var-file=dev.tfvars`. Prod: `AWS_PROFILE=tomale-prod`, workspace `prod`, `-var-file=prod.tfvars`. Then re-run the PR plan. `configure-aws-credentials` is pinned to `7474bc4690e29a8392af63c5b98e7449536d5c3a` (v4.3.1).
- `github-deploy` IAM is scoped to `gateway-image-writer` and `<image-bucket>-signer`. PassRole is the signer role only, with `iam:PassedToService = lambda.amazonaws.com`. AWS-managed policy attach is denied. CKV_AWS_109/110/111 no longer fire. ADR 011 records the FR-012 TLSv1 deviation.
