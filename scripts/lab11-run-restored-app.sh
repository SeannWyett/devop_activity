#!/usr/bin/env bash
# Lab 11 step 8: run a SEPARATE copy of the application against the restored database, on another port.
# Your Compose "app" container is PHP-FPM only (nginx is a separate container), so this builds the single-container
# "render" image from the Lab 8 Dockerfile and starts it with the SAME environment as the running app
# (same APP_KEY, same DB host and credentials) except DB_DATABASE, which points at the restore database.
# The source application and its database connection are not changed.
#
#   export DB_ROOT_PASSWORD=... (not needed here)   RESTORE_DB=lab11_restore  PORT_HOST=8001
#   bash scripts/lab11-run-restored-app.sh start
#   bash scripts/lab11-run-restored-app.sh stop
#
# Needs the compose stack running (docker compose ps). The temporary env file is created with mode 600 and deleted at once.

set -u
RESTORE_DB="${RESTORE_DB:-lab11_restore}"
PORT_HOST="${PORT_HOST:-8001}"
NAME="${NAME:-lab11-restored-app}"
IMAGE="${IMAGE:-lab11-restored-app}"
APP_SERVICE="${APP_SERVICE:-app}"
DB_SERVICE="${DB_SERVICE:-db}"
stamp() { date '+%Y-%m-%d %H:%M:%S'; }
die() { echo "ERROR: $*" >&2; exit 1; }

case "${1:-}" in
  start)
    app_id="$(docker compose ps -q "$APP_SERVICE")"; [ -n "$app_id" ] || die "the $APP_SERVICE container is not running (docker compose up -d)."
    db_id="$(docker compose ps -q "$DB_SERVICE")";  [ -n "$db_id" ]  || die "the $DB_SERVICE container is not running."
    net="$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$db_id" | awk '{print $1}')"
    [ -n "$net" ] || die "could not find the compose network."
    echo "$(stamp) building image $IMAGE (render target)..."
    docker build --target render -t "$IMAGE" . || die "docker build failed. The render stage comes from the Lab 8 Dockerfile patch."
    envfile="$(mktemp)"; chmod 600 "$envfile"
    docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$app_id" \
      | grep -Ev '^(PATH|HOSTNAME|HOME|PWD|PORT|DB_DATABASE|)=' | grep -v '^$' > "$envfile"
    docker rm -f "$NAME" >/dev/null 2>&1
    docker run -d --name "$NAME" --network "$net" --env-file "$envfile" \
      -e "DB_DATABASE=$RESTORE_DB" -e PORT=10000 -p "127.0.0.1:${PORT_HOST}:10000" "$IMAGE" >/dev/null
    rc=$?; rm -f "$envfile"
    [ $rc -eq 0 ] || die "docker run failed."
    echo "$(stamp) started $NAME on http://127.0.0.1:${PORT_HOST}  network=$net"
    echo "effective DB_DATABASE in the copy: $(docker exec "$NAME" printenv DB_DATABASE)   (source app: $(docker compose exec -T "$APP_SERVICE" printenv DB_DATABASE | tr -d '\r'))"
    for i in $(seq 1 30); do
      code="$(curl --max-time 5 -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT_HOST}/health/ready" 2>/dev/null)"
      [ "$code" = "200" ] && { echo "$(stamp) readiness on port ${PORT_HOST}: HTTP 200"; exit 0; }
      sleep 2
    done
    echo "$(stamp) readiness still HTTP ${code:-000}. Check: docker logs $NAME"; exit 2
    ;;
  stop)
    docker rm -f "$NAME" && echo "$(stamp) stopped $NAME"
    ;;
  *)
    sed -n '2,12p' "$0"; exit 1 ;;
esac
