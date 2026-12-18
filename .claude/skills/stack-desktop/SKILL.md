---
name: stack-desktop
description: Desktop app rules and checks for Tauri and Electron. Use when writing, reviewing or configuring desktop app code (src-tauri/, tauri.conf.json, capabilities/*.json, Cargo.toml, electron main/preload .ts/.js, forge.config.ts, electron-builder.yml, package.json).
---

# Desktop stack profile (Tauri / Electron)

Frontend rules come from the web stack skill in use; this file covers the desktop shell. Use the Tauri or Electron sections and delete the other at bootstrap. For Tauri Rust code, also load stack-rust.

## Verify & format

Tauri (Rust core in `src-tauri/`, frontend in `src/`):

```bash
VERIFY_CHECKS+=(
  "clippy|src-tauri|\.rs$|cargo clippy --manifest-path src-tauri/Cargo.toml --all-targets --quiet -- -D warnings"
  "cargo test|src-tauri|\.rs$|cargo test --manifest-path src-tauri/Cargo.toml --quiet"
  "typecheck|src|\.[cm]?tsx?$|npx --no-install tsc --noEmit"
  "eslint|src|\.[cm]?[jt]sx?$|npx --no-install eslint --max-warnings 0 {files}"
)
FORMAT_RULES+=(
  "rs|rustfmt --quiet {file}"
  "ts tsx js jsx json css html|npx --no-install prettier --write --log-level warn {file}"
)
VERIFY_EXTRA_PATH+=("$HOME/.cargo/bin")
VERIFY_RUNTIME_VERSION_FILE=".node-version"
```

Electron (main/preload in `electron/` or `src/main`, renderer in `src/renderer`):

```bash
VERIFY_CHECKS+=(
  "typecheck|src electron tests|\.[cm]?tsx?$|npx --no-install tsc --noEmit -p tsconfig.json"
  "eslint|src electron tests|\.[cm]?[jt]sx?$|npx --no-install eslint --max-warnings 0 {files}"
  "vitest related|src electron tests|\.[cm]?[jt]sx?$|npx --no-install vitest related --run --passWithNoTests {files}"
)
FORMAT_RULES+=(
  "ts tsx js jsx mjs cjs json css html|npx --no-install prettier --write --log-level warn {file}"
)
VERIFY_RUNTIME_VERSION_FILE=".node-version"
```

- Packaging (`tauri build`, `electron-forge make`), signing/notarization and E2E (WebdriverIO, Playwright for Electron) need the full toolchain and a display: run before releasing, not per edit.
- With separate tsconfigs for main and renderer, add one typecheck entry per `-p`.

## Worktree dependencies

- Node: `ln -s <main-repo>/node_modules <worktree>/node_modules`. Electron's binary lives inside `node_modules/electron/dist`, so the symlink covers it.
- Native Node modules rebuilt for Electron (`@electron/rebuild`) are ABI-bound to the Electron version: share `node_modules` only between worktrees on the same Electron version.
- Tauri Rust: crates come from `~/.cargo`; share the build with `CARGO_TARGET_DIR=<main-repo>/src-tauri/target` (serializes parallel builds) or use `sccache`.

## Rules by impact

### CRITICAL

- Electron main process never blocks: no sync fs, `execSync`, `ipcRenderer.sendSync`, or CPU work there; use async APIs, `worker_threads` or a `utilityProcess` — a blocked main process freezes every window.
- Tauri commands doing I/O or CPU work must be `async` (or `spawn_blocking`) — sync commands run on the main thread and freeze the webview.
- Load the UI from bundled local assets, never a remote URL for the main app — startup without network, smaller attack surface (local-first).
- Startup: show the window on `ready-to-show` (Electron) or keep it hidden until the frontend signals ready (Tauri `visible: false` then `show()`) — no white flash; defer heavy `require()`/plugin init until after first paint.
- Bundle main and preload code (Vite/esbuild) instead of shipping loose `node_modules` requires — `require()` resolution dominates Electron cold start.

### HIGH

- IPC: send small, serializable payloads; batch high-frequency events; stream large data via files, custom protocols or Tauri channels instead of JSON over IPC — serialization costs dominate.
- Use `invoke` with typed contracts: generate TS bindings from Rust (`tauri-specta`) or share zod schemas for Electron IPC — IPC is the untyped seam between processes.
- Electron: disable the default menu when unused (`Menu.setApplicationMenu(null)` before `ready`), avoid `@electron/remote`, drop polyfills Chromium already supports — less startup and memory.
- Electron: enable V8 code cache/snapshots where the toolchain supports it and lazy-load windows that are rarely opened — each `BrowserWindow` is a full renderer process (~tens of MB).
- Tauri release profile: `codegen-units = 1`, `lto = true`, `opt-level = "s"` (or `3` for speed), `panic = "abort"`, `strip = true`; set `build.removeUnusedCommands = true` — smaller binary.
- Tauri uses the OS webview (WebView2, WKWebView, WebKitGTK): test on all three; avoid bleeding-edge web APIs not in WebKitGTK — rendering and API support differ.
- Background throttling: pause timers, animations and polling when the window is hidden/minimized — battery on laptops.
- Persist app data in the OS app-data dir (`app.getPath('userData')`, Tauri `appDataDir`) with SQLite or files, not `localStorage` for large data — durable and fast.

### MEDIUM

- Auto-update with signed artifacts only (Tauri updater signatures, electron-updater with code signing) — unsigned updates are remote code execution.
- Keep one source of truth for app version (package.json / `tauri.conf.json` reading Cargo) — mismatched versions break updaters.
- Electron: pin the exact Electron version (no caret) and upgrade regularly; Chromium security fixes ship through it.
- Measure memory per process (Electron `app.getAppMetrics()`, OS activity monitor) and startup with `--cpu-prof` traces before optimizing.
- Prefer native OS integrations through official plugins (Tauri plugins, Electron APIs) over shelling out to system commands.

## Security sharp edges

Electron:
- Keep `contextIsolation: true`, `sandbox: true`, `nodeIntegration: false` (also in workers and subframes), `webSecurity: true`; never `allowRunningInsecureContent` or `experimentalFeatures`.
- Preload exposes narrow functions via `contextBridge.exposeInMainWorld` (e.g. `saveNote(text)`), never raw `ipcRenderer`, `ipcRenderer.on` or Node modules.
- Validate `event.senderFrame.url` (origin) on every `ipcMain.handle`, and validate arguments with a schema.
- Strict CSP via response headers or meta (`default-src 'self'`; no `unsafe-eval`).
- Block navigation and new windows: `will-navigate` + `setWindowOpenHandler` returning `{ action: 'deny' }` except an allow list; open external links with `shell.openExternal` only after URL scheme/host allow-listing.
- Deny permissions by default: `session.setPermissionRequestHandler` and `setPermissionCheckHandler`.
- Serve local content through a custom protocol (`protocol.handle`) instead of `file://`.
- Flip Electron Fuses at package time: disable `RunAsNode`, `EnableNodeOptionsEnvironmentVariable`, `EnableNodeCliInspectArguments`; enable `EnableEmbeddedAsarIntegrityValidation` and `OnlyLoadAppFromAsar`.
- No `<webview>` tag unless necessary; if used, verify options in `will-attach-webview`, no `allowpopups`.

Tauri:
- Capabilities (`src-tauri/capabilities/*.json`): grant per window label the minimum permissions; list explicit commands instead of `default` sets where possible; never broad `remote.urls` wildcards.
- Scopes on fs, shell, http plugins: restrict to app directories and exact URLs/commands; `shell` `open`/`execute` with validated arguments only.
- Set a strict CSP in `tauri.conf.json` (`app.security.csp`); Tauri injects nonces/hashes for bundled assets. Consider the isolation pattern for apps loading third-party JS.
- Validate all command arguments in Rust (types, ranges, path canonicalization against traversal); never trust the frontend.
- Avoid `dangerousDisableAssetCspModification` and `app.withGlobalTauri` unless required; review any config key starting with `dangerous` like a security change.

## Bootstrap

- Tauri: `npm create tauri-app@latest` (choose the web framework and TypeScript); then apply stack-rust lints to `src-tauri/Cargo.toml`. Pin `rust-toolchain.toml` and `.node-version`.
- Electron: `npx create-electron-app@latest <name> --template=vite-typescript` (Electron Forge); exact `electron` version in `package.json`; `.node-version` pinned. Check current stable versions on the web.
- TypeScript strict (`strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`); ESLint with type-checked rules; for Electron add `@electron-toolkit/eslint-config-ts` or equivalent and separate tsconfigs for main, preload and renderer.
- `.claude/settings.json` allow list: `Bash(npx --no-install tsc *)`, `Bash(npx --no-install eslint *)`, `Bash(npx --no-install vitest *)`, `Bash(npx --no-install prettier *)`, `Bash(cargo clippy *)`, `Bash(cargo test *)`, `Bash(cargo check *)`, `Bash(npm run tauri info *)`, plus twins `PowerShell(npx --no-install tsc *)`, `PowerShell(npx --no-install eslint *)`, `PowerShell(npx --no-install vitest *)`, `PowerShell(npx --no-install prettier *)`, `PowerShell(cargo clippy *)`, `PowerShell(cargo test *)`, `PowerShell(cargo check *)`, `PowerShell(npm run tauri info *)`.
- `.gitignore`: `node_modules/`, `dist/`, `out/`, `.vite/`, `src-tauri/target/`, `src-tauri/gen/schemas/` (regenerated), `release/`, `*.pem`, `*.p12`, `*.key` (updater/signing keys), `.env*.local`.

Sources: Electron docs "Security" checklist and "Performance" (MIT), Tauri v2 docs "Security", "Capabilities", "App size" (MIT/Apache-2.0); adapted with credit.
