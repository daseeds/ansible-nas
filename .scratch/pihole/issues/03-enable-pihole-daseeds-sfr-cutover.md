# 03: Enable Pi-hole for the `daseeds` deployment with the SFR cutover configuration

**What to build:** The `daseeds` deployment enables Pi-hole for the NAS host `athena` with its deployment-specific settings: the LAN interface, web port `8098`, upstream `192.168.1.1`, DHCPv4 pool `192.168.1.20`–`192.168.1.100`, router `192.168.1.1`, netmask `255.255.255.0`, lease `24h`, the seven existing static MAC/IP reservations, and a Vault reference for the admin password. Other deployments and the role default remain unaffected.

Documentation provides the manual SFR NB6VAC cutover runbook: add the Vault secret, disable the router's DHCPv4 server, disable IPv6 on the router so IPv6-capable clients cannot use the provider's IPv6 DNS resolver, and note that the router's two existing IPv6 static reservations become unused. It also documents the LAN admin URL and manual acceptance checks for the live cutover.

**Blocked by:** Ticket 02 (Add Pi-hole DHCPv4 service and static reservations)

**Status:** resolved

- [x] The `daseeds` deployment enables Pi-hole and sets its LAN interface, port `8098`, upstream `192.168.1.1`, and Vault password reference.
- [x] The deployment sets DHCPv4 range `192.168.1.20`–`192.168.1.100`, gateway `192.168.1.1`, netmask `255.255.255.0`, and lease `24h`.
- [x] All seven static reservations are configured exactly as provided: `.67` for `dc:a6:32:6e:70:6b`, `.46` for `e8:db:84:c5:fc:62`, `.63` for `b8:27:eb:42:ae:e1`, `.85` for `b4:45:06:1d:62:f9`, `.75` for `34:c9:3d:ae:a9:e8`, `.99` for `c4:62:37:00:9c:c7`, and `.20` for `a0:ad:9f:1e:8b:8c`.
- [x] No plaintext admin password is stored in the repository; the deployment references the Vault-provided value.
- [x] The role remains disabled by default and other deployments are unaffected.
- [x] Documentation includes the SFR NB6VAC cutover runbook: add the Vault secret, disable router DHCPv4, disable router IPv6, explain that the two IPv6 static reservations become unused, and list the live acceptance checks.
- [x] Ansible playbook syntax validation confirms the canonical deployment resolves the enabled Pi-hole role.
- [x] No router configuration is automated, and existing Prowlarr local hostname mappings remain untouched.

## Answer

Implemented on the `pihole` integration branch in `6d29f92c` and merged in `cd77bf3c`, with code-review fixes in `a5fcf40b` / `53129f89`.

`inventories/daseeds/group_vars/nas/nas.yml` enables Pi-hole with `pihole_interface: enp3s0`, `pihole_web_bind_address: 192.168.1.99`, `pihole_web_port: "8098"`, upstream `192.168.1.1`, and the vault-backed `pihole_web_password` role default. It stages the exact DHCPv4 range/router/netmask/lease and all seven MAC/IP-only reservations while explicitly keeping `pihole_dhcp_enabled: false`, as requested by the operator until they approve activation. No plaintext password, router automation, or Prowlarr mapping changes were added.

Role and website documentation use generic placeholders and cover the manual SFR NB6VAC cutover, disabling router DHCPv4 and IPv6, the unused router IPv6 reservations, LAN admin URL, and live acceptance checklist.

Ansible syntax checks for sample and `daseeds` inventories, `ansible-inventory` resolution, YAML/Markdown lint, and validation harnesses passed. Molecule could not execute because no container runtime is available here. Storing `vault_pihole_web_password`, deploying to `athena`, performing the router cutover, and enabling `pihole_dhcp_enabled: true` after operator approval remain manual operator steps.
