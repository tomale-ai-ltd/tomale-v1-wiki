---
date: 2026-12-04
source: claude
feature: 011-story-creation
purpose: handover for the post-011 documentation refresh (new chat)
---

# Handover: 011 close-out and documentation refresh

011 (M4, "Make a story") merged to `main` 04/12 00:51, PR #41 (rebase-merge), CI green. This note holds the facts that were settled in the 011 chat (24/11–04/12) and may not be written down anywhere else. **Verify each against the source before writing it into a canonical doc**: the live Xano workspace (Kyle pastes code on request), the app repo on `main` (read-only at `tomale-rn-test`), and the vault.

## Sources to read
- Claude notes: `_archive/2026-12-01-claude-011-xano-x7-x10-test-fixtures.md`, `2026-12-03-claude-011-folder9-phone-pass.md` (both cover 01–04/12).
- Cursor notes for 011: `_archive/2026-12-01-cursor-011-*`, `_archive/2026-12-03-cursor-011-*`, `2026-12-03-cursor-011-*`, `2026-12-04-cursor-011-pr.md`.
- Plan docs: `Project/Plan/011-story-creation-micro-prd.md`, `Project/Plan/011-xano-prompts.md` (X1–X12 as planned; several were done differently, see below), `Project/Plan/snags.md` (S-034–S-069), `Project/Design/011-story-creation/`.
- App repo: `specs/011-story-creation/` (spec, plan, tasks, copy.md, s040-copy-pass.md, quickstart, contracts), `api/openapi/xano.yaml`, `api/openapi/overrides.yaml`, `.specify/memory/constitution.md` (1.6.4), `.specify/memory/data-model.md`.
- Postman: `Project/Research/Postman/_tests.postman_collection.json` (exported 01/12, before folder 9 was moved in) and `_tests-folder-9-make-a-story.postman_collection.json`.

## Decisions and rules settled in chat (Kyle's calls unless noted)
- **copy.md wins** over spec.md wording (S-040 reading-level pass, approved 26/11). Later changes by Kyle 03/12: step 2 button "Next" (not "These ones"); step 5 "Try some phonics?" for every profile (replaces "Try some sounds?"); "Yes, let's try" / "Not this time"; Safe sheet dismiss "Not now" (not "OK"); "You can choose up to 3." at the character cap.
- Tricky words in the story prompt are the stage's own list (Kyle 02/12); graphemes are cumulative up to the stage. Phonics is prompt-only in V1 (PU-2026-12-02-01 adds V2 items).
- Locked themes and styles: app compares `item.plan_level > user.plan_level`; `GET /auth/me` now returns `user.plan_level` and `user.subscription_active` (Kyle chose this over a computed `locked` flag, 04/12). Token shape unchanged.
- Postman fixtures: [[reset-postman-fixtures-with-a-xano-function]] (accepted 02/12). PU-2026-12-01-10 applied.
- Moderation model: `moderation-text` record moved from `gpt-4o-mini` to `gpt-5.4-mini` (Kyle 03/12); the four-line Postman check (cake 200 / guns CONTENT_REJECTED / two disclosures SAFEGUARDING_CONCERN) passed 04/12 (Kyle).

