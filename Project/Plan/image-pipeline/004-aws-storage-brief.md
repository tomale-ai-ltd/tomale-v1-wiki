---
type: brief
id: 004-aws-storage
title: "004: AWS image storage, CloudFront signed URLs, signer and GCP→AWS trust"
project: tomale-rn-v1
date: 2026-12-08
status: draft
for: "Cursor, speckit feature 004 in tomale-image-gateway"
related:
  - "[[sign-image-urls-with-a-lambda-signer-behind-cloudfront]]"
  - "[[serve-signed-image-urls-from-cut-over]]"
  - "[[moderate-generated-images-in-three-layers]]"
  - "[[IP-08-terraform]]"
  - "[[PRD-Image-Pipeline]]"
  - "[[ip-08-09-early-slice-brief]]"
---

# 004: AWS image storage, CloudFront signed URLs, signer and GCP→AWS trust

**Why:** the AWS half of [[IP-08-terraform]]. New images live only in private S3 from cut-over and are read through 1-hour CloudFront signed URLs ([[serve-signed-image-urls-from-cut-over]]); a small Lambda signer returns them so Xano never holds the CloudFront key ([[sign-image-urls-with-a-lambda-signer-behind-cloudfront]]); the gateway writes to S3 and calls Rekognition by federating its Google service account into AWS, with no AWS keys ([[PRD-Image-Pipeline]] R7). Paid from AWS Activate credits. Same pattern as 003: Terraform, two environments, GitHub OIDC, read-only PR plans, merge deploys dev, Kyle promotes prod.

**Target:** dev live by about 15/12 so 005 (batches and worker) can write to it; prod by 18/12 (Option A, cut-over about 12–16/01).

**Out of scope:** the gateway's S3 writes and Rekognition calls (005), Xano changes (Session A), migrating older images (M9), a custom image domain (later; `*.cloudfront.net` for now), Lambda@Edge.

## 0. Kyle: AWS accounts (console, before any Terraform)

