#!/usr/bin/env bash
# Default-deny inbound. SSH is the only open port, and it is rate-limited.
# Web traffic never arrives inbound: cloudflared keeps an OUTBOUND tunnel.
set -euo pipefail

ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw limit 22/tcp comment 'SSH (rate-limited)'
ufw --force enable
ufw status verbose
