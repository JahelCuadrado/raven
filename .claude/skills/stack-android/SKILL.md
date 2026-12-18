---
name: stack-android
description: Android, Kotlin and Jetpack Compose rules and checks. Use when writing, reviewing or configuring Android code (.kt, .kts, .java, AndroidManifest.xml, build.gradle.kts, settings.gradle.kts, gradle.properties, libs.versions.toml, proguard-rules.pro, network_security_config.xml).
---

# Android / Kotlin / Compose stack profile

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Gradle daemon, build cache and configuration cache make repeated runs incremental.

```bash
VERIFY_CHECKS+=(
  "compile|app core feature build-logic|\.kts?$|./gradlew --quiet --offline compileDebugKotlin"
  "unit tests|app core feature|\.kts?$|./gradlew --quiet --offline testDebugUnitTest"
  "detekt|app core feature|\.kts?$|./gradlew --quiet --offline detekt"
)
FORMAT_RULES+=(
  "kt kts|ktlint --format --log-level=error {file}"
)
VERIFY_EXTRA_PATH+=("$HOME/Library/Android/sdk/platform-tools")
```

- `--offline` keeps the hook local-first; drop it once after adding a dependency.
- Android Lint (`./gradlew lintDebug`) is slower; run it before merging, not per edit. Instrumented tests (`connectedDebugAndroidTest`), Macrobenchmark and Baseline Profile generation need a device or emulator: keep them out of the hook.
- Without the detekt plugin, remove that line; Compose rules for ktlint/detekt (`io.nlopez.compose.rules`) are recommended.
- Device preflight (one try, ~10 s max; unavailable -> the test goes to the user's checklist, never debug the connection): `adb get-state` (prints `device` when an emulator or phone is ready).

## Worktree dependencies

- Dependencies live in the global Gradle cache (`~/.gradle/caches`): nothing to install. Enable `org.gradle.caching=true` in `gradle.properties` so worktrees reuse task outputs from the local build cache.
- `local.properties` (SDK path) is gitignored: `ln -s <main-repo>/local.properties <worktree>/local.properties`, or rely on `ANDROID_HOME`.
- Do not symlink `build/` or `.gradle/` folders between worktrees: Gradle locks and writes them per project path.
- Each worktree starts its own daemon only if JVM args differ; keep `org.gradle.jvmargs` identical to reuse daemons.

## Rules by impact

### CRITICAL

- Ship release builds with R8 (`isMinifyEnabled = true`, `isShrinkResources = true`) and a Baseline Profile (plus Startup Profile) — Compose code is JIT-heavy without them; measured startup and jank improve markedly.
- Measure with Macrobenchmark (`StartupTimingMetric`, `FrameTimingMetric`) on a release-like build on a low-end device; debug builds run with debuggable overhead — never judge performance there.
- No disk, network, database or `SharedPreferences.commit()` on the main thread; enable `StrictMode` with `penaltyDeath()` in debug — main-thread I/O is the top cause of ANRs and slow startup.
- Keep `Application.onCreate` minimal; initialize libraries lazily or with App Startup; call `reportFullyDrawn()` when content is usable — every millisecond there delays first frame.
- Never write to state already read in the same composition (backwards write) — causes infinite recomposition loops.
- Collect flows lifecycle-aware (`collectAsStateWithLifecycle`, `repeatOnLifecycle`) — collecting in the background wastes battery and can crash on stale UI.

### HIGH

- Cache expensive work in composition with `remember(keys)` (sorting, formatters, allocations), or better move it to the ViewModel — composables can run every frame.
- Lazy lists: stable unique `key` (primitive, Bundle-saveable, never index), `contentType` for heterogeneous rows, `itemsIndexed` instead of `indexOf` — preserves slot reuse and avoids O(N²).
- Limit recompositions from fast-changing state with `derivedStateOf` (or `computedStateOf` on newer runtimes) — e.g. scroll position thresholds.
- Defer state reads: pass `() -> T` lambdas and use lambda modifiers (`Modifier.offset { }`, `graphicsLayer { }`, `drawBehind { }`) for animated values — skips composition and layout, only re-draws.
- Keep parameters stable: immutable data classes, `kotlinx.collections.immutable` or the Compose stability config file; check with compiler reports — unstable params disable skipping.
- Hoist `CompositionLocal` reads and shared flows above lazy lists and pass values down — avoids per-item lookups and subscriptions.
- Coroutines: `viewModelScope`/`lifecycleScope` only, never `GlobalScope`; inject dispatchers; `Dispatchers.Default` for CPU, `IO` for blocking I/O — leaks and wrong-thread work otherwise.
- Room: queries return `Flow`/`suspend`, indices on filtered columns, `@Transaction` for multi-step writes, paging for big tables — keeps the main thread and memory free.
- Images: Coil with size-bound requests and memory/disk cache; `painterResource` only for small vectors — full-size bitmaps cause OOMs.
- Background work: WorkManager with constraints (network, charging) instead of long-running services — the OS batches it for battery.
- Strict typing: sealed interfaces for UI state/events, value classes for IDs, `explicitApi()` in library modules, `allWarningsAsErrors = true` — compiler-checked contracts.

### MEDIUM

- Use version catalogs (`libs.versions.toml`) and convention plugins in `build-logic` — one place for versions and build config.
- Modularize by feature with `api`/`implementation` discipline — smaller recompilation scope and faster builds.
- Enable Gradle configuration cache (`org.gradle.configuration-cache=true`) and parallel builds; avoid `kapt`, prefer KSP — kapt is the slowest annotation path.
- Small static lists (1-10 items): `Column`/`Row` with `forEach` instead of lazy layouts — no virtualization overhead.
- Use `Modifier` parameter as first optional parameter and avoid creating modifiers inside loops — consistency and fewer allocations.
- App size: App Bundles, resource shrinking, WebP/AVIF assets, `resourceConfigurations`/locale filtering — smaller download.
- Keep `proguard-rules.pro` minimal and scoped; prefer libraries that ship consumer rules — broad `-keep` rules defeat R8.

## Security sharp edges

- Components: `android:exported="false"` unless another app must reach it; exported components with sensitive actions require a `signature` permission; validate every incoming `Intent` extra.
- PendingIntent: `FLAG_IMMUTABLE` by default with explicit intents; `FLAG_MUTABLE` only for inline replies/bubbles with an explicit target.
- Network: keep cleartext disabled (default since API 28); allow `localhost`/`10.0.2.2` only in a debug `network_security_config.xml`; never trust user CAs in release; pin only with backup pins and rotation plan.
- WebView: do not call `setJavaScriptEnabled(true)` unless needed; `addJavascriptInterface` only for your own HTTPS origins (any page loaded can call it); disable `setAllowFileAccess`, `setAllowFileAccessFromFileURLs`, `setAllowUniversalAccessFromFileURLs`; prefer `WebViewAssetLoader` for local content.
- Storage: app-private storage for user data; secrets via Android Keystore (keys non-exportable); `EncryptedSharedPreferences` is deprecated, use Keystore-backed encryption (e.g. Tink) or DataStore with encryption.
- ContentProviders: `exported=false`, or strict permissions and parameterized queries (never concatenate selection strings); `grantUriPermissions` scoped.
- Logging: no PII or tokens in `Log`; strip verbose logs in release (R8 `-assumenosideeffects` or Timber trees).
- Dynamic code loading (`DexClassLoader` from external storage) is forbidden; native libs only from the APK.
- `android:allowBackup` and `dataExtractionRules`: exclude tokens and databases with secrets; `android:debuggable` never set manually.
- Secrets in `BuildConfig`/resources are extractable; keep API secrets server-side.

## Bootstrap

- Scaffold: Android Studio "Empty Activity" (Compose) template or the Now in Android architecture as reference. Check the current stable AGP, Kotlin, Compose BOM and compile/target SDK on the web.
- Pin toolchain: Gradle wrapper (`gradle/wrapper/gradle-wrapper.properties` with `distributionSha256Sum`), `kotlin { jvmToolchain(<jdk>) }`, versions in `gradle/libs.versions.toml`; commit the wrapper JAR and enable dependency verification (`gradle/verification-metadata.xml`) for supply-chain safety.
- Strict config: `kotlin { compilerOptions { allWarningsAsErrors.set(true) } }`, Android Lint `warningsAsErrors = true` and `abortOnError = true`, detekt with `buildUponDefaultConfig = true`, Compose compiler reports enabled for release analysis.
- `.claude/settings.json` allow list: `Bash(./gradlew *)`, `Bash(ktlint *)`, `Bash(adb devices *)`, `Bash(adb logcat *)`, plus twins `PowerShell(./gradlew *)`, `PowerShell(.\gradlew.bat *)`, `PowerShell(ktlint *)`, `PowerShell(adb devices *)`, `PowerShell(adb logcat *)`. Narrow `./gradlew *` to specific tasks if the team prefers.
- `.gitignore`: `.gradle/`, `build/`, `local.properties`, `.idea/` (except shared code style), `*.iml`, `.kotlin/`, `captures/`, `.externalNativeBuild/`, `.cxx/`, `*.jks`, `*.keystore`, `keystore.properties`, `google-services.json` (if it holds non-public config).

Sources: Android Developers docs "Follow best practices" (Compose performance), "App startup analysis and optimization", "Baseline Profiles", "Security tips", "Pending intents" risk guide (content CC BY 4.0, code Apache-2.0); adapted with credit.
