---
date: 2026-12-01
source: cursor
branch: fix/placed-short-names
feature: 002-eval-harness
---

# Short-name character placement from planner subject

## What changed
- `eval/placed.py`: short names via title strip + `X The Y` first word; ambiguous shorts skipped; longer matches first.
- Tests for Pip/Lyle/Theo and ambiguous Bear. PR #8; GitHub `test` green.

## Decisions
- Cursor chose to treat short-name vs other full-name collision as ambiguous (Baby Bear + Bear → “Bear” only places Bear).

## Open questions / blockers
- Local `eval plan --pipeline gemini-flash-eu` reports regenerate **156** even on main’s placed.py — existing PNG hashes don’t match current key payloads (cache drift). Placement *delta* from short names is **5** jobs (G01:page:3, G01:page:11, G05:page:2, G05:cover, G07:cover adding Dr. Poop via “poop”). ~4 as expected for Pip/Lyle; fifth is G07 cover.

## Next
- Stop after CI green.
