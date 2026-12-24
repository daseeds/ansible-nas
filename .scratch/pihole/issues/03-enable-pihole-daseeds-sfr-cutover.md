# 03: Enable Pi-hole for the `daseeds` deployment with the SFR cutover configuration

**What to build:** The `daseeds` deployment enables Pi-hole for the NAS host `athena` with its deployment-specific settings: the LAN interface, web port `8098`, upstream `192.168.1.1`, DHCPv4 pool `192.168.1.20`–`192.168.1.100`, router `192.168.1.1`, netmask `255.255.255.0`, lease `24h`, the seven existing static MAC/IP reservations, and a Vault reference for the admin password. Other deployments and the role default remain unaffected.

Documentation provides the manual SFR NB6VAC cutover runbook: add the Vault secret, disable the router's DHCPv4 server, disable IPv6 on the router so IPv6-capable clients cannot use the provider's IPv6 DNS resolver, and note that the router's two existing IPv6 static reservations become unused. It also documents the LAN admin URL and manual acceptance checks for the live cutover.

**Blocked by:** Ticket 02 (Add Pi-hole DHCPv4 service and static reservations)

**Status:** ready-for-agent

- [ ] The `daseeds` deployment enables Pi-hole and sets its LAN interface, port `8098`, upstream `192.168.1.1`, and Vault password reference.
- [ ] The deployment sets DHCPv4 range `192.168.1.20`–`192.168.1.100`, gateway `192.168.1.1`, netmask `255.255.255.0`, and lease `24h`.
- [ ] All seven static reservations are configured exactly as provided: `.67` for `dc:a6:32:6e:70:6b`, `.46` for `e8:db:84:c5:fc:62`, `.63` for `b8:27:eb:42:ae:e1`, `.85` for `b4:45:06:1d:62:f9`, `.75` for `34:c9:3d:ae:a9:e8`, `.99` for `c4:62:37:00:9c:c7`, and `.20` for `a0:ad:9f:1e:8b:8c`.
- [ ] No plaintext admin password is stored in the repository; the deployment references the Vault-provided value.
- [ ] The role remains disabled by default and other deployments are unaffected.
- [ ] Documentation includes the SFR NB6VAC cutover runbook: add the Vault secret, disable router DHCPv4, disable router IPv6, explain that the two IPv6 static reservations become unused, and list the live acceptance checks.
- [ ] Ansible playbook syntax validation confirms the canonical deployment resolves the enabled Pi-hole role.
- [ ] No router configuration is automated, and existing Prowlarr local hostname mappings remain untouched.