Mirror GCP's project split using AWS Organizations (one bill, shared credits).
1. In the existing account (it becomes the **management account**: it holds the credits and the bill and runs nothing): AWS Organizations → create organization.
2. Create two member accounts, `tomale-image-dev` and `tomale-image-prod`, each with its own email (Workspace aliases, e.g. `aws-dev@tomale.ai`, `aws-prod@tomale.ai`).
3. Billing → Billing preferences → **credit sharing on** for both member accounts. Credits from a newly joined org apply from the next billing cycle, so check the first bill.
4. IAM Identity Center (eu-west-2): enable, create Kyle's user with MFA, give it `AdministratorAccess` on both member accounts. Kyle uses `aws configure sso` profiles (`tomale-dev`, `tomale-prod`) on his Mac. No IAM users or access keys anywhere.
5. Root user: IAM → Root access management → enable centralized root access (root credentials management + privileged root actions, no delegated admin). Member accounts then have no root credentials. The management account's root keeps MFA and is for emergencies only.
6. Budgets on gross spend in each member account (credits excluded from the budget's charge types), alerts 25/50/75/90/100% to kyle@tomale.ai ([[track-cloud-budgets-on-gross-spend]]).
7. Optional but recommended: an SCP on the two member accounts that denies actions outside `eu-west-2`, exempting global services (IAM, CloudFront, Organizations, STS, Budgets, Support, and `us-east-1` for CloudFront-related calls). Cursor proposes the policy JSON; Kyle applies it in the console.

**Accounts (created 09/12):** management `Tomale.ai` 811441671706 (kyle@tomale.ai); `tomale-image-dev` **515976796381** (aws-dev@tomale.ai); `tomale-image-prod` **808016812648** (aws-prod@tomale.ai). Root OU `r-s9ov`.

**Setup done 09/12:** steps 1–6 complete. Identity Center user `kyle` has AdministratorAccess on dev, prod and the management account (the management account assignment is needed because the root user can't run root-access checks). CLI profiles `tomale-dev` and `tomale-prod` tested with `sts get-caller-identity`. Centralized root access is on, and dev and prod show root credentials "Not present". Management root has MFA. Budgets `tomale-image-dev-gross` and `tomale-image-prod-gross` (monthly, linked-account filter, charge type excludes Credit and Refund, alerts at 25/50/75/90/100% to kyle@tomale.ai). Step 7 (SCP) not done yet.

## 1. Terraform layout

- `infra/aws/bootstrap/` (applied once per account by Kyle locally with the SSO profile, `dev`/`prod` workspaces like the GCP bootstrap): S3 state bucket (versioned, SSE, Block Public Access, TLS-only policy; S3 native locking with `use_lockfile`, no DynamoDB), the GitHub OIDC identity provider `token.actions.githubusercontent.com`, and two roles:
  - `github-plan`: read-only (ReadOnlyAccess or a tighter custom policy, plus read on the state bucket), trusted for any workflow in `tomale-ai-ltd/tomale-image-gateway`.
  - `github-deploy`: what the env stack needs (no `*:*`), trusted only for `ref:refs/heads/main` (dev) or `environment:production` (prod) via the `sub` claim.
- `infra/aws/modules/` and `infra/aws/envs/{dev,prod}` with their own state and tfvars, same as GCP. Region `eu-west-2`; a second `us-east-1` provider alias only if a resource needs it.
- checkov and tflint hard-fail, suppressions commented. No secrets, private keys or account ids hard-coded outside tfvars. **No AWS access keys anywhere.**

## 2. Env stack

### Images bucket
- `tomale-images-<env>` in `eu-west-2`: Block Public Access (all four), Object Ownership "bucket owner enforced" (no ACLs), default encryption SSE-S3, versioning on, TLS-only bucket policy, read allowed **only** to the CloudFront distribution via OAC (`AWS:SourceArn` condition), write only to the gateway role (below).
- Object layout owned by 005; reserve prefix `images/`. Lifecycle: expire noncurrent versions after 30 days; abort incomplete multipart uploads after 1 day.
- Enable the IAM Access Analyzer (account analyzer) so any public or cross-account access shows up.

### CloudFront
- One distribution per env, origin = the bucket via **Origin Access Control** (SigV4, always sign).
- Default behaviour: viewer HTTPS only (redirect), **trusted key group** required (signed URLs only), GET/HEAD only, managed cache policy that ignores query strings (so the signature isn't part of the cache key), managed security-headers response policy, compression on.
- Price class 100 (Europe and North America), HTTP/2 and HTTP/3, TLS 1.2 minimum, default `*.cloudfront.net` certificate.
- Key group with one **RSA 2048** public key. The public key PEM is committed (it's public); the **private key never touches Terraform state or the repo**: Kyle generates it locally (`openssl genrsa -out private_key.pem 2048`, `openssl rsa -pubout …`), commits only the public PEM, and puts the private key into the Secrets Manager secret below with the AWS CLI, then deletes the local file. Do not use `tls_private_key`.
- Document key rotation: add a second public key to the group, switch the signer's secret, remove the old key.

### Signer Lambda
- Python 3.13, arm64, 256 MB, 5 s timeout, **reserved concurrency capped** (e.g. 10) to bound cost and abuse. Code in `src/tomale_image_gateway/signer/` (or `lambda/signer/`), packaged in CI.
- **Function URL, auth type NONE**, because Xano can't do SigV4; the function verifies HMAC itself, using the **same scheme as the gateway** (`X-Tomale-Timestamp`, `X-Tomale-Signature` = hex HMAC-SHA256 over `timestamp + "." + raw body`, 5-minute window, constant-time compare, before parsing; body size limit). Its own secret `xano-to-signer-hmac` in Secrets Manager (Kyle sets the value, generated like the gateway's).
- `POST /` body `{"keys": ["images/…", …]}` (1–50 keys; each must start with `images/`, no `..`, no leading `/`, max length 512) → `{"urls": {"<key>": "<signed url>"}, "expires_at": <unix seconds>}` with a **canned policy, 1-hour expiry**, signed RSA-SHA1 as CloudFront requires. Doesn't check that objects exist. Errors use the gateway's error shape: `400` (bad keys), `401` (`INVALID_SIGNATURE`/`STALE_TIMESTAMP`), `413`, `500`.
- Reads the CloudFront private key and HMAC secret from Secrets Manager at cold start (cached; reload on a timer for rotation). Its IAM role: `secretsmanager:GetSecretValue` on those two secrets only, plus logs.
- **Never logs signed URLs** (they're bearer credentials) or the private key; log request id, key count, status, latency.
- Contract first: `contracts/signer.openapi.yaml` (new), with the same HMAC security scheme as `gateway.openapi.yaml`.

### Gateway access role (GCP → AWS, no keys)
- IAM role `gateway-image-writer` with a trust policy for **web identity federation from Google**: `Principal: {"Federated": "accounts.google.com"}`, `sts:AssumeRoleWithWebIdentity`, and `StringEquals` on all three keys: `accounts.google.com:aud` and `accounts.google.com:sub` = the Cloud Run runtime service account's **unique id** (numeric), and `accounts.google.com:oaud` = a fixed audience string per env (e.g. `https://tomale.ai/aws/dev`). AWS maps `aud` to the token's `azp` and `oaud` to its `aud` for service-account tokens; check this against the AWS security blog "Access AWS using a Google Cloud Platform native workload identity" and the IAM condition-keys reference before writing it.
- **Don't create a custom IAM OIDC provider for `https://accounts.google.com`**: use the built-in `accounts.google.com` federation. A custom provider for that issuer is a known cause of `InvalidIdentityToken`.
- Permissions: `s3:PutObject` on `arn:aws:s3:::tomale-images-<env>/images/*` only (no read, list or delete), and `rekognition:DetectModerationLabels`. Max session 1 hour.
- The runtime SA unique id comes from the GCP env stack (`image-gateway-runtime@…`); pass it in as a tfvar (it's not secret). Output the role ARN and the audience for 005.

### Monitoring
- CloudWatch alarms to kyle@tomale.ai (SNS email): signer errors > 0 over 5 min, signer throttles, CloudFront 5xx rate > 1% over 15 min.
- Budgets from §0.

## 3. CI/CD
- Extend the existing workflows: PR → AWS fmt/validate/tflint/checkov and **read-only plans** for dev and prod using `github-plan` via `aws-actions/configure-aws-credentials` (OIDC, pinned). Merge to `main` → build the signer package, apply AWS dev, smoke test. Prod in `promote-prod.yaml` (same `tomale-ai` + `main` gate), AWS apply after the GCP apply.
- Skip AWS jobs with a notice while the AWS repo variables are empty (as with GCP).
- Agents never run `terraform apply`, `aws` mutating commands or deploys; extend the Cursor guard to classify `aws` commands the same way as `gcloud` (read-only allowed, secret-returning reads like `secretsmanager get-secret-value` denied, mutations denied).

## 4. Tests
- Signer unit tests: the HMAC matrix (as the gateway's), key validation (prefix, `..`, count, length), expiry, and a **signature check**: verify the produced URL's signature with the public key, and compare with `botocore.signers.CloudFrontSigner` output for the same inputs.
- Terraform: plan-time checks via checkov; a test that the bucket policy only allows the OAC principal and the gateway role.
- **Dev smoke (post-deploy, real AWS):** upload a small test PNG to `images/_smoke/` with the deploy role; call the signer (HMAC secret read from Secrets Manager in the workflow); `GET` the signed URL → 200 with `image/png`; `GET` the same path unsigned → 403; `GET` the S3 object URL directly → 403; tamper the signature → 403; delete the test object.
- Kyle's script `scripts/signer_smoke.py`: sign and call the dev or prod signer for a key and print the URL (not the secret).
- The GCP→AWS federation is proven end to end in 005 (Cloud Run assumes the role and writes); 004 adds a unit test of the trust policy JSON and outputs everything 005 needs.

## 5. Done when
- Both member accounts set up per §0; bootstrap applied in each; plans reviewed by Kyle; dev and prod applied via the pipeline.
- Dev smoke green; Access Analyzer shows no public or unexpected cross-account access; checkov/tflint clean.
- `contracts/signer.openapi.yaml`, an ADR (signer and key handling; GCP→AWS federation) and the threat model updated.
- Outputs for 005 and Session A: bucket name, CloudFront domain, signer URL, gateway role ARN and audience, key pair id.

## 6. Check against official docs, not memory
- Google web-identity condition keys (`aud`/`azp`, `oaud`/`aud`, `sub`) and the built-in federation principal.
- CloudFront OAC bucket policy shape; trusted key groups; canned-policy signing (RSA-SHA1); cache policy behaviour with signed query strings.
- Lambda function URL with auth NONE (resource policy `lambda:FunctionUrlAuthType = NONE`), reserved concurrency.
- S3 native state locking (`use_lockfile`) with the Terraform version in CI.
- Rekognition `DetectModerationLabels` availability in `eu-west-2` (listed) and its image size limit for byte input (005 uses bytes).
