---
date: 2026-12-03
source: cursor
branch: 003-feature-003-early
feature: 003-feature-003-early
---

# Speckit specify: early gateway slice (003)

## What changed
- Ran `create-new-feature.sh` once → branch `003-feature-003-early`, spec at `specs/003-feature-003-early/spec.md`.
- Spec derived from accepted vault brief `Project/Plan/image-pipeline/ip-08-09-early-slice-brief.md`: GCP Terraform dev+prod, gateway skeleton + HMAC, `POST /v1/tts` (EU); AWS/batches/worker out of scope.
- Checklist `specs/003-feature-003-early/checklists/requirements.md` — all items pass; no clarification markers.
- Wording amend (pushed): caller = planned Xano page-audio executor (PRD-E-Reader §5a), not `ai_pipeline/create_tts_audio`; 20/12/2026 target not hard deadline; success headers `X-Tomale-Characters` / `X-Tomale-Cost-Usd`; audio storage out of scope (Xano page file field).

## Decisions
- Cursor kept contract-level identifiers (paths, HMAC headers, error codes) in FRs to match feature 001 and the brief; no open questions because the brief is `status: accepted`.

## Open questions / blockers
- None for specify. Implement-time: Chirp audioConfig, Cloud Run org policy, Xano raw MP3 + header handling (assumptions in spec).

## Clarifications (2026-12-03)
- Optional allowlisted `voice` (Chirp 3 HD en-GB); unknown → 400; default Autonoe.
- `X-Tomale-Characters` = Unicode length of text sent to Google.
- `X-Tomale-Cost-Usd` = 6 decimal places; billing headers only on HTTP 200.
- In-memory per-instance rate limit (5 rps / burst 20 default), `429` + `Retry-After`.

## Plan (2026-12-03)
- `/speckit.plan` completed: `plan.md`, `research.md`, `data-model.md`, `quickstart.md`, `contracts/README.md`.
- Root OpenAPI → `0.2.0` with `POST /v1/tts` (raw MP3 + billing headers); Redocly lint OK.
- Research: EU TTS endpoint; Chirp pace `speakingRate` documented; `volumeGainDb` smoke-validate; Chirp residency caveat flagged for Kyle/DPIA.
- Exception recorded: prod Cloud Run min_instances=1 vs scale-to-zero.

## Tasks (2026-12-03)
- `/speckit.tasks` → `specs/003-feature-003-early/tasks.md` (38 tasks: Setup/Foundational, US1 TTS, US2 Terraform/CI, US3 ADR, Polish). Tests included per FR-016.

## Next
- `/speckit.analyze` then `/speckit.implement` on `003-feature-003-early`.
