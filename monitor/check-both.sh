#!/usr/bin/env bash
# One quick liveness + readiness comparison (Lab 10, step 10: "compare liveness with readiness").
# Run it before, during and after the outage; screenshot the three outputs.
#   bash monitor/check-both.sh [BASE_URL]      default http://127.0.0.1:8080
BASE="${1:-http://127.0.0.1:8080}"
TIMEOUT="${TIMEOUT:-5}"
for path in /health/live /health/ready; do
  ts=$(date '+%Y-%m-%d %H:%M:%S')
  raw=$(curl --max-time "$TIMEOUT" -s -o /dev/null -w "%{http_code} %{time_total}" "$BASE$path" 2>/dev/null)
  code="${raw%% *}"; secs="${raw##* }"; [ -z "$code" ] && code="000"
  printf '%s %-14s HTTP %s Time %ss\n' "$ts" "$path" "$code" "${secs:-0}"
done
