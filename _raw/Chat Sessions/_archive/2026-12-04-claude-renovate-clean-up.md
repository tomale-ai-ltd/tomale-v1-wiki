---
date: 2026-12-04
source: claude
feature: Renovate clean-up before 012
---

# 2026-12-04 Claude: Renovate clean-up (evening)

## Done
- Diagnosed the failing Renovate PRs: Renovate doesn't run `.pnpmfile.cjs`, so its lockfiles lacked `pnpmfileChecksum` and CI's frozen install refused them (reproduced on #39).
- RS-2026-12-04-03 (amended after Cursor's stop report: `"@legendapp/motion>nativewind": "-"` in `package.json` overrides, `.pnpmfile.cjs` deleted; Expo-managed packages moved to the Expo SDK group; Node majors off; `eas.json` node pins grouped with `.nvmrc`) and RS-2026-12-04-04 (Node 22.23.5, node-forge 1.4.4, non-Expo bumps from #36; native packages unchanged) merged in PR #43 (`463e1ed`, `41107bc`); both marked applied.
- Queued RS-2026-12-04-05: `npx expo install --fix` for 17 Expo SDK 58 patch drifts (expo 58.1.1, expo-router, `@sentry/react-native` ~8.28.1 and others) with the next development build.

## Decisions
- Kyle: accept the overrides line in the lockfile (no package changes) instead of hand-regenerating Renovate lockfiles; keep Expo-managed native packages for the next dev build (recorded in the RS notes).

## Close-out
- Done 04/12 23:29: #35, #36, #39 and #40 closed; #37 and #38 (actions v7) rebased, green and merged; phone check over Metro passed; main pulled. No Renovate PRs open.
- Next: the 012 micro-PRD.
