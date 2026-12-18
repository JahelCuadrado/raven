#!/usr/bin/env bash
# Claude Code "PostToolUse" hook (Edit/Write/MultiEdit): formats the edited
# file with the first FORMAT_RULES entry (scripts/claude-hooks.conf.sh) whose
# extensions match it.
#
# - Never blocks: always exits 0 and prints nothing.
# - Skipped when the rule's executable is not installed (command not found or
#   relative path not executable), so a fresh clone without tools still works.
set -uo pipefail

readonly RULE_FIELD_SEPARATOR="|"
readonly FILE_PLACEHOLDER="{file}"

hook_input="$(cat)"
file_path="$(printf '%s' "$hook_input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
[[ -z "$file_path" ]] && exit 0

project_dir="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null)}"
[[ -z "$project_dir" ]] && exit 0
cd "$project_dir" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
load_hooks_config
[[ ${#FORMAT_RULES[@]} -eq 0 ]] && exit 0

relative_path="$(project_relative_path "$file_path" "$project_dir")" || exit 0
[[ -f "$relative_path" ]] || exit 0
file_name="$(basename "$relative_path")"
[[ "$file_name" == *.* ]] || exit 0
extension="${file_name##*.}"

executable_available() {
  if [[ "$1" == */* ]]; then
    [[ -x "$1" ]]
  else
    command -v "$1" >/dev/null 2>&1
  fi
}

setup_tool_path
for rule in "${FORMAT_RULES[@]}"; do
  IFS="$RULE_FIELD_SEPARATOR" read -r extensions command <<< "$rule"
  [[ -z "${command:-}" || " $extensions " != *" $extension "* ]] && continue
  read -r executable _ <<< "$command"
  executable_available "$executable" || exit 0
  # A formatter error is not Claude's to fix here; the Stop checks report it.
  bash -c "$(replace_placeholder "$command" "$FILE_PLACEHOLDER" "$(printf '%q' "$relative_path")")" >/dev/null 2>&1 || true
  exit 0
done
exit 0
