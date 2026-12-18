---
name: stack-node-backend
description: Node.js/TypeScript backend (HTTP APIs, workers, CLIs) rules and checks. Use when writing, reviewing or configuring Node server code (.ts, .mts, .js, .mjs, package.json, tsconfig.json, pnpm-workspace.yaml, .nvmrc).
---

# Stack: Node.js backend

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Fields are split on `|`, so regexes and commands must not contain it.

```bash
VERIFY_CHECKS+=(
  "typecheck|src tests|\.[cm]?tsx?$|node_modules/.bin/tsc --noEmit"
  "eslint|src tests|\.[cm]?[jt]s$|node_modules/.bin/eslint --max-warnings 0 {files}"
  "vitest related|src tests|\.[cm]?[jt]s$|node_modules/.bin/vitest related --run --passWithNoTests {files}"
)
FORMAT_RULES+=(
  "ts mts cts js mjs cjs json md yaml yml|node_modules/.bin/prettier --write --log-level warn {file}"
)
VERIFY_RUNTIME_VERSION_FILE=".nvmrc"
```

With project references use `tsc -b` instead of `tsc --noEmit`. Using `node --test` instead of Vitest: `"node test|src tests|\.[cm]?[jt]s$|node --test"`.

## Worktree dependencies

- Default: `ln -s <main-repo>/node_modules <worktree>/node_modules` (and per workspace package in a monorepo).
- If the task changes `package.json` or the lockfile, do not symlink: run `pnpm install --frozen-lockfile --offline` (store hard links, seconds).
- Native addons (`better-sqlite3`, `sharp`, `bcrypt`) are built for one Node ABI: the worktree must use the same Node version as the main repo (`.nvmrc`).
- Never share `dist/`, `*.tsbuildinfo` or local DB files (`*.sqlite`) between worktrees.

## Rules by impact

### CRITICAL

- Never block the event loop: no `*Sync` fs/crypto/zlib, no large `JSON.parse`/`JSON.stringify`, no CPU loops in request paths — one slow request stalls every concurrent request. Offload CPU work to `worker_threads` (a pool, e.g. Piscina).
- No N+1 queries: batch with `WHERE id = ANY($1)` / `IN`, joins, or a DataLoader per request — a list endpoint must issue a constant number of queries.
- Run independent I/O concurrently (`Promise.all`, `Promise.allSettled` when partial failure is fine) — serial awaits add latency linearly.
- One shared, bounded DB pool per process, created at startup; never a connection per request — connection setup costs more than most queries.
- Every outbound call has a deadline: `fetch(url, { signal: AbortSignal.timeout(ms) })`, DB statement timeouts — without them a slow dependency exhausts sockets and memory.
- Validate every external input at the edge with a schema (Zod, Valibot, TypeBox) and derive the TS type from it — types alone do not exist at runtime.
- Never leave a promise floating: `await`, return, or `void` + explicit `.catch` — unhandled rejections crash the process (default `--unhandled-rejections=throw`).

### HIGH

- Stream large payloads (`stream/promises` `pipeline`, async iterators) instead of buffering — buffering whole files/bodies multiplies memory per request and ignores backpressure.
- Bound every in-memory cache (LRU with max size + TTL) — an unbounded `Map` keyed by user input is a memory leak and a DoS vector.
- Keep startup fast: lazy `import()` heavy modules used by rare routes, no network calls at import time, open pools in an explicit `start()` — matters for serverless cold starts and rolling deploys.
- Request-scoped data (user, trace ID) goes through parameters or `AsyncLocalStorage`, never module globals — globals leak across concurrent requests.
- Graceful shutdown: on `SIGTERM` stop accepting, drain in-flight requests, close pools, then exit — avoids dropped requests during deploys.
- Use a structured async logger (pino) and log objects, not interpolated strings; never `console.log` in hot paths — sync stdout writes block.
- Set body size limits and pagination caps on every endpoint — large bodies and unbounded result sets are both a perf and a DoS problem.
- Reuse HTTP connections: global `fetch` (undici) pools by default; do not create a new `Agent`/client per request.
- Return early with proper status codes; map errors once in a central handler and never send stack traces or driver messages to clients.
- Strict types: no `any`, no `!`, no `as` except right after schema validation; enable `noUncheckedIndexedAccess` — array/record access can be `undefined`.

### MEDIUM

