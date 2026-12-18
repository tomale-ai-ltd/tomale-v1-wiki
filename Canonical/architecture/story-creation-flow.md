---
type: architecture
title: story-creation-flow
aliases:
  - Story Creation Flow
project: tomale-rn-v1
status: current
version: 2.1
date: 2026-07-20
last_verified: 2026-12-18
owner: vault
related:
  - "order-fulfilment-flow-test-scripts"
  - "[[PRD-Chatbot-Story-Conversations]]"
  - "[[image-generation-flow]]"
  - "[[log-story-chats-on-the-server-with-a-safeguarding-outcome]]"
scope: "Opening the story chat through to a Done story ready for the order flow"
---

# Story creation flow

From opening the story chat to a Done story ready for the order flow ([[order-fulfilment-flow]]). Stages, states and outcomes only: endpoints and shapes are in the app repo (`api/openapi/xano.yaml`, `specs/011-story-creation/`), the code in the Xano mirror, and the image side in [[image-generation-flow]]. Rewritten 04/12 for 011 (the October version is in git history).

## Stages

```mermaid
flowchart TD
    A["1. Draft<br/>chat opens: story (Draft) and its conversation created"] --> B{"2. Idea<br/>moderated when confirmed"}
    B -->|ok| C["3. Choices<br/>characters (1–3), theme, art style, optional phonics<br/>AI help: ideas, suggestions from the idea, Surprise me"]
    B -->|refused| B1["stays at the idea step<br/>strike; 3 in 30 days flag the account"]
    B -->|possible disclosure| B2["safe-message sheet<br/>story Blocked (safeguarding), review email, no parent alert"]
    C --> D{"4. Make my story<br/>email confirmed? monthly cap? setup complete?"}
    D -->|no| C
    D -->|yes| E{"5. Moderation of the idea and characters"}
    E -->|none| F["6. Text<br/>Preparing → page text, title, synopsis → In Queue"]
    E -->|parental oversight| F
    E -->|blocked / flag_account / safeguarding / unrecognised| X["Blocked (content or safeguarding)"]
    F -->|text fails| R["rollback to Draft<br/>user can retry"]
    F --> G["7. Images<br/>one job per page and cover; completion check"]
    F -.->|side stage, never gates Done| N["Narration<br/>one page-audio job per page on the image job queue, through the gateway"]
    F -.->|phonics stories only, never gates Done| T["Sound tagging<br/>after the page text"]
    G --> H{"Done<br/>visible?"}
    H -->|Pass| J["visible to the child, orderable"]
    H -->|Parental Approval| W["hidden from the child until a parent approves<br/>not orderable"]
    W --> J
```

## States

| Status | Meaning | Set by |
|---|---|---|
| Draft | Created when the chat opens; also the rollback state | story create; page_text rollback |
| Preparing | Moderation passed, text being written (only seen during the page_text call) | page_text moderation and story lock |
| In Queue | Text written, image jobs queued | page_text |
| Done | All images written, moderation recorded | completion check |
| Blocked | `blocked_kind` `content` (refused or unrecognised outcome) or `safeguarding` | idea moderation or page_text moderation |

`status_moderation` is Pass, Parental Approval or Fail. A draft with no confirmed idea is hidden from Stories to finish.

## Rules

- **The idea is moderated at confirm** and only changes through that step, so every version is checked. Refused → `CONTENT_REJECTED` and a strike; a possible disclosure → `SAFEGUARDING_CONCERN`, the safe-message sheet and an internal review email (never the reason, never an automatic parent alert). Category override: self-harm, abuse or exploitation and child-safety categories are treated as safeguarding at the idea and Surprise me steps only (Kyle 04/12; page_text follows the model's enforcement). Surprise me never strikes.
- **Make my story** checks, in order: email confirmed, the monthly cap (4 a calendar month, `test_mode` exempt, `ENTITLEMENT_LIMIT_REACHED` with `resets_at`; the story stays Draft), the setup (idea, 1–3 characters, theme, art style, plan level), then sets `generation_started_at`, logs the `make` event and moderates the idea and characters before any text is written. Calling it again on a story past Draft returns the current status.
- **Phonics** is prompt-only: the stage's graphemes up to and including the stage plus the stage's own tricky words are appended to the prompt after moderation ([[add-phonics-focus-to-story-creation]]).
- **Side stages never block Done:** narration (one page-audio job per page on the image job queue, through the gateway) and, for phonics stories, sound tagging after the page text. The completion check is unchanged; a story can be Done before every page is narrated or tagged, and backfill functions cover gaps ([[narrate-pages-in-the-background-without-holding-up-stories]], [[highlight-phonics-sounds-in-the-reader-from-a-tagging-call]]).
- **Moderation fails closed:** an unrecognised outcome is Blocked; a provider failure stops generation.
- **The conversation log** is written only by the server, one event per step (idea versions, AI ideas and suggestions, choices, outcomes, make), and rebuilds the chat on resume.
- **Completion** only from In Queue with no images remaining and moderation Pass or Parental Approval, so a regeneration on a Done story can't complete it again.
- **Visibility:** a child sees only their own stories that passed (or that a parent approved); a safeguarding story only by the profile that made it, as a bare card. Character story counts include Done stories only.

## Known gaps (deferred)

- A page_text setup failure returns HTTP 200 with `status: failed` (`debug.stop`), not a real error ([[pre-launch-checklist]]).
- Page-text moderation still writes the story status; lifecycle ownership would be cleaner in page_text alone.
- Only the idea and characters are moderated before generation; generated images get output moderation with the image pipeline ([[moderate-generated-images-in-three-layers]]); generated text is not checked after generation.
- Two concurrent page_text calls on the same Draft could both generate.
- A failure after In Queue is written can strand the story there (caught by the Postman stuck-story check).
- Two image jobs finishing together could both pass the completion check.
- Generation takes 10–15 minutes until the image pipeline cut-over ([[PRD-Image-Pipeline]]).

## Related notes

[[PRD-Chatbot-Story-Conversations]] · [[image-generation-flow]] · [[order-fulfilment-flow]] · [[formalise-story-status-lifecycle]] · [[log-story-chats-on-the-server-with-a-safeguarding-outcome]] · [[011-story-creation-micro-prd]]
