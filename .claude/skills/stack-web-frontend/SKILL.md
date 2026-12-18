---
name: stack-web-frontend
description: Web frontend (React, Vite, Next.js, SPA/SSR) rules and checks. Use when writing, reviewing or configuring web frontend code (.ts, .tsx, .js, .jsx, .css, .html, vite.config.*, next.config.*, tsconfig.json, package.json, pnpm-workspace.yaml).
---

# Stack: web frontend

For any UI work (layout, components, styling, states) also load the `ui-design` skill.

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`. Fields are split on `|`, so regexes and commands must not contain it.

```bash
VERIFY_CHECKS+=(
  # Vite templates use project references: plain `tsc --noEmit` checks nothing there. Next.js: use `tsc --noEmit`.
  "typecheck|src tests|\.tsx?$|node_modules/.bin/tsc -b"
  "eslint|src tests|\.[cm]?[jt]sx?$|node_modules/.bin/eslint --max-warnings 0 {files}"
  "vitest related|src tests|\.[cm]?[jt]sx?$|node_modules/.bin/vitest related --run --passWithNoTests {files}"
)
FORMAT_RULES+=(
  "ts tsx js jsx mjs cjs css json html md|node_modules/.bin/prettier --write --log-level warn {file}"
)
VERIFY_RUNTIME_VERSION_FILE=".nvmrc"
```

Bundle budget (after `build`, not in the Stop hook): `pnpm check:size`.

## Worktree dependencies

- Default: `ln -s <main-repo>/node_modules <worktree>/node_modules` (and the same per workspace package in a monorepo).
- If the task changes `package.json` or the lockfile, do not symlink (it would mutate the main repo): run `pnpm install --frozen-lockfile --offline` instead; the pnpm store hard-links, so it takes seconds.
- Vite's dep pre-bundle cache lives in `node_modules/.vite`: with a shared symlink, run one dev server at a time or set `cacheDir` to a worktree-local folder.
- Build output (`dist/`, `.next/`) and `*.tsbuildinfo` stay per worktree; never symlink them.

## Rules by impact

### CRITICAL

- No request waterfalls: start independent fetches together (`Promise.all`), start promises early and await late — each serial await adds a full round trip.
- Fetch in route loaders / Server Components, not in `useEffect` chains — effects fetch after render and after the JS bundle, the worst possible moment.
- Wrap slow data in `<Suspense>` boundaries to stream — the shell renders while slow parts load.
- Import modules directly, never through barrel `index.ts` files — barrels load hundreds of modules in dev and defeat tree-shaking.
- Lazy-load by route and by feature (`React.lazy`, `import()`, `next/dynamic`) — the initial bundle only holds what the first screen needs.
- Load analytics, chat widgets and other third parties after hydration or on interaction — they compete with your own code for the main thread.
- Never raise the bundle budget to pass `check:size`; make room (lazy, split, lighter alias such as `date-fns` over `moment`) and measure real speed (Lighthouse, Web Vitals) before and after.

### HIGH

- Derive state during render; do not mirror props/state into state via `useEffect` — it causes an extra render and stale frames.
- Put interaction logic in event handlers, not effects reacting to state flags — effects run late and re-run on unrelated changes.
- Never define components inside components — every render creates a new type and remounts the subtree, losing state.
- Subscribe to the smallest slice (derived booleans, selectors) — reading a whole store/context re-renders on every unrelated change.
- Split contexts by update frequency; keep context values referentially stable — a new object per render re-renders all consumers.
- If the React Compiler is enabled, do not add manual `useMemo`/`useCallback` noise; without it, memoize only measured hot paths.
- Use `startTransition` / `useDeferredValue` for non-urgent updates (filters, search results) — typing stays responsive.
- RSC: pass only the fields the client needs to Client Components — every prop is serialized into the HTML payload.
- RSC/SSR: no module-level mutable state for request data — modules are shared across concurrent requests (data leaks between users).
- Dedupe per-request server reads with `React.cache()`; cache cross-request data explicitly (Next.js `use cache` + `cacheLife`/`cacheTag` with `cacheComponents`).
- Authenticate and authorize inside every Server Action / route handler — they are public HTTP endpoints, whatever the UI shows.
- Images: explicit `width`/`height` (or aspect-ratio), `loading="lazy"` below the fold, `fetchpriority="high"` only on the LCP image, modern formats (AVIF/WebP) — prevents layout shift and wasted bandwidth.
- Fonts: self-host, subset, preload only the critical face, `font-display: swap` (or `next/font`) — avoids invisible text and extra origins.
- Virtualize long lists, or use `content-visibility: auto` — thousands of DOM nodes kill scroll and memory.
- Strict types: no `any`, no non-null `!`, no `as` casts except at validated boundaries; parse external data (API, storage, URL) with a schema.

### MEDIUM

- Ternary over `&&` for conditional JSX — `0 && <X/>` renders `0`.
- Stable, data-derived `key`s, never array indexes for reorderable lists — index keys corrupt state on reorder.
- Use refs for transient high-frequency values (pointer position, timers) — state there re-renders every frame.
- Passive listeners for scroll/touch; dedupe global listeners — non-passive listeners block scrolling.
- Animate only `transform` and `opacity`; never `transition: all` — other properties trigger layout or paint.
- Batch DOM reads and writes; let CSS do layout instead of measuring in JS — avoids forced synchronous layout.
- Version and minimize `localStorage` data; read it once and cache it — storage access is synchronous and blocks the main thread.
- Move long CPU tasks (parsing, diffing, image work) to a Web Worker — keeps INP low.
- Prefer plain CSS / CSS modules over Sass in Vite; import SVGs as URLs, not as components, unless they must be styled — faster builds, smaller JS.
- In Vite, write explicit import extensions and use `"moduleResolution": "bundler"` — fewer filesystem probes in dev.
- Semantics first: `<button>` for actions, `<a>` for navigation, a `<label>` for every control, visible `:focus-visible` ring, never disable zoom, honor `prefers-reduced-motion`.

## Security sharp edges

- `dangerouslySetInnerHTML`, `innerHTML`, `insertAdjacentHTML` — only with a sanitizer (DOMPurify) or the Trusted Types API; prefer rendering text.
- `href`/`src` from user data — allowlist `https:`/`mailto:` schemes; `javascript:` URLs execute.
- `target="_blank"` to external sites — add `rel="noopener noreferrer"`.
- Env vars: anything prefixed `VITE_` / `NEXT_PUBLIC_` ships to the browser; never put secrets there.
- `postMessage` — always check `event.origin` and pass an explicit `targetOrigin`, never `"*"`.
- Tokens in `localStorage` are readable by any XSS; prefer `HttpOnly; Secure; SameSite` cookies set by the server.
- Server Actions / route handlers — validate input with a schema and check authorization; never trust client-sent IDs or roles.
- Add a Content-Security-Policy (nonces for inline scripts in SSR) and avoid `eval`/`new Function`.

## Bootstrap

- Scaffold: `pnpm create vite@latest` (template `react-ts`) or `pnpm create next-app@latest`. Check the current stable version on the web.
- Package manager: pnpm. Pin it with the `packageManager` field in `package.json`; pin Node in `.nvmrc` (and `engines.node`).
- Supply chain, in `pnpm-workspace.yaml` (check the pnpm settings docs for current names):
  ```yaml
  minimumReleaseAge: 1440   # minutes; refuse versions published less than 1 day ago
  trustPolicy: no-downgrade # fail if a package's trust evidence drops
  allowBuilds:              # only reviewed packages may run install scripts
    esbuild: true
  ```
  When a fresh release is blocked, pin the newest version published ≥ 1 day ago; do not add `minimumReleaseAgeExclude` entries.
- tsconfig: `strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `noImplicitOverride`, `noFallthroughCasesInSwitch`, `verbatimModuleSyntax`, `moduleResolution: "bundler"`.
- ESLint flat config: `typescript-eslint` `strictTypeChecked` + `stylisticTypeChecked`, `eslint-plugin-react-hooks` (recommended), `eslint-plugin-jsx-a11y`. TypeScript 7's native `tsc` has no stable programmatic API yet: if type-aware lint breaks, keep a TypeScript 6 alias for `typescript-eslint`.
- Prettier for formatting; Vitest + Testing Library for tests (Playwright for e2e).
- Bundle budget (Vite SPAs): copy `.claude/skills/stack-web-frontend/scripts/check-bundle-size.mjs` to `scripts/` and add `"check:size": "node scripts/check-bundle-size.mjs"` and append ` && pnpm check:size` to the `build` script. Flags: `--dist`, `--initial-kib`, `--lazy-kib` (default 150 KiB gzip each). Next.js has no `dist/index.html`: use its build output and `@next/bundle-analyzer` instead.
- `.claude/settings.json` allow list: `Bash(pnpm *)`, `Bash(pnpm exec *)`, `Bash(node *)`, `Bash(npx tsc *)`, `Bash(node_modules/.bin/*)`, and the twins `PowerShell(pnpm *)`, `PowerShell(pnpm exec *)`, `PowerShell(node *)`, `PowerShell(npx tsc *)`, `PowerShell(node_modules/.bin/*)`.
- `.gitignore`: `node_modules/`, `dist/`, `.next/`, `out/`, `coverage/`, `*.tsbuildinfo`, `.vite/`, `.eslintcache`, `playwright-report/`, `test-results/`.

Sources: rule set adapted from vercel-labs/agent-skills `react-best-practices` (MIT, © Vercel); own wording from vercel-labs/web-interface-guidelines, react.dev, vite.dev/guide/performance, nextjs.org (Cache Components), pnpm.io/settings.
