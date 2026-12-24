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

A typical LAN configuration sets the LAN interface, the NAS LAN address for
the web UI, and the upstream resolver:

```yaml
pihole_enabled: true
pihole_interface: "<your_interface>"
pihole_web_bind_address: "<nas-lan-ip>"
pihole_dns_upstreams:
  - "192.0.2.1"
pihole_web_port: "8098"
```

The web administration UI is served on `pihole_web_port` (default `8098`).
Setting `pihole_web_bind_address` to the NAS LAN IP binds the UI to that LAN
address rather than all host interfaces, and the role renders
`FTLCONF_webserver_port` as `<bind>:<port>` (for example
`192.0.2.10:8098`). When `pihole_web_bind_address` is empty, only the port is
rendered. The admin URL is formed from the NAS LAN IP and `pihole_web_port`,
for example `http://<nas-lan-ip>:8098/` with the default port. The role
publishes no Traefik labels or host port mappings; the UI is not exposed
externally. See your deployment inventory for the actual LAN interface, NAS
LAN address, upstreams, DHCP range, and static reservations.

## Store the web administration password in Ansible Vault

The role reads the web administration password through `pihole_web_password`,
which defaults to `vault_pihole_web_password`. Store
`vault_pihole_web_password` in an Ansible Vault-encrypted group-vars file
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

Add the password key to the encrypted file, replacing the example value with
the Pi-hole web administration password:

```yaml
vault_pihole_web_password: "<your-pihole-web-password>"
```

Edit the file later with `ansible-vault edit`:

```sh
ansible-vault edit inventories/<your_inventory>/group_vars/nas/vault.yml
```

The role validates that the password is present and non-empty before starting
the container. A missing or empty value fails the deployment with a clear
error instead of starting Pi-hole with an unintentional configuration.
Updating the vault is a manual operator step.

## Container details and persistence

- Container name: `pihole` (`pihole_container_name`).
- Image: official `pihole/pihole` (`pihole_image_name`) pinned by
  `pihole_image_version` (default `2026.12.0`).
- Network: host networking (`network_mode: host`) so DNS and DHCPv4 serve the
  LAN directly. No host ports are published.
- Capabilities: `NET_ADMIN` only (`capabilities: [NET_ADMIN]`); no broad or
  privileged capabilities are added.
- Restart policy: `unless-stopped`.
- Persisted configuration:
  - `{{ docker_home }}/pihole/etc-pihole` mounted at `/etc/pihole`.
  - `{{ docker_home }}/pihole/etc-dnsmasq.d` mounted at `/etc/dnsmasq.d`.
- DNS configuration: `FTLCONF_dns_interface` selects `pihole_interface`;
  `FTLCONF_dns_listeningMode` is `BIND`; `FTLCONF_dns_port` uses
  `pihole_dns_port` (default `53`, and a test-safe override such as `5353` can
  be used in Molecule or CI); `FTLCONF_dns_upstreams` defaults to
  `192.168.1.1`.
- Web UI: `FTLCONF_webserver_port` is
  `<pihole_web_bind_address>:<pihole_web_port>` when `pihole_web_bind_address`
  is non-empty and `<pihole_web_port>` otherwise. The role validates that
  `pihole_web_bind_address` is empty or a valid IPv4 address before starting
  the container. It has no Traefik labels and no external exposure.
- NTP: Pi-hole's built-in IPv4 and IPv6 NTP server features are disabled
  (`pihole_ntp_ipv4_active` and `pihole_ntp_ipv6_active` are `false`) so the
  NAS host's time synchronization remains authoritative.
- IPv6 DNS on the LAN interface is enabled, while Pi-hole DHCPv6 and IPv6
  router advertisements/RDNSS stay disabled (`pihole_dhcp_ipv6: false`) so
  Pi-hole does not compete with the router's IPv6 handling.
- The host's `systemd-resolved` stub resolver on `127.0.0.53` and the host's
  resolver configuration are left unchanged.

