---
type: decision
title: move-all-text-model-records-to-gpt-6-luna-together
project: tomale-rn-v1
status: accepted
date: 2026-12-04
related:
  - "[[IP-03-replace-text-and-voice-models]]"
  - "[[read-stories-aloud-with-google-tts-through-the-gateway]]"
affects:
  - "[[backend-xano]]"
  - data_models (records 3, 8, 11, 13, 14, 15, 16, 17)
  - ai_pipeline/generate_story_model
  - ai_pipeline/generate_character_model
  - ai_pipeline/executor_page_image
  - ai_pipeline/executor_cover_image
features:
  - X-platform
---

# Decision: move-all-text-model-records-to-gpt-6-luna-together

## What we decided

- Every active Xano text call moves to OpenAI `gpt-6-luna` in one change, as soon as possible and before `gpt-4o-mini` shuts down on 14/01/2027 (Kyle, 04/12): story-text (8), moderation-text (3, on `gpt-5.4-mini` since 03/12), moderation-name (11), the prompt compilers in the page-image (13) and cover-image (14) records (`model_settings.text`), story-suggest (15), story-ideas (16), story-surprise (17), and the hard-coded `gpt-4o-mini` in `generate_story_model` and `generate_character_model`. Record ids are from Kyle's `data_models` export of 04/12.
- Each moves as a new versioned `data_models` record (the old one `deprecated`), with `reasoning_effort: "none"` in `model_settings`; `low` only if the red-team results drop.
- **Structured outputs are required on every text call**, with the JSON schema enforced (`strict: true`). Today the two image prompt compilers (`executor_page_image`, `executor_cover_image`) send `json_schema` without `strict: true`; add it in the same change.
- Condition: the new model only goes live if it is as reliable as today's, with the same configuration working (Kyle).

**Done 08/12 (Kyle):** all records and both hard-coded functions on `gpt-6-luna`, `reasoning_effort: none` except **moderation-name on `low`** (on none it let a real-figure name through; red-team trigger as planned). Details and tests in [[IP-03-replace-text-and-voice-models]].

## Why

One switch, one test round and one model to watch, instead of a staggered move. Moderation moves too: its cost on `gpt-6-luna` is negligible, and a single model removes a second shutdown date to track. Structured outputs are what make the responses valid JSON that matches each schema; without `strict` the model may drift from it.

## Alternatives considered

- Keep moderation-text on `gpt-5.4-mini` (switched 03/12): rejected to keep one model.
- Move text to Google through the gateway: backlog, to consider before the credits end on 30/06/2027.

## Trade-offs accepted

- Moderation behaviour can shift with a new model, so the red-team and moderation cases rerun before the switch.
- Some records send sampling settings (temperature, top_p, presence and frequency penalties, `max_completion_tokens`) that `gpt-6-luna` with `reasoning_effort: "none"` hasn't been tested with; each record gets a Postman check (in [[IP-03-replace-text-and-voice-models]]).

## Workflow detail

Kyle publishes the new records and the two function edits in Xano; Claude drafts the record JSON and the Postman checks. Story text and the two compilers use Chat Completions (`response_format`), the others the Responses API (`text.format`): keep each call's API and schema shape.

## Related notes

IP-03-replace-text-and-voice-models, read-stories-aloud-with-google-tts-through-the-gateway, backend-xano, PU-2026-12-04-03
