# 01: Bind Jellyfin only to the NAS LAN address

**What to build:** The Jellyfin role can publish its HTTP port on a configurable host address instead of always binding every host interface. The `daseeds` deployment binds Jellyfin to the NAS LAN address `192.168.1.99:8096`, keeping LAN access unchanged while preventing Jellyfin from listening on other host interfaces.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [x] The Jellyfin role exposes an inventory-overridable host bind address whose default preserves current all-interface behavior for other deployments.
- [x] The `daseeds` deployment sets the bind address to `192.168.1.99`, so Jellyfin publishes only `192.168.1.99:8096`.
- [x] Jellyfin remains reachable from the LAN at `http://192.168.1.99:8096`; Jellyfin application settings, users, libraries, media mounts, and external-access setting are unchanged.
- [x] The Jellyfin Molecule scenario verifies the effective port binding for the configured host address.
- [x] Jellyfin user documentation explains the configurable bind address and the LAN endpoint.
- [x] Available Ansible syntax, Ansible lint, YAML lint, Markdown lint, and Molecule checks pass or distinguish new findings from the documented repository lint baseline.

## Answer

Implemented on integration branch `jellyfin-tailnet-access` in `c2be9ddc` and merged in `0eb42393`, with validation follow-up fixes in `dd47f6eb` / `937fe951` and `640dd9d1`.

The `jellyfin` role now exposes `jellyfin_bind_address` (default `""`, preserving all-interface binding), validates that non-empty values are IPv4 addresses, and publishes `{{ bind }}:{{ port }}:8096` when set. `inventories/daseeds/group_vars/nas/nas.yml` sets `jellyfin_bind_address: "192.168.1.99"`, keeping `http://192.168.1.99:8096` on the LAN while preventing other-interface listeners; Homepage labels follow the configured bind address. Jellyfin application settings, mounts, users, libraries, and `jellyfin_available_externally` are unchanged. Jellyfin docs explain the configurable bind and LAN endpoint using generic placeholders.

Validation: Ansible syntax check, website build, changed-file YAML/Ansible/Markdown lint, and Jellyfin Molecule converge/verify/side_effect/stopped verification passed (rejecting invalid bind addresses, checking loopback port binding, Homepage labels, HTTP reachability, daseeds LAN binding config, and all-interface fallback). Full-repo lint findings remain in the documented pre-existing baseline; Molecule idempotence was not reached because the repository-wide `pull: true` container pattern reports changed under the available Docker/Podman versions. Live LAN deployment on `athena` remains an operator step.
