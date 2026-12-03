---
date: 2026-12-01
source: cursor
branch: fix/blind-rating-page
feature: 002-eval-harness
---

# Blind preference rating page + rate-score

## What changed
- Reworked `eval rate` / `rate.py`: manifest-paired jobs, portraits, preference UI, JPEG resize, `--stories`, private `rate-key-<seed>.json`.
- Added `eval rate-score` to unblind CSVs. Pillow dependency. PR #10; `test` green.

## Decisions
- Union placed portraits from both pipelines’ planner subjects.
- Cover page text uses synopsis/title (same as judge).

## Open questions / blockers
- None.

## Next
- Stop after CI green.
