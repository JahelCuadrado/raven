---
name: security-pass
description: Defensive security review of the changes since a base (default merge-base with the main branch). Ranks changed files by risk, traces untrusted input to dangerous sinks, applies a checklist plus the active stack's sharp edges, and reports only findings with a concrete exploit scenario. Use when the user asks for a security pass/review/audit of a diff, branch or PR, or when a change touches authentication, authorization, crypto, input parsing, file/OS/network access, deserialization, secrets, config or dependencies.
argument-hint: "[base-ref] (default: merge-base with the main branch)"
---

# Security pass

Find **exploitable** vulnerabilities introduced by a change. Not a general code
review, not a hardening wish list. A clean result is a valid result.

## 1. Pin the scope

- Base: the argument if given; else `git merge-base HEAD <main-branch>` (main
  branch from `git symbolic-ref refs/remotes/origin/HEAD`, else `main`/`master`).
- Collect once: `git diff --name-only <base>...HEAD`, `git log --oneline
  <base>..HEAD`, `git diff <base>...HEAD`. Include uncommitted work
  (`git diff HEAD`) when the user is reviewing work in progress.
- Report only issues the diff **introduces or exposes**. Pre-existing issues go
  in one "out of scope" line at most, never in the table.

## 2. Rank by risk, review in that order

| Risk | Triggers in the changed code |
| --- | --- |
| High | authn/authz, sessions/tokens, crypto, input parsing/deserialization, shell/OS/file/network calls, templates/HTML output, removed validation or checks, secrets, security config |
| Medium | new public endpoints/handlers, business rules on money/roles/state, dependency or lockfile changes, CI workflows |
| Low | tests, docs, comments, pure UI layout, formatting |

Size never lowers risk: a two-line change to an auth check is High. A
"refactor" that touches a High area is High until shown otherwise. Removed
security code: read why it existed (`git log -S'<snippet>'`, `git blame <base>`).

## 3. Build context before judging

- Identify the project's existing security mechanisms (auth middleware, ORM,
  validators, escaping/templating, secrets loader, CSP) and compare the new
  code against them. Deviation from an established safe pattern is a lead.
- Read `CLAUDE.md` and `docs/decisions.md` for the trust model and accepted
  risks. Read nested `CLAUDE.md` files for the areas touched.
