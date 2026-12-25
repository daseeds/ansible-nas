# 02: Add the opt-in Tailscale role and Serve exposure

**What to build:** A new default-off `tailscale` application role, included in the canonical installation playbook, runs a pinned `tailscale/tailscale` container on the NAS host as a tagged tailnet machine node named `athena` with `tag:athena`. The container uses kernel/TUN networking for streaming throughput, persists its Tailscale state, stores no enrollment key, and exposes Jellyfin only through a templated Tailscale Serve HTTPS endpoint at `https://athena.kooka-pleco.ts.net/` proxying to `http://192.168.1.99:8096`. Disabling the role stops and removes the container while preserving state.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [x] The role is default-off through `tailscale_enabled`, included in the canonical installation playbook with a `tailscale` tag, and has a Molecule scenario.
- [x] When enabled, it runs the official `tailscale/tailscale` image with an explicit, inventory-overridable pinned version, configurable memory limit, `unless-stopped` restart policy, default bridge networking, no published host ports, and no Traefik labels.
- [x] The container uses kernel networking (`TS_USERSPACE=false`) with `/dev/net/tun` and the minimal capabilities required for TUN mode; it does not use host networking.
- [x] The node joins as hostname `athena` with `tag:athena`, and its state persists under the NAS host's Docker data directory with `TS_AUTH_ONCE=true`.
- [x] No enrollment auth key is stored in or injected from the repository, Ansible Vault, inventory, or container configuration; the role starts without an auth key and documents the operator-supplied one-time enrollment and fresh-state restore workflow, including auth-key expiry and persistent node authentication semantics.
- [x] A templated Tailscale Serve configuration, mounted through `TS_SERVE_CONFIG`, publishes tailnet-only HTTPS port 443 for `athena.kooka-pleco.ts.net` and proxies `/` to `http://192.168.1.99:8096`; Funnel is not configured.
- [x] Tailscale hardening is documented and verified in configuration: no Tailscale SSH, no subnet routes, no exit node, no accepting routes, split-tunnel behavior, and MagicDNS/HTTPS certificates as operator prerequisites.
- [x] When disabled, the role stops and removes the `tailscale` container while preserving its state and configuration directories.
- [x] The Molecule scenario verifies default-off removal, enabled running state, pinned image, kernel/TUN configuration, mounts, no published ports, no Traefik labels, no stored auth key, and rendered Serve configuration targeting Jellyfin.
- [x] Role documentation covers admin-console prerequisites, the manually applied tailnet policy for `tag:athena` allowing only TCP 443 from authorized members with default-deny, enrollment/restore, secret handling, pinned image updates, and troubleshooting.
- [x] Available Ansible syntax, Ansible lint, YAML lint, Markdown lint, website build, and Molecule checks pass or distinguish new findings from the documented repository lint baseline.

## Answer

Implemented on integration branch `jellyfin-tailnet-access` in `23389c2b` and merged in `4f445950`, with review follow-up fixes in `dd47f6eb` / `937fe951` and Molecule verification fixes in `21f9e1e5` / `6f6a8bc5` and `3706688b` / `640dd9d1`.

The default-off `tailscale` role is included in `nas-reorder.yml` with a `tailscale` tag. When enabled it runs `tailscale/tailscale:v1.106.6` (inventory-overridable), `256m` memory, `unless-stopped`, bridge networking, no published host ports or Traefik labels, `TS_USERSPACE=false` with `/dev/net/tun` and `NET_ADMIN`/`NET_RAW`, `TS_HOSTNAME`, `tag` advertising, `TS_STATE_DIR` under `{{ docker_home }}/tailscale/state`, `TS_AUTH_ONCE=true`, and `TS_SERVE_CONFIG=/config/serve.json`. The templated Serve config publishes tailnet HTTPS on 443 for the configured MagicDNS name and proxies `/` to the configured Jellyfin upstream, with Funnel disabled. No auth key is stored or injected. Deployment-specific values live in the `daseeds` inventory; role defaults, docs, and Molecule tests use generic/test-safe values. Disabling removes the container while preserving state and configuration directories.

Role docs cover admin-console prerequisites, manual default-deny TCP 443 ACL policy, one-time enrollment and fresh-state restore, auth-key expiry semantics, pinned image updates, hardening, and troubleshooting. Tailscale Molecule verification covers opt-in defaults, pinned image, kernel/TUN configuration, device and capabilities, mounts, no ports/Traefik labels, no auth key, hardening flags, rendered Serve configuration, daseeds settings, and stopped-state preservation.

Validation: Ansible syntax check, website build, changed-file YAML/Ansible/Markdown lint, and Tailscale Molecule converge/verify/side_effect/stopped verification passed. Full-repo lint findings remain in the documented pre-existing baseline; Molecule idempotence was not reached because the repository-wide `pull: true` container pattern reports changed under the available Docker/Podman versions. Live enrollment and acceptance checks remain operator steps on `athena`.
