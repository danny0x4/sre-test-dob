#!/usr/bin/env bash
# Generate sample access logs with CURRENT timestamps so Challenge 1 can be tested.
# Creates 4 files under ./logs with a mix of status codes, including some 500s
# inside and outside the last 10-minute window.

set -euo pipefail

OUT_DIR="$(cd "$(dirname "$0")" && pwd)/logs"
mkdir -p "$OUT_DIR"
rm -f "$OUT_DIR"/*.log

# Helper: format epoch as nginx log time, e.g. 17/Feb/2023:09:39:33 +0700
fmt_ts() {
  local epoch="$1"
  if date -j -f "%s" "$epoch" "+%d/%b/%Y:%H:%M:%S %z" >/dev/null 2>&1; then
    date -j -f "%s" "$epoch" "+%d/%b/%Y:%H:%M:%S %z"
  else
    date -d "@$epoch" "+%d/%b/%Y:%H:%M:%S %z"
  fi
}

write_line() {
  local file="$1" epoch="$2" status="$3" path="$4"
  local ts ip
  ts="$(fmt_ts "$epoch")"
  ip="$((RANDOM % 200)).$((RANDOM % 200)).$((RANDOM % 200)).$((RANDOM % 200))"
  echo "${ip} - - [${ts}] \"GET ${path} HTTP/1.1\" ${status} $((RANDOM % 3000 + 40)) \"-\" \"Mozilla/5.0\"" >>"$file"
}

NOW="$(date +%s)"

# --- file 1: 10 x 500 within last 10 min ---
f1="$OUT_DIR/212500-access.log"
for i in $(seq 1 10); do
  write_line "$f1" $((NOW - i * 30)) 500 "/api/fail-$i"
done
for i in $(seq 1 5); do
  write_line "$f1" $((NOW - i * 40)) 200 "/ok-$i"
done

# --- file 2: 5 x 500 within window ---
f2="$OUT_DIR/212600-access.log"
for i in $(seq 1 5); do
  write_line "$f2" $((NOW - i * 50)) 500 "/error-$i"
done
for i in $(seq 1 3); do
  write_line "$f2" $((NOW - i * 20)) 404 "/missing-$i"
done

# --- file 3: only old 500s (outside 10 min) -> expect 0 ---
f3="$OUT_DIR/212700-access.log"
for i in $(seq 1 8); do
  write_line "$f3" $((NOW - 600 - i * 60)) 500 "/old-fail-$i"
done
for i in $(seq 1 4); do
  write_line "$f3" $((NOW - i * 15)) 200 "/recent-ok-$i"
done

# --- file 4: 12 x 500 within window ---
f4="$OUT_DIR/212800-access.log"
for i in $(seq 1 12); do
  write_line "$f4" $((NOW - i * 20)) 500 "/boom-$i"
done

echo "Generated test logs in: $OUT_DIR"
ls -la "$OUT_DIR"
