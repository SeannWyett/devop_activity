#!/usr/bin/env bash
# Lab 11 helper: counts, backup, create/restore a separate database, compare.  Local MySQL in Docker Compose.
# Run in Git Bash from the repository root (where compose.yaml is). MySQL is NOT published to the host in this project,
# so every database command goes through "docker compose exec" on the db service.
#
#   export DB_ROOT_PASSWORD='...'        # the same value compose.yaml uses; never put it in a file
#   export SRC_DB=laravel_request_system # your SOURCE database name (check .env.container)
#
#   bash scripts/lab11-db.sh counts [DB]        row counts + the BACKUP-LAB-11 record (default DB = source)
#   bash scripts/lab11-db.sh backup             consistent dump -> ~/lab11-backups/ (outside the repo), checksum, record file
#   bash scripts/lab11-db.sh create-restore-db  create the EMPTY restore database and prove it has no tables
#   bash scripts/lab11-db.sh restore            load the dump into the restore database (prints start/end/seconds)
#   bash scripts/lab11-db.sh compare            source vs restored: row counts and the record, MATCH / MISMATCH
#   bash scripts/lab11-db.sh drop-restore-db    clean up after the exercise (asks first; never touches the source)
#
# Settings (env vars, optional): RESTORE_DB=lab11_restore  DB_SERVICE=db  DB_USER=root  TABLES="users requests"
#   BACKUP_DIR=$HOME/lab11-backups  BACKUP_FILE=lab11_backup.sql
#   RECORD_TABLE=requests  RECORD_LABEL_COLUMN=item_name  RECORD_LABEL=BACKUP-LAB-11  RECORD_COLUMNS="id,user_id,status"
#   (adjust RECORD_* and TABLES to your real table and column names; run "DESCRIBE requests" if unsure)
# Why root? It is a private throwaway container. The handout's separate lab_backup / lab_restore accounts are fine too:
#   set DB_USER=lab_backup and DB_ROOT_PASSWORD to that account's password.

set -u
DB_SERVICE="${DB_SERVICE:-db}"
DB_USER="${DB_USER:-root}"
SRC_DB="${SRC_DB:-laravel_request_system}"
RESTORE_DB="${RESTORE_DB:-lab11_restore}"
TABLES="${TABLES:-users requests}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/lab11-backups}"
BACKUP_FILE="${BACKUP_FILE:-lab11_backup.sql}"
DUMP="$BACKUP_DIR/$BACKUP_FILE"
RECORD_TABLE="${RECORD_TABLE:-requests}"
RECORD_LABEL_COLUMN="${RECORD_LABEL_COLUMN:-item_name}"
RECORD_LABEL="${RECORD_LABEL:-BACKUP-LAB-11}"
RECORD_COLUMNS="${RECORD_COLUMNS:-id,user_id,status}"

stamp() { date '+%Y-%m-%d %H:%M:%S'; }
die()   { echo "ERROR: $*" >&2; exit 1; }
[ -n "${DB_ROOT_PASSWORD:-}" ] || die "DB_ROOT_PASSWORD is not set. In Git Bash:  export DB_ROOT_PASSWORD='your-local-root-password'"

# One place that talks to the database. MYSQL_PWD keeps the password off the command line.
dbx() { docker compose exec -T -e MYSQL_PWD="$DB_ROOT_PASSWORD" "$DB_SERVICE" "$@"; }
sql() { local db="$1"; shift; dbx mysql -u "$DB_USER" -N -B "$db" -e "$*"; }   # tab-separated, no header

