---
date: 2026-12-14
source: cursor
branch: 005-golden-smoke
feature: 005-batches-worker-moderation
---

# Golden-set batch smoke and draft moderation record

## What changed
- `scripts/batch_smoke.py` now builds 13 jobs from golden-set G01 (12 pages plus the cover): real page and cover `prompt_template` and `output_schema`, Pip's attributes, the published pastel-chalk sample on `https://api.tomale.ai`, and theme keywords as a list. Job ids come from the run timestamp. The batch is checked against contract 0.3.0 before the HMAC post. The script prints each callback status, wall-clock, and estimated image cost. Not run.
- `contracts/examples/moderation-image.v1.json` is the draft `moderation-image` record (Rekognition L1 map with confidence 80, judge `gemini-3.1-flash-lite`, guideline prompt, strict schema). Session A imports this file.
- The worker joins a keyword list instead of using Python's list text. `jsonschema` validates the batch.
- Uncommitted on `005-golden-smoke`, branched off `process/ci-and-permissions` so it is not part of PR 30.

## Decisions
- Cursor set `model_settings.provider` to `vertex` and `model` to `gemini-3.1-flash-image`. The golden data_models still say `openai`, which the worker refuses.
- Cursor used the pastel-chalk style-sample URL as `reference_image_url`. Golden-set v1 has no portrait URL, and existing character pictures are not used.

## Open questions / blockers
- Kyle: if Pip should use a different HTTPS portrait on `api.tomale.ai`, send the URL. The style sample is a picture of other characters.

## Next
- Kyle runs the smoke against dev when he wants the book generated. Do not commit this onto the process PR.
