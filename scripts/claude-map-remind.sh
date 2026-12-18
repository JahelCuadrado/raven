#!/usr/bin/env bash
# Claude Code "PostToolUse" hook (Read/Edit/Write): surfaces connection-map
# entries that live outside the touched file's own folder chain.
#
# Claude Code already loads the CLAUDE.md files of the folders above a file it
# reads. Couplings documented in another folder's CLAUDE.md, or in
# docs/decisions.md, are not loaded; this hook injects the lines that mention
# the file, once per session and file.
set -uo pipefail

readonly MAX_LINES_PER_DOCUMENT=8
readonly MIN_STEM_LENGTH=4
readonly GENERIC_STEMS=" index types constants utils main App styles config README "
readonly EXTRA_DOCUMENTS=("docs/decisions.md" "docs/vision.md")

hook_input="$(cat)"
file_path="$(printf '%s' "$hook_input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
session_id="$(printf '%s' "$hook_input" | jq -r '.session_id // "unknown"' 2>/dev/null)"
[[ -z "$file_path" ]] && exit 0

project_dir="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null)}"
[[ -z "$project_dir" ]] && exit 0
cd "$project_dir" || exit 0

# shellcheck source=claude-hooks-lib.sh
source "scripts/claude-hooks-lib.sh" || exit 0
relative_path="$(project_relative_path "$file_path" "$project_dir")" || exit 0
[[ "$relative_path" == *CLAUDE.md ]] && exit 0

state_dir="$(git_state_dir)" || exit 0
readonly state_file="$state_dir/claude-map-reminded-$session_id"
grep -qxF "$relative_path" "$state_file" 2>/dev/null && exit 0

file_name="$(basename "$relative_path")"
stem="${file_name%.*}"
patterns=(-e "$relative_path" -e "$file_name")
if [[ ${#stem} -ge $MIN_STEM_LENGTH && "$GENERIC_STEMS" != *" $stem "* ]]; then
  patterns+=(-e "$stem")
fi

# Folders above the file: their CLAUDE.md is already in context.
ancestors=" "
folder="$(dirname "$relative_path")"
while [[ "$folder" != "." && "$folder" != "/" ]]; do
  ancestors+="$folder/CLAUDE.md "
  folder="$(dirname "$folder")"
done

context=""
while IFS= read -r document; do
  [[ "$document" == "CLAUDE.md" || "$ancestors" == *" $document "* || ! -f "$document" ]] && continue
  matches="$(grep -nwF "${patterns[@]}" "$document" | head -n "$MAX_LINES_PER_DOCUMENT")"
  [[ -n "$matches" ]] && context+=$'\n'"### $document"$'\n'"$matches"$'\n'
done < <({ git ls-files --cached --others --exclude-standard -- '*CLAUDE.md'; printf '%s\n' "${EXTRA_DOCUMENTS[@]}"; } | sort -u)

printf '%s\n' "$relative_path" >> "$state_file"
[[ -z "$context" ]] && exit 0

message="Connection map: \`$relative_path\` is mentioned outside its folder's CLAUDE.md. Read the full entry before changing it (it may require changes elsewhere):$context"
jq -n --arg context "$message" \
  '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $context}}'
