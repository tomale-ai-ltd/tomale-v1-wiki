---
type: brief
id: ip-08-09-early-slice
title: "Early slice: GCP Terraform (dev + prod), gateway skeleton, /v1/tts"
project: tomale-rn-v1
date: 2026-12-03
status: accepted
for: Cursor, speckit feature 003 in tomale-image-gateway
related:
  - "[[read-stories-aloud-with-google-tts-through-the-gateway]]"
  - "[[IP-03-replace-text-and-voice-models]]"
  - "[[IP-08-terraform]]"
  - "[[IP-09-gateway-and-worker]]"
---

# Early slice: GCP Terraform (dev + prod), gateway skeleton, `/v1/tts`

**Why now:** OpenAI's read-aloud model shuts down on 06/01/2027 and its replacement doesn't work from Xano. Read-aloud moves to Google Cloud TTS through the gateway ([[read-stories-aloud-with-google-tts-through-the-gateway]]). This is the first gateway code in production, so it also proves the deploy pipeline, the identity setup and HMAC before images depend on them.

**Deadline:** prod live and tested by **20/12/2026**. Xano switch (Kyle) before 06/01.

**Out of scope:** AWS (S3, CloudFront, signer), Cloud Tasks, the worker, `/v1/batches`, image generation and moderation. They stay in IP-08/IP-09 proper and must slot in without reworking anything built here.

## 1. Projects (Kyle, console, before any Terraform)

- `tomale-image-dev` exists (594239202906). Kyle creates `tomale-image-prod` the same way: same org, billing account with the credits, budget across all services, tracked on gross spend ([[track-cloud-budgets-on-gross-spend]]).
- Terraform does **not** create projects or touch billing. It manages everything inside them.

## 2. Terraform layout

- `infra/` in this repo: `modules/` (reusable), `envs/dev/` and `envs/prod/`, each with its own state and its own `*.tfvars`. Same modules for both; differences only in variables.
- Remote state: one GCS bucket per project (versioned, uniform access, no public access), created by the bootstrap stage.
- **Bootstrap stage** (`infra/bootstrap/`, applied once per project by Kyle locally with ADC): state bucket, Workload Identity Federation pool and GitHub OIDC provider restricted to `tomale-ai-ltd/tomale-image-gateway`, a deploy service account with the least roles needed, and the APIs to enable (Cloud Run, Artifact Registry, Secret Manager, Text-to-Speech, Monitoring, Logging, IAM Credentials).
- **Main stage**, applied through GitHub Actions:
  - Artifact Registry Docker repo (`europe-west2`).
  - Runtime service account for the gateway, with only `roles/secretmanager.secretAccessor` on its own secret, TTS use, and log/metric writing.
  - Secret Manager secret `xano-to-gateway-hmac`. Terraform creates the secret only; **Kyle adds the value** (the same value goes into a Xano env var). The callback-direction secret comes later with `/v1/batches`.
  - Cloud Run service `image-gateway`, `europe-west2`, min instances 0 (dev) / 1 (prod, to avoid a cold start on read-aloud; check cost), max instances capped (e.g. 5), concurrency sensible, request timeout 60 s.
  - Uptime check on `/v1/health` and alerts (5xx rate, TTS error rate, latency p95) emailing kyle@tomale.ai.
- `checkov` and `tflint` clean in CI. No secrets, keys or project numbers hard-coded beyond tfvars.
- **No service account keys anywhere** ([[use-no-service-account-keys-on-gcp]]).

## 3. CI/CD (GitHub Actions)

- On PR: lint, tests, `terraform fmt -check`, `validate`, `tflint`, `checkov`, `terraform plan` for dev and prod (plan output posted to the PR).
- On merge to `main`: build the container once, push to dev Artifact Registry, apply dev, deploy dev, smoke test `/v1/health` and `/v1/tts`.
- Prod: a manual workflow, or promotion of the same image digest, behind a GitHub **environment with Kyle as required reviewer**. Never automatic.
- Auth to GCP only through WIF (`google-github-actions/auth`), no JSON keys.
- The agent guard stays as is: agents never run `terraform apply`, deploy or mutating `gcloud`.

