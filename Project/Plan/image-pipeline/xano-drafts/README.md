---
title: Session A Xano drafts (written by Claude, 17–18/12)
---
# Session A Xano drafts

Written by Claude because Xano AI was unavailable (Google AI Studio spend cap). Each file is a complete replacement or a new item; paste with select-all. Based on the Xano mirror at `6c69114` (13/12): **before pasting a replacement, compare it with the live version** (sync and pull the mirror, or paste the live code to Claude).

| Step | File | Xano item | Status |
|---|---|---|---|
| A6 | `gateway_route_active.xs` | new function `gateway/route_active` | published 18/12 |
| A6 | `ai_pipeline_orchestrator_story_images.xs` | replaces `ai pipeline/orchestrator_story_images` | published 18/12 |
| A6 | `ai_pipeline_image_worker_tick.xs` | replaces `ai pipeline/image_worker_tick` | published 18/12 |
| A7 | `webhooks_image_jobs_result_POST.xs` | new endpoint `POST /image_jobs/result` (webhooks) | published 18/12 |
| A9 | `media_sign_keys.xs` | new function `media/sign_keys` | published 18/12 |
| A9 | `api_app_instant_stories_id_GET.xs` | replaces `GET /instant_stories/{id}` | published 18/12 |
| A9 | `api_app_instant_stories_GET.xs` | replaces `GET /instant_stories` | published 18/12 |
| A9 | `api_app_instant_stories_id_PATCH.xs` | replaces `PATCH /instant_stories/{id}` | published 18/12 |
| A9 | `function_docgen_papermill_generate_pdf_cover.xs` | replaces `docgen/papermill_generate_pdf_cover` | published 18/12 |
| A9 | `function_docgen_papermill_generate_pdf_inner.xs` | replaces `docgen/papermill_generate_pdf_inner` | published 18/12 |

| A10 | `test_dispatch_story_to_gateway.xs` | new function `test/dispatch_story_to_gateway` | published 18/12 |
| A10 | (one line, from chat) | `ai pipeline/image_worker_tick`: gateway jobs stay on the gateway | published 18/12 |
| A7 fix | `gateway_apply_image_result.xs` + slim `webhooks_image_jobs_result_POST.xs` | callback writes moved into a function (body `status` was overwriting the story status) | published 18/12 |
| A4 fix | (from chat) | `gateway/build_image_job`: Xano `*.xano.io/vault/` URLs rewritten to `https://api.tomale.ai` | published 18/12 |

| A11 | `test_gateway_callback_fixture.xs` | new function `test/gateway_callback_fixture` (Postman folder 10 fixtures) | draft |

A4 (`gateway/build_image_job`), A5 (`gateway/dispatch_image_jobs`) and the A8 one-line edits were pasted from chat.

## A9 audit (every read of a page image or story cover)
Changed: the five A9 files above. Each collects S3 keys, makes one `media/sign_keys` call, and uses the signed URL when there is one, otherwise the existing Xano URL. Response shapes are unchanged (`cover_image: {url}`, page `image: {url}`); `image_s3_key` / `cover_image_s3_key` are never returned.

Not changed:
- `POST /instant_stories/{id}/model`: reads `cover_image.url` but doesn't return it (legacy).
- `docgen/papermill_generate_pdf_web`: not called anywhere; uses fields the story table no longer has.
- `POST /instant_stories`: a new story has no images.
- Character pictures (`characters.cover_image`) everywhere: they stay on Xano until IP-18.
- Store orders endpoints: don't return story images.

## A9 order
1. Snapshot.
2. Create `media/sign_keys`; run its test (empty → `{}`); run it once with `keys: ["images/stories/648/<a real key>"]` and check the URL opens.
3. Replace the two story GETs and the PATCH; open an existing story in the app (it should look exactly as before, using Xano URLs).
4. Replace the two PDF functions. PDFs are only checked for real in A12.
