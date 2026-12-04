---
date: 2026-12-04
source: claude
feature: post-011 documentation refresh; knowledge model change
---

# 2026-12-04 Claude: 011 and gateway doc refresh, knowledge model reset

## Done
- Verified both 04/12 handovers against the app repo (main `c98296e`), the gateway repo (main `07049a3`), the Xano mirror (pulled to sync `f64a79f`, 04/12 00:09) and Kyle's `data_models` export. Corrections found: Jest is 40 suites / 206 tests on main (16 new in 011); the safeguarding category override is in `check_idea` only (idea and surprise); `conversations/{id}/message` still writes `chat_messages`; `POST /conversations` uses `dblink`; `STORY_NOT_READY` is a new code not in the constitution; the image prompt compilers send `json_schema` without `strict: true`; moderation-name and both compilers are also on `gpt-4o-mini`; S-001–S-030 (except S-003, S-014), S-004, S-054 and S-060 were fixed but still marked open.
- Applied PUs: all approved items (PU-2026-11-24-04/-05/-08/-12, 11-25-01, 12-01-07/-08/-09, 12-02-01, 12-03-01/-02/-03/-04/-05, 12-04-01 to -04). Closed without action: PU-2026-12-01-01 to -06 (age-based re-verify). RS-2026-11-26-01 marked applied (`65a3acf`). Fingerprint 021d90962fb0 recorded for tomale-api.mdc. Snag statuses corrected in [[snags]].
- Launch tracker: M4 done 04/12 (3.2 days by the row-split method), rows for 02/12 (M4) and 04/12 (M4, MI), day card, dashboard uploaded.
- New: `Repos/tomale-image-gateway/` symlinks (specs, contracts, adr); `Project/Automation/generate-endpoint-matrix.py` writing `Canonical/generated/endpoint-matrix.md` (75 endpoints from `f64a79f`).
- Scheduled tasks updated (Kyle approved 04/12): the daily pipeline applies approved PUs to Canonical docs, marks RS items applied from commits on main, runs the matrix generator, syncs only open queue items to the Project; the weekly check is change-driven.
- Proposed for Kyle (one batch): PU-2026-12-04-05 to -17 (knowledge-architecture, operating-model, security-model, story-creation-flow rewrite, test-suite, four PRDs, v1-feature-map, stack, image-generation-flow, checklist ticks, CURRENT snags). Queued RS-2026-12-04-01 (constitution, class A) and -02 (regenerate, class C) for the post-011 batch with RS-2026-12-01-01 and RS-2026-12-03-01.

## Decisions (Kyle 04/12; filed as decision notes today)
- [[own-each-fact-once-and-close-each-slice-with-one-batch]]: one home per fact; canonical docs hold rules, intent and flow shape; the pipeline applies approved PUs; generated endpoint matrix; change-driven weekly check; progress only in the launch tracker; slice close-out replaces refreshes.
- [[move-all-text-model-records-to-gpt-6-luna-together]]: every text record and the two hard-coded functions to `gpt-6-luna`, moderation included, strict structured outputs on every call; per-record settings tests added to IP-03.
- Recorded in canonical docs rather than decision notes: the category override stays idea and surprise only (page_text checks the idea and characters, which only change through `/idea`); delete `conversations/{id}/message` at the pre-launch clean-up (approved); story_monthly_limit is 4 live; Next after 011 is the repo-sync batch, then 012.

## Open
- Kyle: approve PU-2026-12-04-05 to -17 and RS-2026-12-04-01/-02 (PU-2026-12-04-11 also confirms M6a won't reuse `/message`); re-paste the backend-xano §3 block into Xano AGENTS.md (the pipeline will raise the context-sync PU).
- Cursor: the post-011 repo-sync batch once approved.
