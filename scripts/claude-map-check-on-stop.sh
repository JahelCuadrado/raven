#!/usr/bin/env bash
# Claude Code "Stop" hook: fails the turn when the connection map (CLAUDE.md
# files, docs/decisions.md) quotes a path or identifier that no longer exists.
#
# - Same HEAD + working-tree state already checked -> exits 0 (no re-run).
# - Anti-loop: a second stop in a row is always allowed; Claude must then
#   report the stale entries it could not fix.
set -uo pipefail

hook_input="$(cat)"
stop_hook_active="$(printf '%s' "$hook_input" | jq -r '.stop_hook_active // false' 2>/dev/null || echo false)"
[[ "$stop_hook_active" == "true" ]] && exit 0

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
state_dir="$(git_state_dir)" || exit 0
readonly state_file="$state_dir/claude-map-check-state"

current_hash="$({ git rev-parse HEAD; git status --porcelain --untracked-files=all; } | git hash-object --stdin)"
[[ "$(cat "$state_file" 2>/dev/null || true)" == "$current_hash" ]] && exit 0

if output="$(scripts/check-claude-map.sh 2>&1)"; then
  printf '%s' "$current_hash" > "$state_file"
  exit 0
fi

{
  echo "The connection map is out of date:"
  printf '%s\n' "$output"
  echo "Fix the stale entries in the map (or the code, if the rename was a mistake) and mention it in the summary."
} >&2
exit 2
