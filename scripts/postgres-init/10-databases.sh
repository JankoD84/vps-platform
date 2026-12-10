#!/usr/bin/env bash
# One database + one least-privilege role per service. Runs once, on first init.
# Passwords come from the environment, never from this file.
set -euo pipefail

create_db() {
  local db="$1" role="$2" password="$3"
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<SQL
CREATE ROLE ${role} LOGIN PASSWORD '${password}';
CREATE DATABASE ${db} OWNER ${role};
REVOKE ALL ON DATABASE ${db} FROM PUBLIC;
SQL
}

create_db forgejo forgejo "${FORGEJO_DB_PASSWORD:?}"
create_db n8n n8n "${N8N_DB_PASSWORD:?}"
