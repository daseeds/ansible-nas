# Add an automated Pi-hole DNS and DHCP role

Status: resolved

## Problem Statement

The NAS host `athena` does not yet provide centralized DNS filtering or DHCP for the home LAN. DNS is currently delegated to the SFR NB6VAC router (`192.168.1.1`), which has static IPv4 and IPv6 reservations for several devices and cannot advertise a custom IPv6 DNS server through its router advertisements. The operator wants Pi-hole running on the NAS host as the LAN DNS and DHCPv4 server, with all container installation and configuration managed repeatably by Ansible, including the existing static reservations and a clear, LAN-only administration interface.

IPv6 DNS cannot be controlled from the SFR box UI. To ensure that every device uses Pi-hole rather than bypassing it through the SFR/provider IPv6 resolver, IPv6 will be disabled on the SFR box as an operator-managed cutover step. The NAS host must remain reachable and must not lose its existing services while Pi-hole takes over DNS and DHCP.

## Solution

Add an opt-in Pi-hole application role to the canonical Ansible-NAS installation flow. When enabled for the `daseeds` deployment, the role runs the official Pi-hole container on the NAS host using host networking so its DNS and DHCPv4 services work directly on the LAN. Pi-hole listens on the LAN interface in a mode that coexists with the host's existing `systemd-resolved` stub resolver, serves its web UI on a dedicated LAN port, forwards upstream queries to the SFR box, persists its configuration under the NAS host's Docker data directory, and provisions the operator's current DHCPv4 range and static reservations.

The role remains disabled by default and is enabled only for the `athena` deployment. Pi-hole's web administration password is supplied from Ansible Vault. The role does not change router configuration; the operator disables DHCPv4 and IPv6 on the SFR box and adds the vault secret as documented cutover steps.

## User Stories

