# 02: Add the opt-in Tailscale role and Serve exposure

**What to build:** A new default-off `tailscale` application role, included in the canonical installation playbook, runs a pinned `tailscale/tailscale` container on the NAS host as a tagged tailnet machine node named `athena` with `tag:athena`. The container uses kernel/TUN networking for streaming throughput, persists its Tailscale state, stores no enrollment key, and exposes Jellyfin only through a templated Tailscale Serve HTTPS endpoint at `https://athena.kooka-pleco.ts.net/` proxying to `http://192.168.1.99:8096`. Disabling the role stops and removes the container while preserving state.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] The role is default-off through `tailscale_enabled`, included in the canonical installation playbook with a `tailscale` tag, and has a Molecule scenario.
- [ ] When enabled, it runs the official `tailscale/tailscale` image with an explicit, inventory-overridable pinned version, configurable memory limit, `unless-stopped` restart policy, default bridge networking, no published host ports, and no Traefik labels.
- [ ] The container uses kernel networking (`TS_USERSPACE=false`) with `/dev/net/tun` and the minimal capabilities required for TUN mode; it does not use host networking.
- [ ] The node joins as hostname `athena` with `tag:athena`, and its state persists under the NAS host's Docker data directory with `TS_AUTH_ONCE=true`.
- [ ] No enrollment auth key is stored in or injected from the repository, Ansible Vault, inventory, or container configuration; the role starts without an auth key and documents the operator-supplied one-time enrollment and fresh-state restore workflow, including auth-key expiry and persistent node authentication semantics.
- [ ] A templated Tailscale Serve configuration, mounted through `TS_SERVE_CONFIG`, publishes tailnet-only HTTPS port 443 for `athena.kooka-pleco.ts.net` and proxies `/` to `http://192.168.1.99:8096`; Funnel is not configured.
- [ ] Tailscale hardening is documented and verified in configuration: no Tailscale SSH, no subnet routes, no exit node, no accepting routes, split-tunnel behavior, and MagicDNS/HTTPS certificates as operator prerequisites.
- [ ] When disabled, the role stops and removes the `tailscale` container while preserving its state and configuration directories.
- [ ] The Molecule scenario verifies default-off removal, enabled running state, pinned image, kernel/TUN configuration, mounts, no published ports, no Traefik labels, no stored auth key, and rendered Serve configuration targeting Jellyfin.
- [ ] Role documentation covers admin-console prerequisites, the manually applied tailnet policy for `tag:athena` allowing only TCP 443 from authorized members with default-deny, enrollment/restore, secret handling, pinned image updates, and troubleshooting.
- [ ] Available Ansible syntax, Ansible lint, YAML lint, Markdown lint, website build, and Molecule checks pass or distinguish new findings from the documented repository lint baseline.
