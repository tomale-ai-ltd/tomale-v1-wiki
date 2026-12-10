---
type: decision
title: "write-stories-in-the-english-of-the-account-country"
project: tomale-rn-v1
status: accepted
date: "2026-12-09"
related:
  - "[[2026-12-09-001]]"
  - "[[2026-12-10-001]]"
  - "[[read-stories-aloud-with-google-tts-through-the-gateway]]"
  - "[[012-bookshelf-reader-micro-prd]]"
  - "[[012-xano-prompts]]"
affects:
  - "[[PRD-Chatbot-Story-Conversations]]"
  - "[[v1-feature-map]]"
  - "[[v2-backlog]]"
  - "Xano: auth/signup (country), users.locale_data_id, locale/content_country, story-text, story-ideas and Surprise me records, page-audio record voices"
features:
  - F-auth
  - F-account
  - F-story-generation
  - F-story-chatbot
---

# Decision: write-stories-in-the-english-of-the-account-country

## What we decided

Kyle, 09/12 and 10/12:

1. **Account country in V1:** sign-up sends the phone's region (ISO alpha-2) and the server sets `users.locale_data_id` (default GB). Story text, ideas, suggestions and Surprise me are told to write in that country's English (ISO code and name sent to the model). The server maps countries to an English variety (GB, IE, US, CA, AU, NZ, ZA; any other → British English), so a non-English-speaking country never gets a nonsense instruction.
2. **Country on sign-up is filled in, shown and changeable** (10/12, option 1): a "Country: … · Change" row on the sign-up screen, pre-filled from the phone's region, with a helper line naming the English the stories use; the same row in Settings with M7.
3. The narration record gets a voice per country (GB → Autonoe), but the gateway allows en-GB voices only, so other countries' voices wait for a gateway change at the international release (backlog).

## Why

Story 748 came back in American spelling ("neighbors"); nothing set `locale_data_id` (signup wrote "0" and the app never asked for a country), and Kyle wanted the content language to follow the account's country.

## Alternatives considered

British English in each text record (the first approved fix, 09/12); replaced by this.

## Trade-offs accepted

- Edge cases noted: no region → GB; one account across devices keeps its country; changes affect new stories only; the Store's delivery country stays separate.
- Known gap: the usage row records `model_settings.voice`, not the voice used (fix with the international gateway change).

## Workflow detail

R13a (sign-up `country`, `locale/content_country`) and R13b (country line in the text prompts; narration voice by country, falling back to `voice`) published 10/12. The app adds the row with `expo-localization` in 012.

## Related notes

- [[2026-12-09-001]], [[2026-12-10-001]]
