---
name: stack-rust
description: Rust rules and checks. Use when writing, reviewing or configuring Rust code (.rs, Cargo.toml, Cargo.lock, build.rs, rust-toolchain.toml, clippy.toml, rustfmt.toml).
---

# Rust stack profile

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Clippy compiles every target, so it doubles as the type check.

```bash
VERIFY_CHECKS+=(
  "clippy|src tests benches examples crates|\.rs$|cargo clippy --workspace --all-targets --all-features --quiet -- -D warnings"
  "cargo test|src tests benches examples crates|\.rs$|cargo test --workspace --quiet"
)
FORMAT_RULES+=(
  "rs|rustfmt --quiet {file}"
)
VERIFY_EXTRA_PATH+=("$HOME/.cargo/bin")
```

- `rust-toolchain.toml` is honored by rustup automatically, so no runtime version file is needed.
- `rustfmt` called directly ignores the Cargo edition: set `edition` in `rustfmt.toml` to the same edition as `Cargo.toml`.
- If `cargo-nextest` is installed, `cargo nextest run --workspace` is faster than `cargo test` (run doctests separately with `cargo test --doc`).
- Single-crate repos without `crates/`: the missing path is harmless.

## Worktree dependencies

- Downloaded crates already live in `~/.cargo/registry` and `~/.cargo/git`: nothing to install or link.
- The cost is the build cache. Share it with `export CARGO_TARGET_DIR=<main-repo>/target` in the worktree shell, or a `.cargo/config.toml` (untracked) with `[build] target-dir = "<main-repo>/target"`.
- Cargo locks the shared target dir, so parallel worktrees building at once serialize ("Blocking waiting for file lock"). With many parallel agents, prefer per-worktree targets plus `sccache` (`RUSTC_WRAPPER=sccache`).
- Different feature sets per worktree invalidate shared artifacts; keep features identical across worktrees.

## Rules by impact

### CRITICAL

- No `unwrap()`/`expect()`/indexing panics on input-derived data in library or server code; return `Result` with typed errors — a panic aborts the request, thread or whole process (`panic = "abort"`).
- Never hold a `std::sync::Mutex` guard (or `RefCell` borrow) across `.await` — deadlocks and `!Send` futures; scope the guard or use `tokio::sync::Mutex` only when the lock must span an await.
- No blocking calls (`std::fs`, `std::thread::sleep`, heavy CPU, sync DB drivers) inside async tasks; use `spawn_blocking` or async APIs — one blocked worker stalls every task on it.
- Commit `Cargo.lock` for every crate type and build CI with `--locked` — reproducible builds and auditable dependency graph.
- Profile only `--release` builds; debug builds are 10-100x slower and mislead every measurement.

### HIGH

- Pre-size collections (`Vec::with_capacity`, `HashMap::with_capacity`, `String::with_capacity`) when the length is known — avoids repeated reallocation and copying.
- Reuse buffers in hot loops (`clear()` keeps capacity; `read_line` into one `String` instead of `lines()`) — removes per-iteration allocations.
- Accept `&str`, `&[T]`, `impl AsRef<Path>` and return owned types; use `Cow<'_, str>` when ownership is conditional — avoids needless `clone()`/`to_string()`.
- Replace `format!` in hot paths with `write!` into a reused buffer — `format!` always allocates.
- Swap `std` `HashMap` default SipHash for `ahash`/`FxHash` only for trusted keys — 2-5x faster hashing; keep SipHash for attacker-controlled keys (HashDoS).
- Box large enum variants (check with `clippy::large_enum_variant`) — every value of the enum pays for its largest variant.
- Prefer iterators and slice methods over index loops — enables bounds-check elision and auto-vectorization.
- Typed errors: `thiserror` in libraries, `anyhow`/`eyre` only at application edges — callers can match on library errors.
- Newtypes for IDs and units (`struct UserId(u64)`) instead of bare primitives — compile-time protection against argument mix-ups at zero cost.
- Make invalid states unrepresentable with enums instead of boolean flags plus `Option` fields — removes runtime checks and impossible branches.
- Release profile for apps: `lto = "fat"` (or `"thin"`), `codegen-units = 1`, `panic = "abort"` if no `catch_unwind`, `strip = "symbols"` — faster and smaller binaries.
- For size-critical targets (WASM, embedded, mobile) use `opt-level = "s"`/`"z"` and measure with `cargo bloat` — size and speed trade off.
- Gate optional dependencies behind Cargo features and set `default-features = false` on heavy crates — shrinks compile time and binary size.

### MEDIUM

