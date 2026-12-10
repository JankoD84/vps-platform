# Runbook: CPU

**Alerts:** CpuUsageWarning (>85% for 10m), CpuUsageCritical (>95% for 5m)

1. `docker stats --no-stream` / cAdvisor dashboard → which container.
2. CI runner jobs are the usual cause on this host – check running Forgejo jobs before restarting anything.
3. If it's a runaway process: capture `top -b -n1 > /tmp/top.txt` first, then restart the service.
4. Recurring: limit `cpus:` for the service or move the workload.
