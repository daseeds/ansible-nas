# 01: Manage the Cloudflare Tunnel container with a new opt-in role

**What to build:** A default-off Cloudflare Tunnel application role wired into the canonical installation flow. When enabled, it runs a container named `cloudflare-tunnel` from a pinned, inventory-overridable `cloudflare/cloudflared` image, with the vault-backed tunnel token passed through the `TUNNEL_TOKEN` environment variable. The container uses default bridge networking, a configurable memory limit, an unless-stopped restart policy, and no published ports or Traefik labels. It starts with `tunnel run`, relying on the image entrypoint for `--no-autoupdate`, and leaves dashboard-managed ingress untouched. Disabling the role stops and removes the container. Missing or placeholder tokens fail clearly before startup. A Molecule scenario with a syntactically valid dummy token verifies container running state when enabled, absence when disabled, and token validation behavior.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [x] Role exists with default-off enablement, role-level token variable sourced from the vault-prefixed secret with an empty fallback, and configurable container/image/memory settings.
- [x] Role is included in the canonical installation playbook with its tag and remains disabled by default.
- [x] Enabled role validates the token and starts the managed container with the pinned image, token via `TUNNEL_TOKEN`, bridge networking, memory limit, unless-stopped policy, and no ports or Traefik labels.
- [x] Disabled role stops and removes the managed container.
- [x] Molecule scenario verifies running state when enabled, absent state when disabled, and clear failure for missing or placeholder tokens.
- [x] Role defaults, tasks, and Molecule files pass Ansible syntax and lint checks where the validation environment permits.

## Answer

Implemented on `cloudflare-tunnel` in `393803bb`, with the validation failure-message fix in `301d8365`, merged in `246186ee`, and code-review fixes in `97208699`, `3e9e83a2`, and `004cd612`.

The new default-off `cloudflare_tunnel` role runs `cloudflare/cloudflared:2026.12.2` as `cloudflare-tunnel` with `TUNNEL_TOKEN`, bridge networking, a 256 MB limit, no ports or Traefik labels, and `tunnel run` over the unchanged image entrypoint. Disabling removes the container. Its Molecule scenario covers running/absent state, configuration, and invalid/missing/placeholder token failure with a validly encoded dummy token.

Ansible syntax check, Ansible lint for the role, and YAML lint passed. Molecule could not run here because no container runtime or Molecule CLI is available; the operator must still run the scenario where a container API exists and perform the manual acceptance on `athena`.
