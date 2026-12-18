#!/usr/bin/env bash
# Claude Code "Stop" hook: when a changed file matches a COUPLED_FILES rule
# (scripts/claude-hooks.conf.sh) and some of the files that rule says depend on
# it did not change, asks Claude once to review them, because those files
# describe or mirror the changed one and are easy to forget.
#
# - Changes = files changed since the HEAD seen at the previous stop (commits
#   made during the turn included) plus uncommitted and untracked files.
# - Each (rule, changed file) pair is reported once while it stays changed.
# - No rules, no match, or every dependent already changed -> exits 0.
# - Anti-loop: a second stop in a row is always allowed.
set -uo pipefail

readonly FIELD_SEPARATOR='|'
readonly EXPECTED_FIELD_COUNT=3

hook_input="$(cat)"
stop_hook_active="$(printf '%s' "$hook_input" | jq -r '.stop_hook_active // false' 2>/dev/null || echo false)"
[[ "$stop_hook_active" == "true" ]] && exit 0

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
load_hooks_config
[[ "${#COUPLED_FILES[@]}" -eq 0 ]] && exit 0
state_dir="$(git_state_dir)" || exit 0
readonly head_file="$state_dir/claude-coupled-files-head"
readonly warned_file="$state_dir/claude-coupled-files-warned"

current_head="$(git rev-parse HEAD 2>/dev/null)" || exit 0
base_head="$(cat "$head_file" 2>/dev/null || true)"
# A branch switch or rewritten history is not this session's change set.
git merge-base --is-ancestor "${base_head:-none}" "$current_head" 2>/dev/null || base_head="$current_head"
printf '%s' "$current_head" > "$head_file"

changed_files="$(
  {
    git diff --name-only "$base_head" 2>/dev/null
    git ls-files --others --exclude-standard 2>/dev/null
  } | sort -u
)"
[[ -z "$changed_files" ]] && exit 0

is_changed() {
  grep -qxF -- "$1" <<<"$changed_files"
}

warned_before="$(cat "$warned_file" 2>/dev/null || true)"
still_warned=""
report=""
rule_index=0
for rule in "${COUPLED_FILES[@]}"; do
  rule_index=$((rule_index + 1))
  IFS="$FIELD_SEPARATOR" read -r source_globs dependents reason <<<"$rule"
  field_count="$(awk -F"$FIELD_SEPARATOR" '{ print NF }' <<<"$rule")"
  [[ "$field_count" -eq "$EXPECTED_FIELD_COUNT" ]] || continue

  matched_sources=()
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    for glob in $source_globs; do
      # shellcheck disable=SC2053 # the glob is a pattern on purpose
      if [[ "$file" == $glob ]]; then
        matched_sources+=("$file")
        break
      fi
    done
  done <<<"$changed_files"
  [[ "${#matched_sources[@]}" -eq 0 ]] && continue

  stale_dependents=()
  for dependent in $dependents; do
    [[ -e "$dependent" ]] && ! is_changed "$dependent" && stale_dependents+=("$dependent")
  done
  [[ "${#stale_dependents[@]}" -eq 0 ]] && continue

  new_sources=()
  for source in "${matched_sources[@]}"; do
    key="$rule_index:$source"
    still_warned+="$key"$'\n'
    grep -qxF -- "$key" <<<"$warned_before" || new_sources+=("$source")
  done
  [[ "${#new_sources[@]}" -eq 0 ]] && continue

  report+="- Changed: ${new_sources[*]}"$'\n'"  Review: ${stale_dependents[*]} ($reason)"$'\n'
done

# Keep only the pairs whose file is still changed, so a later change warns again.
printf '%s' "$still_warned" > "$warned_file"
[[ -z "$report" ]] && exit 0

cat >&2 <<MESSAGE
Coupled files (COUPLED_FILES in scripts/claude-hooks.conf.sh) may be out of date:
${report}Read each listed file and update what the change made stale. If one needs no change, say so and why in the summary.
MESSAGE
exit 2
