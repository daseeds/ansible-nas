# 03: Enable Tailscale for `daseeds` and document remote Jellyfin access

**What to build:** The `daseeds` deployment enables the managed Tailscale role so `athena` publishes Jellyfin at `https://athena.kooka-pleco.ts.net/` over the private tailnet. User-facing and Jellyfin documentation describe LAN versus tailnet access, operator admin-console prerequisites, the manual ACL policy, the one-time enrollment/restore workflow, and live acceptance checks. Cloudflare Tunnel and its Glances/Immich routes remain unchanged.

**Blocked by:** 01 — Bind Jellyfin only to the NAS LAN address; 02 — Add the opt-in Tailscale role and Serve exposure

**Status:** ready-for-agent

- [ ] The `daseeds` deployment enables the Tailscale role without storing an enrollment auth key in inventory or Vault.
- [ ] Existing Cloudflare Tunnel configuration and its Glances/Immich routes are unchanged, and no Jellyfin public hostname route is added.
- [ ] Tailscale role documentation and Jellyfin user documentation explain LAN access at `http://192.168.1.99:8096` and remote tailnet access at `https://athena.kooka-pleco.ts.net/`.
- [ ] Documentation lists the operator admin-console prerequisites: MagicDNS and HTTPS certificates enabled, `tag:athena` ownership, a policy granting authorized tailnet members only `tag:athena` on TCP 443 with default-deny elsewhere, and tailnet account MFA.
- [ ] Documentation gives the one-time tagged auth-key enrollment command and fresh-state restore procedure, stating that the key is supplied by the operator only when needed and never stored in the repository or Vault.
- [ ] Documentation includes manual acceptance checks on `athena`: node appears as `athena` with `tag:athena` and node-key expiry disabled; remote tailnet device reaches Jellyfin over valid HTTPS; LAN access still works; direct Jellyfin port and other tailnet ports are denied; no public listener or router forwarding exists; Cloudflare Tunnel routes are unchanged; container restart/redeploy preserves node identity without an auth key; disabling removes the container while preserving state; fresh-state restore works with a new tagged auth key; kernel/TUN streaming throughput is verified.
- [ ] User-facing documentation lists the Tailscale role where other applications are listed.
- [ ] Available Markdown lint, website build, and other repository validation checks pass or distinguish new findings from the documented repository lint baseline.
- [ ] Live tailnet enrollment and acceptance checks remain documented operator steps on `athena`, with no real credentials committed.
