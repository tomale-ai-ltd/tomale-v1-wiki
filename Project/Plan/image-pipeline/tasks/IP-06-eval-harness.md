---
type: plan-task
id: IP-06
title: "Evaluation harness and rating sheet"
status: in-progress
owner: "Cursor"
depends:
  - "[[IP-05-golden-set]]"
  - "[[IP-04-spec-contract-and-repo]]"
gate: ""
effort_days: 3
target: 2026-12-08
scoping: full-spec
project: tomale-rn-v1
---

# IP-06: Evaluation harness and rating sheet

**Goal:** Python harness: character detection crops, DINOv2/CLIP drift scores, VLM judge (attributes from the JSON model, which-reference bleed check, guideline check), Character-F1 and Frame-Accuracy; blind rating sheet for Kyle and 2–3 parents; runs in CI on prompt or model change.

**Done when:** Reproduces a baseline on today's OpenAI outputs; judge agreement spot-checked by Kyle on 20 pages.

**Notes:** Decision: [[measure-character-consistency-with-a-vlm-judge-and-blind-ratings]].

Plan: [[image-pipeline-plan]] · Scope: [[PRD-Image-Pipeline]]

**Brief:** [[ip-06-cursor-brief]] (27/11), speckit feature 002-eval-harness.
- **01/12:** spec and plan reviewed by Claude. Five fixes applied (one Vertex judge for all pipelines, planner models and sizes in every pipeline, verbatim Xano templates with a fixture test, per-character judge with portraits and no answer hints, Vertex sources) at `d0da3ac`. PR #3, CI green. Approved for `/speckit.tasks` → `/speckit.implement`.
- **01/12:** implementation review ([[ip-06-implementation-review]]): **not ready**. It was built against an invented fixture; the planner isn't called and references aren't attached. Seven must-fix items were sent back. No paid runs until they're fixed.
- **01/12:** review fixes applied (`cd03619`, `72ea70c`): real golden set, the planner, placed characters, labelled references with the style sample, shared portraits, required `--max-usd`, full spend counting, `missing_reference`, fixed planner-input fixture. Claude verified the code. `eval plan` baseline ≈ $8.30. **Approved to merge**; Kyle starts the paid runs.