- ESM only (`"type": "module"`), with `node:` prefixed built-in imports — one module system, no dual-package hazards.
- When running `.ts` directly with Node type stripping, keep `erasableSyntaxOnly` and `verbatimModuleSyntax` on: no `enum`, `namespace` with values or parameter properties; use `as const` objects.
- Prefer native APIs over dependencies: `fetch`, `node:test`, `util.parseArgs`, `util.styleText`, `crypto.randomUUID`, `structuredClone`, `fs.glob`.
- Use `Map`/`Set` for keyed lookups in loops, not arrays + `find` — O(1) vs O(n) per lookup.
- Precompile hot regexes and schemas at module level, not per request.
- Prefer `Promise.withResolvers`, `AbortController` and `EventEmitter.once` over ad-hoc flags for coordination; always remove listeners you add.
- Measure before optimizing: `node --cpu-prof`, `--heap-prof`, `clinic`/`0x`, `autocannon` for load.

## Security sharp edges

- `child_process.exec` / `spawn(..., { shell: true })` with user data — use `execFile`/`spawn` with an argument array and no shell.
- `eval`, `new Function`, `vm` — `vm` is not a sandbox; never run untrusted code in-process.
- SQL built with template strings — use parameterized queries or a query builder/ORM placeholders; also for `ORDER BY` columns use an allowlist.
- Prototype pollution: never deep-merge untrusted JSON into objects; reject `__proto__`/`constructor`/`prototype` keys; use `Map` or `Object.create(null)` for dictionaries.
- Path traversal: `path.join(root, input)` is not safe — resolve, then check the result starts with `root + path.sep` (and `fs.realpath` for symlinks).
- SSRF: fetching user-provided URLs — allowlist hosts/schemes, block private and link-local ranges after DNS resolution.
- Tokens and IDs: `crypto.randomBytes`/`randomUUID`, never `Math.random`; compare secrets with `crypto.timingSafeEqual`.
- JWT: verify with an explicit `algorithms` list and expected `iss`/`aud`; never `decode` as a substitute for `verify`.
- Regex on user input with nested quantifiers can ReDoS; bound input length or use linear-time patterns.
- CORS: never reflect any origin with `credentials: true`; set security headers (helmet or equivalent) and cookie flags `HttpOnly; Secure; SameSite`.
- Consider Node's permission model (`--permission` with `--allow-fs-read`/`--allow-fs-write`) for scripts that handle untrusted files.

## Bootstrap

- Scaffold: `pnpm init`, then the framework's own CLI if one is used (Fastify, Hono, NestJS — check the current stable version on the web).
- Package manager: pnpm; pin it with `packageManager` in `package.json`; pin Node (current LTS) in `.nvmrc` and `engines.node`.
- Supply chain, in `pnpm-workspace.yaml` (check the pnpm settings docs for current names):
  ```yaml
  minimumReleaseAge: 1440   # minutes; refuse versions published less than 1 day ago
  trustPolicy: no-downgrade
  allowBuilds:              # only reviewed packages may run install scripts
    better-sqlite3: true
  ```
  When a fresh release is blocked, pin the newest version published ≥ 1 day ago instead of adding `minimumReleaseAgeExclude`.
- tsconfig: `strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `noImplicitOverride`, `noPropertyAccessFromIndexSignature`, `module`/`moduleResolution: "nodenext"`, `verbatimModuleSyntax`, `erasableSyntaxOnly`; `target` matching the pinned Node.
- ESLint flat config with `typescript-eslint` `strictTypeChecked` (enables `no-floating-promises`, `no-misused-promises`); Prettier; Vitest or `node:test`.
- `.claude/settings.json` allow list: `Bash(pnpm *)`, `Bash(pnpm exec *)`, `Bash(node *)`, `Bash(node_modules/.bin/*)`, and twins `PowerShell(pnpm *)`, `PowerShell(pnpm exec *)`, `PowerShell(node *)`, `PowerShell(node_modules/.bin/*)`.
- `.gitignore`: `node_modules/`, `dist/`, `coverage/`, `*.tsbuildinfo`, `.eslintcache`, `*.log`, local DB files (`*.sqlite`, `*.db`).

Sources: nodejs.org docs (TypeScript type stripping, "Don't block the event loop", permissions), pnpm.io/settings, typescript-eslint docs, OWASP Node.js cheat sheet; own wording.
