#!/usr/bin/env bash
# Challenge 1: Count HTTP 500 errors in the last 10 minutes
# Usage: ./your-answer.sh [log-directory]
# Default: current directory (.) so paths look like ./212500-access.log

set -euo pipefail

LOG_DIR="${1:-.}"
WINDOW_SECONDS=600  # 10 minutes = 600 seconds

if [[ ! -d "$LOG_DIR" ]]; then
  echo "Error: directory not found: $LOG_DIR" >&2
  exit 1
fi

# Official example style: Executed at 2023-02-16T21:36:00.000
_ts="$(date '+%Y-%m-%dT%H:%M:%S')"
echo "Executed at ${_ts}.000"
echo ""

NOW_EPOCH="$(date +%s)"
CUTOFF_EPOCH=$((NOW_EPOCH - WINDOW_SECONDS))

# Convert "16/Feb/2023:21:28:12 +0700" -> epoch seconds
# local = variable only lives inside this function (not global)
to_epoch() {
  local raw="$1"
  local normalized

  # Insert space before time: 16/Feb/2023:21:28:12 +0700
  #                      ->  16/Feb/2023 21:28:12 +0700
  normalized="$(echo "$raw" | sed -E 's/:([0-9]{2}:[0-9]{2}:[0-9]{2})/ \1/')"

  if date -j -f "%d/%b/%Y %H:%M:%S %z" "$normalized" "+%s" >/dev/null 2>&1; then
    # macOS / BSD date
    date -j -f "%d/%b/%Y %H:%M:%S %z" "$normalized" "+%s"
  else
    # Linux / GNU date
    date -d "$normalized" "+%s"
  fi
}

# nullglob: if no *.log match, expand to empty list (not literal "*.log")
shopt -s nullglob
log_files=("$LOG_DIR"/*.log)

if [[ ${#log_files[@]} -eq 0 ]]; then
  echo "No .log files found in $LOG_DIR" >&2
  exit 1
fi

for logfile in "${log_files[@]}"; do
  count=0

  # grep: keep only lines whose HTTP status is 500
  # awk: pull the timestamp field inside [ ... ]
  while IFS= read -r ts_raw; do
    [[ -z "$ts_raw" ]] && continue

    line_epoch="$(to_epoch "$ts_raw" 2>/dev/null || true)"
    [[ -z "${line_epoch:-}" ]] && continue

    if (( line_epoch >= CUTOFF_EPOCH && line_epoch <= NOW_EPOCH )); then
      count=$((count + 1))
    fi
  done < <(
    grep -E '"[^"]*" 500 ' "$logfile" \
      | awk -F'[][]' '{print $2}'
  )

  # printf %5d = right-align count like the official example ("     73")
  printf "There were %5d HTTP 500 errors in %s in the last 10 minutes.\n" \
    "$count" "$logfile"
done
