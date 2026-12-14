---
date: 2026-12-13
source: cursor
branch: 005-batches-worker-moderation
feature: 005-batches-worker-moderation
---

# Spec for image batches, worker, moderation and callbacks

## What changed
- Branch `005-batches-worker-moderation` from `main` (`48e6a36`). Spec only: `specs/005-batches-worker-moderation/spec.md` and `checklists/requirements.md`. Written from `Project/Plan/image-pipeline/005-batches-worker-brief.md`. Not committed.

## Decisions
- Followed the brief as written. Contract moves to 0.3.0 with required `moderation_model` and documented judge keys. Existing status, `TOO_MANY_CHARACTERS`, `error_retry` and idempotency rules are not reopened.
- Xano changes, character-image jobs, shadow mode, and load/chaos tests are out of scope. Feature 004 writer-role trust is used and not loosened.
- Kyle added three clarifications, recorded in the spec: reference fetches only from the configured Xano file host and the env CloudFront domain (HTTPS, no redirects, refuse private/link-local/metadata); overlapping deliveries claim the ledger with a create-if-absent generation-match write before any provider call; hard cap of 4 image generations per attempt, safety checked on every image, cap and counts logged.
- A refused reference fetch is `error_terminal` `VALIDATION_FAILED` so the claim is not left unfinished. Cursor chose that because a disallowed URL will not succeed on retry and an open claim would make later deliveries back off forever.

## Open questions / blockers
- None in the spec. FR-022 leaves task size, dispatch deadline, Rekognition byte limit and `personGeneration` for planning to confirm against current docs.

## Next
- Plan is written. `/speckit.tasks` when Kyle asks. Not committed.

## Plan
- `specs/005-batches-worker-moderation/plan.md`, `research.md`, `data-model.md`, `quickstart.md`, `contracts/README.md`.
- Contract `contracts/gateway.openapi.yaml` is 0.3.0 (`moderation_model` required, judge keys documented). Contract tests pass (7).
- Kyle's lease rule: claim stores `claimed_at`; lease 1200s, longer than the 960s dispatch deadline; Cloud Run timeout 900s. Expired claim is a generation-match takeover, one winner, logged. Fresh claim backs off. Last retry of a fresh claim returns 200 and sends no callback; Xano's reaper requeues `attempt + 1`.
- `personGeneration` is `ALLOW_ALL`. Task size limit used is 1 MiB. Rekognition input cap is 5 MB.
