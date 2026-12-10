# Infrastructure as Code — planned

Today the host is configured with the files in this repo (Compose, Caddy, Prometheus,
systemd units, shell scripts) plus manual steps documented in the main README.
Next steps, in order:

1. **OpenTofu — Cloudflare** (`iac/cloudflare/`): DNS records, Tunnel ingress routes and
   Access applications/policies as code, with remote state and `tofu plan` in CI.
2. **Ansible — host baseline** (`iac/ansible/`): SSH hardening, UFW, fail2ban,
   unattended-upgrades, Docker daemon config and the shared networks — idempotent,
   so a fresh VPS can be rebuilt from scratch.
3. **CI:** `tofu fmt -check`, `tofu validate`, `ansible-lint` on every PR.

Nothing in this folder is implemented yet. It is listed so the status is explicit.