- **Stack rules:** read the "Security sharp edges" section of the active stack
  skill (`.claude/skills/stack-<id>/SKILL.md`; the id is named in `CLAUDE.md`
  Stack line). If there is none, use the fallback list in
  [CHECKLIST.md](CHECKLIST.md#dangerous-apis-fallback).

## 4. Trace sources to sinks

For each High/Medium file:

1. **Sources** (untrusted): request params/body/headers/cookies, URL/path
   segments, uploaded files and their names, webhook payloads, third-party API
   responses, message queues, DB fields written by other users, deep links/IPC.
   Env vars, CLI flags and repo config are trusted unless the project says
   otherwise.
2. **Sinks**: query builders, shell/exec, filesystem paths, HTTP clients (host
   or scheme), template/HTML rendering, deserializers, `eval`-like calls,
   redirects, auth decisions, logs, error responses.
3. Follow the value across function and file boundaries. Note every
   validation, encoding, or authorization check on the path and whether it is
   the right one for that sink (HTML escaping does not stop SQL injection).
4. A finding exists only if untrusted data reaches a sink **without** an
   effective control, or a control the change removed/weakened.

Then walk [CHECKLIST.md](CHECKLIST.md) for the categories the ranked files
touch: insecure defaults, secrets, authn/authz, injection, SSRF,
deserialization, crypto, supply chain, sensitive logging, error leakage.

## 5. Verify every candidate (false-positive filter)

Default each candidate to **refuted**; keep it only if every answer is yes:

1. Is the code reachable in production (not test-only, dead, or example code)?
2. Can an attacker realistically control the input? Name who and how.
3. Does the value reach the sink with no effective control along the path?
4. Is there a concrete impact (data read/write, auth bypass, code execution,
   secret exposure, privilege gain)?
5. Can you write the exploit as steps an attacker would perform?

Never report (hard exclusions, unless the user asks for them):

- DoS, resource exhaustion, rate limiting, memory/CPU/fd leaks, ReDoS.
- Missing hardening or best practice with no concrete exploit.
- Theoretical races/timing issues; crashes or null errors with no security
  impact.
- Outdated third-party versions with known CVEs (CI scanners own that; see
  [CI-SEMGREP.md](CI-SEMGREP.md)). New, suspicious dependencies are in scope.
- Test-only files; secrets merely present in local untracked files.
- Missing auth/validation in client-side code (the server is the boundary);
  SSRF or path traversal in browser code.
- XSS in auto-escaping frameworks (React, Vue, Angular, Jinja autoescape...)
  unless an escape hatch is used (`dangerouslySetInnerHTML`, `v-html`,
  `bypassSecurityTrust*`, `|safe`, `mark_safe`).
- Logging of URLs or non-sensitive data; log injection/spoofing.
- Low-impact web issues: open redirect, tabnabbing, XS-Leaks, prototype
  pollution, unless a concrete chain makes them High.
- User input in LLM prompts by itself.
- Attacks that require controlling env vars, CLI flags, or guessing UUIDs.
- SSRF that controls only the path, not host or scheme.

Large diff (many High files): one sub-agent per area finds candidates, one
verifier per candidate applies this section.

## 6. Rate

- **Severity** — High: directly exploitable RCE, auth bypass, data breach,
  secret exposure. Medium: real impact but needs specific preconditions.
  Low: report only when trivial to fix and clearly real.
- **Confidence** 1–10 that it is exploitable as described. Drop anything
  below 8.

## 7. Output

If nothing survives verification, reply exactly:
`Security pass: no findings (<N> files, base <short-sha>).`

Otherwise output only this table, ordered by severity, then the one-line scope:

| # | File:line | Severity | Conf. | Category | Exploit scenario | Fix |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `src/api/users.ts:42` | High | 9 | IDOR | Logged-in user changes `:id` in `GET /users/:id/invoices` and reads another tenant's invoices; handler never compares owner to session user. | Scope the query by `session.userId`; return 404 on mismatch. |

`Scope: <N> files, base <short-sha>; coverage gaps: <none | what was not traced>.`

Rules: scenario names attacker, input, path, and impact. Fix is the minimal
change, following the project's existing mechanism. No praise, no generic
advice, no findings outside the table. Do not edit code unless asked.

## Versus the built-in `/security-review`

The built-in command runs a generic prompt over the diff against `origin/HEAD`.
This skill adds a configurable base, risk ranking, an explicit checklist, the
project's stack sharp edges and decisions, and a stricter output. Both run
locally on demand; automated PR scanning belongs in CI
([CI-SEMGREP.md](CI-SEMGREP.md) or Anthropic's `claude-code-security-review`).

## Sources

Ideas distilled and reworded; no large verbatim copies.

- [anthropics/claude-code-security-review](https://github.com/anthropics/claude-code-security-review)
  and its `/security-review` command (MIT, (c) 2025 Anthropic): exclusions,
  precedents, severity/confidence scale, find-then-verify flow.
- [trailofbits/skills](https://github.com/trailofbits/skills) (CC BY-SA 4.0,
  ideas only): risk-first triage (`differential-review`), default-refuted
  verification (`insecure-defaults`, `fp-check`), dangerous defaults and
  language footguns (`sharp-edges`), dependency signals (`supply-chain-risk-auditor`).
- [OWASP Top 10:2025](https://top10.owasp.org/2025) (CC BY 3.0): checklist
  categories. [ASVS](https://github.com/OWASP/ASVS), [Cheat Sheets](https://cheatsheetseries.owasp.org/)
  (CC BY-SA 4.0, ideas only): authz, session, SSRF, logging items.
- [Semgrep sample CI configs](https://docs.semgrep.dev/semgrep-ci/sample-ci-configs): CI-SEMGREP.md.
