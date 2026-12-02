---
date: 2026-12-02
source: cursor
branch: feat/style-portraits
feature: IP-06 style portraits
---

# gemini-flash-eu-styled pipeline with style-adapted portraits

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/12: pipeline `gemini-flash-eu-styled`, styled portrait cache under `portraits-styled/`, stronger style-first image prompts; judge/rate keep master portraits.
- Follow-up `5cd6b7e`: optional `planner_from` so styled reuses `gemini-flash-eu` planner cache (key/path unchanged); plan shows planner calls 0, 156 images + 24 styled portraits; est. $17.3640.

## Decisions
- Cursor keyed styled cache by master portrait hash + style id + portrait model; style sample still attached on page/cover; circular import broken with lazy import in planner_jobs.
- `planner_from` overrides only planner cache key/path id; image artifacts still write under the styled pipeline id.

## Open questions / blockers
- None.

## Next
- Kyle can merge PR #12 and run a paid `eval run` for the styled pipeline when ready.
