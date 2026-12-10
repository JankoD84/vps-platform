# Runbook: Prometheus target down

**Alert:** PrometheusTargetDown (`up == 0` for 3m)

1. Grafana → Explore → `up` – which job/instance.
2. `docker compose -f stacks/<stack>/compose.yml ps` – is the container running / healthy?
3. Network: target must be on `platform-monitoring`. `docker network inspect platform-monitoring`.
4. Remote hosts (remote_write): no data at all usually means the Cloudflare Access service token expired or was rotated – check Alloy logs on that host for 403.
