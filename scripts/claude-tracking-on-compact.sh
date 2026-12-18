#!/usr/bin/env bash
# Claude Code "SessionStart" hook (matcher "compact"): after the conversation is
# compacted, prints seguimiento.md so it is added back to Claude's context.
# The compaction summary loses details (pending decisions, what the user still
# has to test); the tracking file is the source of truth for them.
#
# - No tracking file -> prints nothing.
# - Prints at most MAX_TRACKING_LINES lines, so a file that grew past its
#   one-screen budget cannot flood the context.
set -uo pipefail

readonly MAX_TRACKING_LINES=120

cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 0
# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0

tracking_file="$(tracking_dir)seguimiento.md"
[[ -f "$tracking_file" ]] || exit 0

printf 'The conversation was just compacted. Current pending state from %s (source of truth over the summary):\n\n' "$tracking_file"
head -n "$MAX_TRACKING_LINES" "$tracking_file"
exit 0
