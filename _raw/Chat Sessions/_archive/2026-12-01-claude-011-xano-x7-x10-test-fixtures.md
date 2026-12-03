# 2026-12-01 Claude: 011 Xano X7–X10, Postman fixtures

## Done (all published, Postman green unless noted)
- X7: schema enums (token_usage story_ideas/suggest/surprise; data_models story-ideas/surprise), check_idea surprise stage (no strikes/flags/emails), /idea rate limit + token_usage, new /ideas and /surprise (newest 20 characters, active profile's 5 recent non-Draft stories as {title, theme}, safeguarding excluded, empty-idea check, fallback character, style choice, saves story + character set). data_models rows tomale_story_ideas_v_1_0 and tomale_story_surprise_v_1_0 (gpt-4o-mini, Responses URL).
- Plan-level entitlement (plan_level vs users.plan_level, as page_text) applied to themes in /idea, /ideas, /surprise and the style in /surprise; /surprise falls back to the first entitled theme.
- X8: page_text email gate, monthly cap (story_monthly_limit, Europe/London month), generation_started_at + make event, rollback clears it, non-Draft returns current status; ownership + active-profile + safeguarding isolation, STORY_NOT_FOUND.
- X9: function story/monthly_allowance shared by page_text and new GET /story_allowance (test_mode → used 0).
- X10: GET /instant_stories: status=Draft (own, non-empty, by last_modified_at), in_progress, default excludes Drafts, child redaction in in_progress, theme/characters/total_pages/images_remaining/last_modified_at/blocked_kind per item.
- Cursor: T003 copy 7398f09, T032 a9959f6, T033 aecbc43, T034 c4b0cda. Holding at T030 until X12 live.

## Xano lessons
- `now - 3600000` fails ("Not numeric"): use `now|add_secs_to_timestamp:-3600` / transform_timestamp.
- db.query with paging `metadata: false` returns a plain list, no `.items`.
- `!=?` / `==?` skip the clause when the value is null: only for optional inputs, never fixed values. Null-safe: `(field == null || field != value)`.
- Editor shows new code but the old version runs: make a tiny edit and republish.
- `history = 0` disables Request History; Run & Debug has no auth.extras.

## Postman
- Failures came from collection variables with no shared (initial) value, blanked by Replace import, and folder 7 leaving the approval fixture approved. No test writes a fixture variable (checked 01/12 export).
- Shared values set (completedStoryId 648, testProductId 3, shippingOptionId 1, shipping/order/story inputs). Still to do: characterDescription, pendingApprovalStoryId = 626 shared, move magicLinkToken and test_parent_pin to local only.
- Decision (proposed): [[reset-postman-fixtures-with-a-xano-function]]; PU-2026-12-01-10 (proposed).
- Snag to log: POST /store_orders accepted a Draft story (should require Done). Orders 182, 183 are test leftovers.

## Next
1. test/reset_fixtures drafted and approved 01/12 (uses notifications/create_user_alert; check whether it also sends the parent email). Ran 01/12 22:44 after moving story 626 onto the test child profile: {approval 626, completed 648, alert_id 111, drafts_deleted 5}. Done.
2. Regression runner (1, 3A-NEG, 3, 4, 5, 6, 7) started 01/12 22:47 after the reset; results pending. Then folder 2 on its own (011 changed the pipeline; it's slow and paid, and run after the reset because the reset deletes drafts). Order from now on: reset → regression → folder 2 if the pipeline changed.
   - 626 was on the parent profile; moved to the test child (d7d69e…) so the reset's child check passes.
3. X11 phonics, X12 conversation (latest *accepted* idea, not a refused one) + clean-ups.
4. Postman folder 9 and 5C updates; then Cursor T030 onward.
