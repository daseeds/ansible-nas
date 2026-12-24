# 02: Add Pi-hole DHCPv4 service and static reservations

**What to build:** The Pi-hole role can optionally provide the LAN's DHCPv4 server. When DHCPv4 is enabled, the operator can configure the address pool start/end, gateway router, netmask, lease time, and a list of MAC/IP static reservations. Pi-hole reserves those static addresses inside the dynamic pool so they are not assigned to other clients. Pi-hole DHCPv6 and Pi-hole IPv6 router advertisements/RDNSS remain disabled.

The role validates required DHCP configuration when enabled and includes tests covering the effective DHCP configuration with test-safe values plus rejection of invalid configuration. Role documentation explains the DHCP variables and that the host router must be configured separately.

**Blocked by:** Ticket 01 (Add the Pi-hole role and LAN DNS/web service)

**Status:** resolved

- [x] DHCPv4 is optional through a role setting and is disabled by default unless explicitly configured.
- [x] DHCPv4 pool start/end, router, netmask, lease time, and static MAC/IP host entries are role-configurable.
- [x] Static reservations can be supplied without hostnames and are accepted inside the dynamic pool range.
- [x] Enabling DHCPv4 without required valid settings fails clearly during the Ansible run.
- [x] Pi-hole DHCPv6 and IPv6 router advertisements/RDNSS are explicitly disabled.
- [x] Role documentation covers DHCP settings, static reservations, validation, and the fact that router DHCP configuration is manual.
- [x] Tests verify the rendered/environment configuration for the configured DHCP range, lease settings, static reservations, and disabled DHCPv6/RA behavior using test-safe values.
- [x] Tests verify that invalid or incomplete DHCP configuration is rejected.
- [x] Molecule execution does not serve DHCP on a real LAN.

## Answer

Implemented on the `pihole` integration branch in `2abd4633` and merged in `8447ceb1`, with code-review fixes in `a5fcf40b` / `53129f89`.

The role keeps DHCPv4 disabled by default and validates, before starting the container, that an enabled configuration has non-empty valid IPv4 start/end/router, a contiguous valid netmask, a valid lease time, `start <= end`, pool/router/reservations inside the router+netmask subnet, and a list of `MAC,IPv4`-only reservations (including reservations inside the dynamic pool and reservations outside the pool but within the subnet). It rejects `pihole_dhcp_ipv6: true` so DHCPv6 and IPv6 RA/RDNSS remain disabled. Molecule verifies staged environment values with DHCP inactive, all invalid cases rejected, a valid in-pool configuration accepted, and disabled DHCPv6/RA; actual execution stays on loopback with DHCP disabled.

YAML lint, Markdown lint, Ansible syntax checks, and validation harnesses passed. Molecule could not execute because no container runtime is available here; router DHCPv4 configuration remains manual.