## 4. Gateway skeleton

- Python (match the repo's stack), FastAPI or similar, one container.
- `GET /v1/health` per the contract.
- HMAC middleware per the existing contract: `X-Tomale-Timestamp` + `X-Tomale-Signature` = hex HMAC-SHA256 over `timestamp + "." + raw body`, 5-minute window, constant-time compare, **checked before parsing the body**. Reject with `401 INVALID_SIGNATURE`. Secret read from Secret Manager at start-up (cached, with a refresh path for rotation).
- Ingress: Cloud Run must accept unauthenticated requests at the IAM level, because Xano can't get a Google identity token without a key. HMAC is the auth. Record this in an ADR and the threat model, with mitigations: HMAC-first, body size limit, max instances cap, rate limiting per signature key, no other routes exposed.
- Structured JSON logs: request id, route, status, latency, characters synthesised, cost estimate. **Never log story text** (log its length and a hash only).

## 5. `POST /v1/tts`

- **Contract first:** add it to `contracts/gateway.openapi.yaml` (version bump) before code.
- Request (JSON): `text` (required, 1–4,500 bytes UTF-8; Google's limit is 5,000 bytes), optional `voice` override (default from config). Ignore or drop OpenAI-only fields (`instructions`). The voice settings are config, not caller input:
  - voice `en-GB-Chirp3-HD-Autonoe`, language `en-GB`
  - MP3, 44,100 Hz, speaking rate 0.9, volume gain -5 dB
  - Check the official Cloud TTS docs that Chirp 3 HD accepts speaking rate and volume gain in `audioConfig`. If one isn't supported, say so and stop.
- Calls Cloud TTS on the **`eu` endpoint** (`eu-texttospeech.googleapis.com`) with the runtime service account's identity.
- **Response: raw `audio/mpeg` bytes** (not base64 JSON), so the Xano change is just a new URL, headers and body. Check `docs/xano-feasibility.md` and Xano's current `ai_pipeline/create_tts_audio` handling of the OpenAI response, and confirm Xano can store raw bytes from this call the same way.
- Errors: `400` (bad input), `401` (signature), `413` (too long), `429` (rate), `502` (Google error, with a retryable flag), `503` (kill switch). JSON error body per the contract.
- Kill switch: env var / config that returns `503` without calling Google.
- Idempotency isn't needed (no side effects beyond cost), but put a per-request id in logs.

## 6. Tests

- Unit: HMAC (valid, wrong secret, stale, future, tampered body, missing headers, body read once), input limits, voice config, error mapping.
- Contract tests against the updated OpenAPI file.
- Google TTS mocked in CI. **No real Google calls from agents or CI on PRs.** A real call happens only in the post-deploy dev smoke test and in Kyle's manual checks.
- A tiny script for Kyle: sign a request with the dev secret and call dev `/v1/tts`, saving `out.mp3` (no secret printed).

## 7. Done when

- Dev and prod both applied via the pipeline; checkov/tflint clean; plan reviewed by Kyle.
- Dev `/v1/tts` returns MP3 that Kyle plays; a bad signature gets `401`.
- Prod deployed through the approval gate; uptime check green; one prod MP3 checked by ear.
- Contract, ADR (public ingress + HMAC) and threat model updated.
- Then Kyle switches Xano `ai_pipeline/create_tts_audio` (dev branch first, then prod) — see the Session A notes in IP-10.

## 8. Things to check against official docs, not memory

- Cloud TTS `eu` endpoint, the Chirp 3 HD voice name and its `audioConfig` options.
- WIF provider attribute conditions for GitHub (lock to repo and, for prod, branch `main` / environment).
- Cloud Run: allowing unauthenticated invocation for one service under org policy (the org may block `allUsers`; if so, report and stop, don't work around it).
