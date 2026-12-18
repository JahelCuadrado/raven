---
name: stack-ios
description: iOS, Swift and SwiftUI rules and checks. Use when writing, reviewing or configuring Apple platform code (.swift, .m, .h, Package.swift, .xcodeproj, .xcworkspace, .xcconfig, Info.plist, .entitlements, project.yml, Project.swift, Podfile).
---

# iOS / Swift / SwiftUI stack profile

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`; replace `[Scheme]` with the app scheme.

```bash
VERIFY_CHECKS+=(
  "swiftlint|App Sources Packages Tests|\.swift$|swiftlint lint --strict --quiet {files}"
  "build|App Sources Packages|\.swift$|xcodebuild -scheme [Scheme] -destination 'generic/platform=iOS Simulator' -quiet build CODE_SIGNING_ALLOWED=NO"
)
FORMAT_RULES+=(
  "swift|swift format --in-place {file}"
)
VERIFY_EXTRA_PATH+=("/opt/homebrew/bin")
```

- The build check compiles for the generic simulator without booting one. Unit/UI tests (`xcodebuild test`) need a booted simulator: run them before merging, not in the hook.
- Logic in local Swift packages that also supports macOS can be unit-tested in the hook with `"swift test|Packages|\.swift$|swift test --package-path Packages/Core --quiet"`.
- `swift format` ships with the Swift 6 toolchain (Xcode 16+); use `swiftformat {file}` instead if the project chose nicklockwood/SwiftFormat. Pick one formatter.
- Device preflight (one try, ~10 s max; unavailable -> the test goes to the user's checklist, never debug the connection): `xcrun simctl list devices booted | grep -q Booted` (simulator); `xcrun devicectl list devices` (physical device).

## Worktree dependencies

- Swift Package Manager: packages resolve into DerivedData per worktree. Share the checkout with `-clonedSourcePackagesDirPath <main-repo>/.spm` on both repos, or rely on the global SPM cache (`~/Library/Caches/org.swift.swiftpm`) which makes resolution local.
- DerivedData is keyed by project path, so each worktree compiles once. Do not share one `-derivedDataPath` between worktrees: concurrent builds corrupt the build database.
- CocoaPods: symlink `ios/Pods` (or `Pods`) from the main repo only when `Podfile.lock` is identical; otherwise `pod install` uses the local cache.
- Generated projects (XcodeGen `project.yml`, Tuist `Project.swift`): run the generator in the worktree (`xcodegen generate`, `tuist generate`); it is local and fast.

## Rules by impact

### CRITICAL

- Never block the main thread with I/O, decoding, image processing or synchronous networking; use `async` work off the main actor — hangs over 250 ms are reported as hangs, over a few seconds the watchdog kills the app.
- Launch: keep `App.init`/`didFinishLaunching` to what the first screen needs; defer analytics, caches and SDK setup; check `ProcessInfo.processInfo.environment["ActivePrewarm"]` before heavy work — prewarmed launches run before the user opens the app.
- Swift 6 language mode with complete strict concurrency (`SWIFT_STRICT_CONCURRENCY = complete`) — data races become compile errors instead of field crashes.
- Mark UI types and view models `@MainActor`; cross actor boundaries only with `Sendable` values — prevents races on UI state.
- Profile only Release builds on a physical, older device with Instruments (Time Profiler, Hangs, SwiftUI, Allocations, App Launch) — Simulator and Debug numbers are not representative.
- Break retain cycles: `[weak self]` in escaping closures stored by `self`, cancel `Task`s in `onDisappear`/`deinit` or use `.task {}` which cancels automatically — leaks keep views, timers and network alive.

### HIGH

- Prefer `@Observable` (Observation) over `ObservableObject`/`@Published` — views invalidate only for properties they actually read.
- Keep `body` cheap and pure: no formatters, sorting, filtering or image decoding inside it; precompute in the model and cache formatters — `body` re-runs on every dependency change.
- Split large views into small `View` structs — each gets its own identity and dependency tracking, so updates stay local.
- Stable identity in `ForEach`/`List` (`Identifiable` with persistent IDs, never `\.self` on mutable values or array indices) — wrong identity resets state and animates the wrong rows.
- Avoid `AnyView` and conditional modifiers that change view identity (`if` around `.modifier`); use `@ViewBuilder` and ternaries inside modifiers — identity changes destroy state and defeat diffing.
- Long scrolling content: `List` or `LazyVStack`/`LazyVGrid` inside `ScrollView`, never `VStack` with hundreds of children — eager stacks build every row.
- Replace `GeometryReader` used for sizing with the `Layout` protocol, `containerRelativeFrame` or `onGeometryChange` — fewer layout passes and no proposal loops.
- Images: downsample to display size with ImageIO (`CGImageSourceCreateThumbnailAtIndex`) off the main thread; `AsyncImage` has no persistent cache — full-size decoding is the top memory killer.
- Reduce dynamic frameworks: prefer static linking for SPM products and merge small custom frameworks (mergeable libraries) — each dylib adds dyld work at launch.
- Value types (`struct`, `enum`) by default; `final class` when reference semantics are needed — enables static dispatch and avoids ARC traffic.
- Model state with enums with associated values instead of optionals plus flags — impossible states become unrepresentable.
- Use `os.Logger` with privacy annotations instead of `print` — near-zero cost when not collected and redacts user data.

### MEDIUM

- `Self._printChanges()` (debug only) to find why a `body` re-evaluates; remove before committing.
- `Task.detached` only when you truly need to escape actor and priority inheritance; prefer `Task {}` or `async let` — structured concurrency propagates cancellation.
- Use `nonisolated` and `@concurrent` deliberately for CPU-heavy functions; do not mark entire models `@unchecked Sendable` to silence errors.
- SwiftData/Core Data: fetch with predicates, limits and batch sizes; never load whole tables to filter in memory.
- Enable `DEAD_CODE_STRIPPING`, strip debug symbols in Release, use asset catalogs with app thinning — smaller download.
- Prefer XcodeGen or Tuist for multi-target projects — `.pbxproj` merge conflicts disappear.
- Treat warnings as errors in CI (`SWIFT_TREAT_WARNINGS_AS_ERRORS = YES`, `GCC_TREAT_WARNINGS_AS_ERRORS = YES`).

## Security sharp edges

- App Transport Security: never `NSAllowsArbitraryLoads = YES`; use `NSExceptionDomains` per domain, or `NSAllowsLocalNetworking` for local dev — App Review asks for justification and traffic becomes interceptable.
- Secrets and tokens: Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly` or `AfterFirstUnlockThisDeviceOnly` for background use), never `UserDefaults`, plist or files; anything in the bundle is extractable.
- Files with user data: set Data Protection (`.completeFileProtection`) and exclude caches of sensitive data from backups (`isExcludedFromBackup`).
- `WKWebView`: no `javaScriptEnabled` content from untrusted origins with `WKScriptMessageHandler` attached; validate `message.frameInfo.securityOrigin` and body; restrict navigation in `decidePolicyFor`. `UIWebView` is removed.
- URL schemes and universal links: validate all parameters; prefer universal links (Associated Domains) for auth callbacks; use `ASWebAuthenticationSession` for OAuth with PKCE.
- Pasteboard: mark sensitive copies `localOnly` and with expiration; sensitive text fields use `textContentType` and `isSecureTextEntry`.
- Logging: `Logger` interpolations default to private for dynamic strings; never mark tokens `.public`.
- Entitlements and `Info.plist` usage strings: request only needed capabilities; review diffs of `.entitlements` like code.
- Code signing assets (`.p12`, `.mobileprovision`, App Store Connect `.p8` keys) never in the repo; use fastlane match or CI secrets.