1. As the NAS operator, I want Pi-hole installed on the NAS host by Ansible, so that I do not have to deploy or configure its container manually.
2. As the NAS operator, I want the Pi-hole role to be disabled by default, so that other deployments are unaffected unless they opt in.
3. As the NAS operator, I want Pi-hole enabled only in the `daseeds` deployment, so that `athena` receives the service without changing the sample inventory.
4. As the NAS operator, I want the role included in the canonical installation playbook, so that a normal deployment applies Pi-hole.
5. As the NAS operator, I want to enable or disable Pi-hole through the role's `pihole_enabled` setting, so that removing the service is repeatable.
6. As the NAS operator, I want disabling Pi-hole to stop and remove its container, so that the role's disabled state is observable and reversible.
7. As the NAS operator, I want Pi-hole to use a pinned, configurable image version, so that deployments do not silently change application versions.
8. As the NAS operator, I want Pi-hole's configuration persisted under the Docker data directory on the NAS host, so that upgrades and container restarts retain settings and data.
9. As the NAS operator, I want the web administration password required from Ansible Vault, so that no default or plaintext credentials are stored in the repository.
10. As the NAS operator, I want a clear failure if the vault password is missing or empty, so that deployment does not start Pi-hole with an unintentional configuration.
11. As the NAS operator, I want Pi-hole to run with host networking, so that its DHCPv4 server can serve the LAN and receive broadcast requests.
12. As the NAS operator, I want Pi-hole's DNS and DHCP bound to the LAN interface, so that it can coexist with the NAS host's existing `systemd-resolved` service on loopback.
13. As the NAS operator, I want the NAS host's existing resolver configuration left intact, so that adding Pi-hole does not disrupt host name resolution.
14. As the NAS operator, I want Pi-hole to listen on both IPv4 and IPv6 LAN interfaces, so that IPv6-capable clients can query it directly if configured to do so.
15. As the NAS operator, I want Pi-hole to forward upstream DNS queries to the SFR router at `192.168.1.1`, so that local and internet resolution follow the existing upstream path.
16. As the NAS operator, I want the Pi-hole web UI served on port `8098` bound to the LAN, so that it does not conflict with other Ansible-NAS role defaults or future Traefik usage.
17. As the NAS operator, I want Pi-hole's web UI to remain LAN-only with no Traefik exposure, so that administration is not published externally.
18. As the NAS operator, I want Pi-hole's built-in NTP server disabled, so that it does not conflict with the NAS host's time synchronization.
19. As the NAS operator, I want Pi-hole to act as the LAN DHCPv4 server with range `192.168.1.20`–`192.168.1.100`, so that clients receive the Pi-hole DNS server automatically.
20. As the NAS operator, I want DHCPv4 to use gateway `192.168.1.1`, netmask `255.255.255.0`, and a `24h` lease, so that the LAN's existing addressing conventions are preserved.
21. As the NAS operator, I want my existing seven static reservations encoded in Pi-hole, so that the devices keep their current IPv4 addresses after the DHCP cutover.
22. As the NAS operator, I want the static reservations kept as MAC/IP-only entries, so that no invented or unverified hostnames appear in DNS.
23. As the NAS operator, I want the static reservation for `athena` at `192.168.1.99` preserved, so that the NAS host's address remains stable.
24. As the NAS operator, I want the static reservations to remain valid even though several lie inside the dynamic pool range, so that dnsmasq reserves them and does not allocate them to other clients.
25. As the NAS operator, I want Pi-hole DHCPv6 and Pi-hole IPv6 router advertisements disabled, so that Pi-hole does not create competing IPv6 addressing or DNS advertisements on the SFR LAN.
26. As the NAS operator, I want the role documented to require disabling IPv6 on the SFR box, so that IPv6-capable clients cannot bypass Pi-hole's filtering through the provider resolver.
27. As the NAS operator, I want the role documented to require disabling the SFR box's DHCPv4 server, so that two DHCPv4 servers do not conflict during cutover.
28. As the NAS operator, I want the role documented to explain that the SFR box's two IPv6 static reservations become unused when IPv6 is disabled, so that their loss is an expected part of the chosen design.
29. As the NAS operator, I want the role to leave router configuration unchanged, so that automation does not depend on undocumented router APIs or credentials.
30. As the NAS operator, I want Pi-hole's default blocklists and configuration retained, so that the initial deployment uses standard upstream behavior.
31. As the NAS operator, I want existing Prowlarr local hostname mappings left untouched, so that unrelated application behavior does not change.
32. As the NAS operator, I want role defaults and behavior kept inside the role rather than hard-coded in the deployment inventory, so that the role remains reusable across NAS hosts.
33. As the NAS operator, I want the deployment inventory to contain only the deployment-specific values, such as enablement, LAN settings, DHCP reservations, and the vault reference, so that configuration is easy to audit.
34. As a LAN user, I want clients to receive Pi-hole as their DNS server when they obtain a DHCPv4 lease, so that DNS filtering applies without per-device configuration.
35. As a LAN user, I want the existing devices to retain their fixed IPv4 addresses after Pi-hole takes over DHCP, so that bookmarks, service integrations, and local URLs continue to work.
36. As a LAN user, I want the Pi-hole admin interface reachable at `http://192.168.1.99:8098`, so that I can manage blocklists, leases, and queries from the LAN.
37. As a future maintainer, I want a Molecule scenario for Pi-hole, so that role changes are exercised against a real container.
38. As a future maintainer, I want the Pi-hole Molecule scenario to use test-safe ports, interfaces, and DHCP settings, so that tests do not disrupt the developer or CI host network.
39. As a future maintainer, I want tests to verify observable role behavior such as container state and web reachability rather than task names, so that refactoring does not break tests unnecessarily.
40. As a future maintainer, I want the role to preserve the repository's existing application-role conventions, so that Pi-hole looks and behaves like other Ansible-NAS applications.
41. As a future maintainer, I want the default-disabled and stop paths verified, so that toggling `pihole_enabled` is trustworthy.
42. As a future maintainer, I want the role's required-secret validation covered, so that missing vault configuration fails clearly before starting the container.
43. As a future maintainer, I want syntax, YAML lint, Ansible lint, and Molecule validation run where the environment permits, so that known repository lint baselines are distinguished from new regressions.

## Implementation Decisions

