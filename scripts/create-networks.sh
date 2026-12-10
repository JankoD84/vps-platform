#!/usr/bin/env bash
# Shared Docker networks. Stacks attach to them as `external`, so each stack can
# be redeployed independently. `platform-data` is internal: no route out.
set -euo pipefail

create() {
  local name="$1"; shift
  docker network inspect "$name" >/dev/null 2>&1 || docker network create "$@" "$name"
}

create platform-edge
create platform-apps
create platform-monitoring
create platform-ci
create platform-data --internal
