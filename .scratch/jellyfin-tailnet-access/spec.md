# Secure remote Jellyfin access through a private Tailscale tailnet

Status: resolved

## Problem Statement

The NAS host `athena` runs Jellyfin on the LAN at `192.168.1.99:8096`. The operator needs to reach Jellyfin securely from the internet without publishing Jellyfin through Cloudflare Tunnel, whose terms of service prohibit using the free tunnel for video streaming. Traefik is disabled, and the repository has no remote-access role for Jellyfin or Tailscale.

The operator wants VPN-only remote access through the private Tailscale tailnet `kooka-pleco.ts.net`: no public Jellyfin hostname, no router port forwarding, no reverse proxy exposed to the internet, and no Jellyfin route in Cloudflare Tunnel. Remote access must be limited to authorized devices on the tailnet, expose only Jellyfin over Tailscale Serve HTTPS, keep ordinary internet traffic off the tunnel, and remain manageable through the canonical Ansible-NAS deployment flow.

The existing Cloudflare Tunnel role and its Glances and Immich routes remain unchanged and out of scope.

## Solution

Add an opt-in `tailscale` application role to the canonical Ansible-NAS installation flow. When enabled for the `daseeds` deployment, the role runs a pinned `tailscale/tailscale` container on `athena` as a tagged tailnet machine node named `athena` with `tag:athena`. The container uses kernel networking (TUN mode) for streaming throughput, persists its Tailscale state, publishes no host ports, and exposes no Traefik labels.

Tailscale Serve publishes Jellyfin only on the node's tailnet HTTPS endpoint, `https://athena.kooka-pleco.ts.net/`, proxying to Jellyfin at `http://192.168.1.99:8096`. The Jellyfin role gains a configurable bind address, and the `daseeds` deployment binds Jellyfin's published port only to `192.168.1.99:8096`.

No enrollment credential is stored in the repository, Ansible Vault, inventory, or container configuration. On initial enrollment or after a fresh state volume, the operator supplies a tagged auth key through a documented one-time workflow. A manually managed tailnet policy grants authorized tailnet members access only to `tag:athena` on TCP 443 and denies all other paths. Tailscale SSH, Funnel, subnet routes, and an exit node remain disabled; MagicDNS and HTTPS certificates are enabled. Disabling the role stops and removes the container while preserving the persisted state directory.

## User Stories

