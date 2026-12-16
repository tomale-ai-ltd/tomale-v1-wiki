---
type: plan-task
id: IP-18
title: "Character pictures on the gateway (gated)"
status: todo
owner: "Cursor + Kyle"
depends:
  - "[[IP-16-xano-session-b-cut-over]]"
gate: "G3"
effort_days: 1.5
target: 2027-01-20
scoping: full-spec
project: tomale-rn-v1
---

# IP-18: Character pictures on the gateway (gated)

**Goal:** Move `executor_character_image` (create and draw again) to gateway edit mode, if its own eval passes.

**Done when:** G3: portrait eval ≥ today; draw-again instruction moderation unchanged.

**Notes:** Nice to have. Scope after G1; may land after launch.

Plan: [[image-pipeline-plan]] · Scope: [[PRD-Image-Pipeline]]

- **16/12 (Kyle):** brought forward to pre-launch, straight after cut-over; G3 is a light half-day blind check of Gemini vs OpenAI portraits ([[move-character-pictures-to-the-gateway-before-launch]]).
