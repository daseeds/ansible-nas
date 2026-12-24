---
title: "qBittorrent"
---

Homepage: [https://www.qbittorrent.org/](https://www.qbittorrent.org/)

## Usage

Set `qbittorrent_enabled: true` in `inventories/<your_inventory>/group_vars/nas.yml`.
The Web UI is available at `http://<ansible_nas_host_or_ip>:8701` by default;
configure `qbittorrent_port_http` to change the host port.

## Download paths

qBittorrent, Sonarr, and Radarr each mount the single host
`media_stack_data_root` at `/data`. By default this is `samba_shares_root`, with
the existing directories visible as `/data/downloads`, `/data/movies`, and
`/data/tv`. The role manages qBittorrent's default save path as `/data/downloads`.
If desired, set the incomplete path in qBittorrent to
`/data/downloads/.incomplete`. Sonarr and Radarr use the same download-client
path, while the movie and TV libraries are available at `/data/movies` and
`/data/tv`.

If you override `downloads_root`, `movies_root`, or `tv_root`, keep those host
directories directly below the same `media_stack_data_root` and retain their
`downloads`, `movies`, and `tv` names. If their common parent changes, override
`media_stack_data_root` to that parent. Each role checks these relationships
before starting; separate mounts are intentionally not used because they can
prevent same-filesystem hardlinks and atomic moves.

The role updates `Session\DefaultSavePath` in qBittorrent's config. If it needs
to change, Ansible stops the container before editing and restarts it afterward.
It also ensures `torrents_root`, mounted at `/torrents` for torrent-file
backups, is group-writable (`0775` by default). The role does not move existing
downloads or rewrite paths for existing torrents; review those paths separately.
The old layout mounted only downloads at `/data`; the new `/data` root exposes
all three directories. See [media paths
and permissions](/docs/applications/download-tools/media-stack/#preflight-host-permissions)
before enabling the role.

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
