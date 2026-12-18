# shellcheck shell=bash
# Per-project configuration for the Claude Code hooks in scripts/.
# Data only: sourced by the hook scripts. VERIFY_CHECKS and FORMAT_RULES are
# empty by default, so those hooks are a no-op until the project fills in its
# stack. Uncomment and adapt examples.

# VERIFY_CHECKS: "label|paths (space-separated)|extension regex|command"; {files} = changed matching files
# Run by claude-verify-on-stop.sh on changed/untracked files only. A check runs
# when at least one changed file matches its paths and regex. Use "." to match
# the whole repository. Fields are split on "|": no "|" inside a regex or command.
VERIFY_CHECKS=()   # e.g. "typecheck|src tests|\.tsx?$|npx tsc --noEmit"
# TypeScript:
#   "typecheck|src tests|\.tsx?$|npx tsc --noEmit"
#   "eslint|src tests|\.tsx?$|npx eslint --max-warnings 0 {files}"
#   "vitest related|src tests|\.tsx?$|npx vitest related --run --passWithNoTests {files}"
# Rust:
#   "clippy|src tests|\.rs$|cargo clippy --all-targets -- -D warnings"
#   "cargo test|src tests|\.rs$|cargo test --quiet"
# Python:
#   "ruff|src tests|\.py$|ruff check {files}"
#   "mypy|src|\.py$|mypy {files}"
#   "pytest|src tests|\.py$|pytest -q"

# FORMAT_RULES: "extensions (space-separated)|command"; {file} = edited file; skipped if executable missing
# Run by claude-format-on-edit.sh after every Edit/Write. Never blocks.
FORMAT_RULES=()    # e.g. "ts tsx js css json|node_modules/.bin/prettier --write {file}"
# TypeScript/web: "ts tsx js jsx css json md|node_modules/.bin/prettier --write {file}"
# Rust:           "rs|rustfmt --edition 2021 {file}"
# Python:         "py|ruff format {file}"

VERIFY_EXTRA_PATH=()          # e.g. "$HOME/.cargo/bin"
VERIFY_RUNTIME_VERSION_FILE=""  # e.g. ".node-version" (checked against `node --version`)

# COUPLED_FILES: "changed globs (space-separated)|files to review (space-separated)|why"
# Run by claude-coupled-files-on-stop.sh: when a changed file matches a glob and
# a listed file did not change, Claude is asked once to review it. "*" also
# matches "/". Use it for files that describe or mirror others (docs, prompts,
# versions), not for code a compiler or test already checks.
# The rules below maintain APT itself; in a project, replace them with its own.
COUPLED_FILES=(
  "mods/apt-test-guard/hooks/*|mods/apt-test-guard/.claude-plugin/plugin.json|bump the mod version so installed copies update"
  "mods/*/hooks/register.* .claude-plugin/marketplace.json|README.md|user-facing description of the mods"
  "scripts/claude-*.sh .claude/settings.json .claude/skills/* .claude/commands/*|README.md prompts/PROMPT-NUEVO-PROYECTO.md|description of what the template contains"
)
