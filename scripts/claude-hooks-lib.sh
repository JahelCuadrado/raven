# shellcheck shell=bash
# Shared helpers for the Claude Code hook scripts. Sourced, never executed.

readonly HOOKS_CONFIG_FILE="scripts/claude-hooks.conf.sh"

# Sources the project hook configuration (from the current directory, which
# must be the project root). Missing file -> empty configuration.
load_hooks_config() {
  VERIFY_CHECKS=()
  FORMAT_RULES=()
  VERIFY_EXTRA_PATH=()
  VERIFY_RUNTIME_VERSION_FILE=""
  COUPLED_FILES=()
  # shellcheck source=claude-hooks.conf.sh
  [[ -f "$HOOKS_CONFIG_FILE" ]] && source "$HOOKS_CONFIG_FILE"
  return 0
}

# Absolute git common dir: shared by every worktree of the repository, so
# hook state survives switching worktrees. Never inside the working tree.
git_state_dir() {
  local common_dir
  common_dir="$(git rev-parse --git-common-dir 2>/dev/null)" || return 1
  (cd "$common_dir" && pwd)
}

# Prints the folder that holds seguimiento.md, probado.md and the backlogs,
# with a trailing slash: "seguimiento/" in current projects, "" in projects
# that still keep them at the root. Run from the project root.
tracking_dir() {
  if [[ -f "seguimiento/seguimiento.md" ]]; then
    printf 'seguimiento/'
  fi
}

# Canonical form for path comparison: forward slashes and lower-case drive
# letter ("C:\a\b" and "/c/a/b" -> "c:/a/b"), so Windows paths compare equal.
normalize_path() {
  local normalized="${1//\\//}"
  if [[ "$normalized" =~ ^([A-Za-z]):(/.*)?$ ]]; then
    normalized="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]'):${BASH_REMATCH[2]}"
  elif [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* ]] && [[ "$normalized" =~ ^/([A-Za-z])(/.*)?$ ]]; then
    normalized="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]'):${BASH_REMATCH[2]}"
  fi
  printf '%s' "${normalized%/}"
}

# Prints the path relative to the project dir; fails when it is outside it.
project_relative_path() {
  local file project
  file="$(normalize_path "$1")"
  project="$(normalize_path "$2")"
  [[ "$file" == "$project/"* ]] || return 1
  printf '%s' "${file#"$project"/}"
}

# Prepends configured tool folders, ~/.cargo/bin and the fnm-managed Node to
# PATH, because hooks run in a non-interactive shell without the user's profile.
setup_tool_path() {
  local folder fnm_binary=""
  for folder in "${VERIFY_EXTRA_PATH[@]+"${VERIFY_EXTRA_PATH[@]}"}"; do
    [[ -d "$folder" ]] && PATH="$folder:$PATH"
  done
  [[ -d "$HOME/.cargo/bin" ]] && PATH="$HOME/.cargo/bin:$PATH"
  if command -v fnm >/dev/null 2>&1; then
    fnm_binary="fnm"
  elif [[ -n "${LOCALAPPDATA:-}" ]]; then
    local candidate
    for candidate in "$(normalize_path "$LOCALAPPDATA")"/Microsoft/WinGet/Packages/*fnm*/fnm*; do
      [[ -x "$candidate" ]] && { fnm_binary="$candidate"; break; }
    done
  fi
  if [[ -n "$fnm_binary" ]]; then
    local fnm_environment
    fnm_environment="$("$fnm_binary" env --shell bash 2>/dev/null)" && eval "$fnm_environment"
    # fnm env alone keeps the default Node: switch to the project's .node-version/.nvmrc.
    "$fnm_binary" use --silent-if-unchanged >/dev/null 2>&1
  fi
  export PATH
}

# Replaces every occurrence of a placeholder with a literal value. Avoids
# ${var//pattern/replacement}, whose replacement handling ("&", quotes)
# differs between bash versions.
replace_placeholder() {
  local text="$1" placeholder="$2" value="$3" result=""
  while [[ "$text" == *"$placeholder"* ]]; do
    result+="${text%%"$placeholder"*}$value"
    text="${text#*"$placeholder"}"
  done
  printf '%s' "$result$text"
}
