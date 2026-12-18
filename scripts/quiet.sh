#!/usr/bin/env bash
# Runs a noisy command (tests, builds, installs...) and keeps its output out of
# Claude's context.
#
# - Success: prints one line, "ok: <command> (<N>s)".
# - Failure: prints "fail (<exit code>): <command> (<N>s)", the error/warning
#   lines found before the tail (capped), then the last lines of the output;
#   exits with the command's exit code.
# - Timeout (QUIET_TIMEOUT_SECONDS, default 10 min): kills the command, prints
#   "timeout after <N>s" and the last lines; exits 124.
#
# Portable bash + POSIX awk (macOS, Linux, Git Bash on Windows).
#
# Run: scripts/quiet.sh <command> [args...]
set -uo pipefail

readonly USAGE_EXIT_CODE=2
readonly MAX_MATCHED_LINES=20
readonly TAIL_LINES=40
# Lowercase on purpose: matched against the lowercased line (case-insensitive).
readonly PROBLEM_PATTERN='error|fail|warn|panic|exception|traceback|assert'
readonly DEFAULT_TIMEOUT_SECONDS=600
readonly KILL_GRACE_SECONDS=5
readonly TIMEOUT_EXIT_CODE=124
# Per call: QUIET_TIMEOUT_SECONDS=1800 scripts/quiet.sh <slow native build>
readonly TIMEOUT_SECONDS="${QUIET_TIMEOUT_SECONDS:-$DEFAULT_TIMEOUT_SECONDS}"

if [[ $# -eq 0 ]]; then
  echo "usage: scripts/quiet.sh <command> [args...]" >&2
  exit "$USAGE_EXIT_CODE"
fi

output_file="$(mktemp)"

timeout_flag_file="$output_file.timeout"
trap 'rm -f "$output_file" "$timeout_flag_file"' EXIT

readonly start_seconds="$SECONDS"
"$@" > "$output_file" 2>&1 &
command_pid=$!
# Watchdog: a hung command (device that never connects, stuck server) is
# terminated instead of burning time and tokens. Its stderr is discarded so
# bash's "Terminated" job notices do not leak into the output.
(
  exec 2>/dev/null
  sleep "$TIMEOUT_SECONDS"
  if kill -0 "$command_pid" 2>/dev/null; then
    touch "$timeout_flag_file"
    pkill -TERM -P "$command_pid" 2>/dev/null
    kill -TERM "$command_pid" 2>/dev/null
    sleep "$KILL_GRACE_SECONDS"
    pkill -KILL -P "$command_pid" 2>/dev/null
    kill -KILL "$command_pid" 2>/dev/null
  fi
) &
watchdog_pid=$!
wait "$command_pid" 2>/dev/null
exit_code=$?
pkill -P "$watchdog_pid" 2>/dev/null
kill "$watchdog_pid" 2>/dev/null
wait "$watchdog_pid" 2>/dev/null
elapsed_seconds=$((SECONDS - start_seconds))

if [[ -f "$timeout_flag_file" ]]; then
  echo "timeout after ${TIMEOUT_SECONDS}s: $* (raise QUIET_TIMEOUT_SECONDS only if the command is legitimately slow)"
  tail -n "$TAIL_LINES" "$output_file"
  exit "$TIMEOUT_EXIT_CODE"
fi

if [[ $exit_code -eq 0 ]]; then
  echo "ok: $* (${elapsed_seconds}s)"
  exit 0
fi

echo "fail ($exit_code): $* (${elapsed_seconds}s)"

total_lines="$(awk 'END { print NR }' "$output_file")"
tail_start_line=$((total_lines - TAIL_LINES + 1))
# Problem lines inside the tail are skipped here: the tail prints them anyway.
awk -v pattern="$PROBLEM_PATTERN" -v tail_start="$tail_start_line" -v cap="$MAX_MATCHED_LINES" '
  NR < tail_start && tolower($0) ~ pattern && matched < cap { print; matched++ }
' "$output_file"
tail -n "$TAIL_LINES" "$output_file"

exit "$exit_code"
