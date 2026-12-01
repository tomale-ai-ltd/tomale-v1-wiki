---
date: 2026-12-01
source: cursor
branch: 002-eval-harness
feature: 002-eval-harness
---

# IP-06 review must/should fixes 1–10

## What changed
- Applied `ip-06-implementation-review.md` must-fix 1–7 and should-fix 8–10 on `002-eval-harness`.
- Real golden set committed under `eval/golden/v1/` (sha256 verified); invented fixtures removed.
- Real planner + Xano compiler input; placed chars from subject; Gemini refs; shared portraits; max-usd required; all-spend accounting; fetch-style-samples; plan summaries.
- Tests: 156 images + 24 portraits; G01 compiler input; G12 four portraits + style sample. No paid calls.
- Pushed PR #3; CI must stay green.

## Decisions
- Followed Kyle review doc as authority for golden shape and planner behaviour.

## Open questions / blockers
- None for this push.

## Next
- Kyle re-checks `eval plan --pipeline openai-baseline` (~$8–16) then paid runs himself.