1. As the NAS operator, I want remote Jellyfin access kept off the public internet, so that Jellyfin has no public hostname or listener and no router port forwarding is required.
2. As the NAS operator, I want Jellyfin reached through a private Tailscale tailnet, so that remote media access uses WireGuard encryption without Cloudflare Tunnel's streaming restrictions.
3. As the NAS operator, I want Cloudflare Tunnel unchanged for Glances and Immich, so that this work does not alter existing remote access for other services.
4. As the NAS operator, I want no Jellyfin route ever published through Cloudflare Tunnel, so that Jellyfin traffic does not violate Cloudflare's terms of service.
5. As the NAS operator, I want the Tailscale role disabled by default, so that other deployments are unaffected unless they opt in.
6. As the NAS operator, I want the Tailscale role enabled only for the `daseeds` deployment, so that `athena` receives the service through the normal inventory flow.
7. As the NAS operator, I want the role included in the canonical `nas-reorder.yml` playbook, so that a normal deployment applies it.
8. As the NAS operator, I want Tailscale to run as a container on `athena` rather than as a host package, so that it follows the repository's container-managed approach.
9. As the NAS operator, I want the container to join the tailnet as a machine node named `athena`, so that the node identity matches the NAS host and its tailnet DNS name is `athena.kooka-pleco.ts.net`.
10. As the NAS operator, I want the node tagged `tag:athena`, so that tailnet access policy and enrollment credentials identify it as the NAS service host rather than a personal device.
11. As a remote viewer, I want to open `https://athena.kooka-pleco.ts.net/` from a tailnet device, so that I reach Jellyfin over a valid HTTPS certificate without exposing it publicly.
12. As a remote viewer, I want Jellyfin served only over tailnet HTTPS on port 443, so that I do not connect directly to Jellyfin's HTTP port over the tailnet.
13. As the NAS operator, I want Jellyfin's container port bound only to `192.168.1.99:8096`, so that Jellyfin is not listening on all host interfaces as a side effect of remote access.
14. As a LAN user, I want Jellyfin to remain available at `http://192.168.1.99:8096`, so that local access is unchanged.
15. As the NAS operator, I want the Tailscale container to use kernel networking (TUN mode), so that remote streaming has the most efficient available WireGuard throughput.
16. As the NAS operator, I want the Tailscale container to use bridge networking with no published host ports and no Traefik labels, so that Tailscale itself adds no inbound listener on the NAS interfaces.
17. As the NAS operator, I want the pinned Tailscale image version configurable in inventory, so that image updates happen deliberately rather than through a floating tag.
18. As the NAS operator, I want Tailscale state persisted in a NAS host directory, so that the `athena` node keeps its identity across container restarts and deployments.
19. As the NAS operator, I want no enrollment auth key stored in Git, Ansible Vault, inventory, or container configuration, so that the enrollment credential is supplied only when needed.
20. As the NAS operator, I want a documented one-time enrollment procedure using a tagged auth key, so that I can enroll `athena` initially and restore a fresh state volume later.
21. As the NAS operator, I want the running node's authenticated identity to survive an expired enrollment key, so that only a lost state volume requires a new auth key.
22. As the NAS operator, I want the tailnet ACL policy documented and applied manually, so that only authorized tailnet members can reach `tag:athena` on TCP 443 and all other tailnet paths are denied.
23. As the NAS operator, I want MagicDNS and HTTPS certificates enabled for the tailnet, so that `athena.kooka-pleco.ts.net` resolves and serves a trusted certificate.
24. As the NAS operator, I want Tailscale SSH, Funnel, subnet routes, and exit node disabled, so that the remote-access solution exposes only Jellyfin and does not route remote internet traffic through the NAS.
25. As the NAS operator, I want Tailscale's features to use split tunnel semantics, so that remote devices keep normal internet browsing on their local connection.
26. As the NAS operator, I want disabling the role to stop and remove the Tailscale container while preserving state, so that the disabled state is observable and the node identity can be restored without re-enrollment.
27. As a future maintainer, I want user-facing documentation covering setup, tailnet policy, enrollment/restore, secret handling, image updates, and troubleshooting, so that the remote-access setup is repeatable.
28. As a future maintainer, I want the Jellyfin documentation to explain the LAN endpoint and the tailnet HTTPS endpoint, so that users understand how remote access differs from local access.
29. As a future maintainer, I want a Molecule scenario for the Tailscale role and an updated Jellyfin test for the bind address, so that role regressions are caught without a real tailnet credential.
30. As the NAS operator, I want manual tailnet acceptance checks documented for `athena`, so that real remote access, ACL enforcement, enrollment survival, and streaming throughput are verified with the real tailnet.
31. As a future maintainer, I want the **Tailnet** term recorded in `GLOSSARY.md`, so that repository language consistently refers to the private Tailscale network.

## Implementation Decisions

