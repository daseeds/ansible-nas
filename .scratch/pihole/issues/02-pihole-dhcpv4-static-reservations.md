# 02: Add Pi-hole DHCPv4 service and static reservations

**What to build:** The Pi-hole role can optionally provide the LAN's DHCPv4 server. When DHCPv4 is enabled, the operator can configure the address pool start/end, gateway router, netmask, lease time, and a list of MAC/IP static reservations. Pi-hole reserves those static addresses inside the dynamic pool so they are not assigned to other clients. Pi-hole DHCPv6 and Pi-hole IPv6 router advertisements/RDNSS remain disabled.

The role validates required DHCP configuration when enabled and includes tests covering the effective DHCP configuration with test-safe values plus rejection of invalid configuration. Role documentation explains the DHCP variables and that the host router must be configured separately.

**Blocked by:** Ticket 01 (Add the Pi-hole role and LAN DNS/web service)

**Status:** ready-for-agent

- [ ] DHCPv4 is optional through a role setting and is disabled by default unless explicitly configured.
- [ ] DHCPv4 pool start/end, router, netmask, lease time, and static MAC/IP host entries are role-configurable.
- [ ] Static reservations can be supplied without hostnames and are accepted inside the dynamic pool range.
- [ ] Enabling DHCPv4 without required valid settings fails clearly during the Ansible run.
- [ ] Pi-hole DHCPv6 and IPv6 router advertisements/RDNSS are explicitly disabled.
- [ ] Role documentation covers DHCP settings, static reservations, validation, and the fact that router DHCP configuration is manual.
- [ ] Tests verify the rendered/environment configuration for the configured DHCP range, lease settings, static reservations, and disabled DHCPv6/RA behavior using test-safe values.
- [ ] Tests verify that invalid or incomplete DHCP configuration is rejected.
- [ ] Molecule execution does not serve DHCP on a real LAN.
