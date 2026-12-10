# Runbook: container crash loop / OOM kill

**Alerts:** ContainerCrashLoop (>2 restarts in 15m), ContainerOomKilled

1. `docker ps -a --filter name=<name>` and `docker inspect <name> --format '{{.State.ExitCode}} {{.State.OOMKilled}}'`
2. `docker logs --tail 200 <name>` – last error before exit.
3. Exit 137 + OOMKilled=true → see memory runbook; raise or set `mem_limit`.
4. Config error after a deploy → roll back to the previous image tag in `.env` and `docker compose up -d`.
5. Dependency down (Postgres/Redis) → fix the dependency first; healthchecks show it.
