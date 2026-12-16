---
type: decision
title: move-character-pictures-to-the-gateway-before-launch
project: tomale-rn-v1
status: accepted
date: 2026-12-16
related:
  - "[[IP-18-character-pictures-on-gateway]]"
  - "[[PRD-Image-Pipeline]]"
  - "[[use-gemini-3-1-flash-image-on-vertex-eu-for-story-images]]"
affects:
  - "[[PRD-Image-Pipeline]]"
  - "[[image-pipeline-plan]]"
  - ai_pipeline/executor_character_image
features:
  - F-characters
  - F-story-generation
---

# Decision: move-character-pictures-to-the-gateway-before-launch

## What we decided

Kyle, 16/12: character pictures (create and "draw again") move from OpenAI in Xano to the gateway (Gemini 3.1 Flash Image on Vertex `eu`) **before launch**, straight after the pages-and-covers cut-over (IP-16, about 12–16/01). IP-18 changes from "nice to have, may land after launch" to a pre-launch task.
- G3 becomes a **light check**, not a full bake-off: the eval harness makes Gemini and OpenAI portraits for the golden-set characters (create from the JSON description, plus a few draw-again instructions), and Kyle blind-rates them in one sitting (about half a day). If Gemini portraits are clearly worse, character pictures stay on OpenAI for launch.
- New portraits are stored privately in S3 (`portraits/…`); the worker gets the planned `s3:GetObject` on `portraits/*` (see `infra/PERMISSIONS.md`).
- A reference image stays an optional input for draw-again, and must be a generated picture. Real photos (selfies) remain V2 ([[PU-2026-12-11-01]]).

## Why

Credits instead of cash for every character picture; EU processing for all images; private portraits from the start, which also retires the Xano redirect allowance for new characters; one image model family end to end. G1 already showed Gemini matches or beats OpenAI on consistency for pages, but it used OpenAI master portraits, so portrait creation from scratch and draw-again edits get the light check.

## Alternatives considered

- Keep character pictures on OpenAI until after launch (the previous plan): rejected for cost, processing location and public portraits.
- A full G3 comparison like G1: rejected as more than needed.

## Trade-offs accepted

About 1.5 days of build plus the light check and a Xano change to the character executor, inside the tight January window after cut-over. Story text, moderation and story ideas still run on OpenAI (US), so the DPIA still covers OpenAI until text moves.
