---
date: 2026-12-03
source: cursor
branch: 011-story-creation
feature: 011-story-creation
---

# 011 fix round 4 (S-065–S-068)

## What changed
- `9bdf50a` S-065: at monthly cap, Limit sheet on summary (no making navigate); Ask a grown-up → pending home + picker + PIN.
- `3d451c3` S-066: held child stories use held copy on Making card/making screen; held toast once from `approval_state` awaiting / parental fields.
- `c968cac` S-067: quiet drop of unopenable drafts from Stories to finish; resume logs which of story vs conversation failed. **Cause of the snag was backend:** GET story crashes when phonics/phonics_exceptions_by_stage throws on a tricky-word row missing `phonics_exceptions_id` (draft 735). App still softens the list UX; Xano needs the phonics fix for open / Make my story on those stages.
- `fa608bc` S-068 partial: plan-gated theme/style precondition → step 3/4 with "Let's choose another one."
- `84c5611` S-068 complete: `pnpm update:openapi` + overlay/fixtures for `user.plan_level` / `subscription_active` on GET /auth/me; locked theme/style tiles when `item.plan_level > user.plan_level` (missing → 0); plain lock, no prices.
- 011 Jest 16/16 (57), typecheck green. Not pushed.

## Decisions
- Kyle clarified S-067 root cause is the backend phonics exceptions bug; app still drops unopenable drafts quietly.
- Kyle confirmed S-068 page_text refusal is plan entitlement in `generate_story_page_text`; then confirmed `/auth/me` would expose `user.plan_level` once live — Cursor ran update:openapi and finished locked tiles.

## Open questions / blockers
- Backend phonics exceptions bug (S-067) still needs a Xano fix for stages with bad tricky-word rows.

## Next
- Phone pass on Limit sheet, held copy/toast, draft drop, locked tiles + choose-another.
