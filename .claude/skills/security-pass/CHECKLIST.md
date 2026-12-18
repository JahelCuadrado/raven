# Security pass checklist

Walk only the sections the ranked files touch. Each item is a lead, not a
finding: it still has to pass the verification in SKILL.md step 5.
OWASP Top 10:2025 ids in brackets.

## Insecure defaults [A02]

Ask what the code does when configuration is **absent, empty, zero or null**.

- Fail-open switches: a security flag whose fallback disables the control
  (`getenv("REQUIRE_AUTH", "false")`, `VERIFY_SSL ?? false`). Read the
  default value, not the flag name.
- Fallback secrets: `env.get("SECRET_KEY") or "dev-secret"`, a hardcoded JWT
  or session key used when the variable is missing. Safe: crash at startup
  when it is missing.
- Debug in production: debug mode, verbose errors, stack traces, admin or
  dev routes, GraphQL introspection, source maps enabled by default.
- Permissive access: CORS `*` or reflected `Origin` **with credentials**,
  public bucket ACLs, world-writable files (`0o666`/`0o777`), binding admin
  services to `0.0.0.0`, wildcard IAM policies.
- Default credentials: seeded `admin/admin`, sample users or API keys shipped
  in migrations or fixtures that run in production.
- Magic values: `timeout=0`, `max_attempts=0`, empty allowlist, `""` key that
  mean "unlimited" or "skip check".
- TLS/verification disabled: `verify=False`, `rejectUnauthorized: false`,
  `InsecureSkipVerify: true`, custom trust-all managers.
- Distinguish: configurable (insecure only if it runs with the fallback,
  check deploy manifests) vs unconditional (insecure as written).

## Secrets [A04]

- New hardcoded keys, tokens, passwords, private keys, connection strings in
  code, config, tests that ship, Dockerfiles, CI files, or frontend bundles.
- Secrets sent to the client (`NEXT_PUBLIC_*`, `VITE_*`, embedded in mobile
  app), returned in API responses, or put in URLs (end up in logs/referrers).
- `.env` or key files newly tracked; `.gitignore` entries removed.
- A committed secret is compromised even if removed later: fix is rotate,
  then remove.

## Authentication [A07]

- New endpoints/handlers missing the auth middleware or decorator the rest
  of the router uses; auth applied after the handler runs.
- Token handling: JWT `alg` taken from the token, `none` accepted, signature
  not verified (`decode` instead of `verify`), missing `exp`/`aud`/`iss`
  checks, symmetric/asymmetric key confusion.
- Sessions: not rotated on login/privilege change, not invalidated on logout
  or password change, cookies missing `HttpOnly`/`Secure`/`SameSite`.
- Passwords: stored with fast hashes (MD5/SHA-*) or unsalted; compare with
  `==` on secrets/MACs instead of constant-time compare.
- Reset/verification flows: guessable or non-expiring tokens, tokens reused,
  account enumeration that enables a concrete attack.
- State-changing cookie-authenticated requests without CSRF protection.

## Authorization [A01]

- IDOR: object fetched by client-supplied id without checking owner/tenant
  against the session (`findById(req.params.id)`).
- Missing function-level check: admin/role-only action reachable by any
  authenticated user; check done only in the UI.
- Mass assignment: request body bound directly to a model, letting users set
  `role`, `isAdmin`, `ownerId`, `price`.
- Check-then-use on a different object (checks `a`, mutates `b`); filtering
  applied on list endpoints but not on get/update/delete.
- Multi-tenant queries that drop the tenant scope.

## Injection [A05]

- SQL/NoSQL: string concatenation or interpolation into queries, raw query
  helpers, ORM `raw`/`extra`/`$where`, operator injection (`{"$gt": ""}`),
  dynamic `ORDER BY`/column names without allowlist.
- Command: shell=true, `exec`/`system`/backticks with user data, argument
  injection (user value starting with `-`), unquoted interpolation in shell.
- Path traversal: user input in file paths without canonicalize + prefix
  check; archive extraction (zip slip); user-chosen upload filenames.
- Template injection: user input used as the template source, not as data.
- XSS: escape hatches (see SKILL.md exclusions), `innerHTML`, `document.write`,
  user-controlled `href`/`src` with `javascript:`, unsafe Markdown rendering,
  wrong-context escaping (HTML-escaped value placed in JS or URL).
- Code eval: `eval`, `Function`, `exec`, dynamic import/require of user input.
- Others: LDAP, XPath, header/CRLF injection into responses, XXE (external
  entities enabled in XML parsers), regex built from user input used for
  authorization.

## SSRF [A01]

- Server fetches a user-supplied URL where the user controls host or scheme:
  webhooks, URL previews, image/PDF fetchers, import-from-URL.
