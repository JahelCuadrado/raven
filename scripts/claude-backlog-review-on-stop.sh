#!/usr/bin/env bash
# Claude Code "Stop" hook: after a new merge commit appears, asks Claude once
# to prune the backlog items that merge resolved.
#
# - First run (no state): memorizes the latest merge and exits 0.
# - Same merge already reviewed, an older one (merge undone), or no merge at
#   all -> exits 0.
# - Anti-loop: a second stop in a row is always allowed.
set -uo pipefail

hook_input="$(cat)"
stop_hook_active="$(printf '%s' "$hook_input" | jq -r '.stop_hook_active // false' 2>/dev/null || echo false)"
[[ "$stop_hook_active" == "true" ]] && exit 0

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
state_dir="$(git_state_dir)" || exit 0
readonly state_file="$state_dir/claude-backlog-review-state"

latest_merge="$(git log --merges -1 --format=%H 2>/dev/null || true)"
if [[ ! -f "$state_file" ]]; then
  printf '%s' "$latest_merge" > "$state_file"
  exit 0
fi
reviewed_merge="$(cat "$state_file")"
[[ -z "$latest_merge" || "$reviewed_merge" == "$latest_merge" ]] && exit 0
printf '%s' "$latest_merge" > "$state_file"
# An undone merge (reset) leaves an older merge on top: it was already reviewed.
git merge-base --is-ancestor "$latest_merge" "$reviewed_merge" 2>/dev/null && exit 0

merge_subject="$(git log -1 --format=%s "$latest_merge")"
tracking="$(tracking_dir)"
cat >&2 <<MESSAGE
A new merge landed: ${latest_merge:0:12} "$merge_subject".
Review ${tracking}backlog.md, ${tracking}backlog-pendiente.md and ${tracking}backlog/ and delete the items this merge resolved (check its diff: git show --stat $latest_merge). Keep ${tracking}seguimiento.md consistent with the result. Do not commit; mention the pruned items in the summary.
MESSAGE
exit 2
