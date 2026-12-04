---
type: decision
title: "expose-plan-level-on-auth-me-for-locked-tiles"
project: tomale-rn-v1
status: accepted
date: "2026-12-03"
related:
  - "[[2026-12-03-002]]"
  - "[[return-full-artwork-catalogue-with-locked-tiles]]"
  - "[[snags]]"
affects:
  - "[[security-model]]"
  - "GET /auth/me"
  - "api/openapi/overrides.yaml (app repo)"
features:
  - F-story-create
---

# Decision: expose-plan-level-on-auth-me-for-locked-tiles

## What we decided

`GET /auth/me` returns `user.plan_level` and `user.subscription_active`. The app shows a theme or art style as locked when `item.plan_level > user.plan_level` (a missing value counts as 0), with a plain lock and no prices. The token shape is unchanged. Kyle chose this over a computed `locked` flag (late 03/12, overnight into 04/12).

## Why

Snag S-068: page_text refused a story because of the plan entitlement check in `generate_story_page_text`, but the app had no way to show which themes and styles the account could use. With the plan level on `auth/me`, the app can lock tiles up front and send the child back to step 3/4 with "Let's choose another one."

## Alternatives considered

A computed `locked` flag on each theme and style item (not chosen).

## Trade-offs accepted

Not discussed in session notes.

## Workflow detail

Cursor ran `pnpm update:openapi` and added overlay and fixtures for the two fields (`84c5611`). The live OpenAPI export still types `auth/me`'s `user` as a string, so the fields stay on the overlay (RS-2026-12-04-02 found no change from regenerating). The server still enforces plan locks itself ([[security-model]] rule 12).

## Related notes

[[2026-12-03-002]] · [[return-full-artwork-catalogue-with-locked-tiles]] · [[snags]]
