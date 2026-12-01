---
date: 2026-12-01
source: cursor
branch: fix/placed-short-names
feature: 002-eval-harness
---

# Align plan/run image cache keys

## What changed
- Added `image_cache_key()` in `eval/cache.py` (runner fields: planner, planner_raw for covers only, no planner_key).
- `plan_jobs` and `runner` both use it. Test: plan→mocked run→plan → 0 regenerate.
- `eval plan --pipeline gemini-flash-eu`: regenerate **5** (G01 p3/p11, G05 p2/cover, G07 cover), est **$0.5050**.

## Decisions
- Kept runner payload as source of truth so on-disk images keep their keys.

## Open questions / blockers
- None.

## Next
- Stopped; PR #8 `test` green.
