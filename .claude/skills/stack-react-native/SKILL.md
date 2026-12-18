---
name: stack-react-native
description: React Native and Expo rules and checks. Use when writing, reviewing or configuring React Native or Expo code (.ts, .tsx, .js, .jsx, app.json, app.config.ts, eas.json, metro.config.js, babel.config.js, Podfile, android/ and ios/ native folders).
---

# React Native / Expo stack profile

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. `--no-install` keeps `npx` local-first (fails instead of downloading).

```bash
VERIFY_CHECKS+=(
  "typecheck|src app components lib tests|\.[cm]?tsx?$|npx --no-install tsc --noEmit"
  "eslint|src app components lib tests|\.[cm]?[jt]sx?$|npx --no-install eslint --max-warnings 0 {files}"
  "jest related|src app components lib tests|\.[cm]?[jt]sx?$|npx --no-install jest --bail --findRelatedTests --passWithNoTests {files}"
)
FORMAT_RULES+=(
  "ts tsx js jsx mjs cjs json|npx --no-install prettier --write --log-level warn {file}"
)
VERIFY_RUNTIME_VERSION_FILE=".node-version"
```

- Native compile (`xcodebuild`, `./gradlew assembleDebug`) and E2E (Maestro, Detox) need Xcode/SDKs or a simulator: keep them out of the hook, run them before merging native changes.
- `npx expo-doctor` and `npx expo install --check` validate SDK-compatible versions; run after dependency changes, not per edit.
- Device preflight (one try, ~10 s max; unavailable -> the test goes to the user's checklist, never debug the connection): Android `adb get-state`; iOS `xcrun simctl list devices booted | grep -q Booted`.

## Worktree dependencies

- JS: `ln -s <main-repo>/node_modules <worktree>/node_modules`. If Metro cannot resolve through the symlink, add the main repo path to `watchFolders` in `metro.config.js` (local, untracked change) or run with `--reset-cache` once.
- Continuous Native Generation (Expo, `ios/` and `android/` gitignored): do not prebuild in the worktree for JS-only tasks; run in Expo Go/dev client from the main build. For native tasks, `npx expo prebuild` is local (no network) and fast.
- iOS: symlink `ios/Pods` from the main repo only when `ios/Podfile.lock` is identical; otherwise `pod install` resolves from the local CocoaPods cache. Xcode keys DerivedData by path, so each worktree gets its own; that is expected.
- Android: `~/.gradle` caches are global; enable `org.gradle.caching=true` so worktrees reuse task outputs.

## Rules by impact

### CRITICAL

- Measure and judge performance only in release builds (`--configuration Release`, `--variant release`) — dev mode adds checks that slow the JS thread drastically.
- Keep the JS thread under the frame budget (16.7 ms at 60 Hz, 8.3 ms at 120 Hz); move heavy work out of render, defer it with `requestAnimationFrame`/`InteractionManager` or a native module — touch feedback and JS animations freeze otherwise.
- Strip `console.*` from production bundles (`babel-plugin-transform-remove-console` in the production env) — logging is a major JS-thread cost, also from third-party code.
- Long or heavy lists: `FlashList` or `LegendList`; never `ScrollView` + `.map()` for unbounded data — virtualization keeps memory and mount time bounded.
- Animations on the UI thread: Reanimated worklets or `useNativeDriver: true`; animate `transform`/`opacity`, not `width`/`height`/`top` — layout-driven animations jank on a busy JS thread.
- Keep the New Architecture (Fabric, TurboModules, JSI) and Hermes on; reject libraries that only support the legacy bridge — the old architecture is removed from current SDKs.

### HIGH

- List items: memoize with `React.memo`, stable `keyExtractor`, `renderItem` defined outside JSX/with `useCallback`, `getItemType` for heterogeneous rows — prevents re-render of every row on parent updates.
- Use `expo-image` (or another cached image component) with sized thumbnails and `recyclingKey` in lists — decoding full-size images costs memory and frames.
- Startup: lazy-load screens (Expo Router does it per route), defer non-critical SDK init (analytics, remote config) until after first frame; keep top-level module side effects minimal — Hermes bytecode loads fast, but eager imports still run.
- Avoid barrel files (`index.ts` re-exporting a whole folder) in app code — Metro cannot tree-shake them and imports execute at startup.
- Native stacks (`@react-navigation/native-stack`, Expo Router `Stack`) over JS stacks — transitions run on the UI thread.
- Global state: selector-based stores (Zustand, Jotai, Redux with `useSelector`) and split contexts — one wide context re-renders every consumer.
- Persist with synchronous fast storage (`react-native-mmkv`, `expo-sqlite`) instead of `AsyncStorage` for hot reads — avoids async round trips at startup.
- Platform code via `.ios.tsx`/`.android.tsx` files or `Platform.select`, not runtime checks scattered in components — dead branches are dropped per platform bundle.
- Strict typing for navigation params (typed routes in Expo Router, `RootStackParamList` in React Navigation) — route params are the most common untyped boundary.
- Measure with React DevTools Profiler, Hermes sampling profiler and the Perf Monitor on a low-end Android device — the slowest target sets the bar.

### MEDIUM

- Use `Pressable` with `android_ripple` and `hitSlop` instead of nested touchables — fewer views and native feedback.
- Flatten view hierarchies; avoid wrapper `View`s used only for spacing (`gap`, margins instead) — fewer native views to mount and lay out.
- Avoid inline style objects and arrow functions in hot list rows; use `StyleSheet.create` or static objects — stable references help memoization.
- Bundle size: audit with `npx expo export --dump-sourcemap` + source-map-explorer or Expo Atlas; replace `moment`/full `lodash` with small or native alternatives (`Intl`, `date-fns`).
- Use `InteractionManager.runAfterInteractions` or `startTransition` for work triggered by navigation — keeps transitions smooth.
- Keep `app.config.ts` typed (`ExpoConfig`) and environment values in `EXPO_PUBLIC_*` only when safe to ship — everything in the bundle is public.

## Security sharp edges

- Everything in the JS bundle (and `EXPO_PUBLIC_*`) is readable by anyone: no API secrets in the app; proxy through your backend.
- Tokens: `expo-secure-store` or `react-native-keychain` (Keychain/Keystore), never `AsyncStorage` or MMKV unencrypted.
- `react-native-webview`: set `originWhitelist` to your domains, keep `javaScriptEnabled` only if required, validate every `onMessage` payload and its origin; never `allowFileAccess` or `allowUniversalAccessFromFileURLs` with remote content; avoid `injectedJavaScript` with untrusted data.
- Deep links and universal/app links: validate parameters as untrusted input; prefer verified links (`autoVerify`, Associated Domains) over custom schemes for auth callbacks; use PKCE (`expo-auth-session`).
- Cleartext HTTP: keep iOS ATS on and Android `usesCleartextTraffic` false (only allow `localhost` in debug via a network security config).
- OTA updates (EAS Update): enable code signing for updates; an unsigned update channel is remote code execution.
- `eval`, `new Function` and dynamic `require` on remote strings: forbidden.
- Disable remote debugging and dev menus in release; ensure `__DEV__` gates any diagnostic screen.

## Bootstrap

- Scaffold: Expo is the default framework (`npx create-expo-app@latest --template default`); bare CLI only when Expo cannot cover a native need (`npx @react-native-community/cli init <Name>`). Check the current stable SDK/RN version on the web.
- `tsconfig.json` extends `expo/tsconfig.base` and adds `"strict": true`, `"noUncheckedIndexedAccess": true`, `"noImplicitOverride": true`, `"exactOptionalPropertyTypes": true`.
- ESLint: `eslint-config-expo` (flat config) or `@react-native/eslint-config`, plus `@typescript-eslint` type-checked rules and `react-hooks` rules as errors.
- Pin Node in `.node-version`, package manager in `package.json` `packageManager`, and commit the lockfile; native folders under CNG are generated, not committed.
- `.claude/settings.json` allow list: `Bash(npx --no-install tsc *)`, `Bash(npx --no-install eslint *)`, `Bash(npx --no-install jest *)`, `Bash(npx --no-install prettier *)`, `Bash(npx expo-doctor *)`, `Bash(npx expo install --check *)`, `Bash(npx expo export *)`, plus twins `PowerShell(npx --no-install tsc *)`, `PowerShell(npx --no-install eslint *)`, `PowerShell(npx --no-install jest *)`, `PowerShell(npx --no-install prettier *)`, `PowerShell(npx expo-doctor *)`, `PowerShell(npx expo install --check *)`, `PowerShell(npx expo export *)`.
- `.gitignore`: `node_modules/`, `.expo/`, `dist/`, `web-build/`, `*.jks`, `*.p8`, `*.p12`, `*.key`, `*.mobileprovision`, `*.keystore` (except debug), `ios/Pods/`, `ios/build/`, `android/.gradle/`, `android/app/build/`, `.env*.local`, and `ios/` + `android/` when using CNG.

Sources: React Native docs "Performance overview" and "Optimizing FlatList configuration" (CC BY 4.0), Expo docs (MIT) on New Architecture, expo-image, EAS Update code signing; Shopify FlashList docs; Callstack "Ultimate Guide to React Native Optimization"; adapted with credit.
