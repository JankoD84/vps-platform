#!/usr/bin/env bash
# Weekly restore test. A backup that has never been restored is not a backup.
# Restores the latest off-site dump into a throwaway container with NO network
# and compares the table count with the expected value.
set -euo pipefail

: "${RCLONE_REMOTE:?}"
: "${DB:?}"                    # database to verify
: "${EXPECTED_TABLES:?}"       # e.g. 65
: "${PG_IMAGE:=postgres:17}"

work="$(mktemp -d)"
trap 'docker rm -f restore-verify >/dev/null 2>&1 || true; rm -rf "$work"' EXIT

latest="$(rclone lsf --dirs-only "$RCLONE_REMOTE" | sort | tail -n1)"
rclone copy "$RCLONE_REMOTE/${latest%/}" "$work" --include "$DB.dump*"
(cd "$work" && sha256sum -c "$DB.dump.sha256")

docker run -d --name restore-verify --network none \
  -e POSTGRES_PASSWORD=verify -v "$work:/restore:ro" "$PG_IMAGE" >/dev/null
until docker exec restore-verify pg_isready -U postgres >/dev/null 2>&1; do sleep 2; done

docker exec restore-verify createdb -U postgres "$DB"
docker exec restore-verify pg_restore -U postgres -d "$DB" --no-owner "/restore/$DB.dump"

tables="$(docker exec restore-verify psql -U postgres -d "$DB" -tAc \
  "select count(*) from information_schema.tables where table_schema not in ('pg_catalog','information_schema')")"

if [[ "$tables" -ne "$EXPECTED_TABLES" ]]; then
  echo "restore verify FAILED for $DB: $tables/$EXPECTED_TABLES tables" >&2
  exit 1
fi
echo "restore verify OK for $DB ($latest): $tables/$EXPECTED_TABLES tables"
