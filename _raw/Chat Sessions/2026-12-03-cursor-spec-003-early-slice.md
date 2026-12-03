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

## Decisions
- Cursor kept contract-level identifiers (paths, HMAC headers, error codes) in FRs to match feature 001 and the brief; no open questions because the brief is `status: accepted`.

## Open questions / blockers
- None for specify. Implement-time: Chirp audioConfig, Cloud Run org policy, Xano raw MP3 storage (assumptions in spec).

## Next
- `/speckit.clarify` or `/speckit.plan` on `003-feature-003-early`.
