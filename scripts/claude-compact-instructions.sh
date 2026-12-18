#!/usr/bin/env bash
# Claude Code "PreCompact" hook: its stdout is added to the instructions of the
# compaction summary. Lists what past handoffs lost most often, so the automatic
# summary keeps it (analysis of 76 handoffs: ~1 in 4 needed the user to repeat
# something).
set -uo pipefail

cat <<'INSTRUCTIONS'
In the summary, keep verbatim or nearly so:
- Every instruction the user gave about how to work (who tests, language, style, references, anything "always"/"never"), quoting their words.
- Decisions taken in this conversation: what, why, what was rejected.
- What the user confirmed vs what Claude did but the user has not confirmed.
- User questions not answered yet.
- Temporary state as dated facts, not as rules.
- The exact next step and how to tell it is done.
INSTRUCTIONS
exit 0
