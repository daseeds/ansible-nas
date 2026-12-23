# Make the media stack predictable and isolate Prowlarr egress

Status: resolved

## Problem Statement

The `daseeds` deployment enables Jellyfin, Sonarr, Prowlarr, Radarr, and qBittorrent, but the Ansible roles only launch containers; they do not ensure that the apps' network paths and download paths work together. Prowlarr currently has no VPN routing, and the existing Transmission/OpenVPN role is not the selected download-client setup. Several docs and qBittorrent tests also describe or verify different behavior than the roles currently provide.

The operator wants indexer/search traffic from Prowlarr to use Proton VPN without sending the NAS or qBittorrent through the VPN. The local Prowlarr interface and its Sonarr/Radarr integrations must continue to work. The wider media stack should have consistent file paths, safer default permissions, predictable image updates, accurate docs, and meaningful validation.

## Solution

Add a dedicated Proton WireGuard gateway for Prowlarr only. Prowlarr's internet-bound traffic, including DNS, must use the tunnel and fail closed if it is unavailable. The LAN interface and required local API connections remain available outside the tunnel. Keep qBittorrent and all other NAS traffic on the normal network.

Align qBittorrent, Sonarr, and Radarr on a common `/data` view of the existing media-share layout so that download-client paths match the paths the *arr apps can access. Use configurable non-root container identities, default Jellyfin's media-library mounts to read-only, and make image versions explicit and operator-controlled. Correct the application docs and tests to reflect actual behavior.

Separately, add an opt-in qBittorrent incoming-peer port configuration. It must not enable Proton routing for qBittorrent; any WAN reachability still depends on operator-managed firewall/router rules.

## User Stories

1. As the NAS operator, I want only Prowlarr's internet traffic to use Proton VPN, so that the NAS and downloader keep their existing direct network route.
2. As the NAS operator, I want Prowlarr's outbound requests and DNS to use the VPN tunnel, so that its public requests do not silently use the ordinary connection.
3. As the NAS operator, I want Prowlarr to fail closed when the VPN is down, so that a tunnel failure does not create direct internet egress.
4. As a local user, I want the Prowlarr web interface to remain reachable from the LAN, so that I can administer it while its internet egress is tunneled.
5. As an operator, I want Prowlarr to reach Sonarr and Radarr APIs directly over the LAN, so that indexer synchronization continues to work.
6. As an operator, I want the VPN gateway to allow only the local routes required for administration and app integrations, so that local exceptions do not become general internet bypasses.
7. As an operator, I want the Proton WireGuard configuration encrypted with Ansible Vault, so that private keys and related secrets are not committed in plaintext.
8. As an operator, I want the VPN endpoint and server configuration to be inventory-configurable, so that I can use a Proton server supported by my account without changing role code.
9. As an operator, I want Prowlarr's external-access setting to remain disabled by default, so that adding VPN egress does not expose its interface remotely.
10. As an operator, I want qBittorrent and its peer traffic to remain outside the Prowlarr VPN gateway, so that the requested VPN scope stays limited to discovery traffic.
11. As a Sonarr or Radarr operator, I want qBittorrent and the *arr apps to use matching container paths for downloads, so that completed downloads can be imported without incorrect remote-path translation.
12. As a media-stack operator, I want the downloader and library paths represented consistently under a common `/data` view, so that imports can use the same underlying storage efficiently.
13. As a media-stack operator, I want container user and group IDs to be configurable and non-root by default, so that services can share required file access without running as root.
14. As a Jellyfin operator, I want media-library mounts to be read-only by default, so that Jellyfin cannot unintentionally alter or delete managed media.
15. As an operator with a specific write requirement, I want media write access to be an explicit override, so that an intentional workflow remains possible without making it the default.
16. As an operator, I want application image versions to be explicit and configurable, so that an Ansible run does not silently change application versions.
17. As a future maintainer, I want Prowlarr's selected image channel documented, so that any channel required by upstream packaging is intentional rather than mistaken for an accidental floating tag.
18. As an operator, I want the Jellyfin, Sonarr, and Radarr docs to match the ports, variable names, download paths, and downloader enabled in the deployment, so that setup instructions are usable.
19. As an operator, I want the qBittorrent Molecule scenario to exercise qBittorrent rather than uTorrent, so that its test result reflects the role being tested.
20. As a maintainer, I want a stack-level test to verify container mounts, ports, and local integration paths together, so that cross-role regressions are caught.
21. As an operator, I want a live acceptance check for Proton egress and tunnel failure behavior, so that the real deployment is verified without putting Proton credentials in automated tests.
22. As a qBittorrent operator, I want an incoming peer port to be opt-in and configurable, so that I can enable inbound peer connectivity only when I choose.
23. As an operator, I want TCP and UDP mappings for the configured qBittorrent peer port to match the app's listening port, so that the port configuration is consistent.
24. As a NAS operator, I want qBittorrent's optional peer port documented as separate from its Web UI port, so that I do not accidentally expose its administration interface.
25. As an operator, I want the qBittorrent peer-port change to leave its traffic outside Proton VPN, so that the feature does not expand the agreed VPN scope.
26. As an operator, I want documentation to state that router/firewall forwarding is a separate manual choice, so that enabling the container mapping does not imply public WAN access.

