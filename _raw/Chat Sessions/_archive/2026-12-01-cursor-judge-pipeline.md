---
date: 2026-12-01
source: cursor
branch: fix/golden-character-ids
feature: 002-eval-harness
---

# Rework eval judge pipeline

## What changed
- `run_judge_pipeline`: map jobs via latest success/cache_hit manifest `artifact_path`; placed from cached planner subject; portraits via `load_portrait_bytes`; covers included; `--max-usd` estimate-then-actual; content-addressed `.judge.json`; `judge-manifest.jsonl`; summary rates.
- Portrait/plan hash omits `id` so golden id adds stay cache-stable — `eval plan` openai-baseline + gemini-flash-eu → regenerate 0.
- Tests for per-job images, portraits, G07 cover placed set, budget refuse. PR #9 `test` green.

## Decisions
- Cache-hit manifest rows count as successful artifacts for judging.
- Cover `page_text` uses synopsis/title.

## Open questions / blockers
- None.

## Next
- Stop after CI green.