- Add one opt-in application role `tailscale`, default-off through `tailscale_enabled`, included in `nas-reorder.yml` with a `tailscale` tag and enabled only in `inventories/daseeds/group_vars/nas/nas.yml`.
- Run the official `tailscale/tailscale` image with an explicit inventory-overridable pinned version, a configurable memory limit, `unless-stopped` restart policy, and no published ports or Traefik labels.
- Run the container on the default Docker bridge network with `TS_USERSPACE=false`, `/dev/net/tun`, and the minimal capabilities required for kernel/TUN mode (`NET_ADMIN` and any required companion capability confirmed during implementation; no host networking).
- Set the tailnet hostname to `athena` using the container's Tailscale hostname configuration and join with `tag:athena`.
- Persist Tailscale state under the NAS host's Docker data directory (for example, `{{ docker_home }}/tailscale/state` mounted at `/var/lib/tailscale`) with `TS_STATE_DIR` and `TS_AUTH_ONCE=true`, so the node identity survives restarts and role re-runs.
- Do not store or inject an enrollment auth key in the repository, Ansible Vault, inventory, container environment, or committed files. Start the container without `TS_AUTHKEY`; document a one-time operator enrollment step using a tagged auth key generated in the Tailscale admin console, and ensure the key is supplied only for that step, not persisted by Ansible.
- Document that Tailscale auth keys expire after at most 90 days and that expiry affects only enrolling a new node identity: the authenticated `athena` node remains valid through its persisted state, and tagged nodes have node-key expiry disabled by default. If the state volume is lost after key expiry, the operator generates a new tagged key and repeats enrollment.
- Template a Tailscale Serve configuration file mounted into the container through `TS_SERVE_CONFIG` (mounted as a directory, as required by the container) that publishes tailnet-only HTTPS on 443 for `athena.kooka-pleco.ts.net` and proxies `/` to `http://192.168.1.99:8096`. Do not configure Funnel.
- Configure the Tailscale container for split tunnel semantics: no advertised subnet routes, no exit node, no `--accept-routes`, no Tailscale SSH, and no Funnel. Keep MagicDNS and HTTPS certificates enabled in the tailnet; these are operator prerequisites in the admin console.
- Document the manually managed tailnet policy: define `tag:athena` ownership for the operator and grant authorized tailnet members access only to `tag:athena` on TCP 443, with default-deny for all other ports and destinations. Do not store Tailscale API/OAuth credentials to automate policy management.
- Add a configurable Jellyfin host bind address (defaulting to current all-interface behavior for other deployments) and set it to `192.168.1.99` in `daseeds`, so Jellyfin publishes `192.168.1.99:8096:8096` and is not reachable on a Tailscale interface or all host interfaces.
- Do not change Jellyfin application configuration, users, libraries, media mounts, or `jellyfin_available_externally`; Jellyfin authentication remains in place behind the tailnet boundary.
- Keep the existing Cloudflare Tunnel role, its token handling, and the Glances and Immich routes unchanged. Do not add any Jellyfin public hostname route.
- When `tailscale_enabled` is false, stop and remove the `tailscale` container while preserving its state directory and any persisted configuration so re-enabling reuses the same node identity when state is intact.
- Add user-facing documentation for the Tailscale role and update the Jellyfin documentation to cover LAN access, tailnet access, prerequisite admin-console settings, the one-time enrollment and restore workflow, auth-key expiry semantics, ACL policy, pinned image updates, and disabled-role behavior.
- Record **Tailnet** in `GLOSSARY.md` as the private Tailscale network `kooka-pleco.ts.net` used for remote access from authorized user devices.
- Do not implement Tailscale Services, tsnet embedding, App Connectors, OAuth-client enrollment, or automated ACL management; a plain tagged machine node with Tailscale Serve is sufficient for this single-host deployment.

## Testing Decisions

- Good tests assert observable role behavior and rendered configuration rather than task names or implementation details.
- Add a Molecule scenario for the `tailscale` role following the repository's existing per-role pattern: verify the default-off path removes the container, the enabled path runs the pinned `tailscale/tailscale` container with the expected image, kernel TUN mode, `/dev/net/tun`, capabilities, state/config mounts, no published ports, no Traefik labels, and rendered Serve configuration targeting `http://192.168.1.99:8096` on HTTPS 443.
- Verify that no enrollment auth key appears in the managed container's environment/configuration by default and that the role does not require a stored secret for convergence.
- The Molecule scenario cannot authenticate to the operator's real tailnet; use no real credentials or tailnet fixtures. Live node connectivity and ACL behavior belong in documented manual acceptance checks.
- Extend the Jellyfin Molecule scenario to verify the configurable bind address and that the `daseeds`-configured LAN binding is applied while the container remains reachable on its expected port.
- Run the repository's Ansible syntax check, Ansible lint, YAML lint, Markdown lint, website build, and relevant Molecule scenarios where the validation environment permits, preserving and distinguishing the documented existing Ansible-lint baseline.
- Perform manual acceptance on `athena` with operator-provided enrollment: confirm the node appears as `athena` with `tag:athena` and node-key expiry disabled; confirm `https://athena.kooka-pleco.ts.net/` serves Jellyfin with a valid certificate from a remote device on the tailnet; confirm LAN access at `http://192.168.1.99:8096` still works; confirm direct Jellyfin port access over the tailnet and other tailnet ports are denied by policy; confirm Cloudflare Tunnel routes are unchanged; confirm no public listener or router forwarding is exposed; confirm a container restart/redeploy keeps the same node identity without an auth key; confirm disabling removes the container while preserving state; and confirm the defined restore workflow with a fresh tagged auth key.
- Verify streaming throughput in kernel/TUN mode during manual acceptance and record any environment constraints without committing operator secrets.

