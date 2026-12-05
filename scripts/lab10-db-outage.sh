#!/usr/bin/env bash
# Lab 10 steps 10 and 11: simulate and undo the database outage in YOUR PRIVATE LOCAL stack only.
# Run in Git Bash from the repository root (where compose.yaml is).
#
#   bash scripts/lab10-db-outage.sh break      # save the original, point DB_PORT at an unused port, restart app
#   bash scripts/lab10-db-outage.sh restore    # put the original file back byte for byte, restart app, wait for ready
#
# Settings (optional env vars):  ENV_FILE=.env.container  BAD_PORT=3399  APP_SERVICE=app
#                                READY_URL=http://127.0.0.1:8080/health/ready  NO_DOCKER=1 (skip docker; for dry runs)
#
# Safety: "break" refuses to run if a backup already exists (that would overwrite the real original with a broken copy).
# The backup (<ENV_FILE>.bak) is git-ignored and holds secrets: it is deleted by "restore". Never commit it.

set -u
ACTION="${1:-}"
ENV_FILE="${ENV_FILE:-.env.container}"
BAK="$ENV_FILE.bak"
BAD_PORT="${BAD_PORT:-3399}"
APP_SERVICE="${APP_SERVICE:-app}"
READY_URL="${READY_URL:-http://127.0.0.1:8080/health/ready}"
LOG="monitor/results/incident-actions.log"
mkdir -p monitor/results

stamp() { date '+%Y-%m-%d %H:%M:%S'; }
log()   { local m; m="$(stamp)  $*"; echo "$m"; echo "$m" >> "$LOG"; }
run()   { if [ "${NO_DOCKER:-0}" = "1" ]; then echo "  (dry run) $*"; else "$@"; fi; }
read_port() { grep -E '^DB_PORT=' "$1" | tail -n1 | cut -d= -f2- | tr -d '\r' || true; }

recreate_app() {
  run docker compose up -d --force-recreate --no-deps "$APP_SERVICE"
  run docker compose exec -T "$APP_SERVICE" php artisan config:clear
}

case "$ACTION" in
  break)
    [ -f "$ENV_FILE" ] || { echo "Cannot find $ENV_FILE (run from the repo root, or set ENV_FILE=...)"; exit 1; }
    [ -f "$BAK" ] && { echo "$BAK already exists. Run 'restore' first so the original is never lost."; exit 1; }
    orig="$(read_port "$ENV_FILE")"
    cp -p "$ENV_FILE" "$BAK" || exit 1
    log "ACTION saved original $ENV_FILE to $BAK (original DB_PORT=${orig:-<not set; compose default 3306>})"
    tmp="$(mktemp)"
    if grep -qE '^DB_PORT=' "$ENV_FILE"; then
      sed -E "s/^DB_PORT=.*/DB_PORT=$BAD_PORT/" "$ENV_FILE" > "$tmp"
    else
      { cat "$ENV_FILE"; printf '\nDB_PORT=%s\n' "$BAD_PORT"; } > "$tmp"
    fi
    cat "$tmp" > "$ENV_FILE"; rm -f "$tmp"
    log "FAULT INJECTED  DB_PORT changed to unused port $BAD_PORT in the local $ENV_FILE only"
    recreate_app
    if [ "${NO_DOCKER:-0}" != "1" ]; then
      eff="$(docker compose exec -T "$APP_SERVICE" printenv DB_PORT 2>/dev/null | tr -d '\r')"
      log "CHECK app container sees DB_PORT=$eff"
      [ "$eff" = "$BAD_PORT" ] || echo "WARNING: the container does not see DB_PORT=$BAD_PORT. compose.yaml may hard-code the port; edit it there instead (and revert it afterwards)."
    fi
    log "NEXT  run: bash monitor/check-readiness.sh   (twice), then follow the runbook"
    ;;
  restore)
    [ -f "$BAK" ] || { echo "No $BAK found. Nothing to restore (was 'break' run, or already restored?)."; exit 1; }
    cat "$BAK" > "$ENV_FILE" && rm -f "$BAK"
    log "RECOVERY original $ENV_FILE restored (DB_PORT=$(read_port "$ENV_FILE" || true)); backup copy deleted"
    recreate_app
    log "RECOVERY app recreated and config:clear run"
    if [ "${NO_DOCKER:-0}" != "1" ]; then
      for i in $(seq 1 30); do
        code="$(curl --max-time 5 -s -o /dev/null -w '%{http_code}' "$READY_URL" 2>/dev/null)"
        if [ "$code" = "200" ]; then log "VERIFIED readiness returned HTTP 200 ($READY_URL)"; exit 0; fi
        sleep 2
      done
      log "NOT YET readiness is still HTTP ${code:-000} after 60 s: check 'docker compose ps' and 'docker compose logs app'"
      exit 2
    fi
    ;;
  *)
    sed -n '2,13p' "$0"; exit 1 ;;
esac