- Safe pattern: allowlist of hosts, resolve and reject private/link-local/
  metadata ranges (`169.254.169.254`, `127.0.0.0/8`, `10/8`, `::1`...),
  re-check after redirects, block non-HTTP schemes (`file:`, `gopher:`).

## Deserialization and integrity [A08]

- Untrusted data into native deserializers: Python `pickle`/`yaml.load`
  (non-safe loader), Java `ObjectInputStream`, PHP `unserialize`, .NET
  `BinaryFormatter`, Ruby `Marshal.load`/`YAML.load`.
- Signed data whose signature is not verified before use; webhook payloads
  without signature check; auto-update without signature check.

## Crypto [A04]

- Broken or wrong primitives: MD5/SHA-1 for security, DES/RC4, ECB mode,
  static or reused IV/nonce, unauthenticated encryption where integrity
  matters.
- Non-cryptographic randomness for tokens, ids, OTPs, salts
  (`Math.random`, `random`, `rand`).
- Hand-rolled crypto or algorithm selected from untrusted input.
- Keys derived from passwords without a KDF (Argon2id, scrypt, bcrypt,
  PBKDF2 with high iterations).

## Dependencies and supply chain [A03]

Out of scope: CVEs in existing versions (CI owns that). In scope, for
dependencies **added or changed** by the diff:

- Typosquatting / lookalike names, scope confusion (`@org/pkg` vs `pkg`),
  very new packages, single unknown maintainer, low usage for a critical role.
- Manifest changed without the lockfile (or lockfile changed without the
  manifest); lockfile resolving to an unexpected registry or a git/tarball URL.
- New install scripts (`postinstall`, `preinstall`, build hooks) in added
  packages.
- Unpinned versions in production (`*`, `latest`, wide ranges); unpinned CI
  actions on third-party repos (prefer a commit SHA).
- Release-age gate removed or lowered (pnpm `minimumReleaseAge`, Yarn
  `npmMinimalAgeGate`, Bun `minimumReleaseAge`, npm `min-release-age`, uv
  `exclude-newer`). Units differ by tool; check before judging.
- CI: `pull_request_target` or `workflow_run` checking out untrusted code with
  secrets; `${{ github.event.* }}` interpolated into `run:`; broad
  `permissions:`.

## Logging and sensitive data [A09]

- Secrets, passwords, tokens, full auth headers, session cookies, card data
  or PII written to logs, analytics, crash reports or error trackers.
- Sensitive data cached or stored in client-readable storage
  (`localStorage`, shared prefs) when it grants access.

## Error handling and leakage [A10]

- Stack traces, SQL errors, internal paths or versions returned to clients.
- Fail-open error handling: `catch` that returns success/allows access, auth
  check that passes on exception or timeout.
- Different responses that leak existence of accounts or objects where that
  enables a concrete attack.

## Dangerous APIs (fallback)

Use only when the active stack skill has no "Security sharp edges" section.

| Area | Watch for |
| --- | --- |
| JS/TS | `eval`, `new Function`, `child_process.exec` with interpolation, `innerHTML`/`dangerouslySetInnerHTML`, `==` on secrets, `Math.random` for tokens, `Object.assign`/spread of request body into models, `JSON.parse` result trusted as typed |
| Python | `pickle`, `yaml.load`, `eval`/`exec`, `subprocess(..., shell=True)`, `os.system`, f-strings in SQL, `tempfile.mktemp`, `random` for secrets, `requests(..., verify=False)`, Jinja `\|safe` |
| Java/Kotlin | `ObjectInputStream`, `Runtime.exec` with concatenation, `Statement` instead of `PreparedStatement`, XML parsers with external entities, `==` on strings, swallowed exceptions in auth |
| Go | `fmt.Sprintf` into SQL, `exec.Command("sh", "-c", ...)`, `InsecureSkipVerify`, `math/rand` for secrets, `filepath.Join` without prefix check, `text/template` for HTML |
| PHP | `unserialize`, `extract`, `==` type juggling on hashes/tokens, `include` with user input, `shell_exec`, `preg_replace` `/e` |
| Ruby | `Marshal.load`, `YAML.load`, `send`/`public_send` with user method names, `html_safe`, backticks/`system` with interpolation |
| C/C++ | `strcpy`/`sprintf`/`gets`, format string from user input, unchecked integer arithmetic on sizes, `system` |
| Rust | `unsafe` blocks handling untrusted data, `Command` via shell, integer overflow in release builds on sizes |
| Swift/mobile | disabled ATS, trust-all `URLSession` delegates, secrets in bundle/plist, exported components/deep links without validation, WebView JS bridges |
| Shell | unquoted `$var`, `eval`, `curl \| sh` |
