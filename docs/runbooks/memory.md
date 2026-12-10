# Runbook: memory / swap

**Alerts:** MemoryUsageWarning (>80%), MemoryUsageCritical (>90%), SwapUsageWarning (>50%), SwapUsageCritical (>75%)

1. Who is using it: Grafana → cAdvisor dashboard, or `docker stats --no-stream --format "table {{.Name}}\t{{.MemUsage}}" | sort -k2 -h`
2. Check for a leak: is one container's memory growing linearly over hours?
3. Short-term: `docker compose -f stacks/<stack>/compose.yml restart <service>`
4. Long-term: set `mem_limit` on the offender so it gets OOM-killed alone instead of starving the host.
5. Swap pressure with free RAM usually means a past spike – check the time series before acting.
