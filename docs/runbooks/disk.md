# Runbook: disk / inodes

**Alerts:** DiskUsageWarning (>75%), DiskUsageCritical (>85%), DiskWillFillIn24h, InodesCritical (>90%)

1. Find what grew: `df -h`, `df -i`, then `sudo du -xh --max-depth=2 /srv /var/lib/docker | sort -h | tail -20`
2. Docker is the usual suspect:
   - `docker system df` – images, build cache, volumes
   - `docker image prune -a --filter "until=168h"` and `docker builder prune --filter "until=168h"`
3. Logs: daemon log rotation is set in `host/docker/daemon.json`; check `/var/log` and `journalctl --disk-usage` (`journalctl --vacuum-size=500M`).
4. Backups: local copies older than 7 days are deleted by `pg-backup.sh`; check that the job is running.
5. Prometheus TSDB: retention is `PROMETHEUS_RETENTION` – lower it if the TSDB is the cause.
6. If none of the above: grow the block volume, then `resize2fs`.
