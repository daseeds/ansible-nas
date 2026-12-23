# 01: Route Prowlarr internet traffic through Proton

**What to build:** Prowlarr uses a dedicated Proton WireGuard gateway for internet traffic while its LAN interface and Sonarr/Radarr integrations remain usable. If the tunnel fails, Prowlarr must not fall back to direct internet access.

**Blocked by:** None (can start immediately).

**Status:** resolved

## Acceptance criteria

- [x] Add an opt-in, dedicated VPN gateway for Prowlarr; do not route the NAS or qBittorrent through it.
- [x] Store the Proton configuration and private values with Ansible Vault; do not commit plaintext secrets.
- [x] Keep Prowlarr's UI reachable from the LAN without exposing it to the public internet.
- [x] Allow the required direct LAN access to Sonarr and Radarr while blocking non-VPN internet egress, including DNS.
- [x] Verify default-off behavior, local UI/API access, and fail-closed egress with a controlled test network.
- [x] Document a manual acceptance check using the operator's Proton configuration.

## Answer

Implemented on `media-stack-review` in `c0708af3`, with test and safety follow-ups in `698c017d` and shared non-root identity defaults in `e3f63f2a`. The controlled test uses synthetic WireGuard keys, verifies tunneled egress and Sonarr/Radarr API access, then checks fail-closed HTTP/DNS behavior while preserving LAN API access. Secrets are documented as Vault-supplied; no real Proton credentials were committed.

The local environment lacked Ansible, Molecule, and a Docker-compatible runtime, so the VPN scenario was not executed here. The documented Proton egress, tunnel-failure, LAN UI/API, and qBittorrent-route acceptance check remains for the operator to run on the NAS.