## Local DNS records

Set `pihole_dns_hosts` to a mapping of local hostnames to IPv4 addresses when
LAN clients should resolve names through Pi-hole without per-client hosts
files or router local DNS records. For example:

```yaml
pihole_dns_hosts:
  portainer.lan: "192.0.2.10"
  athena: "192.0.2.10"
```

The role validates that `pihole_dns_hosts` is a mapping with valid hostname
keys and IPv4 address values before starting the container, then renders
`FTLCONF_dns_hosts` as semicolon-delimited Pi-hole HOSTS-form entries
(`IPv4 HOSTNAME`) sorted by hostname. When `pihole_dns_hosts` is empty (the
default), `FTLCONF_dns_hosts` is omitted and Pi-hole keeps its default empty
custom DNS host list. The records resolve for LAN clients that query Pi-hole;
removing any duplicate local records from the router remains a manual
operator step after clients switch to Pi-hole for DNS. See your deployment
inventory for its configured local names.

## DHCPv4 and static reservations

DHCPv4 is disabled by default (`pihole_dhcp_enabled: false`). Stage the LAN
DHCP range and static reservations in the deployment inventory, but keep
`pihole_dhcp_enabled: false` until the operator explicitly approves the DHCP
cutover and confirms the router's DHCPv4 server is disabled. The role still
renders the staged values with `FTLCONF_dhcp_active=false`, so they can be
reviewed without serving DHCP. See your deployment inventory for the actual
LAN DHCP pool and reservations.

Example staged configuration:

```yaml
pihole_dhcp_enabled: false
pihole_dhcp_start: "192.0.2.20"
pihole_dhcp_end: "192.0.2.100"
pihole_dhcp_router: "192.0.2.1"
pihole_dhcp_netmask: "255.255.255.0"
pihole_dhcp_lease_time: "24h"
pihole_dhcp_hosts:
  - "aa:bb:cc:dd:ee:01,192.0.2.20"
  - "aa:bb:cc:dd:ee:02,192.0.2.50"
  - "aa:bb:cc:dd:ee:03,192.0.2.150"
```

Each `pihole_dhcp_hosts` entry uses dnsmasq's MAC/IP-only form without
hostnames. Static reservations can lie inside the dynamic pool range or
outside it within the same subnet; dnsmasq reserves those addresses and does
not assign them to other clients. The role keeps Pi-hole's default blocklists
and does not migrate the existing Prowlarr local hostname mappings.

### DHCPv4 validation

When `pihole_dhcp_enabled: true`, the role validates the DHCPv4 configuration
before creating or starting the container:

- `pihole_dhcp_start`, `pihole_dhcp_end`, and `pihole_dhcp_router` must be
  non-empty valid IPv4 addresses.
- `pihole_dhcp_netmask` must be a non-empty valid contiguous IPv4 netmask, for
  example `255.255.255.0`.
- `pihole_dhcp_start` must be less than or equal to `pihole_dhcp_end`.
- `pihole_dhcp_start`, `pihole_dhcp_end`, and every reservation IPv4 in
  `pihole_dhcp_hosts` must be inside the subnet defined by
  `pihole_dhcp_router` and `pihole_dhcp_netmask`. Static reservations may be
  outside the dynamic pool range, but must be inside that subnet.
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
the SFR box's DHCPv4 and IPv6 settings untouched. Stage the deployment's
DHCPv4 settings and static reservations while `pihole_dhcp_enabled: false`
keeps Pi-hole from serving DHCP until the operator explicitly approves
activation.

### Stage and deploy with DHCP still disabled

1. Store `vault_pihole_web_password` in the encrypted vault file
   `inventories/<your_inventory>/group_vars/nas/vault.yml` before deploying:

   ```sh
   ansible-vault edit inventories/<your_inventory>/group_vars/nas/vault.yml
   ```

   Add the password key, replacing the example value with the Pi-hole web
   administration password, and save the encrypted file. Do not store the
   plaintext password in the repository. If the vault variable is missing or
   empty, role validation fails with a clear error before starting the
   container.
