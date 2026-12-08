---
date: 2026-12-04
source: cursor
branch: repo-sync/2026-12-04-renovate
feature: RS-2026-12-04-03
---

# Applied the amended Renovate repo-sync on one branch

## What changed
- PR https://github.com/tomale-ai-ltd/tomale-rn-test/pull/43. GitHub `test` passed (2m10s, run 47444900170).
- `61f89c281e8331085ce0723eb8ee269b2b973f87` RS-2026-12-04-03. Deleted `.pnpmfile.cjs`. Added `"@legendapp/motion>nativewind": "-"` to `package.json` `pnpm.overrides`. Lockfile diff is that overrides line plus removal of `pnpmfileChecksum`. No `nativewind` package. `renovate.json` puts the Expo-managed packages in the Expo SDK group (the named ones, plus `@expo/dom-webview`, `@react-native-async-storage/async-storage`, `eslint-config-expo`, `react-native-web`, and `react-native-webview`, which `expo install --check` also knows). Node majors are off. A regex manager groups the `eas.json` `"node"` pins with `.nvmrc`. `renovate-config-validator` passed.
- `60ca18f960e45d4d1fba2aef1dc05eadfccb9576` RS-2026-12-04-04. Node `v22.23.5` in `.nvmrc` and `22.23.5` on the three `eas.json` pins. `node-forge` override `1.4.4`. Non-Expo bumps from #36: axios 1.21.1, zustand 5.1.0, lucide-react-native 1.82.0, uniwind 1.14.0, babel-plugin-module-resolver 5.0.3, @babel/core 7.29.13, @types/react 19.3.3, eslint 9.39.5, lint-staged 16.4.0, openapi-typescript 7.13.0, prettier 3.10.1, tailwindcss 4.3.5, yaml 2.9.1, postcss override 8.5.34, packageManager pnpm 10.34.9. `@sentry/react-native` ~8.28.0, `react-native-gesture-handler` 3.3.0, `react-native-svg` 15.16.0, `jest-expo` 58.0.14, and `@expo/vector-icons` 15.0.3 were not changed. Lockfile peer keys for those packages moved only because `@babel/core` and `@types/react` changed.
- Local verify: frozen install, `pnpm check` (existing router exhaustive-deps warning), `pnpm audit --audit-level=high` (11 moderate, 1 high ignored), Jest 41 suites / 226 tests. Renovate branches for #35, #36, and #39 were not pushed to or edited.

## Decisions
- Kyle amended RS-2026-12-04-03: the package.json override is the declarative setting, and the lockfile may gain that overrides line.
- Cursor left the Expo-managed native packages alone, as the note and the brief require.

## Open questions / blockers
- `npx expo install --check` (exit 1) would change:
  - @sentry/react-native@8.28.0 → ~8.28.1
  - expo@58.0.23 → ~58.1.1
  - expo-blur@58.0.5 → ~58.0.6
  - expo-constants@58.0.15 → ~58.0.16
  - expo-dev-client@58.0.18 → ~58.0.22
  - expo-font@58.0.11 → ~58.0.12
  - expo-haptics@58.0.7 → ~58.0.8
  - expo-image@58.0.18 → ~58.0.19
  - expo-linking@58.0.16 → ~58.0.17
  - expo-router@58.0.30 → ~58.0.34
  - expo-secure-store@58.0.2 → ~58.0.3
  - expo-splash-screen@58.0.13 → ~58.0.15
  - expo-status-bar@58.0.4 → ~58.0.5
  - expo-symbols@58.0.4 → ~58.0.5
  - expo-updates@58.0.21 → ~58.0.23
  - expo-web-browser@58.0.7 → ~58.1.0
  - jest-expo@58.0.14 → ~58.0.16
- `npx expo-doctor` is not clean: 19/20, same mismatch (expo and expo-web-browser called minor; the rest patch). Those specs were not edited in this PR. Kyle decides whether the next development build takes them.
- Phone check from the note (app opens over Metro, story chat loads) was not run.

## Next
- Kyle reviews #43. Item status stays for Kyle or Claude. Do not edit the Renovate branches.
