# 04: Add an opt-in qBittorrent peer port

**What to build:** Operators can enable a configurable qBittorrent incoming peer port with matching TCP and UDP mappings, without exposing the Web UI or routing qBittorrent through Proton.

**Blocked by:** None (can start immediately).

**Status:** resolved

## Acceptance criteria

- [x] Add a configurable incoming peer port that is disabled by default.
- [x] When enabled, configure qBittorrent's listening port and publish matching TCP and UDP mappings.
- [x] Keep the Web UI port separate and unchanged.
- [x] Do not configure router or firewall forwarding; document that WAN access requires separate operator configuration.
- [x] Correct the qBittorrent test scenario so it verifies qBittorrent, including the default-off and enabled port behavior.
- [x] Document that qBittorrent remains on the normal network and is not protected by Prowlarr's Proton gateway.

## Answer

Implemented on `media-stack-review` in `75930d42`, with integrated media-stack test follow-ups in `31a63f3c` and `698c017d`. The peer port is disabled by default; when enabled, the configured port is used by qBittorrent and published for TCP and UDP. The Web UI remains separate, and router/firewall forwarding is documented as manual.

The corrected Molecule scenario covers default-off and enabled behavior, but could not be executed locally because Ansible/Molecule and a container runtime are unavailable.