- Add one Pi-hole application role with an enablement flag, defaults, tasks, role documentation, and a Molecule scenario following existing application-role conventions.
- Include the role in the canonical installation playbook and enable it only in the `daseeds` deployment inventory; keep the role default disabled.
- Use the official `pihole/pihole` image and expose a pinned, inventory-overridable image version variable. Select the current stable release when implementing.
- Require a vault-provided web administration password through a role variable that references the encrypted vault value. Validate that it is non-empty before starting the container.
- Persist Pi-hole's `/etc/pihole` and `/etc/dnsmasq.d` directories under the NAS host's configured Docker data directory.
- Run Pi-hole with host networking. Bind DNS and DHCP to the LAN interface in BIND listening mode so Pi-hole binds the LAN addresses rather than the wildcard address, avoiding the existing loopback DNS stub resolver on `127.0.0.53`.
- Leave `systemd-resolved` and the NAS host's resolver configuration unchanged.
- Enable IPv4 and IPv6 DNS listening on the LAN interface. Do not enable DHCPv6 or Pi-hole IPv6 router advertisements/RDNSS; the SFR box cannot advertise a custom IPv6 DNS server, so the selected cutover disables IPv6 on the SFR box.
- Forward upstream DNS queries to `192.168.1.1`.
- Set the Pi-hole web UI port to `8098`. Keep the service LAN-only; do not add Traefik labels or external exposure.
- Disable Pi-hole's built-in IPv4 and IPv6 NTP server features so the NAS host's existing time synchronization remains authoritative.
- Enable the embedded DHCPv4 server with start `192.168.1.20`, end `192.168.1.100`, router `192.168.1.1`, netmask `255.255.255.0`, and lease time `24h`.
- Encode the following static reservations as Pi-hole DHCP host entries, without hostnames:
  - `dc:a6:32:6e:70:6b` → `192.168.1.67`
  - `e8:db:84:c5:fc:62` → `192.168.1.46`
  - `b8:27:eb:42:ae:e1` → `192.168.1.63`
  - `b4:45:06:1d:62:f9` → `192.168.1.85`
  - `34:c9:3d:ae:a9:e8` → `192.168.1.75`
  - `c4:62:37:00:9c:c7` → `192.168.1.99`
  - `a0:ad:9f:1e:8b:8c` → `192.168.1.20`
- Expose the DHCP range, lease time, and host list as role variables; set the deployment-specific values in the `daseeds` inventory.
- Add the `NET_ADMIN` capability required for Pi-hole's DHCP operation. Do not add unrelated broad privileges.
- Keep Pi-hole's default blocklists and do not migrate or change existing Prowlarr local host mappings.
- Provide role documentation covering role variables, LAN access, the required vault secret, DHCP reservations, and the manual SFR NB6VAC cutover: disable the router's DHCPv4 server, disable IPv6 on the router so the provider IPv6 DNS cannot be advertised, and note that the router's IPv6 static reservations become unused.
- Do not add new domain glossary terms or ADRs; these are implementation and operational decisions rather than new domain concepts.

## Testing Decisions

- Good tests cross the role interface and assert observable behavior: container presence and state, effective role configuration, web reachability on the test port, and safe disabled/stop behavior. They should not assert task names or internal Ansible implementation details.
- The primary test seam is the new Pi-hole role's `pihole_enabled` interface exercised through a Molecule scenario, matching the existing per-role application test pattern.
- Use one Molecule scenario with test-safe overrides so the test container does not bind the host's real LAN DNS/DHCP ports: use an isolated or non-production port/interface configuration, disable DHCP for the test run, and provide a dummy vault/test password.
- Verify that the enabled role starts the Pi-hole container and that it is running; verify the test web endpoint if practical.
- Verify that the role is disabled by default and that setting `pihole_enabled` to false stops and removes the container, including through the side-effect/stopped verification pattern used by existing roles.
- Verify the required-secret validation rejects a missing or empty password, using an include-role assertion pattern similar to existing role validation tests.
- Verify the role's configured DHCP range, lease, router, static reservations, DNS upstream, web port, listening mode, interface, and NTP-disabled values through the role's effective configuration where the container can expose them; at minimum, assert the role defaults and rendered environment/config values.
- Run the repository's Ansible syntax check, YAML lint, markdown lint, and the Pi-hole Molecule scenario when the validation environment is available. Preserve the documented existing Ansible-lint baseline and distinguish any new findings.
- Perform manual acceptance checks on `athena`: confirm the web UI responds on `192.168.1.99:8098`, a client receives a Pi-hole DNS lease and IPv4 address, static-reservation devices retain their addresses, DNS queries are logged/blocked by Pi-hole, and a client no longer uses an SFR/provider IPv6 DNS resolver after IPv6 is disabled on the SFR box.
- Existing prior art includes per-role Molecule scenarios, role stop/side-effect verification, and the Prowlarr role's include-role validation tests.