## Bootstrap

- Scaffold: Xcode "App" template (SwiftUI, Swift Testing), or `xcodegen`/`tuist init` for generated projects; logic in local SPM packages (`swift package init --type library`). Check the current stable Xcode and Swift versions on the web.
- Pin toolchain: `.xcode-version` (read by `xcodes` and CI), `// swift-tools-version:` in `Package.swift`, deployment target in an `.xcconfig`; commit `Package.resolved`.
- Strict config in a shared `.xcconfig`: `SWIFT_VERSION = 6.0`, `SWIFT_STRICT_CONCURRENCY = complete`, `SWIFT_TREAT_WARNINGS_AS_ERRORS = YES` (CI), `ENABLE_USER_SCRIPT_SANDBOXING = YES`, `DEAD_CODE_STRIPPING = YES`; SPM targets with `swiftLanguageModes: [.v6]`.
- `.swiftlint.yml` with `opt_in_rules` such as `force_unwrapping`, `implicitly_unwrapped_optional`, `weak_delegate`, `unowned_variable_capture`, and `analyzer_rules: [unused_declaration, unused_import]`.
- `.claude/settings.json` allow list: `Bash(xcodebuild -list *)`, `Bash(xcodebuild build *)`, `Bash(xcodebuild -scheme *)`, `Bash(swift build *)`, `Bash(swift test *)`, `Bash(swift format *)`, `Bash(swiftlint *)`, `Bash(xcrun simctl list *)`, `Bash(xcodegen *)`, plus twins `PowerShell(swift build *)`, `PowerShell(swift test *)`, `PowerShell(swift format *)` (Xcode tools are macOS-only).
- `.gitignore`: `DerivedData/`, `build/`, `.build/`, `.swiftpm/`, `*.xcuserstate`, `xcuserdata/`, `*.xcscmblueprint`, `Pods/` (team choice), `fastlane/report.xml`, `fastlane/Preview.html`, `fastlane/screenshots/`, `*.ipa`, `*.dSYM.zip`, `*.p12`, `*.p8`, `*.mobileprovision`, `.spm/`, and `*.xcodeproj` when generated by XcodeGen/Tuist.

Sources: Apple Developer docs ("Reducing your app's launch time", "Preventing insecure network connections", NSAppTransportSecurity, Keychain Services, "Adopting strict concurrency in Swift 6"), WWDC sessions on SwiftUI performance and Instruments, Swift.org concurrency docs; own wording.
