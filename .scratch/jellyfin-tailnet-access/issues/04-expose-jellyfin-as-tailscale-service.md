# 04: Expose Jellyfin through the `svc:jellyfin` Tailscale Service

**What to build:** Replace the machine-scoped Tailscale Serve endpoint on `athena` (`https://athena.kooka-pleco.ts.net/`) with a tailnet Service named `svc:jellyfin`, so remote tailnet devices reach Jellyfin at `https://jellyfin.kooka-pleco.ts.net/`. The Tailscale container remains on `athena` with tag `tag:athena`; its templated `serve.json` uses the Tailscale Services configuration format, and the ACL policy grants authorized members only `svc:jellyfin` on TCP 443 with default-deny elsewhere. Service definition and host approval remain manual admin-console steps, with no Tailscale API/OAuth credentials or enrollment key stored in the repository. Cloudflare Tunnel remains unchanged and Jellyfin stays LAN-bound at `192.168.1.99:8096`.

**Blocked by:** None (existing `tailscale` and `jellyfin` roles are implemented)

**Status:** ready-for-agent

- [ ] The `tailscale` role exposes a configurable Jellyfin Service name and `daseeds` uses `svc:jellyfin` without adding any enrollment auth key.
- [ ] `roles/tailscale/templates/serve.json.j2` renders the Services configuration format (`version` `"0.0.1"`, `services["svc:jellyfin"].endpoints["tcp:443"] == "http://192.168.1.99:8096"`) with no machine Serve `Web`/`AllowFunnel` configuration.
- [ ] The existing `athena` node identity, tag `tag:athena`, state path, kernel/TUN networking, pinned image, and enrollment workflow remain unchanged; `containerboot` advertises the Service on startup (or the role sets the explicit advertisement setting required by the pinned image).
- [ ] Role documentation and website docs explain the manual admin-console Service definition (`svc:jellyfin`, endpoint `tcp:443`, tag `tag:athena`), Service host approval or `autoApprovers` policy, and the Service ACL grant (`dst: ["svc:jellyfin"]` on TCP 443 with default-deny, removing the direct `tag:athena` Jellyfin grant).
- [ ] Documentation notes that Tailscale clients need version 1.94 or later for automatic Service route discovery without `accept-routes`.
- [ ] Jellyfin and Tailscale docs reference `https://jellyfin.kooka-pleco.ts.net/` for remote tailnet access and `http://<nas-lan-ip>:8096` for LAN access, and state that `https://athena.kooka-pleco.ts.net/` is no longer used for Jellyfin.
- [ ] Documentation states that Service definition, approval/auto-approval, and ACL changes remain manual admin-console steps, with no Tailscale API/OAuth credentials or enrollment auth key stored in the repository.
- [ ] Manual acceptance checks cover Service host advertisement and approval on `athena`, `https://jellyfin.kooka-pleco.ts.net/` serving Jellyfin with a valid certificate, LAN access still working, direct `athena` Jellyfin access denied, other tailnet ports denied, no public listener or router forwarding, Cloudflare Tunnel routes unchanged with no Jellyfin route, kernel/TUN streaming throughput, and container restart/redeploy preserving state without re-enrollment.
- [ ] `.scratch/jellyfin-tailnet-access/spec.md` is updated to reflect the Service URL/ACL and to move Tailscale Services from out of scope to implemented follow-up.
- [ ] The Tailscale Molecule scenario asserts the rendered Services configuration, Service name/endpoint/upstream, absence of machine Serve configuration and enrollment auth key, and stopped-state preservation.
- [ ] Available Ansible syntax, changed-file Ansible/YAML/Markdown lint, website build, and Molecule checks pass or distinguish new findings from the documented repository lint baseline.
