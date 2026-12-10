# vps-platform

Sanitized reference configuration of the small self-hosted platform I run for my own
projects on a Scaleway VPS (Ubuntu 24.04, 4 vCPU / 16 GB): internal Git and CI, databases,
monitoring and alerting — with **no inbound web ports** on the host.

Secrets, domains, hostnames, IPs and IDs are replaced with placeholders (`<DOMAIN>`, `<SECRET>`, …).
Status of every component is listed explicitly below: **In use** vs **Planned**.

## Architecture

```mermaid
flowchart LR
    user([Me / browser]) -->|HTTPS| cf[Cloudflare edge<br/>Access policies]
    apphost[Other servers<br/>Grafana Alloy] -->|remote_write + service token| cf
    cf -->|outbound tunnel, QUIC| cfd

    subgraph VPS[VPS - UFW default-deny, only SSH open]
      cfd[cloudflared] --> caddy[Caddy]
      caddy --> grafana[Grafana]
      caddy --> forgejo[Forgejo]
      caddy --> kuma[Uptime Kuma]
      caddy -->|POST /api/v1/write only| prom[Prometheus]
      prom --> nodeexp[node-exporter]
      prom --> cadvisor[cAdvisor]
      forgejo --> pg[(PostgreSQL)]
      runner[Forgejo runner] --> dproxy[docker-socket-proxy]
      redis[(Redis)]
    end

    grafana -->|alerts| tg[Telegram]
```

## Components

| Area | What | Status |
|---|---|---|
| Edge | Cloudflare Tunnel (`cloudflared`) → Caddy; no published ports | In use |
| Access | Cloudflare Access: owner-only email policy (Git, automation), Access on Grafana, service token for metrics ingestion; Uptime Kuma uses its own auth | In use |
| Data | PostgreSQL 17 (one DB + role per service), Redis 8 (password, AOF + RDB) on an internal-only network | In use |
| Git / CI | Forgejo + self-hosted runner (labels: `self-hosted`, `linux`, `python-ci`, `node-ci`); GitHub Actions stays primary CI for PR quality gates | In use |
| Metrics | Prometheus, node-exporter, cAdvisor; other servers push via Grafana Alloy `remote_write` | In use |
| Dashboards & alerts | Grafana; host/container alert rules with a runbook per alert, delivered to Telegram | In use |
| Uptime | Uptime Kuma | In use |
| Backups | `pg_dump -Fc` → SHA-256 → off-site object storage (rclone, versioned bucket); weekly automated restore test in a network-less container | In use on the production DB server; rollout to this host planned |
| Host hardening | Key-only SSH, no root login, `AllowUsers`, UFW default-deny + SSH rate limit, fail2ban, unattended-upgrades, Docker `live-restore` + log rotation | In use |
| Logs | Loki for centralized logs | **Planned** |
| IaC | OpenTofu (Cloudflare DNS / Tunnel / Access) + Ansible (host baseline) | **Planned** — see [`iac/`](iac/README.md) |

## Design decisions

- **No inbound web traffic.** `cloudflared` holds an outbound tunnel; UFW denies everything except rate-limited SSH. Nothing in `stacks/` has a `ports:` mapping.
- **Authenticate at the edge.** Cloudflare Access checks identity before a request reaches the VPS. The metrics ingestion hostname accepts only a service token, and Caddy additionally allows only `POST /api/v1/write` — a leaked token can write samples but cannot read data.
  Verified behaviour: write without token → `403`, query with the ingestion token → `403`.
- **Push, don't scrape, across hosts.** Exporters on other servers are not published on host ports; Alloy pushes to the central Prometheus.
- **Segmented Docker networks.** `platform-edge`, `platform-apps`, `platform-monitoring`, `platform-ci`, and `platform-data` (`--internal`, no route out). Stacks attach as `external`, so each stack deploys independently.
- **CI runner never gets the raw Docker socket** — it talks to a filtering socket proxy.
- **A backup is only a backup after a restore.** The restore test checks the checksum, restores into an isolated container and compares the table count.
- **Every alert has a runbook.** Alert annotations link to [`docs/runbooks/`](docs/runbooks/).

## Layout

```
stacks/        edge | data | git | monitoring   (one Compose project each)
config/        caddy, prometheus (+ alert rules), grafana provisioning, alloy
host/          sshd, ufw, fail2ban, docker daemon.json, systemd units
scripts/       networks, postgres init, backup, restore verification
docs/runbooks/ one runbook per alert group
iac/           planned OpenTofu + Ansible
```

## Deploy (manual today, Ansible planned)

```bash
# host baseline
sudo cp host/ssh/10-hardening.conf /etc/ssh/sshd_config.d/ && sudo systemctl reload ssh
sudo bash host/ufw.sh
sudo cp host/fail2ban/jail.local /etc/fail2ban/ && sudo systemctl restart fail2ban
sudo cp host/docker/daemon.json /etc/docker/ && sudo systemctl restart docker

# platform
bash scripts/create-networks.sh
cp .env.example .env   # fill in real values, keep out of git
for s in data edge monitoring git; do docker compose --env-file .env -f stacks/$s/compose.yml up -d; done
```

## CI

[`validate.yml`](.github/workflows/validate.yml) runs on every PR: `docker compose config` for each stack,
`promtool check config` (incl. alert rules), `caddy validate`, `alloy fmt`, `shellcheck`, and `gitleaks`.

## License

MIT
