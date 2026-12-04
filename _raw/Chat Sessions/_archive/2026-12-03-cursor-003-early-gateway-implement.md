---
date: 2026-12-03
source: cursor
branch: 003-feature-003-early
feature: 003-feature-003-early
---

# Implement early gateway slice (HMAC + TTS + Terraform)

## What changed
- FastAPI app under `src/tomale_image_gateway/app/`: config, pure-ASGI body-size→HMAC middleware (16 KiB before verify), rate limiter, `GET /v1/health`, `POST /v1/tts` with mocked Google client in tests, billing headers on 200 only.
- `providers/cloud_tts.py` EU TTS adapter (Chirp audioConfig 0.9 / −5); `scripts/tts_smoke.py` for Kyle.
- `Dockerfile`, `infra/` bootstrap + modules + dev/prod envs (min0/max5/concurrency10), GitHub workflows (terraform-pr, deploy-dev, promote-prod).
- ADR-010 + threat-model §10; README/quickstart pointers. Contract already 0.2.0.
- Local: `uv run pytest` 184 passed; ruff clean; Redocly lint valid (pre-existing health 4xx warnings). Terraform binary not on this machine — CI workflows cover fmt/validate.

## Decisions
- Combined body-size + HMAC as one pure ASGI middleware (Starlette `BaseHTTPMiddleware` double-wrap broke body replay in tests).
- Agents did not apply Terraform, deploy, or call live Google TTS.

## Open questions / blockers
- Kyle: bootstrap apply + org-policy unauthenticated-invoke check per project; place HMAC secret values; wire WIF GitHub vars; first Chirp/EU smoke on Autonoe.
- Local `terraform` CLI missing — validate/fmt in CI after WIF vars exist.

## Next
- Kyle bootstrap + secret; open PR; confirm `test` check green; first-dev smoke gate.
