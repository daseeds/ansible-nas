# 01: Bind Jellyfin only to the NAS LAN address

**What to build:** The Jellyfin role can publish its HTTP port on a configurable host address instead of always binding every host interface. The `daseeds` deployment binds Jellyfin to the NAS LAN address `192.168.1.99:8096`, keeping LAN access unchanged while preventing Jellyfin from listening on other host interfaces.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] The Jellyfin role exposes an inventory-overridable host bind address whose default preserves current all-interface behavior for other deployments.
- [ ] The `daseeds` deployment sets the bind address to `192.168.1.99`, so Jellyfin publishes only `192.168.1.99:8096`.
- [ ] Jellyfin remains reachable from the LAN at `http://192.168.1.99:8096`; Jellyfin application settings, users, libraries, media mounts, and external-access setting are unchanged.
- [ ] The Jellyfin Molecule scenario verifies the effective port binding for the configured host address.
- [ ] Jellyfin user documentation explains the configurable bind address and the LAN endpoint.
- [ ] Available Ansible syntax, Ansible lint, YAML lint, Markdown lint, and Molecule checks pass or distinguish new findings from the documented repository lint baseline.
