---
type: plan
title: ip-06-implementation-review
project: tomale-rn-v1
status: active
date: 2026-12-01
related:
  - "[[ip-06-cursor-brief]]"
  - "[[IP-06-eval-harness]]"
---

# Review: IP-06 implementation (PR #3 @ `9b000c2`)

**Verdict: don't run anything paid yet. The core was built against an invented fixture, not the golden set.** CI is green because the tests use `tests/eval/fixtures/golden-set-v1.json`, a one-page stand-in with its own shape: `id`, `pages[].index`, a pre-written `plan`, `placed_character_ids`, and "blue postman outfit" spelled out. The real golden set has none of those. The structure (CLI, cache, guards, judge schema, rate page, providers) is sound and stays.

## Must-fix

1. **Use the real golden set.** Copy `tomale-v1-wiki/Project/Plan/image-pipeline/golden-set/golden-set-v1.json` to `eval/golden/v1/` and verify sha256 `3fc315d944d382c091ad46f026783d4ec2cff43daabc89d46fa6f0d8cb168bd8`; copy `data_models-baseline-2026-11-24.json` as `eval/golden/v1/data_models.json` and `style-samples-v1.json` as `eval/golden/v1/style-samples.json`. `eval/golden/v1/` is empty today. Rewrite the loader for the real shape:
   - `stories[].golden_id`
   - `pages[].page_number` and `text`
   - `artwork_style.{id, description, image_prompt_positive, image_prompt_negative}`
   - `theme.{name, image_keywords}`
   - `characters[]` with the Xano attribute groups
   - `title`, `subtitle`, `synopsis`
   Replace the invented fixture with the real file. Tests must load it and plan **156 jobs and 24 portraits**.
2. **Run the planner for real.** Today `job.prompt` falls back to `subject = page text[:200]`, `background = "scene"`, which isn't today's pipeline. For every page and cover:
   - Call the planner with the record's `prompt_template` as system prompt and its `output_schema` as strict JSON schema.
   - Build the user content from Xano's compiler input template, **ported verbatim**: the page executor's TEXT / SYNOPSIS / CHARACTERS block, and the cover executor's own input block, both in `Repos/tomale-xano/function/ai_pipeline_executor_*_image.xs`.
   - Use `gpt-4o-mini` with the record's settings for the baseline, and `gemini-3.1-flash-lite` (`eu`, response schema) for the candidates.
   - Cache planner outputs (content-addressed); the image cache key includes the planner output.
   - `eval plan` shows "planner not yet run" as a regeneration reason and estimates both calls.
3. **Placed characters come from the planner output.** The planner schema doesn't list names, so derive placed characters by word-boundary, case-insensitive name matches of the story's characters in `subject`. That keeps the baseline prompt and schema unchanged. More than 4 ⇒ that job fails `TOO_MANY_CHARACTERS` as a recorded outcome, not a crash: today it raises `ValueError` during planning, which kills the whole plan.
4. **Attach the references.** `_generate_with_retry` sends `refs = []` (marked "would be attached here when assets exist"). For `gemini-flash-eu*` and `nb21-global`:
   - Pass each placed character's portrait as an image part, preceded by "Reference image N = NAME (short description from `physical_description`)".
   - Pass the style sample (downloaded from `style-samples.json`, cached) labelled exactly `style only — do not copy any characters`.
   - Append a REFERENCES section to the image prompt mapping each name to its reference number.
   - `-norefs` passes none.
   - Add a test that inspects the outgoing request for a G12 page: four portraits in label order, the style sample last.
5. **Use one shared portrait set.** `ensure_portraits` uses the pipeline's own image model, so `nb21-global` would make different portraits. Portraits are generated **once** with `gemini-3.1-flash-image` on `eu` from each character's JSON (a portrait prompt in `eval/judge/` or `eval/portraits/v1/`), cached under `eval/output/portraits/`, and used by every candidate and by the judge **for every pipeline, including the baseline**.
6. **`--max-usd` is required** for any run that isn't a dry run (today `None` means no limit). It also applies to `judge`.
7. **Count all spend:** planner, image, portrait and judge calls, including blocked or failed calls whose responses report usage. Today only successful image calls are counted.

## Should-fix

8. A `fetch-style-samples` command (run by Kyle, not agents) to download the five samples into the cache.
9. The baseline cover prompt embeds the planner's raw JSON string, exactly as Xano does (`choices[0].message.content`). Keep that; don't reformat it.
10. Extend `eval plan` output with counts by reason and by call type (planner, image, portrait, judge).

## Kyle's checks after the fix

`eval plan --pipeline openai-baseline` should list 12 covers and 144 pages (156 images), plus 156 planner calls, with a total within about $8–16.