- Use a faster linker (`lld`, `mold` on Linux) and `[profile.dev] debug = "line-tables-only"` — cuts incremental build time with no runtime cost.
- `#[inline]` only on small cross-crate hot functions after profiling — blanket inlining bloats code and compile time.
- Prefer `&dyn Trait` only where code size matters; generics monomorphize per type (faster, larger) — choose consciously.
- Use `Arc<str>`/`Arc<[T]>` for shared immutable data instead of `Arc<String>`/`Arc<Vec<T>>` — one less indirection and allocation.
- Try `mimalloc`/`jemalloc` as global allocator for allocation-heavy multi-threaded servers, benchmark first — gains vary and binaries grow.
- Use `#[must_use]` on functions whose result must not be ignored, and `#[non_exhaustive]` on public enums/structs that will grow — API evolution without breaking callers.
- Enforce lints in `Cargo.toml` `[lints]`, not scattered attributes — one source of truth for the whole workspace.
- Keep `build.rs` minimal and declare `cargo::rerun-if-changed` — otherwise it reruns on every build.

## Security sharp edges

- `unsafe`: set `unsafe_code = "forbid"` in app crates; where needed, isolate in a small module, document every block with a `// SAFETY:` comment (`clippy::undocumented_unsafe_blocks`) and test under Miri (`cargo +nightly miri test`).
- FFI and `std::mem::transmute`, `from_raw_parts`, `set_len`: each is undefined behavior if an invariant is wrong; prefer `bytemuck`/`zerocopy` for safe casts.
- Integer overflow wraps silently in release: use `checked_*`/`saturating_*` on untrusted arithmetic (sizes, offsets, money) or enable `overflow-checks = true` in release.
- `std::process::Command`: pass arguments with `.arg()`, never build a shell string with `sh -c` — command injection.
- SQL: use bound parameters (`sqlx::query!`, Diesel); never `format!` into queries.
- Deserialization: cap input sizes and recursion; `serde` with `deny_unknown_fields` on external payloads.
- Secrets: wrap in `secrecy::SecretString`/`zeroize` so they are not logged via `Debug` and are wiped on drop.
- Supply chain: run `cargo audit` (RustSec) and `cargo deny check` (licenses, bans, advisories, duplicate versions) in CI; review new `build.rs`/proc-macro crates, they run code at build time.
- TLS: prefer `rustls`; never disable certificate verification (`danger_accept_invalid_certs`).

## Bootstrap

- Scaffold: `cargo new <name>` (binary) or `cargo new --lib <name>`; workspaces with `[workspace] resolver` set to the current default and members under `crates/`.
- Pin toolchain: `rust-toolchain.toml` with `channel` (check the current stable version on the web), `components = ["clippy", "rustfmt"]`, `profile = "minimal"`. Set `rust-version` (MSRV) in `Cargo.toml`.
- Strict config in `Cargo.toml`:

```toml
[lints.rust]
unsafe_code = "forbid"
missing_debug_implementations = "warn"
[lints.clippy]
all = { level = "deny", priority = -1 }
pedantic = { level = "warn", priority = -1 }
unwrap_used = "deny"
expect_used = "warn"
dbg_macro = "deny"
todo = "deny"
print_stdout = "warn"
undocumented_unsafe_blocks = "deny"
```

- Workspace members inherit with `[lints] workspace = true`.
- `.claude/settings.json` allow list: `Bash(cargo check *)`, `Bash(cargo clippy *)`, `Bash(cargo test *)`, `Bash(cargo nextest *)`, `Bash(cargo fmt *)`, `Bash(cargo build *)`, `Bash(cargo tree *)`, `Bash(cargo audit *)`, `Bash(cargo deny *)`, `Bash(rustfmt *)`, plus twins `PowerShell(cargo check *)`, `PowerShell(cargo clippy *)`, `PowerShell(cargo test *)`, `PowerShell(cargo nextest *)`, `PowerShell(cargo fmt *)`, `PowerShell(cargo build *)`, `PowerShell(cargo tree *)`, `PowerShell(cargo audit *)`, `PowerShell(cargo deny *)`, `PowerShell(rustfmt *)`.
- `.gitignore`: `/target/`, `**/*.rs.bk`, `*.pdb`, `.cargo/config.toml` (only if it holds machine-local paths).

Sources: The Rust Performance Book (N. Nethercote, MIT/Apache-2.0), Rust API Guidelines (MIT/Apache-2.0), Clippy documentation (MIT/Apache-2.0), RustSec, cargo-deny docs; adapted with credit.
