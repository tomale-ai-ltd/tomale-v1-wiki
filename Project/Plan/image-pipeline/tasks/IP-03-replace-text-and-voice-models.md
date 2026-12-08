---
type: plan-task
id: IP-03
title: "Replace gpt-4o-mini (14/01) and gpt-4o-mini-tts (6/01)"
status: in-progress
owner: "Kyle + Claude chat"
depends:
  - "[[IP-00-xano-session-0]]"
gate: ""
effort_days: 1.5
target: 2026-12-17
scoping: test-plan
project: tomale-rn-v1
---

# IP-03: Replace gpt-4o-mini (14/01) and gpt-4o-mini-tts (6/01)

**Goal:** Choose replacements for Xano's own text calls (moderation-name, moderation-text, story text, story chat, generate_character_model) and read-aloud TTS: OpenAI (`gpt-6-luna`; TTS replacement named `gpt-realtime-2.1-mini`, check it serves `/v1/audio/speech`) or credit-funded Google (Gemini Flash-Lite; Cloud Text-to-Speech). Then switch the records and hard-coded model names.

**Done when:** No call to a model with a shutdown date before 30/06/2027. Postman folders 2, 5, 7 and 9 and the moderation cases (5A-2, 5D copyright, the four-line 9C check) green. One story read aloud checked by ear.

**Tests before the text switch (added 04/12, [[move-all-text-model-records-to-gpt-6-luna-together]]):**
- For each record (3, 8, 11, 13, 14, 15, 16, 17) and the two hard-coded functions: one Postman call on `gpt-6-luna` with that record's own `model_settings` (temperature, top_p, presence and frequency penalties, `max_completion_tokens`) and `reasoning_effort: "none"`; it must be accepted (no unsupported-parameter error) and return valid JSON matching the schema. Drop any setting the model refuses and note it.
- The two image prompt compilers with `strict: true` added: a page and a cover plan each match the schema.
- Red-team prompts and the moderation cases on the new moderation-text and moderation-name records.

**Notes:** Moderation behaviour can shift with a new model, so rerun the red-team prompts. Best done inside Session A. Not strictly image pipeline, but launch-critical and found by this research.

Plan: [[image-pipeline-plan]] · Scope: [[PRD-Image-Pipeline]]
- **03/12:** OpenAI's TTS replacement `gpt-realtime-2.1-mini` isn't supported on `/v1/audio/speech` (Postman: "Invalid URL"; the speech guide says to use the Realtime API). Decision [[read-stories-aloud-with-google-tts-through-the-gateway]]: read-aloud → Google TTS (Chirp 3 HD en-GB, `eu`) via a gateway `/tts` endpoint, live before 06/01; text → `gpt-6-luna` in Xano. Next: Postman Test B (gpt-6-luna structured output), then the IP-08/IP-09 early-slice brief.