2. Deploy with the canonical `nas-reorder.yml` playbook while
   `pihole_dhcp_enabled` is still `false`:

   ```sh
   ansible-playbook -i inventories/<your_inventory>/inventory nas-reorder.yml \
     -b -K --ask-vault-pass
   ```

   This starts Pi-hole DNS and the admin UI without serving DHCPv4; the router
   continues to provide DHCP leases and IPv6.
3. Confirm pre-cutover readiness:
   - The admin UI responds at `http://<nas-lan-ip>:<pihole_web_port>/` (with
     the default port, `http://<nas-lan-ip>:8098/`) and accepts the vault
     password.
   - Pi-hole resolves DNS queries on the configured LAN interface when a
     client queries the NAS LAN IP, and those queries appear in the Pi-hole
     query log.
   - Local names configured in `pihole_dns_hosts` resolve through Pi-hole.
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
   `inventories/<your_inventory>/group_vars/nas/nas.yml`, then redeploy with
   the canonical playbook:

   ```sh
   ansible-playbook -i inventories/<your_inventory>/inventory nas-reorder.yml \
     -b -K --ask-vault-pass
   ```

   Never leave both the router and Pi-hole serving DHCPv4 at the same time.

### Live acceptance checks

After redeploying with `pihole_dhcp_enabled: true`, verify on the live LAN:

- [ ] The admin UI responds at `http://<nas-lan-ip>:<pihole_web_port>/` (with
  the default port, `http://<nas-lan-ip>:8098/`) and accepts the
  vault-provided password.
- [ ] A LAN client renews or reconnects and obtains a Pi-hole DNS lease and
  IPv4 address from the deployment's configured DHCP range in the inventory,
  with the NAS LAN IP as its DNS server.
- [ ] Devices whose static reservations are configured in the deployment
  inventory retain their configured addresses.
- [ ] Local names configured in `pihole_dns_hosts` resolve to the NAS LAN
  address; duplicate local DNS records on the router are removed manually
  once clients use Pi-hole for DNS.
- [ ] DNS queries from LAN clients are logged in Pi-hole and a known blocked
  domain is blocked.
- [ ] No client uses the provider IPv6 DNS resolver after IPv6 is disabled on
  the SFR box; client resolver settings and router advertisements contain no
  IPv6 DNS server.
- [ ] Existing NAS services remain reachable, the NAS host keeps its LAN
  address, and the NAS host's own resolver configuration is unchanged.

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
4. Confirm the `pihole` container is running, the web UI responds on
   `pihole_web_port` (default `8098`), and DNS resolution still works.

## Specific Configuration

The main role variables are:

- `pihole_enabled` (default `false`): opt in to the role and container.
- `pihole_container_name` (default `pihole`): managed container name.
- `pihole_image_name` (default `pihole/pihole`): official image name.
- `pihole_interface` (default `eth0`): LAN interface for DNS and DHCP binding.
- `pihole_dns_listening_mode` (default `BIND`): Pi-hole DNS listening mode.
- `pihole_dns_port` (default `53`): Pi-hole DNS port; override with a
  test-safe port in Molecule or CI.
- `pihole_dns_upstreams` (default `["192.168.1.1"]`): upstream DNS servers.
- `pihole_dns_hosts` (default `{}`): mapping of local hostnames to IPv4
  addresses rendered as `FTLCONF_dns_hosts` entries.
- `pihole_web_bind_address` (default `""`): optional IPv4 address to bind the
  web UI to, typically the NAS LAN IP; `FTLCONF_webserver_port` renders as
  `<bind>:<pihole_web_port>` when set.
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
- `pihole_ntp_ipv4_active` and `pihole_ntp_ipv6_active` (default `false`):
  keep Pi-hole's built-in NTP server features disabled.
- `pihole_image_version` (default `2026.12.0`): pinned official image tag.
