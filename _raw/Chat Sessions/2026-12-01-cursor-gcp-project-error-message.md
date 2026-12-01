---
date: 2026-12-01
source: cursor
branch: fix/ref-mime-types
feature: 002-eval-harness
---

# GCP project on Vertex Client + manifest error_message

## What changed
- PR #4 (`fix/ref-mime-types`): commit `4075d83` — Vertex image/text providers take `project=` and pass it to `genai.Client(enterprise=True, project=..., location=...)`; CLI `--project` / `GOOGLE_CLOUD_PROJECT` via `resolve_gcp_project`, fail at start of `run`/`judge` (not dry-run) if unset.
- Manifest entries (including portrait events) record sanitized truncated `error_message`; schema updated.
- Unit tests for project resolution, Client kwargs, sanitization/portrait+job manifests, CLI fail-fast. GitHub `test` check green.

## Decisions
- Dry-run does not require a real GCP project (providers unused; placeholder for ctor).
- Portraits always need Vertex, so paid `run` always resolves project even for OpenAI image pipelines.

## Open questions / blockers
- None.

## Next
- Stopped per Kyle; PR #4 ready when he merges.
