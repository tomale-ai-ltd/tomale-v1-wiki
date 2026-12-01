---
date: 2026-12-01
source: cursor
branch: fix/gemini-planner-schema
feature: 002-eval-harness
---

# Gemini planner response_json_schema + Google auth_stop

## What changed
- Branch `fix/gemini-planner-schema`: Vertex text uses `response_json_schema` for raw JSON Schema from data_models (avoids Schema `$id`/`$schema` Extra inputs).
- Shared `vertex_errors.classify_vertex_error`: RefreshError / “Reauthentication is needed” → `auth` for text and image adapters.
- Unit tests with real page/cover schemas + RefreshError mapping. PR #7; GitHub `test` green.

## Decisions
- Prefer `response_json_schema` (supported in google-genai 3.6) over stripping keywords.

## Open questions / blockers
- None for this fix; Kyle still needs valid ADC/reauth for a paid run.

## Next
- Stop after CI green on the PR.
