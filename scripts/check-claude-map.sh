#!/usr/bin/env bash
# Staleness check for the AI connection map: every file path and code
# identifier quoted in backticks inside the CLAUDE.md files, docs/decisions.md
# and docs/vision.md must still exist in the repository. A stale entry is
# worse than none, because the assistant trusts it.
#
# Language-agnostic (bash + git grep). Read-only. Exits 1 and lists the stale
# references when any is found.
#
# Run: scripts/check-claude-map.sh
set -uo pipefail

readonly EXTRA_DOCUMENTS=("docs/decisions.md" "docs/vision.md")
# Quoted on purpose although they are not files or identifiers in the repo
# (generated files, runtime folders...). One per line, with a reason.
readonly EXTERNAL_REFERENCES=(
)
readonly SOURCE_EXTENSIONS=" ts tsx js jsx mjs cjs py rb go rs java kt kts scala swift m h c cc cpp hpp cs php lua dart ex exs sh bash zsh ps1 sql html css scss vue svelte xml plist json yml yaml toml ini gradle properties mcmeta cfg conf md txt "
readonly IDENTIFIER_PATH='^[A-Za-z_$][A-Za-z0-9_$]*(\.[A-Za-z_$][A-Za-z0-9_$]*)*$'
readonly PATH_ELLIPSIS='...'

cd "$(git rev-parse --show-toplevel)" || exit 1

# Working tree, not the index: a file renamed or deleted without `git add`
# already counts as gone, and its replacement as present.
existing_files="$(
  git ls-files --cached --others --exclude-standard | while IFS= read -r file; do
    [[ -e "$file" ]] && printf '%s\n' "$file"
  done
)"

map_documents=()
while IFS= read -r document; do
  map_documents+=("$document")
done < <(
  {
    printf '%s\n' "$existing_files" | grep -iE '(^|/)claude\.md$'
    for document in "${EXTRA_DOCUMENTS[@]}"; do [[ -f "$document" ]] && echo "$document"; done
  } | sort -u
)
[[ ${#map_documents[@]} -eq 0 ]] && { echo "Claude map OK: no map documents."; exit 0; }

grep_exclusions=()
for document in "${map_documents[@]}"; do grep_exclusions+=(":(exclude)$document"); done
# Every word in the code (map documents excluded), read once.
source_words_file="$(mktemp)"
trap 'rm -f "$source_words_file"' EXIT
git grep --untracked -I -ohE '[A-Za-z_$][A-Za-z0-9_$]*' -- . "${grep_exclusions[@]}" |
  sort -u > "$source_words_file"

is_external() {
  local reference
  for reference in "${EXTERNAL_REFERENCES[@]+"${EXTERNAL_REFERENCES[@]}"}"; do
    [[ "$reference" == "$1" ]] && return 0
  done
  return 1
}

# Prints "path <token>", "identifier <token>" or nothing for prose/commands.
classify_token() {
  local token="${1%()}"
  [[ -z "$token" || "$token" =~ [[:space:]\<\>\*\{\}=\|\'\"] ]] && return
  [[ "$token" == "~"* || "$token" == /* ]] && return # outside the repository
  if [[ "$token" == */* ]]; then echo "path ${token%/}"; return; fi
  if [[ "$token" =~ \.[A-Za-z]{1,12}$ ]]; then
    [[ "${token%.*}" =~ $IDENTIFIER_PATH ]] || return
    [[ "$SOURCE_EXTENSIONS" == *" ${token##*.} "* ]] && { echo "path $token"; return; }
  fi
  [[ "$token" =~ $IDENTIFIER_PATH && "$token" =~ [A-Z_] ]] && echo "identifier $token"
}

path_exists() {
  local token="$1" document="$2"
  if [[ "$token" == *"$PATH_ELLIPSIS"* ]]; then
    local pattern="" part
    local remaining="$token"
    while [[ "$remaining" == *"$PATH_ELLIPSIS"* ]]; do
      part="${remaining%%"$PATH_ELLIPSIS"*}"
      pattern+="$(printf '%s' "$part" | sed 's/[][\.*^$+?(){}|]/\\&/g').*"
      remaining="${remaining#*"$PATH_ELLIPSIS"}"
    done
    pattern+="$(printf '%s' "$remaining" | sed 's/[][\.*^$+?(){}|]/\\&/g')"
    grep -qE "(^|/)${pattern}($|/)" <<< "$existing_files"
    return
  fi
  [[ -e "$token" || -e "$(dirname "$document")/$token" ]] && return 0
  grep -qE "(^|/)$(printf '%s' "$token" | sed 's/[][\.*^$+?(){}|]/\\&/g')($|/)" <<< "$existing_files"
}

# An identifier like `store.action` is current when every segment still appears in the code.
identifier_exists() {
  local segment
  IFS='.' read -ra segments <<< "$1"
  for segment in "${segments[@]}"; do
    grep -qxF -e "$segment" "$source_words_file" || return 1
  done
}

reference_count=0
stale=()
for document in "${map_documents[@]}"; do
  while IFS= read -r match; do
    line="${match%%:*}"
    raw_token="${match#*:}"
    raw_token="${raw_token:1:${#raw_token}-2}"
    classified="$(classify_token "$raw_token")"
    [[ -z "$classified" ]] && continue
    kind="${classified%% *}"
    token="${classified#* }"
    reference_count=$((reference_count + 1))
    is_external "$token" && continue
    if [[ "$kind" == "path" ]]; then
      path_exists "$token" "$document" && continue
    else
      identifier_exists "$token" && continue
    fi
    stale+=("  $document:$line  $kind  \`$token\`")
  done < <(grep -noE '`[^`]+`' "$document")
done

if [[ ${#stale[@]} -eq 0 ]]; then
  echo "Claude map OK: $reference_count references in ${#map_documents[@]} documents."
  exit 0
fi
echo "Stale references in the Claude map (${#stale[@]}):" >&2
printf '%s\n' "${stale[@]}" >&2
exit 1
