#!/usr/bin/env bash
# Claude Code "Stop" hook: scans the files changed in the session with gitleaks
# and asks Claude to remove any secret before it reaches a commit, because
# agent-made commits leak secrets about twice as often as the baseline
# (GitGuardian, State of Secrets Sprawl 2026) and Semgrep in CI only sees them
# after the commit exists.
#
# - gitleaks not installed -> exits 0 silently (optional tool).
# - Changes = files changed since the HEAD seen at the previous stop (commits
#   made during the turn included) plus uncommitted and untracked files.
# - A file is reported once per content: if Claude judges a finding a false
#   positive and leaves the file as is, it is not reported again.
# - Findings are printed redacted. Anti-loop: a second stop in a row is allowed.
set -uo pipefail

readonly MAX_FILES_TO_SCAN=200
readonly MAX_REPORT_LINES=40
readonly FINDING_MARKER="Finding:"

hook_input="$(cat)"
stop_hook_active="$(printf '%s' "$hook_input" | jq -r '.stop_hook_active // false' 2>/dev/null || echo false)"
[[ "$stop_hook_active" == "true" ]] && exit 0

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
load_hooks_config
setup_tool_path
command -v gitleaks >/dev/null 2>&1 || exit 0
state_dir="$(git_state_dir)" || exit 0
readonly head_file="$state_dir/claude-secrets-head"
readonly warned_file="$state_dir/claude-secrets-warned"

current_head="$(git rev-parse HEAD 2>/dev/null)" || exit 0
base_head="$(cat "$head_file" 2>/dev/null || true)"
# A branch switch or rewritten history is not this session's change set.
git merge-base --is-ancestor "${base_head:-none}" "$current_head" 2>/dev/null || base_head="$current_head"
printf '%s' "$current_head" > "$head_file"

changed_files="$(
  {
    git diff --name-only "$base_head" 2>/dev/null
    git ls-files --others --exclude-standard 2>/dev/null
  } | sort -u | head -n "$MAX_FILES_TO_SCAN"
)"
[[ -z "$changed_files" ]] && exit 0

# gitleaks >= 8.19 scans a path with "dir"; older versions use "detect --no-git".
scan_file() {
  if gitleaks dir --help >/dev/null 2>&1; then
    gitleaks dir "$1" --no-banner --redact --verbose --exit-code 1 2>&1
  else
    gitleaks detect --no-git --source "$1" --no-banner --redact --verbose --exit-code 1 2>&1
  fi
}

warned_before="$(cat "$warned_file" 2>/dev/null || true)"
still_warned=""
report=""
while IFS= read -r file; do
  [[ -f "$file" ]] || continue
  content_key="$file:$(git hash-object -- "$file" 2>/dev/null)"
  # Strip ANSI colors here: older gitleaks versions lack --no-color.
  scan_output="$(scan_file "$file" | sed $'s/\x1b\\[[0-9;]*m//g')"
  grep -qF -- "$FINDING_MARKER" <<<"$scan_output" || continue
  still_warned+="$content_key"$'\n'
  grep -qxF -- "$content_key" <<<"$warned_before" && continue
  report+="$scan_output"$'\n'
done <<<"$changed_files"

printf '%s' "$still_warned" > "$warned_file"
[[ -z "$report" ]] && exit 0

cat >&2 <<MESSAGE
gitleaks found possible secrets in files changed in this session (values redacted):
$(head -n "$MAX_REPORT_LINES" <<<"$report")
Move each real secret to an ignored env file or the platform's secret store and read it from there. If one was already committed, tell the user it must be rotated (removing it from the file is not enough). If a finding is a false positive, say why in the summary.
MESSAGE
exit 2
