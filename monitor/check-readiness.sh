#!/usr/bin/env bash
# Repeated readiness checker (Lab 10, handout steps 7 and 8).  Run in Git Bash from the repo root.
#
#   bash monitor/check-readiness.sh                      -> 20 checks, 5 s apart, http://127.0.0.1:8080/health/ready
#   bash monitor/check-readiness.sh URL N INTERVAL       -> custom URL, count, seconds between checks
#   bash monitor/check-readiness.sh http://127.0.0.1:8080/health/live 3 2   -> liveness, 3 quick checks
#
# Per check it records: local timestamp, HTTP status, response time, and any timeout or connection failure.
# Success = HTTP 200 within the timeout.  SLO latency = the time of SUCCESSFUL checks only.
# Alert = FAIL_THRESHOLD consecutive failures (default 2). It prints ONE alert, then stays quiet until
# a check succeeds again (that is the "no duplicate notifications until the condition changes" rule),
# and prints one RECOVERED line when it does.
#
# Settings (environment variables, all optional):
#   TIMEOUT=5            curl --max-time, seconds           SLO_LATENCY_MS=500   latency objective
#   FAIL_THRESHOLD=2     consecutive failures that alert    SLO_SUCCESS_PCT=95   availability objective
#   SERVICE=laravel-request-system   RESPONDER="<name>"     OUT=monitor/results/<name>.csv (CSV copy)

URL="${1:-http://127.0.0.1:8080/health/ready}"
N="${2:-20}"
INTERVAL="${3:-5}"
TIMEOUT="${TIMEOUT:-5}"
FAIL_THRESHOLD="${FAIL_THRESHOLD:-2}"
SLO_LATENCY_MS="${SLO_LATENCY_MS:-500}"
SLO_SUCCESS_PCT="${SLO_SUCCESS_PCT:-95}"
SERVICE="${SERVICE:-laravel-request-system}"
RESPONDER="${RESPONDER:-<assigned responder>}"

mkdir -p monitor/results
OUT="${OUT:-monitor/results/check-$(date +%Y%m%d-%H%M%S).csv}"
echo "timestamp,url,http_code,time_seconds,result,note" > "$OUT"

ok=0; fast=0; fails=0; alerted=0; alerts=0
echo "Checking $URL  x$N  every ${INTERVAL}s  timeout ${TIMEOUT}s   (log: $OUT)"

for i in $(seq 1 "$N"); do
  ts=$(date '+%Y-%m-%d %H:%M:%S')
  # %{http_code} is 000 when no HTTP answer arrived (refused, DNS, timeout). curl's own exit code tells which.
  raw=$(curl --max-time "$TIMEOUT" -s -o /dev/null -w "%{http_code} %{time_total}" "$URL" 2>/dev/null)
  rc=$?
  code="${raw%% *}"; secs="${raw##* }"
  [ -z "$code" ] && code="000"; [ -z "$secs" ] && secs="0"

  note=""
  case "$rc" in
    0) ;;
    28) note="timeout after ${TIMEOUT}s" ;;
    7)  note="connection refused / failed" ;;
    *)  note="curl error $rc" ;;
  esac

  msg=""
  if [ "$code" = "200" ] && [ "$rc" = "0" ]; then
    result="SUCCESS"; ok=$((ok+1)); fails=0
    # compare in milliseconds using awk (no bc needed in Git Bash)
    if awk -v s="$secs" -v m="$SLO_LATENCY_MS" 'BEGIN{exit !(s*1000<=m)}'; then fast=$((fast+1)); fi
    if [ "$alerted" = "1" ]; then
      msg="RECOVERED $ts service=$SERVICE readiness back to HTTP 200"
      alerted=0
    fi
  else
    result="FAIL"; fails=$((fails+1))
    if [ "$fails" -ge "$FAIL_THRESHOLD" ] && [ "$alerted" = "0" ]; then
      msg="ALERT $ts service=$SERVICE failure='readiness failed $fails times in a row (HTTP $code${note:+, $note})' responder=$RESPONDER"
      alerted=1; alerts=$((alerts+1))
    fi
  fi

  printf '%s HTTP %s Time %ss %s%s\n' "$ts" "$code" "$secs" "$result" "${note:+ ($note)}"
  [ -n "$msg" ] && echo "$msg"
  echo "$ts,$URL,$code,$secs,$result,$note" >> "$OUT"
  [ "$i" -lt "$N" ] && sleep "$INTERVAL"
done

pct=$(awk -v o="$ok" -v n="$N" 'BEGIN{printf "%.1f", (n>0)?o*100/n:0}')
fastpct=$(awk -v f="$fast" -v o="$ok" 'BEGIN{printf "%.1f", (o>0)?f*100/o:0}')
echo "----------------------------------------------------------------"
echo "Checks: $N   successful: $ok   failed: $((N-ok))   alerts raised: $alerts"
echo "Availability SLI : $pct %   (objective >= ${SLO_SUCCESS_PCT} %)"
if [ "$ok" -gt 0 ]; then
  echo "Latency SLI      : $fastpct % of successful checks <= ${SLO_LATENCY_MS} ms   (objective >= ${SLO_SUCCESS_PCT} %)"
else
  echo "Latency SLI      : n/a (no successful checks)"
fi
avail_met=$(awk -v p="$pct" -v t="$SLO_SUCCESS_PCT" 'BEGIN{print (p>=t)?"MET":"NOT MET"}')
lat_met="n/a"; [ "$ok" -gt 0 ] && lat_met=$(awk -v p="$fastpct" -v t="$SLO_SUCCESS_PCT" 'BEGIN{print (p>=t)?"MET":"NOT MET"}')
echo "SLO availability : $avail_met      SLO latency : $lat_met"
