# 01: Enable Jellyfin media deletion in daseeds

**What to build:** Let Jellyfin delete media from the `daseeds` deployment's configured `movies` and `tv` libraries. Jellyfin media mounts remain read-only by default, while a library explicitly configured with write access is made writable for Jellyfin's group through Ansible before the container starts. The design keeps host-permission remediation reproducible through Ansible and documents the remaining Jellyfin user-level deletion permission.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] All Jellyfin media libraries remain read-only by default.
- [ ] Configuring a library with `rw` makes that library's files and directories group-owned by the Jellyfin group and group read/write/execute capable through Ansible, preserving owner and other permission bits; read-only libraries are untouched.
- [ ] The `daseeds` inventory enables `rw` for the Jellyfin `movies` and `tv` libraries only.
- [ ] Documentation explains that deletion requires an `rw` library mount, that the role manages the required library permissions through Ansible, and that the Jellyfin user's media-deletion permission is not managed by Ansible.
- [ ] Molecule verification confirms default read-only Jellyfin mounts, the `daseeds` `movies`/`tv` write overrides, and that write-enabled library permissions are enforced while read-only libraries remain unchanged.
- [ ] The architecture decision that all NAS host changes, including permission remediation, are made through Ansible is recorded in an ADR.
