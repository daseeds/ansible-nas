---
title: "Prowlarr"
---

Homepages: [prowlarr](https://github.com/Prowlarr/Prowlarr)

**Prowlarr** is a indexer manager/proxy built on the popular arr .net/reactjs base stack to integrate with your various PVR apps. Prowlarr supports both Torrent Trackers and Usenet Indexers. It integrates seamlessly with Sonarr, Radarr, Lidarr, and Readarr offering complete management of your indexers with no per app Indexer setup required (we do it all).

## Usage

Set `prowlarr_enabled: true` in your `/inventories/[my inventory]/group_vars/nas.yml` file.

The Prowlarr web interface can be found at `http://ansible_nas_host_or_ip:9696` by default

### Optional Proton WireGuard egress

The optional VPN gateway routes **only Prowlarr** through Proton. qBittorrent,
the NAS host, and other containers keep their normal network path. The gateway
blocks internet and DNS egress unless the WireGuard tunnel is up. Prowlarr's
UI port is published on `prowlarr_vpn_ui_bind_address` only; set this to a
LAN-only address and keep `prowlarr_available_externally: false`. Its safe
default is `127.0.0.1`, which is reachable only from the NAS host. For LAN
access, explicitly set the bind to the NAS's LAN interface address; wildcard
addresses (`0.0.0.0`, any all-zero IPv6 form, or `*`) are rejected.

To opt in, set these values in
`inventories/[my inventory]/group_vars/nas.yml`:

```yaml
prowlarr_vpn_enabled: true
prowlarr_vpn_ui_bind_address: 192.168.1.20 # The NAS host's LAN address
prowlarr_vpn_lan_subnets:
  - 192.168.1.0/24 # Restrict to the subnet containing Sonarr/Radarr
```

Replace the example address and subnet with the actual LAN values. Keep the
exception as narrow as practical; it permits direct connections from Prowlarr
to that local subnet. Prowlarr's DNS goes through the VPN gateway and does not
resolve local LAN names from host DNS. Add the local names used by Prowlarr's
Sonarr, Radarr, Lidarr, and FlareSolverr settings with `prowlarr_etc_hosts`:

```yaml
prowlarr_etc_hosts:
  sonarr.lan: "192.168.1.20" # The NAS host's LAN address
  radarr.lan: "192.168.1.20"
  lidarr.lan: "192.168.1.20"
  flaresolverr.lan: "192.168.1.20"
  prowlarr.lan: "192.168.1.20"
```

The role renders these mappings into a hosts file and mounts it read-only at
Prowlarr's `/etc/hosts`. This works even when Prowlarr shares the gateway's
network namespace, where Docker does not allow `extra_hosts`. LAN IP URLs also
work without these entries. The role does not assume a LAN subnet and fails
validation if none is supplied.

Because Prowlarr shares the gateway's network namespace, the gateway container
owns Prowlarr's published UI port; Portainer therefore shows the port on the
gateway container rather than on Prowlarr. Set `prowlarr_vpn_ui_bind_address` to
the NAS LAN IP for direct LAN UI access, or leave it at `127.0.0.1` and use an
SSH tunnel. Inbound LAN UI traffic arrives directly on the NAS address; only
Prowlarr's outbound traffic is routed through Proton.

Store the WireGuard values from a Proton-generated WireGuard configuration in
an Ansible Vault-encrypted group-vars file. Do not put these values in ordinary
inventory or commit them.

Ansible ignores `group_vars/<group>.yml` when a `group_vars/<group>/` directory
with the same group name exists. If your inventory has
`inventories/[my inventory]/group_vars/nas.yml`, move it into the directory
before creating the Vault file so both files are loaded:

```sh
mkdir -p inventories/[my inventory]/group_vars/nas
git mv inventories/[my inventory]/group_vars/nas.yml \
  inventories/[my inventory]/group_vars/nas/nas.yml
ansible-vault create inventories/[my inventory]/group_vars/nas/vault.yml
```

Add these keys to the encrypted file (replace each placeholder with the
matching value from the Proton configuration):

```yaml
vault_prowlarr_vpn_wireguard_private_key: "REPLACE_WITH_PRIVATE_KEY"
vault_prowlarr_vpn_wireguard_addresses: "REPLACE_WITH_IPV4_INTERFACE_ADDRESS"
vault_prowlarr_vpn_wireguard_public_key: "REPLACE_WITH_SERVER_PUBLIC_KEY"
vault_prowlarr_vpn_wireguard_endpoint_ip: "REPLACE_WITH_SERVER_IP"
vault_prowlarr_vpn_wireguard_endpoint_port: "REPLACE_WITH_SERVER_PORT"
```

Use only the IPv4 address from Proton's `[Interface] Address` line, for example
`10.2.0.2/32`. If Proton provides both IPv4 and IPv6 addresses, omit the IPv6
address. Gluetun's WireGuard setup rejects IPv6 interface addresses with an
error like `interface address is IPv6 but IPv6 is not supported`.

If the Proton configuration includes a preshared key, also add
`vault_prowlarr_vpn_wireguard_preshared_key` to the encrypted file. Otherwise
leave it unset.

The endpoint must be an IP address so tunnel setup does not depend on direct
DNS. Apply the configuration with the canonical `nas-reorder.yml` playbook and
your usual Vault password option. The gateway uses a pinned Gluetun image;
upgrade it deliberately by overriding `prowlarr_vpn_image_version`.

### Manual acceptance check

After deployment, verify the Prowlarr public egress address is a Proton address
and differs from the NAS's ordinary public route. If LAN UI access is required,
first configure an explicit LAN interface bind address, then confirm the UI is
reachable there at `http://<LAN-address>:9696`. Confirm Sonarr/Radarr API
connections still work and qBittorrent and the NAS host retain their ordinary
egress address.

To test fail-closed behavior without stopping the gateway container, temporarily
block UDP traffic from the NAS to the configured WireGuard endpoint using the
operator-managed firewall. While the tunnel is unavailable, confirm Prowlarr
cannot resolve or reach public internet services, while the LAN UI and local
Sonarr/Radarr APIs remain reachable. Restore the firewall rule afterward and
confirm Proton egress recovers. Do not add a router port-forward or expose the
Prowlarr UI publicly.

## Specific Configuration

For comprehensive configuration instructions see the [Prowlarr wiki](https://wiki.servarr.com/prowlarr) or [Prowlarr Github page](https://github.com/Prowlarr/Prowlarr)

The selected Prowlarr image tag and operator-controlled update process are
documented in [Media stack image updates](../media-stack-image-updates.md).