## Backend facts (Xano, live)
- New/changed endpoints (app group): `POST /instant_stories` (draft, `user_prompt` ""), `PATCH /instant_stories/{id}` (`clear_phonics`), `POST …/characters` (`characters_ids`, 1–3, `INVALID_CHARACTERS`), `POST …/idea`, `POST …/ideas`, `POST …/surprise`, `POST …/page_text` (needs body `{"instant_stories_id": id}` as well as the path id: legacy quirk), `GET /story_allowance`, `GET /instant_stories` (Draft / in_progress / default branches), `GET /instant_stories/{id}` (phonics block, blocked_kind, child sees own Draft), `GET /instant_stories/{id}/conversation`, `POST /conversations` (no content inputs), `GET /artwork_style` (no image prompts), `GET /auth/me` (plan_level, subscription_active).
- Functions: `story/log_event` (chat_messages; roles user/assistant/system; content filled for idea and surprise only), `moderation/check_idea` (stages idea/surprise/page_text; surprise never strikes; **backstop**: categories self_harm / abuse_or_exploitation / child_safety_csam at idea or page_text → safeguarding, model's enforcement kept in the row), `moderation/apply_strike_rule` (3 strikes in 30 days → flag_account + review email), `safeguarding/alert_recipient` (env `safeguarding_alert_email`), `story/monthly_allowance` (Europe/London month; env `story_monthly_limit` default 4; test_mode exempt and shows used 0), `stories/visible_story_ids` (character counts: Done only), `test/reset_fixtures` (no endpoint; env `fixture_completed_story_id` 648, `fixture_approval_story_id` 626, `test_parent_pin`; resets approval fixture + alert, completed fixture, deletes test drafts, resets PIN and lock).
- `generate_story_page_text`: sets `generation_started_at` and logs `make` only after the setup check (S-043); phonics line appended after moderation; rollback clears `generation_started_at`.
- Errors: RATE_LIMITED is 429 (20 AI calls/hour per account across ideas/surprise/suggest); AI unavailable is 503 `{message: "Service unavailable."}` with no code; page_text setup failure is still a 200 `{status: "failed", error_type: "precondition_failed", …}` (known debug.stop gap).
- Schema: token_usage and data_models enums extended; `moderation_flags.categories_triggered` now a text list (enum had a typo); chat_messages role allows `system`; story_ideas/story_surprise data_models rows (`tomale_story_ideas_v_1_0`, `tomale_story_surprise_v_1_0`, gpt-4o-mini, Responses URL). Moderation-text prompt has a Priority paragraph and section 5a output mapping; schema enforcement description updated.
- Fixed along the way: timestamp maths (`add_secs_to_timestamp`) in /idea, /ideas, /surprise, apply_strike_rule, admin_purge_stuck_stories; paged queries with `metadata: false` return plain lists; `!=?` misuse; missing-key reads (list theme, conversation, phonics exceptions; story GET phonics block now in try_catch); store_orders requires Done (S-041).
- XanoScript lessons for backend-xano / AGENTS.md: no arithmetic on `now`; paged lists without metadata are plain arrays; `==?`/`!=?` skip on null (inputs only); reading a missing key throws (guard with `has`); if the editor shows new code but old behaviour runs, make a tiny edit and republish; `history = 0` disables Request History; Run & Debug tokens lack auth.extras.

## Testing
- Postman: folder 9 (28 requests) green; full regression 394/394 (03/12). Routine: Xano `test/reset_fixtures` → New Run (not Rerun) of folders 1, 3A-NEG, 3–7, 9 → folder 2 alone. Env switches `runStoryCreateTests` (on), `runModerationTests`, `runMakeTests` (off; 9C at most twice in 30 days). `phonicsStageId` 10. PU-2026-12-03-03 (folder 9 in test-suite) awaiting approval. Folder 9 still lacks a "draft with no theme" list test (S-053 note).
- App: 16 Jest suites (57 tests); four phone passes 03–04/12; signed off 04/12 00:26.

## Open items to carry into the refresh
- PUs awaiting Kyle: PU-2026-12-02-01, PU-2026-12-03-03, PU-2026-11-24-09 (AGENTS.md §3 paste), PU-2026-11-24-12 (`.specify/scripts` exception).
- RS-2026-12-03-01 (typed client + request-contract test + rule), proposed; batch before 012.
- Snags still open: S-064 (duplicate characters, backlog), S-069 (polish list), S-040 app-wide copy, plus anything older.
- Risk: story-text, story-suggest, story-ideas, story-surprise records all use gpt-4o-mini (shutdown 14/01/2027) → IP-03.
- Renovate PRs #35 (Node 22.23.5, green), #36 (monthly group, failing), #37/#38 (actions v7 majors, failing), #39 (node-forge 1.4.4, failing; we pin 1.4.3), #40 (Node 26 major: deliberate decision).
- Velocity: M4 ran about 8–9 days vs 7–10; launch tracker needs the M4 finish (04/12) and day cards.

## Refresh scope (agreed 04/12)
CURRENT, roadmap (M4 done, velocity, M5 prep), backend-xano, security-model, test-suite, story-creation-flow architecture note, PRD-Chatbot-Story-Conversations and related PRDs where 011 changed behaviour, snags, decisions still "proposed", launch tracker; repo-sync for constitution (011 codes, copy rule, typed-client rule), tomale-api.mdc, Xano AGENTS.md, data-model.md and OpenAPI from main.