## Out of Scope

- Implementing the changes described in this spec.
- Self-hosted WireGuard, Headscale, Tailscale Services, tsnet/embedded apps, Tailscale App Connectors, or OAuth-client enrollment.
- Automating Tailscale ACL policy, auth-key generation, or admin-console settings through the Tailscale API, OAuth clients, or Terraform.
- Storing enrollment auth keys in Ansible Vault, inventory, repository files, or container environment variables.
- Changing or retiring Cloudflare Tunnel for Glances, Immich, or other services, or adding a Jellyfin Cloudflare hostname.
- Configuring router or firewall port forwarding, DDNS, or public HTTPS reverse-proxy exposure for Jellyfin.
- Enabling Traefik or adding Traefik labels for Tailscale or Jellyfin.
- Changing Jellyfin application-level settings, user accounts, authentication, libraries, media paths, or media permissions.
- Providing Jellyfin access to guests or users outside the tailnet, including devices that cannot run the Tailscale client.
- Applying the Tailscale setup to other NAS services or other deployments beyond the opt-in role interface.
- Changing Tailscale account MFA, Tailnet Lock, device approval, or tailnet-wide DNS/resolver configuration beyond documenting the required operator prerequisites.

## Further Notes

- The `daseeds` deployment currently enables Jellyfin on `192.168.1.99:8096`, disables Traefik and `cloudflare_ddns`, and enables `cloudflare_tunnel` for Glances and Immich. No Tailscale role exists yet on the branch.
- `athena` has a public IPv4 address, but this design does not require router forwarding or a public listener. Docker is installed and `/dev/net/tun` is present on `athena`.
- Tailnet DNS name: `kooka-pleco.ts.net`. Node hostname: `athena`. Remote Jellyfin URL: `https://athena.kooka-pleco.ts.net/`.
- The operator will provide the tagged enrollment auth key when needed and is responsible for the one-time enrollment/restore command documented by the role; the repo must not persist it.
- Tailscale Services is feasible for this environment (GA, Tailscale ≥ 1.86, tagged service host, `tailscale serve --service=svc:jellyfin --https=443` and service approval/auto-approvers), and tsnet embedding would require an extra Go proxy or unofficial Jellyfin integration. Both were considered and left out of scope in favor of a simpler tagged machine node named `athena` with Tailscale Serve.
- Tagged-device key expiry is disabled by default in Tailscale; verify rather than assuming manual toggling is required. Auth keys expire after 1–90 days and are only needed to enroll a new node identity.
- The tailnet ACL policy and Tailscale Serve configuration must be verified with the real tailnet during manual acceptance; Molecule cannot exercise external control-plane behavior.
- The repository issue tracker stores implementation tasks as separate numbered files beneath `.scratch/jellyfin-tailnet-access/issues/` if implementation tickets are created later.

## Completion

Implemented on integration branch `jellyfin-tailnet-access` through commits `c2be9ddc`, `0eb42393`, `23389c2b`, `4f445950`, `6d7b4291`, `8c613f75`, `dd47f6eb`, `937fe951`, `21f9e1e5`, `6f6a8bc5`, `3706688b`, and `640dd9d1`.

The opt-in `tailscale` role runs the pinned official `tailscale/tailscale` container in kernel/TUN mode with no published ports or Traefik labels, persists state under `{{ docker_home }}/tailscale/state`, stores no enrollment auth key, templates a tailnet-only HTTPS Serve configuration on 443 proxying Jellyfin, and removes the container while preserving state when disabled. Deployment-specific values live in `daseeds` inventory. The `jellyfin` role gained a validated configurable bind address, with `daseeds` binding Jellyfin only to `192.168.1.99:8096`. User-facing and role docs cover prerequisites, manual ACL policy, enrollment/restore, auth-key expiry semantics, pinned image updates, and manual acceptance checks. Cloudflare Tunnel remains unchanged with no Jellyfin route.

Validation: Ansible syntax check, changed-file ansible-lint/yamllint/markdownlint, website build, and Jellyfin/Tailscale Molecule converge, verify, side_effect, and stopped-state verification passed. Full-repo lint findings remain in the documented pre-existing baseline. Molecule idempotence was omitted because every role's `pull: true` container pattern reports changed under the available Docker/Podman versions. Live tailnet enrollment and acceptance checks on `athena` remain operator steps.