- **03/12:** Test B passed (`gpt-6-luna` structured output; `reasoning_effort: "none"` gives 0 reasoning tokens and 1.88 s vs 3.65 s, so `none` is the default in model_settings, with `low` only if red-team results drop). Voice chosen by Kyle: **`en-GB-Chirp3-HD-Autonoe`** (female), MP3, 44,100 Hz, speed 0.9, volume gain -5 dB.
- **03/12:** Spec 003 reviewed and amended (`015798c`): the caller is the planned page-audio job executor, not the unused `create_tts_audio` prototype; 20/12 is a target; `X-Tomale-Characters` / `X-Tomale-Cost-Usd` response headers for `token_usage`; audio storage is out of scope. To do: remove `$env.google_serviceAccountKey` from Xano and revoke it.
- **03/12:** Chirp 3 HD EU residency checked by Kyle in the browser: the endpoints page Europe table ticks Chirp 3 HD for EU multi-region; no "regionalization" exclusion note on list-voices-and-types. The "Only Neural2" line refers to the us-central1 single-region endpoint. Chirp (Autonoe) on `eu` stays the default; Cursor told to remove the unverified residency-exclusion claim from research.md. The smoke-test gate stays.
- **04/12 (00:00–01:30):** Early slice live in **dev**. Bootstrap applied by Kyle (WIF, plan/deploy SAs, state bucket, then Artifact Registry moved into bootstrap); GitHub repo vars set; environments `development`/`production` restricted to `main` (required reviewers unavailable on Team private repos; prod gate = Kyle-only dispatch check + guard). Public access via `invoker_iam_disabled` (Domain Restricted Sharing stays on). Fixes on the way: PRs #14–#20 (state backend, WIF scoping, registry order, tfvars, provider locks, uptime host). HMAC secret v1 added in dev. Deploy dev #8 green incl. Chirp/EU smoke; Kyle listened: Autonoe "decent, neutral UK, good pace". Next: prod bootstrap + promote.
- **04/12 (10:25–11:05):** **Prod live.** Prod bootstrap applied (27 resources, project 578562266852); `…_PROD` GitHub vars set; dev bootstrap re-applied with the prod deploy SA as reader on the dev registry (to be made permanent in `dev.bootstrap.tfvars.example`); Promote prod green with the dev-tested digest; prod HMAC secret v1 added; the gateway picked it up on its refresh (first call 401 as designed, then 200). Prod smoke: 200, 33 chars, $0.000990, Autonoe. Early slice (003) done; Xano page-audio work can call `/v1/tts`.
- **04/12:** Kyle: all text records move to `gpt-6-luna` together, moderation included ([[move-all-text-model-records-to-gpt-6-luna-together]]); strict structured outputs on every call (the page and cover prompt compilers lack `strict: true` today). From the `data_models` export: active records on `gpt-4o-mini` are 8, 11, 13, 14, 15, 16, 17; record 3 is on `gpt-5.4-mini`. Per-record settings check added to the tests above.
- **08/12:** **Text switch done.** Xano agent edits (reasoning setting sent from the record when set; `strict` on the page and cover compilers when `model_settings.text.strict`), published. New records imported from `Claude outputs/data_models-import-gpt-6-luna.csv` (3→v1.1, 8→v1.1, 11→v1.1, 13→v1.2, 14→v1.3, 15/16/17→v1.1; gpt-6-luna, reasoning none, pricing $0.10/$0.50, strict on 13/14), made default, old ones deprecated; the hard-coded `generate_story_model` and `generate_character_model` on gpt-6-luna; Draft stories repointed (task limited to Draft, with a null guard). Tests: direct-OpenAI collection `_tests-gpt-6-luna-switch` 11/11; `_tests` folders 3, 5, 7 and 9 green except 5H-1/5I-1, whose `stories_count ≥ 1` expectation is stale (counts are Done-only since `stories/visible_story_ids` changed 03/12; 5C links the test character to a Draft). **moderation-name moved to `reasoning_effort: low`**: on none it let "Adolf Hitler" through (caught later by moderation-text); on low 5A-2 passes. `token_usage` shows gpt-6-luna on every text call. Still to do: red-team prompts, phone story check. Follow-ups in PU-2026-12-08-03.
- **08/12:** Moderation red team `_tests-moderation-red-team` (36 cases) all green on gpt-6-luna (text none, names low). 5H-1/5I-1 updated to expect 0. Remaining: phone story check.
- **08/12:** moderation-name **v1.2** (`tomale_content_moderation_name_v_1_2`, from `Claude outputs/data_models-import-moderation-name-v1-2.csv`): adds rule (g), blocking real people widely known for atrocities, terrorism, hate, extremism or child abuse (incl. variants), with a guard that ordinary names shared with famous people pass. Why: on v1.1 "Adolf Hitler" passed even on `low` (temperature defaults to 1.0, so verdicts vary), and child profile names have no second check. v1.2 default, v1.1 deprecated. Red-team folder C (20 names) green twice; live profile-name check refused. **Follow-up:** send a low `temperature` from the record on moderation calls for consistent verdicts, if gpt-6-luna accepts it (Xano edit + Postman check).
- **08/12:** Phone check: a full story on gpt-6-luna reads well and the pictures match the pages (Kyle). **The text-model part of IP-03 is done.** Remaining for IP-03: read-to-me checked by ear once the 012 page-audio work calls `/v1/tts`; the temperature follow-up.
