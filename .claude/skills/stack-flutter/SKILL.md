---
name: stack-flutter
description: Flutter and Dart rules and checks. Use when writing, reviewing or configuring Flutter or Dart code (.dart, pubspec.yaml, pubspec.lock, analysis_options.yaml, l10n.yaml, .fvmrc, ios/ and android/ runner folders).
---

# Flutter / Dart stack profile

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`.

```bash
VERIFY_CHECKS+=(
  "dart analyze|lib test integration_test bin|\.dart$|dart analyze --fatal-infos"
  "flutter test|lib test|\.dart$|flutter test --reporter failures-only"
)
FORMAT_RULES+=(
  "dart|dart format --output write {file}"
)
VERIFY_EXTRA_PATH+=("$HOME/.pub-cache/bin")
```

- With FVM, prefix commands with `fvm` (`fvm dart analyze ...`) and add `$HOME/fvm/default/bin` to `VERIFY_EXTRA_PATH`; set `VERIFY_RUNTIME_VERSION_FILE=".fvmrc"` if the hook supports it.
- `integration_test/` and golden tests on real rendering need a device or simulator: keep them out of the hook.
- Pure Dart packages (no Flutter): replace `flutter test` with `dart test`.
- Device preflight (one try, ~10 s max; unavailable -> the test goes to the user's checklist, never debug the connection): `flutter devices` lists at least one non-web device.

## Worktree dependencies

- Packages live in the global pub cache (`~/.pub-cache` or `$PUB_CACHE`): nothing to install. Run `flutter pub get --offline` in the worktree; it only writes `.dart_tool/package_config.json` from the local cache (no network).
- Generated code (`build_runner`, `freezed`, `json_serializable`): if `*.g.dart` is gitignored, run `dart run build_runner build --delete-conflicting-outputs` once; it uses the local cache.
- iOS: `ios/Pods` follows the same rule as React Native (symlink only when `Podfile.lock` is identical). Android: global `~/.gradle` cache, enable `org.gradle.caching=true`.

## Rules by impact

### CRITICAL

- Profile only in `--profile` mode on the lowest-end supported real device; debug mode (JIT, asserts) is not representative — wrong decisions otherwise.
- Frame budget: build + raster under 16 ms at 60 Hz, under 8 ms at 120 Hz; watch both UI and raster threads in DevTools — exceeding either drops frames.
- Never do I/O, JSON decoding of large payloads or heavy computation in `build()` or on the main isolate; use `compute()`/`Isolate.run()` — `build()` runs on every rebuild and blocks the frame.
- Lazy lists and grids only: `ListView.builder`/`GridView.builder`/`SliverList.builder`, never `Column`/`ListView(children:)` for unbounded data — eager builders create every child up front.
- Dispose every `AnimationController`, `TextEditingController`, `ScrollController`, `StreamSubscription`, `FocusNode` in `dispose()` — leaks memory and keeps tickers running (battery).
- Check `mounted` (or `context.mounted`) after every `await` before using `BuildContext` or calling `setState` — use-after-dispose crashes and wrong-route navigation.

### HIGH

- `const` constructors everywhere possible (lint `prefer_const_constructors`) — const widgets are canonicalized and skipped on rebuild.
- Call `setState` (or emit state) on the smallest subtree that changes; extract widgets into classes, not helper methods — classes get their own `Element` and rebuild independently.
- Pass the static subtree as `child` to `AnimatedBuilder`/`ValueListenableBuilder`/`Consumer` — avoids rebuilding it every tick.
- Select narrowly from state (`context.select`, Riverpod `select`, `BlocSelector`) — rebuild only on the fields actually used.
- Avoid `Opacity` in animations (use `AnimatedOpacity`/`FadeTransition`), `ShaderMask`, `ColorFilter`, `Clip.antiAliasWithSaveLayer` — they trigger `saveLayer()`, an offscreen buffer on the GPU.
- Round corners with `BoxDecoration.borderRadius` instead of clip widgets; pre-clip images instead of clipping during animation — clipping is costly even without `saveLayer()`.
- Avoid intrinsic layout (`IntrinsicHeight`, `IntrinsicWidth`, shrink-wrapping grids); give fixed extents (`itemExtent`, `prototypeItem`) to lists — intrinsics add an extra layout pass over all children.
- Images: set `cacheWidth`/`cacheHeight` (or `ResizeImage`) to the displayed size, use `cached_network_image` for remote assets — decoding full-resolution bitmaps wastes memory.
- Use `RepaintBoundary` around frequently repainting regions (tickers, progress, maps) after confirming with "Highlight repaints" — isolates repaint cost.
- Startup: keep `main()` minimal, defer plugin init and network until after first frame, use deferred imports (`import ... deferred as`) for rarely used features — faster time to first frame.
- Impeller is the renderer on iOS and modern Android: do not rely on SkSL shader warm-up; report remaining jank with a profile trace.
- Never override `operator ==` on widgets — O(N²) comparisons during rebuilds.

### MEDIUM

- `StringBuffer` instead of `+` in loops — `+` allocates a new string per concatenation.
- Use `sealed` classes and exhaustive `switch` for state/result types — compiler-checked handling of every case.
- Model immutable state with `final` fields and `copyWith` (`freezed` or hand-written) — predictable rebuilds and cheap equality.
- Keep platform-specific code behind `if (Platform.isX)`/conditional imports — the compiler strips unreachable branches per target.
- Release builds: `--split-debug-info=build/symbols --obfuscate` and `--analyze-size` before shipping — smaller binary, readable crash reports via stored symbols.
- Ship Android as app bundle (`flutter build appbundle`) — Play delivers per-device splits.
- Prefer `ListView.separated` over manual divider widgets; `SizedBox` over `Container` for spacing — lighter elements.
- Generated files (`*.g.dart`, `*.freezed.dart`) excluded from analysis, never hand-edited.

## Security sharp edges

- Secrets: `--dart-define`/`--dart-define-from-file` values and assets are embedded in the binary; never put API secrets there.
- Tokens: `flutter_secure_storage` (Keychain/Keystore), not `shared_preferences` or plain files.
- `webview_flutter`: `JavaScriptMode.disabled` unless required; restrict navigation with `NavigationDelegate`; validate `JavaScriptChannel` messages; never load untrusted URLs with channels attached.
- Platform channels (`MethodChannel`): treat arguments as untrusted on both sides; validate types and ranges natively.
- TLS: never override `HttpClient.badCertificateCallback` to return `true`; implement pinning with a proper `SecurityContext` only when the backend supports rotation.
- Obfuscation is not protection: anything client-side is extractable.
- Deep links (`go_router` routes): validate parameters; guard authenticated routes with `redirect`.
- Platform config: keep iOS ATS on and Android cleartext disabled (see stack-ios / stack-android sharp edges).

## Bootstrap

- Scaffold: `flutter create --org <reverse.domain> --platforms <ios,android,...> --project-name <name> .` (check the current stable Flutter version on the web).
- Pin the SDK: `environment: sdk:` and `flutter:` constraints in `pubspec.yaml`; for exact pinning use FVM (`fvm use <version>` writes `.fvmrc`). Commit `pubspec.lock` for apps.
- Strict `analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml   # or package:very_good_analysis/analysis_options.yaml (stricter, pick one)
analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  exclude: ["**/*.g.dart", "**/*.freezed.dart"]
linter:
  rules: [prefer_const_constructors, avoid_print, cancel_subscriptions, close_sinks, unawaited_futures, use_build_context_synchronously]
```

- `.claude/settings.json` allow list: `Bash(dart analyze *)`, `Bash(dart format *)`, `Bash(dart test *)`, `Bash(dart run build_runner *)`, `Bash(flutter analyze *)`, `Bash(flutter test *)`, `Bash(flutter pub get *)`, `Bash(flutter pub outdated *)`, plus twins `PowerShell(dart analyze *)`, `PowerShell(dart format *)`, `PowerShell(dart test *)`, `PowerShell(dart run build_runner *)`, `PowerShell(flutter analyze *)`, `PowerShell(flutter test *)`, `PowerShell(flutter pub get *)`, `PowerShell(flutter pub outdated *)`.
- `.gitignore`: `.dart_tool/`, `build/`, `.flutter-plugins-dependencies`, `.fvm/flutter_sdk`, `*.iml`, `ios/Pods/`, `ios/Flutter/Generated.xcconfig`, `android/.gradle/`, `android/local.properties`, `android/key.properties`, `*.jks`, `coverage/`, `build/symbols/`.

Sources: Flutter docs "Performance best practices", "App size", "Impeller" (CC BY 4.0), Dart docs "Customizing static analysis" (CC BY 4.0); adapted with credit.
