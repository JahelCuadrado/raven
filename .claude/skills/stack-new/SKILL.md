---
name: stack-new
description: Generate a stack profile skill. Use when the project's technology has no stack-<id> skill in .claude/skills/ (during bootstrap, or when a new language, framework, engine or platform is added).
---

# New stack profile generator

Creates `.claude/skills/stack-<id>/SKILL.md` for a technology that has no profile yet, in the same format as the other `stack-*` skills, so only its one-line description sits in context until that code is touched.

## Steps

1. **Identify the technology.** Name, `<id>` (lowercase, hyphenated: `stack-elixir`, `stack-unreal`), file extensions and config files it owns. If another `stack-*` skill partly covers it (e.g. a frontend inside a desktop shell), cover only the missing part and reference the other skill.
2. **Research on the web, never from memory.** Use WebSearch/WebFetch on:
   - the official docs: performance/optimization guide, security guide, style guide, CLI reference, project scaffolding;
   - the official or best-known lint/format tools and their strict presets;
   - the best-known community rule sets and guides (official blogs, maintainers' guides, OWASP/MASVS for mobile, platform security checklists);
   - the current stable versions (only to check that commands and flags exist; do not pin versions in the skill).
   Record each source and its license. MIT/Apache/CC BY content may be adapted with credit; anything else gets own wording.
3. **Fill every section of the template below.** Rules must be expert-level and specific to this stack; drop anything generic already in `CLAUDE.md` (SOLID, naming, no secrets in code...). Every rule is one line: `rule — why`.
4. **Check the draft:**
   - ≤150 lines, English, valid YAML frontmatter (`name`, `description`);
   - the five sections exist with these exact names: `## Verify & format`, `## Worktree dependencies`, `## Rules by impact`, `## Security sharp edges`, `## Bootstrap`;
   - every `VERIFY_CHECKS` entry has 4 `|`-separated fields and every `FORMAT_RULES` entry has 2; no `|` inside a field (no regex alternation, no shell pipes: use character classes such as `\.[jt]sx?$`);
   - verify commands are fast and local (compile, lint, unit tests); anything needing a device, simulator, display, license or network is listed as "run before merging", not hooked;
   - no pinned versions: write "check the current stable version on the web".
5. **Show the full draft to the user and ask before saving it** as `.claude/skills/stack-<id>/SKILL.md`. Apply their corrections.
6. **After saving,** fill `scripts/claude-hooks.conf.sh` from the `## Verify & format` block (entries, extra PATH, runtime version file), add the Bootstrap permissions to `.claude/settings.json`, and the `.gitignore` entries. Run the hook once on a changed file to confirm it passes or fails as expected.

## Template

````markdown
---
name: stack-<id>
description: <Tech> rules and checks. Use when writing, reviewing or configuring <Tech> code (<file extensions>, <config files>).
---

# <Tech> stack profile

## Verify & format

Paste into `scripts/claude-hooks.conf.sh`.

```bash
VERIFY_CHECKS+=(
  "<label>|<paths, space-separated>|<extension regex>|<command; {files} = changed matching files>"
)
FORMAT_RULES+=(
  "<extensions, space-separated>|<command; {file} = edited file; skipped if the executable is missing>"
)
VERIFY_EXTRA_PATH+=("<dir with the tool binaries>")  # e.g. "$HOME/.cargo/bin"; leave () if none
VERIFY_RUNTIME_VERSION_FILE="<file that pins the runtime, or empty>"
```

- <What needs a device/simulator/display/license and stays out of the hook.>
- <Faster alternatives if the tool is installed.>
- Device preflight (one try, ~10 s max): <one short command that confirms the device/simulator/external service is available, or "none">.

## Worktree dependencies

- <Where dependencies live (global cache or project folder) and how to link them instead of installing: symlink, shared cache/target dir, offline resolve.>
- <What must NOT be shared between worktrees (locked or path-keyed build folders) and why.>

## Rules by impact

### CRITICAL

- <rule> — <why: crash, data loss, frame drops, startup, security>.

### HIGH

- <rule> — <why: performance (startup, frame time, allocations, bundle/binary size, battery, memory), correctness, typing strictness>.

### MEDIUM

- <rule> — <why: maintainability, build speed, consistency>.

## Security sharp edges

- <Dangerous API/config> — <safe alternative>.

## Bootstrap

- Scaffold: <official CLI command>. Check the current stable version on the web.
- Pin toolchain: <version file(s)>; commit the lockfile.
- Strict config: <compiler/analyzer/linter strict settings>.
- `.claude/settings.json` allow list: `Bash(<tool> *)`, ..., plus twins `PowerShell(<tool> *)`, ....
- `.gitignore`: <build outputs, caches, local config, signing keys>.

Sources: <official docs and guides used, with license; "adapted with credit" or "own wording">.
````
