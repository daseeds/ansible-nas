# 01: Add the Pi-hole role and LAN DNS/web service

**What to build:** An operator can opt in a new Pi-hole application role through the canonical Ansible-NAS installation flow. The role is disabled by default. When enabled with a Vault-provided administration password, it runs the pinned official Pi-hole image on the NAS host with host networking, persists configuration under the NAS host Docker directory, serves DNS on the LAN interface without disturbing the existing loopback resolver, listens on IPv4 and IPv6, forwards upstream queries to the SFR router, serves its web UI on the LAN-only port `8098`, and disables Pi-hole's built-in NTP server. Disabling the role stops and removes the container.

The role includes documentation and a test-safe Molecule scenario that verifies enabled container state, web reachability, default-disabled/stop behavior, and failure when the required Vault secret is missing.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] The Pi-hole role is added following existing Ansible-NAS application-role conventions and is included in the canonical installation playbook.
- [ ] The role is disabled by default through its enablement interface; enabling it is opt-in through deployment inventory.
- [ ] The official Pi-hole image is used with a pinned, inventory-overridable version.
- [ ] A Vault-provided web administration password is required; a missing or empty value fails clearly before the container starts.
- [ ] Pi-hole configuration is persisted under the configured Docker data directory.
- [ ] Pi-hole runs with host networking and binds DNS and DHCP to the LAN interface in BIND listening mode so it coexists with `systemd-resolved` on loopback.
- [ ] The NAS host's existing resolver configuration is left unchanged.
- [ ] DNS listens on both IPv4 and IPv6 LAN interfaces.
- [ ] Upstream DNS is `192.168.1.1`.
- [ ] The web UI uses port `8098`, remains LAN-only, and has no Traefik exposure.
- [ ] Pi-hole's built-in IPv4 and IPv6 NTP server features are disabled.
- [ ] Starting the enabled role is repeatable and yields a running container.
- [ ] Setting the role disabled stops and removes the Pi-hole container.
- [ ] Role documentation describes the enablement setting, Vault secret requirement, persistence, ports, and LAN access URL.
- [ ] The Molecule scenario uses test-safe ports, interface, and disabled DHCP settings so it does not bind real LAN DNS/DHCP ports.
- [ ] Tests assert observable behavior: running container, reachable test web endpoint, default-disabled/stopped state, and missing-secret validation.