## Out of Scope

- Automating changes to the SFR NB6VAC router configuration, including disabling DHCPv4 or IPv6.
- Configuring an IPv6 DNS advertisement or DHCPv6 takeover on Pi-hole.
- Replacing the SFR box, adding a transparent firewall, or forcing IPv6 clients to Pi-hole against the router's advertisements.
- Configuring Pi-hole blocklists, allowlists, regex filters, local DNS records, or conditional forwarding beyond upstream DNS.
- Migrating the existing Prowlarr `.lan` host mappings into Pi-hole.
- Assigning hostnames to DHCP reservations or changing device names.
- Exposing Pi-hole through Traefik or to the public internet.
- Managing the NAS host's own resolver or changing `systemd-resolved` configuration.
- Backing up, restoring, or migrating existing router DHCP lease history.
- Implementing this spec as part of the spec-writing task.

## Further Notes

- The `daseeds` deployment inventory currently enables Jellyfin, Sonarr, Prowlarr, Radarr, qBittorrent, and other applications; Pi-hole must not affect their existing roles or local host mappings.
- The SFR NB6VAC's `Réseau v6 → DNS` page is a local DNS records table, not a place to set the DNS server advertised to LAN clients; its SLAAC page only toggles prefix announcement and does not expose RDNSS/DNS server settings.
- The NAS host has IPv4 `192.168.1.99/24` and no currently active Traefik service; ports 80 and 443 are free, but port `8098` is chosen to avoid conflict with existing role defaults such as Homebridge on `8087`.
- The SFR router's IPv6 static reservations are tied to the current delegated prefix and become unused once IPv6 is disabled on the box.
- The operator must add the vault password variable before deployment and perform the router DHCPv4/IPv6 cutover at a time that avoids leaving clients without DNS or IP addresses.
- The operator explicitly requested that Pi-hole DHCPv4 remain inactive in `daseeds` until they approve activation. `daseeds` therefore stages the DHCPv4 pool, router, netmask, lease time, and all seven reservations while keeping `pihole_dhcp_enabled: false`.
- The repository issue tracker stores implementation tasks as separate numbered files beneath this feature directory.

## Completion

Implemented on the `pihole` integration branch through commits `a490a128`, `14ca8f8b`, `2abd4633`, `8447ceb1`, `6d29f92c`, `cd77bf3c`, `a5fcf40b`, and `53129f89`.

The opt-in `pihole` role manages the official `pihole/pihole:2026.12.0` container with host networking, `NET_ADMIN`, persisted `/etc/pihole` and `/etc/dnsmasq.d`, LAN-interface DNS in `BIND` mode, configurable LAN-bound web UI on port `8098` with no Traefik exposure, vault-backed password validation, disabled NTP server features, disabled DHCPv6/RA, and optional validated DHCPv4 with MAC/IP-only reservations. `daseeds` enables the role with `enp3s0`, `192.168.1.1` upstream, LAN web binding `192.168.1.99`, and staged DHCPv4 settings while explicitly keeping `pihole_dhcp_enabled: false` per operator instruction. Documentation covers deployment, vault setup, DHCP validation, and the manual SFR NB6VAC cutover.

Ansible syntax checks, role configuration/Molecule syntax validation, ansible-lint for changed role files, YAML lint on role files, Markdown lint on Pi-hole docs, and validation harnesses passed. Molecule could not execute because this environment has no container runtime. Storing `vault_pihole_web_password`, deploying to `athena`, the manual SFR cutover, activating DHCP after operator approval, and live acceptance checks remain operator steps.
