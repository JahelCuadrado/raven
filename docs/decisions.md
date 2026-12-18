# Design decisions

One entry per decision: what was decided, why, and what was rejected.
Do not re-propose a rejected alternative unless the "why" no longer holds.
Newest first.

<!-- Example:
## Data and network

- **Local-first: no speculative network calls.** Network only on first load or
  an explicit user action. Why: <measured reason>. Rejected: background refresh.
-->

## Template (APT)

- **ui-design stays; Anthropic's frontend-design is not adopted.** Blind A/B
  (2026-12-15, one clean `claude -p` run each, same landing-page prompt): the user
  slightly preferred frontend-design's page but saw no clear gain; it invented
  prices, address and phone and had a low-contrast notice, while ui-design left
  marked placeholders. frontend-design cost about half (0.64 $ vs 1.31 $). Why:
  no measured gain, worse on honesty and accessibility. Rejected: replacing
  ui-design; merging its ideas (its AI-tells list is already covered by
  `ANTI-PATTERNS.md`). Revisit only with several runs per skill.
- **CLAUDE.md keeps only rules that change behavior.** Generic good practice the
  model already follows, and rules already enforced by hooks, linters or skills,
  are left out. Before adding a rule, check that it changes something; stay
  under ~130 lines and never rewrap lines just to lower the count (2026-12-15:
  the old ~100 target could only be met by dropping useful rules). Why:
  instruction-following drops as instructions pile up (IFScale 2025; Claude Code docs: under 200 lines, emphasis makes rules
  over-apply). Rejected: exhaustive guardrail lists; caveman mode by default.
- **Pending user tests live in seguimiento.md and are confirmed in chat; no pane.**
  Each test names its reason (device, visual/UX judgment, account/real data, >2x
  agent cost); otherwise the agent tests it. Why: in ~90 commits no test was ever
  confirmed through the APT pane, it did not refresh reliably and it listed tests
  the agent could do. Rejected: apt-tracking pane, VS Code extension, apt-status
  status line.
- **Coupled files are enforced by a Stop hook, not only by the map.**
  `scripts/claude-coupled-files-on-stop.sh` reads `COUPLED_FILES` rules
  ("changed globs|files to review|why") from `scripts/claude-hooks.conf.sh` and asks
  once to review dependents that did not change, including commits made during the
  turn. Why: the folder maps rely on the agent remembering; a removed feature stayed
  described in the README and a prompt. Rejected: map entries alone; Graphify (maps
  code for exploration, checks nothing at the end of a turn, adds Python and its own
  hook).
- **Testing budget: preflight, one retry, hand off by cost.** Device/simulator/
  external-service tests start with a ~10 s availability check; environment
  failures get at most one retry; a test goes to the user if it needs a device by
  hand, visual/UX judgment, or would take the agent more than twice the user's
  time. `scripts/quiet.sh` kills commands after 10 min by default. Why: in a real
  project the agent spent about an hour and many tokens retrying unreachable devices
  for tests the user does in 15 minutes. Rejected: automate everything regardless
  of cost; only device/judgment as the hand-off criterion.
- **Tracking file holds only what is pending.** `seguimiento/seguimiento.md` fits one screen;
  confirmed tests move to `seguimiento/probado.md`; accepted limitations to this file; history
  is `git log`. Why: the old all-in-one file grew with done items and the user
  stopped reading it. Rejected: no history file at all; one shorter file that
  regrows between batches.

- **Ideas from external skills are reimplemented, not installed.** Why: no
  third-party workflows conflicting with ours; licenses respected (MIT/Apache
  adapted with credit; share-alike or unknown license: ideas only). Rejected:
  installing Superpowers, UI UX Pro Max, TypeUI and similar.
- **No automatic merge of rama-pruebas into the version branch.** Only on
  explicit user request. Why: the user tests first. Rejected: merge after green checks.
- **The handoff skill stays unmodified.** `scripts/claude-context-size-on-stop.sh`
  redirects its output to `seguimiento/seguimiento.md` and the backlogs. Why: keeps upstream
  sync via `skills-lock.json`. Rejected: editing handoff; separate hook instructions.
- **Semgrep runs in CI, not in the Stop hook.** Why: keeps each turn fast (a full
  scan is slow and needs network). Rejected: Semgrep in the verify hook.
- **Hook configuration lives in a separate data file** (`scripts/claude-hooks.conf.sh`).
  Why: template scripts can be updated without overwriting project config.
  Rejected: arrays at the top of each script.
- **Stack profiles are skills.** Why: only the description stays in context; the
  body loads on demand. Rejected: files read from CLAUDE.md; pasting into CLAUDE.md.

## Accepted limitations

What was deliberately left as is, with why (moved here from the tracking file).

<!-- Example:
- **No offline export.** Export needs the server. Why: rare use, large effort.
-->
