---
title: "Pi-hole"
---

Homepage: [https://pi-hole.net/](https://pi-hole.net/)

The **Pi-hole** application runs the official Pi-hole DNS sinkhole and DHCPv4
server on the NAS host. Pi-hole filters DNS for the LAN and, once DHCP is
enabled, hands out Pi-hole as the DNS server to LAN clients. The role uses host
networking so DHCPv4 can serve the LAN, binds DNS to the LAN interface in
`BIND` listening mode so it coexists with `systemd-resolved` on loopback, and
serves its web administration UI on a dedicated LAN-only port. The role leaves
the NAS host's resolver configuration and the router configuration unchanged.

## Usage

Set `pihole_enabled: true` in your
`inventories/<your_inventory>/group_vars/nas/nas.yml` file. The role is
disabled by default; when disabled, it stops and removes the managed `pihole`
container.

A typical LAN configuration sets the LAN interface and upstream resolver:

```yaml
pihole_enabled: true
pihole_interface: "enp3s0"
pihole_dns_upstreams:
  - "192.168.1.1"
pihole_web_port: "8098"
```

The web administration UI is served on port `8098` by default and is reachable
only from the LAN, for example at `http://<nas-host>:8098/` (for the `daseeds`
deployment on `athena`, `http://192.168.1.99:8098/`). The role publishes no
Traefik labels or host port mappings; the UI is not exposed externally.

## Store the web administration password in Ansible Vault

The role reads the web administration password through `pihole_web_password`,
which defaults to `vault_pihole_web_password`. Store
`vault_pihole_web_password` in
`inventories/<your_inventory>/group_vars/nas/vault.yml` using `ansible-vault`
rather than in plaintext inventory, and do not commit the plaintext password.

Ansible ignores `group_vars/nas.yml` when a `group_vars/nas/` directory with
the same group exists. If your inventory still has a `nas.yml` file, move it
into the directory before adding `vault.yml`:

```sh
mkdir -p inventories/<your_inventory>/group_vars/nas
git mv inventories/<your_inventory>/group_vars/nas.yml \
  inventories/<your_inventory>/group_vars/nas/nas.yml
ansible-vault create inventories/<your_inventory>/group_vars/nas/vault.yml
```

Add the password key to the encrypted file, replacing the placeholder with the
Pi-hole web administration password:

```yaml
vault_pihole_web_password: "REPLACE_WITH_PIHOLE_WEB_PASSWORD"
```

Edit the file later with `ansible-vault edit`:

```sh
ansible-vault edit inventories/<your_inventory>/group_vars/nas/vault.yml
```

The role validates that the password is present, non-empty, and not a
placeholder before starting the container. A missing or empty value fails the
deployment with a clear error instead of starting Pi-hole with an
unintentional configuration. Updating the vault is a manual operator step.

## Container details and persistence

- Container name: `pihole` (`pihole_container_name`).
- Image: official `pihole/pihole` (`pihole_image_name`) pinned by
  `pihole_image_version` (default `2026.12.0`).
- Memory limit: `512m` by default (`pihole_memory`).
- Network: host networking (`network_mode: host`) so DNS and DHCPv4 serve the
  LAN directly. No host ports are published.
- Capabilities: `NET_ADMIN` only (`capabilities: [NET_ADMIN]`); no broad or
  privileged capabilities are added.
- Restart policy: `unless-stopped`.
- Persisted configuration:
  - `{{ docker_home }}/pihole/etc-pihole` mounted at `/etc/pihole`.
  - `{{ docker_home }}/pihole/etc-dnsmasq.d` mounted at `/etc/dnsmasq.d`.
- DNS configuration: `FTLCONF_dns_interface` selects `pihole_interface`;
  `FTLCONF_dns_listeningMode` is `BIND`; `FTLCONF_dns_port` defaults to `53`;
  `FTLCONF_dns_upstreams` defaults to `192.168.1.1`.
- Web UI: `FTLCONF_webserver_port` defaults to `8098`. It has no Traefik
  labels and no external exposure.
- NTP: Pi-hole's built-in IPv4, IPv6, and synchronization NTP server features
  are disabled (`pihole_ntp_ipv4_active`, `pihole_ntp_ipv6_active`, and
  `pihole_ntp_sync_active` are `false`) so the NAS host's time synchronization
  remains authoritative.
- IPv6 DNS on the LAN interface is enabled, while Pi-hole DHCPv6 and IPv6
  router advertisements/RDNSS stay disabled (`pihole_dhcp_ipv6: false`) so
  Pi-hole does not compete with the router's IPv6 handling.
- The host's `systemd-resolved` stub resolver on `127.0.0.53` and the host's
  resolver configuration are left unchanged.

## DHCPv4 and static reservations

DHCPv4 is disabled by default (`pihole_dhcp_enabled: false`). Stage the LAN
DHCP range and static reservations in the deployment inventory, but keep
`pihole_dhcp_enabled: false` until the operator explicitly approves the DHCP
cutover and confirms the router's DHCPv4 server is disabled. The role still
renders the staged values with `FTLCONF_dhcp_active=false`, so they can be
reviewed without serving DHCP. In the `daseeds` deployment, Pi-hole is enabled
with the DHCPv4 range and all seven reservations staged, while
`pihole_dhcp_enabled: false` keeps Pi-hole from serving DHCP and leaves the SFR
router unchanged until the manual cutover.

Example staged configuration:

```yaml
pihole_dhcp_enabled: false
pihole_dhcp_start: "192.168.1.20"
pihole_dhcp_end: "192.168.1.100"
pihole_dhcp_router: "192.168.1.1"
pihole_dhcp_netmask: "255.255.255.0"
pihole_dhcp_lease_time: "24h"
pihole_dhcp_hosts:
  - "dc:a6:32:6e:70:6b,192.168.1.67"
  - "e8:db:84:c5:fc:62,192.168.1.46"
  - "b8:27:eb:42:ae:e1,192.168.1.63"
  - "b4:45:06:1d:62:f9,192.168.1.85"
  - "34:c9:3d:ae:a9:e8,192.168.1.75"
  - "c4:62:37:00:9c:c7,192.168.1.99"
  - "a0:ad:9f:1e:8b:8c,192.168.1.20"
```

Each `pihole_dhcp_hosts` entry uses dnsmasq's MAC/IP-only form without
hostnames. Several reservations lie inside the dynamic pool range; dnsmasq
reserves those addresses and does not assign them to other clients. The
`192.168.1.99` reservation keeps the NAS host `athena` at its current address.
Static reservations inside the dynamic pool range, including the `192.168.1.20`
reservation, are accepted. The role keeps Pi-hole's default blocklists and does
not migrate the existing Prowlarr local hostname mappings.

### DHCPv4 validation

When `pihole_dhcp_enabled: true`, the role validates the DHCPv4 configuration
before creating or starting the container:

- `pihole_dhcp_start`, `pihole_dhcp_end`, and `pihole_dhcp_router` must be
  non-empty valid IPv4 addresses.
- `pihole_dhcp_netmask` must be a non-empty valid contiguous IPv4 netmask, for
  example `255.255.255.0`.
- `pihole_dhcp_lease_time` must be non-empty and use a lease format such as
  `24h`, `12h`, `3600`, or `infinite`.
- `pihole_dhcp_hosts` must be a list whose entries each use the `MAC,IPv4`
  form with a colon-separated six-byte MAC address and no hostname.

Invalid or incomplete DHCPv4 settings fail the Ansible run with a clear error
naming the affected variable before the container starts. Validation is skipped
while `pihole_dhcp_enabled: false`, so staged values are not required to be
complete and cannot serve DHCP. The role renders `FTLCONF_dhcp_ipv6=false`
explicitly so Pi-hole DHCPv6, IPv6 router advertisements, and RDNSS remain
disabled even when DHCPv4 is enabled. Setting `pihole_dhcp_ipv6` to a truthy
value is rejected during validation.

## Manual SFR NB6VAC cutover

The role does not automate router changes. The SFR NB6VAC cutover is a manual
operator procedure. No router configuration is automated, and Ansible leaves
the SFR box's DHCPv4 and IPv6 settings untouched. For `daseeds`, Pi-hole is
enabled with the DHCPv4 settings and static reservations staged, while
`pihole_dhcp_enabled: false` keeps Pi-hole from serving DHCP until the operator
explicitly approves activation.

### Stage and deploy with DHCP still disabled

1. Store `vault_pihole_web_password` in the encrypted vault file
   `inventories/daseeds/group_vars/nas/vault.yml` before deploying:

   ```sh
   ansible-vault edit inventories/daseeds/group_vars/nas/vault.yml
   ```

   Add the password key, replacing the placeholder with the Pi-hole web
   administration password, and save the encrypted file. Do not store the
   plaintext password in the repository. If the vault variable is missing,
   empty, or a placeholder, role validation fails with a clear error before
   starting the container.
2. Deploy with the canonical `nas-reorder.yml` playbook while
   `pihole_dhcp_enabled` is still `false`:

   ```sh
   ansible-playbook -i inventories/daseeds/inventory nas-reorder.yml \
     -b -K --ask-vault-pass
   ```

   This starts Pi-hole DNS and the admin UI without serving DHCPv4; the SFR
   router continues to provide DHCP leases and IPv6.
3. Confirm pre-cutover readiness:
   - The admin UI responds at `http://192.168.1.99:8098/` and accepts the vault
     password.
   - Pi-hole resolves DNS queries on LAN interface `enp3s0` when a client
     queries `192.168.1.99`, and those queries appear in the Pi-hole query log.
   - The NAS host's own resolver still works and no LAN client has lost its
     lease; `FTLCONF_dhcp_active` remains `false`.

### Operator cutover (manual, after explicit approval)

1. Obtain explicit operator approval and choose a cutover time that does not
   leave clients without DNS or IP addresses.
2. Disable the router's DHCPv4 server on the SFR NB6VAC so two DHCPv4 servers
   never conflict on the LAN.
3. Disable IPv6 on the SFR NB6VAC. The router cannot advertise a custom IPv6 DNS
   server through its router advertisements/RDNSS, so leaving IPv6 enabled
   would let clients bypass Pi-hole through the provider IPv6 DNS resolver. The
   router's two existing IPv6 static reservations become unused once IPv6 is
   disabled; this is expected and their loss is part of the chosen design.
4. Only after the router's DHCPv4 server is disabled and the cutover is
   approved, explicitly enable DHCPv4 in the deployment inventory by setting
   `pihole_dhcp_enabled: true` in
   `inventories/daseeds/group_vars/nas/nas.yml`, then redeploy with the
   canonical playbook:

   ```sh
   ansible-playbook -i inventories/daseeds/inventory nas-reorder.yml \
     -b -K --ask-vault-pass
   ```

   Never leave both the router and Pi-hole serving DHCPv4 at the same time.

### Live acceptance checks

After redeploying with `pihole_dhcp_enabled: true`, verify on the live LAN:

- [ ] The admin UI responds at `http://192.168.1.99:8098/` and accepts the
  vault-provided password.
- [ ] A LAN client renews or reconnects and obtains a Pi-hole DNS lease and
  IPv4 address from `192.168.1.20`-`192.168.1.100`, with `192.168.1.99` as its
  DNS server.
- [ ] Static reservation devices retain their addresses: `.67` for
  `dc:a6:32:6e:70:6b`, `.46` for `e8:db:84:c5:fc:62`, `.63` for
  `b8:27:eb:42:ae:e1`, `.85` for `b4:45:06:1d:62:f9`, `.75` for
  `34:c9:3d:ae:a9:e8`, `.99` for `c4:62:37:00:9c:c7`, and `.20` for
  `a0:ad:9f:1e:8b:8c`.
- [ ] DNS queries from LAN clients are logged in Pi-hole and a known blocked
  domain is blocked.
- [ ] No client uses the provider IPv6 DNS resolver after IPv6 is disabled on
  the SFR box; client resolver settings and router advertisements contain no
  IPv6 DNS server.
- [ ] Existing NAS services remain reachable, `athena` keeps `192.168.1.99`,
  and the NAS host's own resolver configuration is unchanged.

## Pinned image updates

The role pins `pihole/pihole` to `pihole_image_version` (default `2026.12.0`).
Update the image deliberately:

1. Review the Pi-hole release notes and available `pihole/pihole` image tags,
   then select a specific new tag.
2. Override `pihole_image_version` in your deployment inventory, for example:

   ```yaml
   pihole_image_version: "2026.12.0"
   ```

   Replace the example value with the selected tag.
3. Run the role checks available in your environment, then redeploy with the
   canonical `nas-reorder.yml` playbook.
4. Confirm the `pihole` container is running, the web UI responds on port
   `8098`, and DNS resolution still works.

## Specific Configuration

The main role variables are:

- `pihole_enabled` (default `false`): opt in to the role and container.
- `pihole_interface` (default `eth0`): LAN interface for DNS and DHCP binding.
- `pihole_dns_listening_mode` (default `BIND`): Pi-hole DNS listening mode.
- `pihole_dns_port` (default `53`): Pi-hole DNS port.
- `pihole_dns_upstreams` (default `["192.168.1.1"]`): upstream DNS servers.
- `pihole_web_port` (default `8098`): LAN-only web administration port.
- `pihole_web_password` (default `vault_pihole_web_password`): required Vault
  password.
- `pihole_dhcp_enabled` (default `false`): opt in to serving DHCPv4.
- `pihole_dhcp_start`, `pihole_dhcp_end`, `pihole_dhcp_router`, and
  `pihole_dhcp_netmask` (default `""`): DHCPv4 pool bounds, router, and netmask.
- `pihole_dhcp_lease_time` (default `"24h"`): DHCPv4 lease time.
- `pihole_dhcp_hosts` (default `[]`): list of `MAC,IPv4` static reservations.
- `pihole_dhcp_ipv6` (default `false`): keep DHCPv6 and IPv6 router
  advertisements/RDNSS disabled; a truthy value is rejected.
- `pihole_ntp_ipv4_active`, `pihole_ntp_ipv6_active`, and
  `pihole_ntp_sync_active` (default `false`): keep Pi-hole's built-in NTP
  behavior disabled.
- `pihole_image_version` (default `2026.12.0`): pinned official image tag.
