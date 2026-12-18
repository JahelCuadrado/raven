#!/usr/bin/env bash
# Claude Code "Stop" hook: runs the checks configured in VERIFY_CHECKS
# (scripts/claude-hooks.conf.sh) on changed files before Claude finishes a turn.
#
# - No changed/untracked file matches any check -> exits 0 (no-op).
# - Same working-tree state already verified -> exits 0 (no re-run).
# - Each check runs only when it has matching files; {files} in its command is
#   replaced by those files.
# - On failure: prints the errors to stderr and exits 2, so Claude must fix them.
# - Anti-loop: if Claude stops again without changing anything after a failure,
#   it is allowed to stop (it must then report the failure to the user).
set -uo pipefail

readonly OUTPUT_TAIL_LINES=60
readonly CHECK_FIELD_SEPARATOR="|"
readonly FILES_PLACEHOLDER="{files}"
readonly WHOLE_REPOSITORY="."

hook_input="$(cat)"
stop_hook_active="$(printf '%s' "$hook_input" | jq -r '.stop_hook_active // false' 2>/dev/null || echo false)"

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
load_hooks_config
[[ ${#VERIFY_CHECKS[@]} -eq 0 ]] && exit 0

state_dir="$(git_state_dir)" || exit 0
readonly state_file="$state_dir/claude-verify-state"

has_head=false
git rev-parse --verify --quiet HEAD >/dev/null && has_head=true

# Fresh repository without commits: every file counts as changed.
changed_files="$(
  {
    if [[ "$has_head" == "true" ]]; then git diff --name-only HEAD; else git ls-files --cached; fi
    git ls-files --others --exclude-standard
  } | sort -u
)"

# Prints the existing changed files under the given paths matching the regex.
matching_files() {
  local paths="$1" extension_regex="$2" file path
  while IFS= read -r file; do
    [[ -z "$file" || ! -f "$file" ]] && continue
    printf '%s\n' "$file" | grep -qE -e "$extension_regex" || continue
    for path in $paths; do
      path="${path%/}"
      if [[ "$path" == "$WHOLE_REPOSITORY" || "$file" == "$path" || "$file" == "$path/"* ]]; then
        printf '%s\n' "$file"
        break
      fi
    done
  done <<< "$changed_files"
}

check_labels=()
check_commands=()
check_files=()
all_matched_files=()
for check in "${VERIFY_CHECKS[@]}"; do
  IFS="$CHECK_FIELD_SEPARATOR" read -r label paths extension_regex command <<< "$check"
  [[ -z "${command:-}" ]] && continue
  files="$(matching_files "$paths" "$extension_regex")"
  [[ -z "$files" ]] && continue
  check_labels+=("$label")
  check_commands+=("$command")
  check_files+=("$files")
  while IFS= read -r file; do all_matched_files+=("$file"); done <<< "$files"
done

[[ ${#all_matched_files[@]} -eq 0 ]] && exit 0

unique_matched_files=()
while IFS= read -r file; do unique_matched_files+=("$file"); done < <(printf '%s\n' "${all_matched_files[@]}" | sort -u)

setup_tool_path

runtime_version_state=""
if [[ -n "$VERIFY_RUNTIME_VERSION_FILE" && -f "$VERIFY_RUNTIME_VERSION_FILE" ]] && command -v node >/dev/null 2>&1; then
  runtime_version_state="$(cat "$VERIFY_RUNTIME_VERSION_FILE") $(node --version 2>/dev/null)"
fi

current_hash="$(
  {
    printf '%s\n' "${VERIFY_CHECKS[@]}" "$runtime_version_state"
    [[ "$has_head" == "true" ]] && git diff HEAD -- "${unique_matched_files[@]}"
    for file in "${unique_matched_files[@]}"; do printf '%s ' "$file"; git hash-object "$file"; done
  } | git hash-object --stdin
)"

previous_state="$(cat "$state_file" 2>/dev/null || true)"
[[ "$previous_state" == "pass:$current_hash" ]] && exit 0
if [[ "$stop_hook_active" == "true" && "$previous_state" == "fail:$current_hash" ]]; then
  exit 0
fi

failures=""
add_failure() {
  failures+=$'\n'"### $1 failed"$'\n'"$(printf '%s\n' "$2" | tail -n "$OUTPUT_TAIL_LINES")"$'\n'
}

if [[ -n "$runtime_version_state" ]]; then
  expected_version="$(tr -d '[:space:]' < "$VERIFY_RUNTIME_VERSION_FILE")"
  expected_version="${expected_version#v}"
  actual_version="$(node --version 2>/dev/null)"
  actual_version="${actual_version#v}"
  if [[ "$actual_version" != "$expected_version" && "$actual_version" != "$expected_version."* ]]; then
    add_failure "runtime version" "node is v$actual_version but $VERIFY_RUNTIME_VERSION_FILE requires v$expected_version. Switch Node (e.g. \`fnm use\`) before trusting the other checks."
  fi
fi

for index in "${!check_commands[@]}"; do
  command="${check_commands[$index]}"
  if [[ "$command" == *"$FILES_PLACEHOLDER"* ]]; then
    quoted_files=""
    while IFS= read -r file; do quoted_files+="$(printf '%q' "$file") "; done <<< "${check_files[$index]}"
    command="$(replace_placeholder "$command" "$FILES_PLACEHOLDER" "${quoted_files% }")"
  fi
  if ! output="$(bash -c "$command" 2>&1)"; then
    add_failure "${check_labels[$index]}" "$output"
  fi
done

if [[ -z "$failures" ]]; then
  printf 'pass:%s' "$current_hash" > "$state_file"
  exit 0
fi

printf 'fail:%s' "$current_hash" > "$state_file"
{
  echo "Automatic verification failed on changed files (${#unique_matched_files[@]}). Fix these before finishing."
  echo "If a failure is pre-existing or unrelated to this task, say so explicitly to the user instead of fixing it."
  printf '%s\n' "$failures"
} >&2
exit 2
