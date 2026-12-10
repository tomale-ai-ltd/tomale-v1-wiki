---
type: decision
title: "add-search-filters-and-household-favourites-to-the-bookshelf"
project: tomale-rn-v1
status: accepted
date: "2026-12-09"
related:
  - "[[2026-12-09-001]]"
  - "[[2026-12-10-001]]"
  - "[[share-characters-across-the-household]]"
  - "[[make-character-favourite-and-archive-optimistic]]"
  - "[[012-bookshelf-reader-micro-prd]]"
affects:
  - "[[PRD-E-Reader]]"
  - "[[v1-feature-map]]"
  - "[[v2-backlog]]"
  - "Xano: PATCH /instant_stories/{id}/flags, instant_stories favourite flag"
features:
  - F-bookshelf
---

# Decision: add-search-filters-and-household-favourites-to-the-bookshelf

## What we decided

Kyle, 09/12: Bookshelf search, sort, filters and favourites are in 012, using the Characters patterns: the kit's SearchField, FilterChips-style chips (All, Favourites, Not read yet), a sort button (Newest, Oldest, A to Z), and the character card's star. Favourites are a flag on the story itself, shared by the household, as for characters (R12, `PATCH /instant_stories/{id}/flags`). Search and sort run in the app. Favourites are household-wide for launch.

## Why

Reuses the patterns already built for Characters.

## Alternatives considered

Per-profile favourites; can come later.

## Trade-offs accepted

A star set by one profile shows for everyone in the household (Kyle 09/12: fine for launch).

## Workflow detail

R12 published 10/12 (input `favourite`); `is_favourite` on the list and detail (R5, R6).

## Related notes

- [[2026-12-09-001]], [[2026-12-10-001]]
