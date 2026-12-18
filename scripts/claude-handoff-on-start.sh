#!/usr/bin/env bash
# Claude Code "SessionStart" hook (matcher "startup|clear"): lists the pending
# handoffs (one file per feature or conversation in <tracking>traspasos/, plus
# the legacy single <tracking>traspaso.md) so the new conversation knows they
# exist. It never loads one: after /clear the hook cannot tell which
# conversation the user comes from, so /traspaso (.claude/commands/traspaso.md)
# loads the one the user picks.
#
# - No handoff file -> prints nothing.
# - Prints one line per handoff: its name and the first line of "Para ti".
set -uo pipefail

readonly MAX_HANDOFFS_LISTED=20
readonly SUMMARY_MAX_CHARS=160

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0

tracking="$(tracking_dir)"
handoff_files=()
[[ -f "${tracking}traspaso.md" ]] && handoff_files+=("${tracking}traspaso.md")
for file in "${tracking}traspasos/"*.md; do
  [[ -f "$file" ]] && handoff_files+=("$file")
done
[[ ${#handoff_files[@]} -eq 0 ]] && exit 0

# First list item under the "## Para ti" heading, trimmed.
para_ti_summary() {
  awk '/^## Para ti/{inside=1; next} inside && /^## /{exit} inside && /^- /{sub(/^- /, ""); print; exit}' "$1" \
    | cut -c "1-$SUMMARY_MAX_CHARS"
}

printf 'Pending handoffs from earlier conversations (%s). Do not load any on your own: when the user types /traspaso, follow .claude/commands/traspaso.md; otherwise ignore them.\n' "${#handoff_files[@]}"
for file in "${handoff_files[@]:0:$MAX_HANDOFFS_LISTED}"; do
  summary="$(para_ti_summary "$file")"
  printf -- '- %s: %s\n' "$file" "${summary:-(no summary)}"
done
exit 0
