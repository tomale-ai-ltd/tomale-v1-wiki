# 2026-12-01 Claude: IP-07 bake-off — Gemini run, judge, blind rating page

Feature: image pipeline milestone MI, task [[IP-07-model-bake-off]] (gate G1). Gateway repo `tomale-ai-ltd/tomale-image-gateway`. Cursor's code-side notes for PRs #7–#11 are the separate `2026-12-01-cursor-*` files; this note covers the runs, results and review.

## Done
- First Gemini run (`01f4e616…`) failed with 180 errors and $0 spent: expired ADC login (24 portraits) and google-genai rejecting `$id`/`$schema` in the data_models output_schema (156 planner calls). Kyle re-ran `gcloud auth application-default login`; Cursor fixed it in PR #7 (`response_json_schema`, RefreshError → `auth` so the run stops). Claude reviewed it, Kyle merged.
- Gemini candidate run `c3c14d07…`: 156 pages/covers + 20 portraits, 0 errors, **$17.38** (planned $17.63), about 20 s and $0.10 per image, about 55 min. The CLI prints nothing until the end; progress is visible in `eval/output/gemini-flash-eu/manifest.jsonl`.
- Claude found 4 pages drawn without reference portraits: the planner wrote "Pip"/"Lyle", and placement only matched full names. PR #8: short-name matching (5 jobs affected, including the G07 cover gaining Dr. Poop) plus a shared image cache key (the plan and the runner keyed differently, so `eval plan` showed 156 to regenerate). Top-up run `e1f9e315…`: 5 regenerated with refs, $0.51. Gemini total **$17.89**.
- PR #9: golden-set characters gained `id` (new sha256 `d7c8483b…`; image/portrait cache keys unchanged, plan = 0 for both pipelines) and the judge was rebuilt (it used to judge the first PNG in each story for every page, with no portraits and the whole cast): now per-job image from the manifest, placed characters + portraits, covers, `--max-usd`, cache, judge manifest.
- **Judge results (gemini-3.1-flash-lite, eu):**
  - OpenAI baseline: 156 reports, $0.17, matched-reference 0.269 (46/171), 9 characters missing, style 3.74, plot 4.67, stray text 0.
  - Gemini Flash eu: 156 reports, $0.19, matched-reference **0.730** (157/215), 0 missing, style **4.60**, plot **4.87**, stray text **8** (mostly G07 shop signs, e.g. "FOOKY CARTS").
  - Gemini ahead on 11 of 12 stories. G05 is lower because Lyle wears a consistent striped shirt that's not in his description (probably in the portrait). Most failures are clothing/hats, and the judge is inconsistent there (Pip marked down both for wearing and for not wearing his cap).
- PRs #10 and #11: the blind rating page had the same first-PNG bug (Kyle spotted it). Rebuilt: per-job pairs, page text and reference portraits, 1024px JPEG (about 75 MB full set), side key kept in a private `rate-key-<seed>.json`, `eval rate-score --csv … --key …`. Kyle rewrote the questions (PR #11): (a) similarity to references 1–5 per image, (b) style vs the story's style name 1–5 per image, (c) which best captures the text (A / same / B), (d) which do you prefer (A/B, required).

## Findings / risks
- **Stray text** in Gemini images (gibberish on signs and papers) isn't acceptable in print. Fix in [[IP-09-gateway-and-worker]]: a firm no-text-unless-asked prompt rule plus a text check in moderation.
- The judge's "bleed_rate" is really the present-but-mismatched rate, not attribute bleed. It still works for comparison; rename it later.
- The reference portraits were drawn by Gemini, so Gemini has a small head start on reference similarity, in both the judge and rating question (a).
- The IP-07 "done when" requires VLM attribute accuracy ≥ 90%. Gemini scores 73% on this over-strict judge, so that threshold needs Kyle's call: amend it, or tighten the judge rubric.
- **Golden-set drift:** the repo copy now has sha256 `d7c8483b…` (with `id` on characters); the vault's frozen copy and README still say `3fc315d9…`. Kyle decides: copy the repo version into the vault and update the README, or have `build_golden_set.py` add `id` and rebuild.
- Every eval bug tonight came from code that was only tested against fakes. Worth a constitution amendment: "tests must run against real data".

## Next
- Kyle: share the rating HTML via Google Drive (not the key), have raters download it and open it in a laptop browser; optionally split it into 3 pages of 4 stories with `--stories`. Kyle rates all 12; then `eval rate-score` → G1 write-up.
- Kyle: decide [[IP-03-replace-text-and-voice-models]] before Session A (TTS ends 6/01, gpt-4o-mini ends 14/01).
- Claude: IP-08 Terraform brief; IP-09 brief including the stray-text fix.
- Revoke the `tomale-eval` OpenAI key after the bake-off.

## 02/12 follow-up
- Kyle rated all 156 cards (gemini-flash-eu vs openai-baseline): consistency 4.94 vs 3.82, style 3.67 vs 4.94, preferred 55%. Notes: OpenAI race-swapped Theo and Ada and showed bleed; Gemini had weaker style, near-identical G06 pages, an invented second grandpa, less emotion.
- PR #12 `gemini-flash-eu-styled` (style portraits by image-to-image from the master, stronger style prompt, `planner_from` reuses the planner): run $17.57 + $0.10 retry. Judge match 0.726, stray text 11.
- PR #13 interactive `uv run eval` menu (questionary); asked Cursor to add a separate OpenAI real-money confirm before merging.
- Re-rated 5 stories (G01, G04, G06, G09, G10): style 4.43 vs 4.97, preferred 65%, 4 of 5 stories. Two extra arms in Gemini images.
- **Decision (Kyle): G1 conditional pass**, chosen setup gemini-flash-eu-styled; conditions in IP-07 and the Gemini decision note. Parent ratings dropped. Decided against the fair-scoring rework (judge split, second judge) as overkill; the judge limits are noted.
