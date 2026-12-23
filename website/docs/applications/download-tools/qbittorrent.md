---
title: "qBittorrent"
---

Homepage: [https://www.qbittorrent.org/](https://www.qbittorrent.org/)

## Usage

Set `qbittorrent_enabled: true` in `inventories/<your_inventory>/group_vars/nas.yml`.
The Web UI is available at `http://<ansible_nas_host_or_ip>:8701` by default;
configure `qbittorrent_port_http` to change the host port.

## Download paths

qBittorrent mounts the existing host `downloads_root` at `/data/downloads`. Set
its default save path to `/data/downloads` and, if desired, its incomplete path
to `/data/downloads/.incomplete`. Sonarr and Radarr mount the same host directory
at the same container path, so their download-client paths agree without Remote
Path Mappings. The movie and TV directories are mounted under `/data/movies` and
`/data/tv` in Radarr and Sonarr, respectively.

The role does not move existing downloads or rewrite qBittorrent's application
settings. Before deploying this mount change, set qBittorrent's default save
path to `/data/downloads` and review existing torrent paths; the previous `/data`
path is no longer the download mount. See [media paths and
permissions](./media-stack.md#preflight-host-permissions) before enabling the
role.

## Incoming peer connections

Incoming peer connections are disabled by default. To enable them, set
`qbittorrent_peer_port_enabled: true` and choose `qbittorrent_peer_port` in the
same inventory file. The configured port is used by qBittorrent and published
for both TCP and UDP. This peer port is separate from the Web UI port
(`qbittorrent_port_http`).

Publishing the container port does not configure WAN access. Any router or
firewall forwarding is a separate manual operator decision; do not forward the
Web UI port to the public internet.

qBittorrent remains on the NAS's normal network. It is not routed through, or
protected by, Prowlarr's Proton VPN gateway.
