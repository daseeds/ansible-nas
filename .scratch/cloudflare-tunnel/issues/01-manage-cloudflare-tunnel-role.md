# 01: Manage the Cloudflare Tunnel container with a new opt-in role

**What to build:** A default-off Cloudflare Tunnel application role wired into the canonical installation flow. When enabled, it runs a container named `cloudflare-tunnel` from a pinned, inventory-overridable `cloudflare/cloudflared` image, with the vault-backed tunnel token passed through the `TUNNEL_TOKEN` environment variable. The container uses default bridge networking, a configurable memory limit, an unless-stopped restart policy, and no published ports or Traefik labels. It starts with `tunnel run`, relying on the image entrypoint for `--no-autoupdate`, and leaves dashboard-managed ingress untouched. Disabling the role stops and removes the container. Missing or placeholder tokens fail clearly before startup. A Molecule scenario with a syntactically valid dummy token verifies container running state when enabled, absence when disabled, and token validation behavior.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Role exists with default-off enablement, role-level token variable sourced from the vault-prefixed secret with an empty fallback, and configurable container/image/memory settings.
- [ ] Role is included in the canonical installation playbook with its tag and remains disabled by default.
- [ ] Enabled role validates the token and starts the managed container with the pinned image, token via `TUNNEL_TOKEN`, bridge networking, memory limit, unless-stopped policy, and no ports or Traefik labels.
- [ ] Disabled role stops and removes the managed container.
- [ ] Molecule scenario verifies running state when enabled, absent state when disabled, and clear failure for missing or placeholder tokens.
- [ ] Role defaults, tasks, and Molecule files pass Ansible syntax and lint checks where the validation environment permits.
