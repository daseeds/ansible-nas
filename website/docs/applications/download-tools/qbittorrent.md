---
title: "qBittorrent"
---

Homepage: [https://www.qbittorrent.org/](https://www.qbittorrent.org/)

## Usage

Set `qbittorrent_enabled: true` in `inventories/<your_inventory>/group_vars/nas.yml`.

The Web UI is published on port `8701` by default. Configure `qbittorrent_port_http` to change the host port.

## Download paths

qBittorrent mounts the existing host `downloads_root` at `/data/downloads`. Set its default save path to `/data/downloads` and, if desired, its incomplete path to `/data/downloads/.incomplete`. Sonarr and Radarr mount the same host directory at the same container path, so their download-client paths agree without Remote Path Mappings. The movie and TV directories are mounted under `/data/movies` and `/data/tv` in Radarr and Sonarr, respectively.

The role does not move existing downloads or rewrite qBittorrent's application settings. Before deploying this mount change, set qBittorrent's default save path to `/data/downloads` and review existing torrent paths; the previous `/data` path is no longer the download mount. See [media paths and permissions](./media-stack.md#preflight-host-permissions) before enabling the role.
