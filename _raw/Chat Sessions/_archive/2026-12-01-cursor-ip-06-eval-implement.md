---
date: 2026-12-01
source: cursor
branch: 002-eval-harness
feature: 002-eval-harness
---

# IP-06 tasks + implement (mocked only)

## What changed
- Ran `/speckit.tasks` → `specs/002-eval-harness/tasks.md` (35 tasks).
- Implemented providers + eval harness CLI (`plan|run|judge|rate`), cache/cost/guards, judge metrics, static rate HTML.
- Unit tests under `tests/eval/` with fakes; no paid/network calls. Agent rule added to `tomale-gateway.mdc`.
- Pushed to PR #3; CI `test` must be green.

## Decisions
- Judge always `gemini-3.1-flash-lite` @ Vertex eu (live path); tests use FakeTextProvider.
- Agents: plan / `--dry-run` / mocked tests only (Kyle starts paid runs).
- Baseline page/cover prompts match Xano templates via fixtures (FR-003a).

## Open questions / blockers
- Full golden set + `data_models.json` still installed by Kyle under `eval/golden/v1/` before real bake-off.

## Next
- Kyle merges PR #3 when ready; paid bake-off runs are Kyle-only.
