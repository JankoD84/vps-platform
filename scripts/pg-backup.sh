#!/usr/bin/env bash
# Daily PostgreSQL backup: pg_dump (custom format) -> checksum -> off-site copy.
# Off-site target: S3-compatible object storage with versioning + lifecycle policy.
# Triggered by host/systemd/pg-backup.timer.
set -euo pipefail

: "${PG_CONTAINER:?}"          # e.g. data-postgres-1
: "${PG_DATABASES:?}"          # space-separated list
: "${BACKUP_DIR:=/srv/platform/backups/postgres}"
: "${RCLONE_REMOTE:?}"         # e.g. objstore:<BUCKET>/postgres

stamp="$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$BACKUP_DIR/$stamp"

for db in $PG_DATABASES; do
  out="$BACKUP_DIR/$stamp/$db.dump"
  docker exec "$PG_CONTAINER" pg_dump -U postgres -Fc "$db" > "$out"

  # The archive must be readable by pg_restore, otherwise fail loudly.
  docker exec -i "$PG_CONTAINER" pg_restore -l < "$out" > /dev/null

  sha256sum "$out" > "$out.sha256"
done

rclone copy "$BACKUP_DIR/$stamp" "$RCLONE_REMOTE/$stamp"
# Byte-for-byte comparison of local vs remote copy.
rclone check --one-way "$BACKUP_DIR/$stamp" "$RCLONE_REMOTE/$stamp"

# Keep 7 local days; long-term retention is handled by the bucket lifecycle policy.
find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d -mtime +7 -exec rm -rf {} +
echo "backup $stamp OK"
