---
type: decision
title: "run-the-eval-judge-on-gemini-3-1-flash-lite-on-vertex-eu"
project: tomale-rn-v1
status: accepted
date: "2026-11-27"
related:
  - "[[2026-11-27-001]]"
  - "[[measure-character-consistency-with-a-vlm-judge-and-blind-ratings]]"
  - "[[use-gemini-3-1-flash-image-on-vertex-eu-for-story-images]]"
  - "[[ip-06-cursor-brief]]"
affects:
  - "tomale-image-gateway `002-eval-harness` spec and plan (IP-06)"
features:
  - F-story-generation
  - X-testing
---

# Decision: run-the-eval-judge-on-gemini-3-1-flash-lite-on-vertex-eu

## What we decided

Kyle's IP-06 plan fixes (27/11): the eval harness uses one judge, `gemini-3.1-flash-lite` on Vertex `eu`, for every pipeline. `gpt-4o-mini` is only the baseline planner, and `planner_model` is recorded on all pipelines.

## Why

Not discussed in session notes beyond the fix itself (one judge for every pipeline, so scores are comparable).

## Alternatives considered

Not discussed in session notes.

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

Harness settings from the same fixes: Gemini image at aspect ratio 3:2 and image size 2K (1K for `-1k`); the OpenAI baseline at 1536×1024 with no quality setting; baseline prompts taken from Xano's `ai_pipeline_executor_page_image.xs` and `ai_pipeline_executor_cover_image.xs` (FR-003a); the judge schema reworked; Vertex pricing sources cited. Applied on branch `002-eval-harness` (PR open, CI green); tasks and implementation wait for Kyle.

## Related notes

[[2026-11-27-001]], [[measure-character-consistency-with-a-vlm-judge-and-blind-ratings]], [[use-gemini-3-1-flash-image-on-vertex-eu-for-story-images]], [[ip-06-cursor-brief]]