## Implementation Decisions

- Implement the VPN path as a dedicated WireGuard gateway for Prowlarr. Do not route the NAS host, Jellyfin, Sonarr, Radarr, or qBittorrent through it, and do not repurpose the Transmission/OpenVPN application container.
- Prowlarr shares the gateway's network path. The gateway publishes Prowlarr's LAN UI port because Prowlarr cannot independently publish ports while sharing another container's network namespace.
- The gateway defaults to blocking non-tunnel internet egress, including DNS. It permits only configured local-network access needed for the Prowlarr UI and Sonarr/Radarr APIs. The LAN subnet must be configurable rather than assuming the existing Transmission role's example subnet.
- Keep Prowlarr's external-access flag disabled by default. Bind or firewall its published UI port so it remains a LAN service and does not become an internet-facing service as a side effect of the gateway.
- Use a Proton-generated WireGuard configuration as an inventory-provided value. Encrypt private configuration and credentials with Ansible Vault; do not put real values in role defaults, ordinary inventory, examples, or test fixtures. Document how operators load the encrypted values.
- qBittorrent, Sonarr, and Radarr use a consistent `/data` container layout for the existing downloads, movie, and TV directories. Their download-client paths must agree. Preserve the current host storage locations; do not move or delete user media as part of deployment.
- Use configurable non-root IDs. qBittorrent, Sonarr, and Radarr must share the identity/group permissions required for media imports. Jellyfin media mounts are read-only by default, with an explicit opt-in for write access. Do not recursively change ownership of existing media without a separately approved migration.
- Use explicit, inventory-overridable image versions and document the intended Prowlarr image channel. Do not force an upstream image onto a tag/channel it does not support.
- Make the qBittorrent incoming-peer port disabled by default. When enabled, configure the app's listening port and publish matching TCP and UDP ports. Do not configure router forwarding or route qBittorrent traffic through Proton.
- Correct the Jellyfin, Sonarr, and Radarr usage docs, including ports, actual variable names, and the qBittorrent path conventions. Correct qBittorrent Molecule variables and assertions.
- Keep the feature opt-in by default and apply it through the canonical Ansible installation playbook and the deployment inventory.
- Do not add a glossary entry: these are implementation and operational decisions, not new domain terms.

## Testing Decisions

