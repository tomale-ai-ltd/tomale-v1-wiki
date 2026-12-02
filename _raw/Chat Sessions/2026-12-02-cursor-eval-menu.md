---
date: 2026-12-02
source: cursor
branch: feat/eval-menu
feature: eval-menu
---

# Interactive eval menu for bare `uv run eval`

## What changed
- Worktree at `~/Developer/tomale/tomale-image-gateway-eval-menu` (left image-gateway on main for in-progress run).
- Added `questionary` and `src/tomale_image_gateway/eval/menu.py`: bare `eval` prompts for plan/run/judge/rate/rate-score, pipelines, optional stories; run/judge plan estimate → `--max-usd` default (estimate×1.2, ceil to cent) → default-No spend confirm; prints equivalent command before invoke.
- `--stories` on plan/run/judge; rate-score picks CSVs from `eval/output/ratings/` and a `rate-key-*.json`.
- Tests with mocked prompts; PR https://github.com/tomale-ai-ltd/tomale-image-gateway/pull/13 — CI `test` green.

## Decisions
- Cursor chose injectible `Prompter` protocol so tests mock prompts without TTY; spend confirm default No so agents cannot start paid work through the menu.
- OpenAI pipelines get `--allow-openai` added after spend confirm so existing guards still apply on the constructed command.

## Open questions / blockers
- None.

## Next
- Kyle merge when ready; optional manual smoke of the menu.
