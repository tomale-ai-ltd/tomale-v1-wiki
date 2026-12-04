---
date: 2026-12-03
source: cursor
branch: 011-story-creation
feature: 011-story-creation
---

# 011 phone pass 3 — S-061 to S-063

## What changed
- `dd9564b` 011 fix S-061: don't Problem on Draft/null while page_text is still pending.
- `e0c69a0` 011 fix S-062: map phonics stages from real phases JSON; phase then stage picker.
- `aed1e5c` 011 fix S-063: phonics prompt, Next, 3-cap note, safe Not now, Create order, swipe trash.
- Verified: `pnpm exec jest .tests/story-` 13/13 (41 tests) pass; `pnpm typecheck` clean. No push. Metro/simulator untouched.

## Decisions
- S-062 fixture records OpenAPI `{ phases: JSON string }` for GET …/stages; query includes `phonics_scheme_id`.
- S-063: From your idea uses `assets/images/logo-tomale-square-no-bg.png` at 14×14. If it looks muddy on device, swap to a dedicated 1-colour magic/spark glyph.

## Open questions / blockers
- None for this round. Confirm the 14px logo reads on a real phone.

## Next
- Phone re-check Make my story race, phonics phase→stage, Create order, swipe trash, safe Not now.