snapshot() {   # prints a stable text snapshot of one database
  local db="$1" t
  echo "database: $db"
  for t in $TABLES; do
    printf 'rows %-12s %s\n' "$t" "$(sql "$db" "SELECT COUNT(*) FROM \`$t\`;" | tr -d '\r')"
  done
  echo "record ($RECORD_COLUMNS) where $RECORD_LABEL_COLUMN like '%$RECORD_LABEL%':"
  sql "$db" "SELECT $RECORD_COLUMNS FROM \`$RECORD_TABLE\` WHERE \`$RECORD_LABEL_COLUMN\` LIKE '%$RECORD_LABEL%' ORDER BY id;" | tr -d '\r'
}

in_git_repo() {   # true if $1 is inside the current git work tree
  local top; top="$(git rev-parse --show-toplevel 2>/dev/null)" || return 1
  case "$(cd "$(dirname "$1")" 2>/dev/null && pwd)/" in "$top"/*) return 0 ;; *) return 1 ;; esac
}

case "${1:-}" in
  counts)
    snapshot "${2:-$SRC_DB}"
    ;;

  backup)
    mkdir -p "$BACKUP_DIR" && chmod 700 "$BACKUP_DIR" 2>/dev/null
    in_git_repo "$DUMP" && die "$DUMP is inside the Git repository. Use BACKUP_DIR outside the project."
    echo "Backup start : $(stamp)   source=$SRC_DB   (keep test writes paused)"
    snapshot "$SRC_DB" > "$BACKUP_DIR/baseline_counts.txt" || die "cannot read the source database"
    dbx mysqldump --single-transaction --quick -u "$DB_USER" "$SRC_DB" > "$DUMP"
    rc=$?
    done_at="$(stamp)"
    [ $rc -eq 0 ] || die "mysqldump exited with code $rc. Do not use $DUMP."
    [ -s "$DUMP" ] || die "dump file is empty."
    tail -n 3 "$DUMP" | grep -q "Dump completed" || die "dump has no 'Dump completed' trailer: it is incomplete."
    chmod 600 "$DUMP" 2>/dev/null
    size="$(wc -c < "$DUMP" | tr -d ' ')"
    sum="$(sha256sum "$DUMP" | cut -d' ' -f1)"
    {
      echo "Backup record (no secrets)"
      echo "scope            : database $SRC_DB (tables: all)   uploaded files: none"
      echo "method           : mysqldump --single-transaction --quick (consistent snapshot, InnoDB), via docker compose exec"
      echo "completed at     : $done_at"
      echo "file             : $DUMP"
      echo "size (bytes)     : $size"
      echo "sha256           : $sum"
      echo "permissions      : $(ls -l "$DUMP" | cut -c1-10) (owner only)"
      echo "--- baseline ---"; cat "$BACKUP_DIR/baseline_counts.txt"
    } | tee "$BACKUP_DIR/backup_record.txt"
    echo "Backup done  : $done_at"
    ;;

  create-restore-db)
    [ "$RESTORE_DB" != "$SRC_DB" ] || die "RESTORE_DB must differ from the source database."
    existing="$(sql information_schema "SELECT COUNT(*) FROM tables WHERE table_schema='$RESTORE_DB';" | tr -d '\r')"
    if [ "${existing:-0}" != "0" ]; then die "$RESTORE_DB already has $existing tables. Choose another RESTORE_DB; never restore over existing data."; fi
    dbx mysql -u "$DB_USER" -e "CREATE DATABASE IF NOT EXISTS \`$RESTORE_DB\`;" || die "could not create $RESTORE_DB"
    echo "$(stamp)  database $RESTORE_DB exists (name differs from source $SRC_DB)"
    echo "tables in $RESTORE_DB: $(sql information_schema "SELECT COUNT(*) FROM tables WHERE table_schema='$RESTORE_DB';" | tr -d '\r')  (must be 0)"
    ;;

  restore)
    [ "$RESTORE_DB" != "$SRC_DB" ] || die "RESTORE_DB must differ from the source database."
    [ -s "$DUMP" ] || die "backup file $DUMP not found."
    n="$(sql information_schema "SELECT COUNT(*) FROM tables WHERE table_schema='$RESTORE_DB';" | tr -d '\r')"
    [ "${n:-x}" = "0" ] || die "$RESTORE_DB is missing or not empty (tables: ${n:-?}). Run create-restore-db first."
    t0=$(date +%s); echo "Restore START (recovery timer): $(stamp)"
    dbx mysql -u "$DB_USER" "$RESTORE_DB" < "$DUMP"
    rc=$?
    t1=$(date +%s); echo "Restore END   (database loaded): $(stamp)   exit code $rc   $((t1-t0)) s for the load alone"
    [ $rc -eq 0 ] || die "restore command failed (exit $rc). Record the message above."
    echo "The recovery timer keeps running until the application checks pass (handout step 9)."
    ;;

  compare)
    a="$(snapshot "$SRC_DB")"; b="$(snapshot "$RESTORE_DB")"
    echo "$a"; echo; echo "$b"; echo
    if [ "$(echo "$a" | tail -n +2)" = "$(echo "$b" | tail -n +2)" ]; then
      echo "RESULT: MATCH (row counts and the $RECORD_LABEL record are identical)"
    else
      echo "RESULT: MISMATCH (diff below: '<' source, '>' restored)"
      diff <(echo "$a" | tail -n +2) <(echo "$b" | tail -n +2)
      exit 1
    fi
    ;;

  drop-restore-db)
    [ "$RESTORE_DB" != "$SRC_DB" ] || die "refusing: RESTORE_DB equals the source database."
    read -r -p "Drop database $RESTORE_DB (NOT $SRC_DB)? type yes: " ans
    [ "$ans" = "yes" ] || { echo "cancelled"; exit 0; }
    dbx mysql -u "$DB_USER" -e "DROP DATABASE \`$RESTORE_DB\`;" && echo "$(stamp) dropped $RESTORE_DB"
    ;;

  *)
    sed -n '2,24p' "$0"; exit 1 ;;
esac
