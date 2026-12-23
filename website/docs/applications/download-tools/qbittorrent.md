---
title: "qBittorrent"
---

## Usage

Set `qbittorrent_enabled: true` in your
`inventories/<your_inventory>/group_vars/nas.yml` file. The Web UI is available at
`http://<ansible_nas_host_or_ip>:8701`.

Incoming peer connections are disabled by default. To enable them, set
`qbittorrent_peer_port_enabled: true` and choose `qbittorrent_peer_port` in the same
inventory file. The configured port is used by qBittorrent and published for both TCP
and UDP. This peer port is separate from the Web UI port (`qbittorrent_port_http`).

Publishing the container port does not configure WAN access. Any router or firewall
forwarding is a separate manual operator decision; do not forward the Web UI port to
the public internet.

qBittorrent remains on the NAS's normal network. It is not routed through, or
protected by, Prowlarr's Proton VPN gateway.
