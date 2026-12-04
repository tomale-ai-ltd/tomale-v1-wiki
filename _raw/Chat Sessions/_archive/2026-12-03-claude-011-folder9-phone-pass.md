# 2026-12-03 Claude: 011 X11–X12, folder 9, phone passes

## Done
- X11 phonics (prompt line uses graphemes up to stage + this stage's tricky words; GET story phonics block), X12 conversation GET + clean-ups, all published.
- Folder 9 (28 requests, `Project/Research/Postman/_tests-folder-9-make-a-story.postman_collection.json`) green; full regression 394/394. Switches: runStoryCreateTests (on), runModerationTests and runMakeTests (off; 9C at most twice in 30 days). phonicsStageId = 10.
- Backend bugs found by folder 9 and the phone passes, fixed: categories_triggered enum typo (now text list), chat_messages role "system", strike-rule timestamp maths (+ admin_purge_stuck_stories), moderation prompt output mapping, conversation endpoint missing-key crash, list crash on drafts with no theme, make logged before setup check (S-043), Draft orders (S-041), log_event content (S-044), safeguarding backstop on self_harm / abuse_or_exploitation / child_safety_csam (S-054), Draft list user_prompt (S-053), character story counts Done only (S-060).
- moderation-text model switched gpt-4o-mini → gpt-5.4-mini (Kyle, 03/12); 4-line Postman check still to run (cake = 200; guns = CONTENT_REJECTED; two disclosures = SAFEGUARDING_CONCERN).
- Cursor: T030–T047, then fix rounds S-045–S-052, infinite-loop fix 715fbf9, S-055–S-059, copy.md wording 4c37673. All on 011-story-creation, not pushed.
- Copy rule: copy.md (S-040) wins over spec.md wording.

## Next (04/12)
1. Phone pass from A1 (revised list in chat 03/12). Snag → fix rounds until clean.
2. 4-line moderation check in Postman (9A-2 then 9C-1 with each body); delete the guns strike row.
3. PR prompt for Cursor, merge, back to main.
4. Close-out: CURRENT, roadmap M4, snags statuses, PUs to approve (PU-2026-12-02-01, PU-2026-12-03-03; PU-24-09, PU-24-12 outstanding), RS items for the merge, test-suite last run.

## Late 03/12
- Pass 3: steps 1–15 and 33–35 pass; Make my story failed. Real cause (from Metro `[011]` logs): the app posted page_text with no body; Xano requires `{"instant_stories_id": id}` (id is also in the path). Cursor fixing; the S-061 race fix (dd9564b) still stands. S-062 phonics picker e0c69a0, S-063 polish aed1e5c.
- RS-2026-12-03-01 (proposed): typed client for every request + request-contract test + rule.
- Kyle: documentation refresh in the morning (big slice).

## 04/12 00:45
- Round 4: 9bdf50a S-065, 3d451c3 S-066, c968cac S-067, fa608bc + 84c5611 S-068 (auth/me now returns plan_level, subscription_active; locked tiles when item.plan_level > user.plan_level). Xano: phonics exceptions guard + try_catch in story GET (draft 735).
- Phone pass signed off 04/12 00:26. T048 ticked 4fc79f9. Pre-PR fixes: 9d3d777 (ReadyToastHost mock in main-auth-gate test), 1e2239c (cross-spawn 7.1.2, ws 7.5.14 / 8.23.0 overrides for GHSA-ghv9-86vm-4v8m and GHSA-37g9-w4hg-h9qr, exact-version minimumReleaseAge excludes).
- PR #41 open, CI green. Kyle merges.
- Morning: vault close-out + documentation refresh (CURRENT, roadmap M4, backend-xano, security-model incl. auth/me fields and new endpoints, test-suite, story-creation-flow, snags, PUs, RS for the merge).
- Also morning: Renovate PRs #36 (monthly group, failing), #37/#38 (actions v7 majors, failing), #39 (node-forge 1.4.4 security, failing; we pin 1.4.3), #40 (Node 26 major: leave/close, deliberate decision). #35 Node 22.23.5 green (merge after #41).
- 04/12 00:51: PR #41 rebase-merged into main (Kyle). M4 / 011 delivered.
