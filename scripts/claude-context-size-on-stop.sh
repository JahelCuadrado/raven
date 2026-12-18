#!/usr/bin/env bash
# Claude Code "Stop" hook: when the session transcript grows past a size
# threshold (first at 3 MB, then every 2 MB), asks Claude once per threshold
# to persist the state and recommend a fresh conversation, because long
# contexts degrade quality and cost more.
#
# - Below the next threshold, or already warned for it -> exits 0.
# - Anti-loop: a second stop in a row is always allowed.
set -uo pipefail

readonly BYTES_PER_MEGABYTE=1048576
readonly FIRST_THRESHOLD_BYTES=$((3 * BYTES_PER_MEGABYTE))
readonly THRESHOLD_STEP_BYTES=$((2 * BYTES_PER_MEGABYTE))

hook_input="$(cat)"
stop_hook_active="$(printf '%s' "$hook_input" | jq -r '.stop_hook_active // false' 2>/dev/null || echo false)"
[[ "$stop_hook_active" == "true" ]] && exit 0
transcript_path="$(printf '%s' "$hook_input" | jq -r '.transcript_path // empty' 2>/dev/null)"
session_id="$(printf '%s' "$hook_input" | jq -r '.session_id // "unknown"' 2>/dev/null)"
[[ -z "$transcript_path" || ! -f "$transcript_path" ]] && exit 0

transcript_bytes="$(wc -c < "$transcript_path" | tr -d '[:space:]')"
[[ "$transcript_bytes" =~ ^[0-9]+$ ]] || exit 0
[[ "$transcript_bytes" -lt "$FIRST_THRESHOLD_BYTES" ]] && exit 0
# 1 = first threshold crossed, 2 = first + one step, ...
threshold_index=$((1 + (transcript_bytes - FIRST_THRESHOLD_BYTES) / THRESHOLD_STEP_BYTES))

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
state_dir="$(git_state_dir)" || exit 0
readonly state_file="$state_dir/claude-context-size-$session_id"

warned_index="$(cat "$state_file" 2>/dev/null || true)"
[[ "$warned_index" =~ ^[0-9]+$ ]] || warned_index=0
[[ "$threshold_index" -le "$warned_index" ]] && exit 0
printf '%s' "$threshold_index" > "$state_file"

transcript_megabytes=$((transcript_bytes / BYTES_PER_MEGABYTE))
tracking="$(tracking_dir)"
cat >&2 <<MESSAGE
This conversation is large (transcript ~${transcript_megabytes} MB). Prepare a handoff now: read .claude/commands/guardar-traspaso.md and follow every step, with this conversation's own handoff name (tracking folder: ${tracking:-the repository root}).
MESSAGE
exit 2
