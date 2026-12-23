---
title: "Radarr"
---

Homepage: [radarr](https://radarr.video/)

**Radarr** is an independent fork of Sonarr reworked for automatically downloading movies via Usenet and BitTorrent.

## Usage

Set `radarr_enabled: true` in `inventories/<your_inventory>/group_vars/nas.yml`.

The Radarr web interface is published on port `7878` by default. Configure `radarr_port` to change the host port.

## Specific Configuration

Radarr uses `/data/downloads` for completed qBittorrent downloads and `/data/movies` for its library. The host directories default to `downloads_root` and `movies_root`.

Configure qBittorrent's default save path as `/data/downloads` so the path it reports is also mounted in Radarr. No Remote Path Mapping is needed when both applications use these defaults. Set Radarr's root folder to `/data/movies`.

Before enabling the role, check that the configured non-root media UID/GID can read and write the host download and movie directories. See [media paths and permissions](/docs/applications/download-tools/media-stack/#preflight-host-permissions). Existing host data is not recursively re-owned.

Comprehensive setup information can be found on the [Radarr GitHub wiki](https://github.com/Radarr/Radarr/wiki/Setup-Guide)
