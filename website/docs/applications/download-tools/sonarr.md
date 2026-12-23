---
title: "Sonarr"
---

Homepage: [https://sonarr.tv/](https://sonarr.tv/)

**Sonarr** is a PVR for Usenet and BitTorrent users. It can monitor multiple RSS feeds for new episodes of your favorite shows and will grab, sort and rename them. It can also be configured to automatically upgrade the quality of files already downloaded when a better quality format becomes available.

## Usage

Set `sonarr_enabled: true` in `inventories/<your_inventory>/group_vars/nas.yml`.

The Sonarr web interface is published on port `8989` by default. Configure `sonarr_port` to change the host port.

## Specific Configuration

Sonarr uses `/data/downloads` for completed qBittorrent downloads and `/data/tv` for its library. The host directories default to `downloads_root` and `tv_root`.

Configure qBittorrent's default save path as `/data/downloads` so the path it reports is also mounted in Sonarr. No Remote Path Mapping is needed when both applications use these defaults. Set Sonarr's root folder to `/data/tv`.

Before enabling the role, check that the configured non-root media UID/GID can read and write the host download and TV directories. See [media paths and permissions](/docs/applications/download-tools/media-stack/#preflight-host-permissions). Existing host data is not recursively re-owned.

For comprehensive configuration instructions see the [Sonarr GitHub wiki](https://github.com/Sonarr/Sonarr/wiki)
