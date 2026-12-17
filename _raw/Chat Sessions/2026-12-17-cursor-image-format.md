---
date: 2026-12-17
source: cursor
branch: fix/image-format
feature: 005 image worker
---

# Page and cover jobs must name a Gemini image format

## What changed
- Local branch `fix/image-format` from `origin/main`. Not committed.
- The worker requires `model_settings.aspect_ratio` and `image_size` on page and cover jobs. Missing or not a Gemini preset is `error_terminal` `VALIDATION_FAILED` before any provider call.
- Allowed ratios from the Gemini platform image docs (2026-12-16): 1:1, 2:3, 3:2, 3:4, 4:3, 4:5, 5:4, 9:16, 16:9, 21:9, 1:4, 4:1, 1:8, 8:1. Sizes: 1K, 2K, 4K, 8K.
- Smoke snapshots and `contracts/examples/page-image.v1.json` and `cover-image.v1.json` set 3:2 and 2K. `contracts/examples/README.md` is the Session A note.

## Decisions
- Cursor used the 2026-12-16 Gemini platform preset list, not a default when the fields are absent.
- Character jobs are unchanged. The check is page and cover only.
- Contract version stays 0.3.0. The OpenAPI description records the requirement. The batch schema still accepts an open `model_settings` object; the worker rejects a bad page or cover.

## Open questions / blockers
- Kyle has not asked for the commit or the PR.

## Next
- Commit and open the PR when Kyle asks. First apply is no resource changes. After merge, Deploy dev, then a smoke so the 13 images are 3:2 at 2K.
