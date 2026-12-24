---
title: Media stack image updates
---

The Jellyfin, Sonarr, Prowlarr, and Radarr roles use explicit image tags. The
`daseeds` inventory sets each `*_image_version` under
`inventories/daseeds/group_vars/nas/nas.yml`; operators can override these values
in their own inventory. Role defaults also use explicit tags when an inventory
does not provide an override.

| Application | Image | Selected tag |
| --- | --- | --- |
| Bazarr | `linuxserver/bazarr` | `v1.6.3-ls378` |
| Jellyfin | `linuxserver/jellyfin` | `12.4ubu2604-ls64` |
| Sonarr | `linuxserver/sonarr` | `4.0.20.3014-ls10` |
| Prowlarr | `ghcr.io/linuxserver/prowlarr` | `3.2.1.5871-ls174` |
| Radarr | `linuxserver/radarr` | `7.1.2.11103-ls332` |

Prowlarr's LinuxServer image documents `latest` for stable releases, `develop`
for its develop branch, and `nightly` for nightly builds. This deployment
selects the explicit `3.2.1.5871-ls174` build tag for Prowlarr 3.2.1.5871
instead of assuming a moving channel tag. Check the
[upstream Prowlarr image documentation][prowlarr-image-docs]
and [available tags][prowlarr-image-tags] before changing it; use a tag that
upstream actually publishes.

## Updating deliberately

1. Review the upstream application's release notes and the image publisher's
   available tags. Keep Prowlarr on an upstream-supported tag/channel.
2. Change only the relevant `*_image_version` in the deployment inventory.
   The roles pull that selected tag when applied; do not use a floating tag if
   you want to avoid taking a newer application release during an unrelated
   Ansible run.
3. Run the relevant Molecule scenario(s) and Ansible syntax checks, then apply
   the change using the canonical `nas-reorder.yml` playbook.

LinuxServer may rebuild an existing application-version tag for image
maintenance, so these tags pin the application release rather than
guaranteeing byte-for-byte immutable images. Use an image digest for that
stronger guarantee.

[prowlarr-image-docs]: https://docs.linuxserver.io/images/docker-prowlarr/
[prowlarr-image-tags]: https://hub.docker.com/r/linuxserver/prowlarr/tags
