---
type: plan-task
id: IP-07
title: "G1: model and reference bake-off"
status: done
owner: "Cursor, Kyle rates"
depends:
  - "[[IP-06-eval-harness]]"
  - "[[IP-02-child-image-policy-spike]]"
gate: "G1"
effort_days: 2
target: 2026-12-12
scoping: test-plan
project: tomale-rn-v1
---

# IP-07: G1: model and reference bake-off

**Goal:** Compare Flash Image `eu`, Nano Banana 2.1 global, Gemini 3 Pro Image and gpt-image-2.6 on the golden set; reference strategies: labelled portraits, character sheets, style reference, 1K vs 2K; also 20 in-scene text prompts.

**Done when:** G1: chosen setup ≥ baseline on blind consistency, bleed ≤ baseline, VLM attribute accuracy ≥ 90%. Then accept or amend [[use-gemini-3-1-flash-image-on-vertex-eu-for-story-images]].

**Notes:** About $50–150 of credit.

Plan: [[image-pipeline-plan]] · Scope: [[PRD-Image-Pipeline]]
- **01/12:** OpenAI baseline run complete: **156/156 images, $13.07**, about 20 s per image (`gpt-image-2.6-flare` 1536×1024 auto ≈ 2,459 output tokens ≈ $0.076 each). It finished 13:54. Portraits failed on the first attempt (no GCP project passed to the client), fixed in PRs #4 and #6.
- **01/12:** Gemini Flash `eu` run complete after fixes (PRs #7–#9): 156/156 with refs, **$17.89**, 0 errors. Judge: Gemini matched-reference **73%** vs OpenAI 27%, style 4.60 vs 3.74, plot 4.87 vs 4.67, 0 vs 9 missing characters; Gemini better on 11/12 stories. Issue: **stray text** on 8 Gemini images (fix in IP-09). The ≥ 90% VLM attribute threshold is not met on this strict judge, so Kyle decides whether to amend it. Blind rating page ready (PRs #10–#11); human ratings pending. Details: `_raw/Chat Sessions/2026-12-01-claude-image-pipeline-bake-off.md`.
- **02/12:** Kyle's blind ratings, 156 cards: Gemini wins on consistency (4.94 vs 3.82) but loses on style (3.67 vs 4.94); OpenAI made the race swaps and the attribute bleed. Style fix `gemini-flash-eu-styled` (style portraits by image-to-image from the master + stronger style prompt, same planner outputs) at **$17.67**. Re-rated on 5 stories (one per style): style 4.43 vs 4.97 (gap 1.10 → 0.54), same character 4.92, preferred 65%, 4 of 5 stories. Judge: match 72.6%, stray text 11; the judge's style score doesn't track human style ratings, and the judge is Gemini scoring Gemini (known limits).
- **G1: conditional pass (Kyle, 02/12).** Chosen setup `gemini-flash-eu-styled`. Carry forward: stray-text + extra-limb check (2 extra arms seen) → IP-09; Pastel chalk prompt (3.54 vs 5.0) → IP-11. Parent ratings not needed for this decision.

