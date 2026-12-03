---
date: 2026-12-01
source: cursor
branch: fix/rating-questions
feature: 002-eval-harness
---

# Rating card question redesign

## What changed
- `rate.py`: questions (a) ref sim 1–5 A/B (hidden if no placed), (b) style 1–5 with artwork_style.name, (c) text capture A/tie/B, (d) prefer A/B required; no print checkboxes.
- CSV + `rate-score` means/win rates + per-rater. PR #11; `test` green.

## Decisions
- `has_placed` from planner placed set (not only portrait bytes present).

## Open questions / blockers
- None.

## Next
- Stop after CI green.
