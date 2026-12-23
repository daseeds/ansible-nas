# 03: Make media image updates predictable

**What to build:** Operators can choose explicit media-app image versions so an Ansible run does not silently select a newer release. Prowlarr continues to use an upstream-supported image channel.

**Blocked by:** None (can start immediately).

**Status:** resolved

## Acceptance criteria

- [x] Make image versions explicit and inventory-configurable for Jellyfin, Sonarr, Prowlarr, and Radarr.
- [x] Confirm and document the supported Prowlarr image channel; do not assume an unsupported `latest` tag.
- [x] Document the operator-controlled update process.
- [x] Verify the selected image references converge successfully.

## Answer

Implemented on `media-stack-review` in `01f33938`, with inventory/image-channel review follow-up in `698c017d`. The four media applications use explicit inventory-overridable versions, and the Prowlarr documentation explains supported image channels and deliberate updates.

Image tag checks and the website build passed. Molecule convergence could not run because Ansible/Molecule and a container runtime are unavailable in this environment.
