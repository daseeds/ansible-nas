# 03: Enable Tailscale for `daseeds` and document remote Jellyfin access

**What to build:** The `daseeds` deployment enables the managed Tailscale role so `athena` publishes Jellyfin at `https://athena.kooka-pleco.ts.net/` over the private tailnet. User-facing and Jellyfin documentation describe LAN versus tailnet access, operator admin-console prerequisites, the manual ACL policy, the one-time enrollment/restore workflow, and live acceptance checks. Cloudflare Tunnel and its Glances/Immich routes remain unchanged.

**Blocked by:** 01 — Bind Jellyfin only to the NAS LAN address; 02 — Add the opt-in Tailscale role and Serve exposure

**Status:** resolved

- [x] The `daseeds` deployment enables the Tailscale role without storing an enrollment auth key in inventory or Vault.
- [x] Existing Cloudflare Tunnel configuration and its Glances/Immich routes are unchanged, and no Jellyfin public hostname route is added.
- [x] Tailscale role documentation and Jellyfin user documentation explain LAN access at `http://192.168.1.99:8096` and remote tailnet access at `https://athena.kooka-pleco.ts.net/`.
- [x] Documentation lists the operator admin-console prerequisites: MagicDNS and HTTPS certificates enabled, `tag:athena` ownership, a policy granting authorized tailnet members only `tag:athena` on TCP 443 with default-deny elsewhere, and tailnet account MFA.
- [x] Documentation gives the one-time tagged auth-key enrollment command and fresh-state restore procedure, stating that the key is supplied by the operator only when needed and never stored in the repository or Vault.
- [x] Documentation includes manual acceptance checks on `athena`: node appears as `athena` with `tag:athena` and node-key expiry disabled; remote tailnet device reaches Jellyfin over valid HTTPS; LAN access still works; direct Jellyfin port and other tailnet ports are denied; no public listener or router forwarding exists; Cloudflare Tunnel routes are unchanged; container restart/redeploy preserves node identity without an auth key; disabling removes the container while preserving state; fresh-state restore works with a new tagged auth key; kernel/TUN streaming throughput is verified.
- [x] User-facing documentation lists the Tailscale role where other applications are listed.
- [x] Available Markdown lint, website build, and other repository validation checks pass or distinguish new findings from the documented repository lint baseline.
- [x] Live tailnet enrollment and acceptance checks remain documented operator steps on `athena`, with no real credentials committed.

## Answer

Implemented on integration branch `jellyfin-tailnet-access` in `6d7b4291` and merged in `8c613f75`, with review follow-up fixes in `dd47f6eb` / `937fe951` and Molecule verification fixes in `640dd9d1`.

`inventories/daseeds/group_vars/nas/nas.yml` enables `tailscale_enabled: true` and carries the explicit deployment settings (`athena`, `kooka-pleco.ts.net`, `tag:athena`, `http://192.168.1.99:8096`, plus Jellyfin LAN bind `192.168.1.99`) without any enrollment auth key. Cloudflare Tunnel configuration and its Glances/Immich routes remain unchanged with no Jellyfin public hostname route. `README.md` lists the Tailscale role. Tailscale role/site docs and Jellyfin user docs explain LAN `http://<nas-lan-ip>:8096` versus tailnet `https://<hostname>.<tailnet-domain>/` access, admin-console prerequisites including MFA, manual ACL policy, enrollment/restore with operator-supplied key, auth-key expiry semantics, pinned image updates, disabled-role state preservation, and the manual acceptance checklist on `athena`. `GLOSSARY.md` already records **Tailnet**.

Validation: Markdown lint on changed docs, website build, Ansible syntax check, changed-file YAML/Ansible lint, and Molecule verification of both roles passed (idempotence omitted due the repository-wide `pull: true` behavior under the available Docker/Podman versions). Live tailnet enrollment and acceptance checks remain documented operator steps; no real credentials were committed.