- Good tests cross the highest practical role or stack boundary and assert observable behavior—container state, effective mounts and ports, local connectivity, and egress policy—not task names or implementation details.
- Add or extend a Molecule stack scenario that exercises the Prowlarr gateway and relevant media roles together. Use a controlled test network rather than Proton account secrets or a real Proton endpoint.
- Verify that the default configuration does not enable the gateway or qBittorrent peer port, and that unrelated roles remain on their normal network.
- Verify the Prowlarr UI and Sonarr/Radarr API paths remain reachable while internet egress is blocked without the tunnel; verify internet egress uses the tunnel when a test gateway is available.
- Verify effective container mounts and qBittorrent/Sonarr/Radarr path agreement, plus the non-root IDs and Jellyfin read-only media mounts.
- Correct the qBittorrent Molecule scenario and assert the actual qBittorrent container and optional peer-port behavior.
- Run the repository's Ansible syntax, Ansible lint, YAML lint, and relevant Molecule checks. The current environment did not have these command-line tools installed, and the repository documents an existing Ansible-lint baseline; distinguish new failures from that baseline.
- Perform a manual acceptance check on the NAS with the operator-provided Proton configuration: confirm the Prowlarr public egress address is Proton, confirm internet access fails closed when the tunnel is stopped, confirm the LAN UI and local Sonarr/Radarr APIs still work, and confirm qBittorrent remains on the ordinary route.
- Existing prior art is the per-role Molecule scenario pattern for container start/stop checks. Those scenarios currently do not cover network isolation or cross-service behavior, so the stack-level scenario is the highest new test seam.

## Out of Scope

- Routing qBittorrent, torrent peer transfers, or any other NAS service through Proton VPN.
- Installing or enabling a VPN on the NAS host.
- Exposing Prowlarr or other application interfaces to the public internet.
- Automatically changing router, firewall, or WAN port-forwarding configuration.
- Moving, deleting, renaming, or recursively changing ownership of existing media.
- Automating interactive configuration inside the Jellyfin, Sonarr, Radarr, Prowlarr, or qBittorrent web applications where that configuration is not already managed by Ansible.
- Storing Proton credentials or private keys in plaintext or committing real credentials to the repository.
- Implementing the changes as part of this spec-writing task.

## Further Notes

- The deployment inventory currently enables Jellyfin, Sonarr, Prowlarr, Radarr, and qBittorrent; the Transmission-with-OpenVPN role is not enabled there.
- Current container defaults use UID/GID 0 for Jellyfin, Sonarr, Radarr, and Prowlarr. qBittorrent has different defaults. Confirm target-host ownership and permissions before applying new IDs.
- Current qBittorrent mounts the downloads root at `/data`, while Sonarr and Radarr mount it at `/downloads`. Their application-level download-client configuration is not stored in these roles.
- Current Jellyfin role publishes host port 8096, while its user documentation says 8896. Sonarr documentation names a variable that the role does not define and describes Transmission paths despite qBittorrent being enabled.
- The existing Transmission/OpenVPN role uses the `haugene/transmission-openvpn` image and placeholder credentials. It is not a Proton-specific gateway and must not be used as the Prowlarr gateway.
- Proton documents manual WireGuard configuration downloads for third-party clients. OpenVPN configuration is also available, but this design selects WireGuard for the new gateway. See [Proton WireGuard configurations](https://protonvpn.com/support/wireguard-configurations) and [OpenVPN configurations](https://protonvpn.com/support/vpn-config-download).
- The repository issue tracker stores implementation tasks as separate numbered files beneath this feature directory.

## Completion

Implemented on the `media-stack-review` integration branch. The Prowlarr-only Proton WireGuard gateway is opt-in and uses Vault-provided values; media services use configurable non-root identities; qBittorrent, Sonarr, and Radarr share a single `/data` host bind for consistent paths and same-filesystem imports; image versions are explicit and inventory-overridable; qBittorrent's incoming peer port remains opt-in.

The controlled Molecule scenarios and documentation are in place, but Ansible/Molecule and container-runtime checks could not be run in this environment. The operator must still perform the documented Proton acceptance check on the NAS with their Vault configuration. No real Proton credentials or acceptance results were used.
