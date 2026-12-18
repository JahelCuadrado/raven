---
name: stack-go
description: Go (services, CLIs, libraries) rules and checks. Use when writing, reviewing or configuring Go code (.go, go.mod, go.sum, go.work, .golangci.yml).
---

# Stack: Go

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Fields are split on `|`, so regexes and commands must not contain it.

```bash
VERIFY_CHECKS+=(
  "build|.|\.go$|go build ./..."
  "golangci-lint|.|\.go$|golangci-lint run --new-from-rev=HEAD ./..."
  "go test|.|\.go$|go test ./..."
)
FORMAT_RULES+=(
  "go|gofmt -w {file}"
)
VERIFY_EXTRA_PATH+=("$HOME/go/bin")
VERIFY_RUNTIME_VERSION_FILE="go.mod"
```

Go analyzes whole packages, so checks run on `./...`; the build and test caches make unchanged packages instant. `--new-from-rev=HEAD` reports only issues in uncommitted changes. If `goimports`/`gofumpt` is configured as a golangci formatter, use `golangci-lint fmt {file}` as the format command.

## Worktree dependencies

- Nothing to link: the module cache (`GOMODCACHE`, default `$(go env GOPATH)/pkg/mod`) and the build cache (`GOCACHE`) are already shared by every checkout of the same user.
- Run `go mod download` only if the worktree changed `go.mod`; keep `go.sum` committed and authoritative.
- If the repo vendors (`vendor/` committed), the worktree already has it; never symlink `vendor/`.
- `go.work` is per checkout and usually not committed; do not copy a local `go.work` into a worktree by accident.

## Rules by impact

### CRITICAL

- Every goroutine has a guaranteed exit (context cancellation, closed channel, `errgroup`) — leaked goroutines grow memory until the process dies.
- `context.Context` is the first parameter of every blocking or I/O function and is honored (`select` on `ctx.Done()`, passed to DB/HTTP calls) — otherwise cancellations and deadlines do nothing.
- `http.Client` and `http.Server` need timeouts: the default client has none; servers need `ReadHeaderTimeout` (Slowloris), `ReadTimeout`, `WriteTimeout`, `IdleTimeout`.
- Reuse one `http.Client` and one `*sql.DB` per process; always `defer resp.Body.Close()` (and drain it) and `rows.Close()` + check `rows.Err()` — otherwise connections are not reused and leak.
- No N+1: batch queries (`= ANY($1)`, joins); configure the pool (`SetMaxOpenConns`, `SetMaxIdleConns`, `SetConnMaxLifetime`).
- Errors: wrap with `fmt.Errorf("doing x: %w", err)`, inspect with `errors.Is`/`errors.As`, never compare error strings; handle or return every error (no `_ =` on errors without a comment).
- Run tests with `-race` in CI — data races are undefined behavior and rarely show up otherwise.

### HIGH

- Preallocate when the size is known: `make([]T, 0, n)`, `make(map[K]V, n)` — avoids repeated growth and copying.
- Build strings with `strings.Builder` (with `Grow`) or `bytes.Buffer`; avoid `+` in loops and `fmt.Sprintf` in hot paths (`strconv` is far cheaper).
- Avoid allocations in hot paths: pass large structs by pointer, reuse buffers (`sync.Pool` for short-lived hot objects), avoid `interface{}`/`any` boxing and reflection; check with `go test -bench . -benchmem` and `-gcflags=-m` for escapes.
- JSON is reflection-based and slow: decode with `json.NewDecoder` on streams, decode into concrete structs, consider code-generated or `encoding/json/v2` where available for hot endpoints.
- Use profile-guided optimization for services: commit a representative CPU profile as `default.pgo` in the main package — typically several percent faster with no code change.
- Fast startup: no heavy work in `init()` or package-level vars; construct dependencies explicitly in `main` and pass them down.
- Concurrency limits: bound fan-out with `errgroup.SetLimit` or a semaphore — unbounded goroutines per request overload downstreams.
- Never copy values containing a `sync.Mutex` (use pointers); keep the mutex next to the fields it guards and the critical section short.
- Accept interfaces, return concrete types; define small interfaces where they are consumed — keeps packages decoupled and mockable.
- Use `log/slog` with structured attributes; never `log.Fatal` outside `main` (skips deferred cleanup).

### MEDIUM

- Package names are short, lower-case, no `util`/`common`; avoid stutter (`user.User` ok, `user.UserService` not).
- Zero values should be useful; constructors only when invariants require them.
- Prefer `for range n`, `slices`/`maps` packages and `min`/`max` built-ins over hand-written loops.
- Use typed constants (`type Status int` + `const` block, or string types) instead of magic values; generate `String()` with `stringer`.
- Table-driven tests with `t.Run` and `t.Parallel()` where safe; `testing/synctest` for time-dependent concurrency tests.
- Keep `main` thin: parse config, wire, run; business logic in `internal/` packages.
- Respect container CPU limits: recent Go sets `GOMAXPROCS` from cgroup limits; do not hardcode it.

## Security sharp edges

- `os/exec` with `sh -c` and interpolated input — call the binary directly with separate arguments.
- `text/template` for HTML — use `html/template` (contextual escaping); never convert input to `template.HTML`.
- Path traversal: `filepath.Join(base, input)` does not confine — use `os.Root` / `os.OpenInRoot` (or `filepath.IsLocal` checks).
- `math/rand` for tokens — use `crypto/rand` (`rand.Text`, `rand.Read`); compare secrets with `subtle.ConstantTimeCompare`.
- `tls.Config{InsecureSkipVerify: true}` — never in production code; set `MinVersion`.
- SQL built with `fmt.Sprintf` — use placeholders (`$1`, `?`); allowlist identifiers.
- `unsafe` and `reflect` on external data — avoid; they bypass type safety.
- Decompression/`io.ReadAll` of untrusted input — wrap with `http.MaxBytesReader` / `io.LimitReader`.
- Run `govulncheck ./...` in CI (reports only vulnerabilities in code paths you actually call).

## Bootstrap

- Scaffold: `go mod init <module-path>`; layout `cmd/<app>/main.go`, `internal/...`. Check the current stable version on the web.
- Pin the toolchain in `go.mod` (`go` line = minimum language version, `toolchain` line = exact toolchain); the `go` command downloads it automatically.
- Tools: `go get -tool <module>` records them in `go.mod` (run with `go tool <name>`); install golangci-lint as a binary per its docs (not via `go tool`).
- `.golangci.yml` (v2 format): `version: "2"`, `linters.default: standard` plus `errorlint`, `bodyclose`, `noctx`, `gosec`, `revive`, `prealloc`, `perfsprint`, `contextcheck`, `sqlclosecheck`; `formatters.enable: [gofmt, goimports]`.
- `.claude/settings.json` allow list: `Bash(go *)`, `Bash(golangci-lint *)`, `Bash(govulncheck *)`, `Bash(gofmt *)`, and twins `PowerShell(go *)`, `PowerShell(golangci-lint *)`, `PowerShell(govulncheck *)`, `PowerShell(gofmt *)`.
- `.gitignore`: built binaries (`/bin/`, `/dist/`, `*.exe`), `*.test`, `*.out`, `coverage.*`, `go.work`, `go.work.sum` (unless the repo is a committed workspace).

Sources: go.dev/doc/effective_go, Go Code Review Comments, go.dev/doc/pgo, go.dev/doc/toolchain, golangci-lint docs, pkg.go.dev (os.Root, crypto/rand, net/http); own wording.
