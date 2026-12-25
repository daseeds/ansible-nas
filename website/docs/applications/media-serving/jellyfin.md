---
title: "Jellyfin"
---

Homepage: [https://jellyfin.org/](https://jellyfin.org/)

Jellyfin is a Free Software Media System that puts you in control of managing and streaming your media. It is an alternative to the proprietary Emby and Plex, to provide media from a dedicated server to end-user devices via multiple apps. Jellyfin is descended from Emby's 3.5.2 release and ported to the .NET Core framework to enable full cross-platform support. There are no strings attached, no premium licenses or features, and no hidden agendas: just a team who want to build something better and work together to achieve it. We welcome anyone who is interested in joining us in our quest!

Note that [Plex](https://www.plex.tv/), also included in Ansible-NAS, has a very
similar functionality.

## Usage

Set `jellyfin_enabled: true` in your
`inventories/<your_inventory>/group_vars/nas/nas.yml` file. There are further
parameters you can edit such as `movies_root`, `tv_root` or `music_root` lower
down.

## Specific Configuration

The Jellyfin web interface is published on port `8096` by default. Configure
`jellyfin_port_http` to change the host port.

By default Jellyfin publishes its HTTP port on all host interfaces. Set
`jellyfin_bind_address` to a host IPv4 address to restrict the published port
to that address. For example, setting `jellyfin_bind_address: "192.0.2.10"`
publishes only `192.0.2.10:8096`, keeping Jellyfin reachable at
`http://192.0.2.10:8096` without listening on other host interfaces. Leave
`jellyfin_bind_address` empty to preserve the all-interface default. The role
validates that `jellyfin_bind_address` is empty or a valid IPv4 address before
starting the container. When `jellyfin_bind_address` is set, the Homepage
`homepage.href` and `homepage.widget.url` labels use that bind address; when it
is empty, they fall back to the host's default IPv4 address.

Jellyfin's media-library mounts are read-only by default. The media folders are configurable with `movies_root`, `tv_root`, `music_root`, `photos_root`, `books_root`, and `audiobooks_root`. To opt into write access for a particular library, set its `jellyfin_*_permissions` inventory variable to `"rw"` (for example, `jellyfin_movies_permissions: "rw"`). Keep the config directory read/write. See [media paths and permissions](/docs/applications/download-tools/media-stack/#preflight-host-permissions) before changing the container IDs or permissions.

With read-only mounts Jellyfin cannot delete or write metadata into the media directories; store metadata in its config directory or explicitly enable writes only where needed.

## LAN and tailnet access

Jellyfin access depends on where the client is:

- **LAN:** When `jellyfin_bind_address` is set to the NAS LAN IPv4 address, LAN
  clients use `http://<nas-lan-ip>:8096` (for example,
  `http://192.0.2.10:8096`). Leaving `jellyfin_bind_address` empty keeps
  Jellyfin on all host interfaces; setting it to the NAS LAN address keeps
  Jellyfin off all other host interfaces.
- **Remote tailnet:** With the opt-in
  [Tailscale](/docs/applications/system-tools/tailscale/) role enabled, remote
  devices on the private tailnet use the Tailscale Service endpoint
  `https://<service-name>.<tailnet-domain>/` (for example,
  `https://jellyfin.example.ts.net/`) over HTTPS port 443. The Service name is
  configured by `tailscale_service_name` (for example, `svc:jellyfin`).
  Tailscale Serve advertises that Service endpoint and proxies it to the Jellyfin origin
  configured in `tailscale_jellyfin_upstream` (for example,
  `http://<nas-lan-ip>:8096`, such as `http://192.0.2.10:8096`). The previous
  node-scoped endpoint `https://<nas-hostname>.<tailnet-domain>/` is no longer
  used for Jellyfin. Funnel is disabled, so there is no public hostname,
  public listener, router port forwarding, or reverse proxy exposed to the
  internet.

Set the actual LAN address, tailnet hostname, tailnet domain, tag, Service
name, and Jellyfin upstream in your deployment inventory
(`inventories/<your_inventory>/group_vars/nas/nas.yml`). The role defaults and
the examples here are generic placeholders, not a real deployment's values.
Cloudflare Tunnel keeps its existing Glances and Immich routes unchanged and no
Jellyfin route is added to Cloudflare Tunnel. Jellyfin authentication remains
in place behind the tailnet boundary, and direct access to Jellyfin's HTTP port
over the tailnet is denied by the tailnet policy.

## Tailscale admin-console prerequisites

Before enrolling the NAS host, complete these one-time operator prerequisites
in the Tailscale admin console. The role does not automate admin-console or
ACL changes and stores no Tailscale API or OAuth credentials.

- **MagicDNS:** Enable MagicDNS for the tailnet so the node's MagicDNS name
  `<nas-hostname>.<tailnet-domain>` (for example, `nas.example.ts.net`) and
  the Service MagicDNS name `<service-name>.<tailnet-domain>` (for example,
  `jellyfin.example.ts.net`) resolve on tailnet devices.
- **HTTPS certificates:** Enable HTTPS certificates so Tailscale Serve can
  serve a valid certificate for the Service MagicDNS name.
- **Tag ownership:** Create and own the tag configured by `tailscale_tag`
  (placeholder `tag:nas`) for the NAS Service host.
- **MFA:** Enable multi-factor authentication on the tailnet account.
- **Service definition:** Define the Service manually under
  **Services > Advertise > Define a Service** using the name from
  `tailscale_service_name` (for example, `svc:jellyfin`, displayed as
  `jellyfin`), endpoint `tcp:443`, and the configured tag. Service definition
  and host approval remain manual admin-console steps.
- **Service host approval:** After the NAS host advertises the Service, approve
  it under **Services** or configure an `autoApprovers` policy as shown below.
- **Clients:** Tailscale clients version 1.94 or later discover and use
  Services without enabling `accept-routes`. Older Linux clients (1.93 or
  earlier) need `tailscale set --accept-routes`.
- Keep Tailscale Funnel, Tailscale SSH, subnet routes, and an exit node
  disabled for this node. Leave split-tunnel behavior in place so remote
  devices keep ordinary internet traffic on their local connection rather than
  routing it through the NAS.

## Manual tailnet ACL policy

Apply the tailnet ACL policy manually in the Tailscale admin console. The
policy should default to denying all paths and grant authorized tailnet members
access only to the Jellyfin Service on TCP 443. Replace `tag:nas` with the tag
configured by `tailscale_tag`, replace `svc:jellyfin` with
`tailscale_service_name`, and narrow `autogroup:member` if only selected
members should reach Jellyfin. Example policy:

```json
{
  "tagOwners": {
    "tag:nas": ["autogroup:admin"]
  },
  "autoApprovers": {
    "services": {
      "svc:jellyfin": ["tag:nas"]
    }
  },
  "grants": [
    {
      "src": ["autogroup:member"],
      "dst": ["svc:jellyfin"],
      "ip": ["tcp:443"]
    }
  ]
}
```

The `autoApprovers` block is optional; without it, approve the Service host
manually in the admin console. Remove any direct grant to the NAS node's tag on
port 443. Do not add grants for Jellyfin's LAN HTTP port (`8096`) or any other
service. Every port and destination not explicitly granted remains denied by
the default-deny policy.

## One-time enrollment and fresh-state restore

No enrollment auth key is stored in the repository, Ansible Vault, inventory,
or container configuration. The role starts the `tailscale` container without
`TS_AUTHKEY`. On first enrollment, and again after a fresh state directory, the
operator supplies a tagged auth key only for the one-time enrollment command.

1. Set `tailscale_enabled: true` and the deployment-specific Tailscale values
   in your deployment inventory, then deploy with the canonical
   `nas-reorder.yml` playbook so the `tailscale` container is running:

   ```sh
   ansible-playbook -i inventories/<your_inventory>/inventory \
     nas-reorder.yml -b -K
   ```

2. In the Tailscale admin console under **Settings > Keys**, generate an auth
   key with the tag configured by `tailscale_tag` (placeholder `tag:nas`).
   Auth keys expire after 1 to 90 days; choose an expiry that covers the
   enrollment window. Do not use an ephemeral key, because the NAS node must
   remain a persistent machine node.
3. Run the one-time enrollment command, reading the key without echoing it so
   it is not written to a file or shell history. The command below uses the
   placeholder defaults; replace the hostname and tag with the values from
   your deployment inventory:

   ```sh
   read -rs TS_AUTHKEY
   docker exec tailscale tailscale up \
     --auth-key="$TS_AUTHKEY" \
     --hostname=nas \
     --advertise-tags=tag:nas \
     --accept-dns=false \
     --accept-routes=false \
     --advertise-exit-node=false \
     --ssh=false
   unset TS_AUTHKEY
   ```

   The key is passed only to this command. The flags spell out the complete set
   of non-default `tailscale up` settings used by the container (including
   `--accept-dns=false`) so enrollment preserves the configured behavior. Never
   store the key in plaintext inventory, Ansible Vault, a committed file, or
   container environment configuration.
4. Confirm the node appears in the admin console with the configured hostname
   and tag (for example, `nas` with `tag:nas`), MagicDNS name
   `<nas-hostname>.<tailnet-domain>` (for example, `nas.example.ts.net`), and
   key expiry disabled. Confirm the Service host is approved and listed as
   connected for `svc:jellyfin` with endpoint `tcp:443`.

### Auth-key expiry and persistent node authentication

Auth keys expire after at most 90 days, but expiry affects only enrolling a new
node identity. The enrolled node authenticates with its node key persisted in
`tailscale_state_directory` (by default `{{ docker_home }}/tailscale/state`,
mounted at `/var/lib/tailscale`), together with `TS_AUTH_ONCE=true`. Tagged
nodes have node-key expiry disabled by default; verify in the admin console
that the node shows key expiry disabled. Container restarts, redeploys, and
role re-runs keep the same node identity and do not need an auth key. If the
state directory is lost after the old auth key expires, generate a new tagged
auth key and repeat enrollment.

### Fresh-state restore

1. Set `tailscale_enabled: false` and redeploy with the canonical
   `nas-reorder.yml` playbook so the `tailscale` container stops and is removed
   while its state directory is preserved.
2. On the NAS host, remove the stale state directory
   (`tailscale_state_directory`, by default
   `{{ docker_home }}/tailscale/state`).
3. Set `tailscale_enabled: true` and redeploy with the canonical
   `nas-reorder.yml` playbook so the role recreates the empty state and
   configuration directories and starts a fresh container.
4. Generate a new auth key with the tag configured by `tailscale_tag` in the
   admin console and repeat the one-time enrollment command above, then
   re-approve the Service host if auto-approval is not configured. The operator
   supplies the key only when needed; it is never stored in the repository,
   Ansible Vault, inventory, or container configuration.

## Pinned image updates

The Tailscale role pins the official `tailscale/tailscale` image to
`tailscale_image_version` (default `v1.106.6`) and pulls that exact tag. Update
the image deliberately:

1. Review the Tailscale release notes and available `tailscale/tailscale` image
   tags, then select a specific new tag.
2. Override `tailscale_image_version` in your deployment inventory, for
   example:

   ```yaml
   tailscale_image_version: "v1.106.6"
   ```

   Replace the example value with the selected tag.
3. Run the role checks available in your environment, then redeploy with the
   canonical `nas-reorder.yml` playbook. The role pulls the selected tag and
   recreates the container while preserving the state directory.
4. Confirm the `tailscale` container is running, the node remains connected
   with the configured hostname and tag, the Service host remains approved and
   connected, and the tailnet Service HTTPS URL serves Jellyfin.

## Disabled-role state preservation

When `tailscale_enabled` is `false`, the Tailscale role stops and removes the
`tailscale` container while preserving `tailscale_state_directory` (by default
`{{ docker_home }}/tailscale/state`) and `tailscale_config_directory` (by
default `{{ docker_home }}/tailscale/config`). The Service host becomes
offline; the Service definition remains in the admin console. Re-enabling the
role recreates the container using the preserved node identity when the state
directory is intact, re-advertises the Service, and needs no auth key. To
intentionally reset the node identity, disable the role, remove the state
directory manually, repeat the one-time enrollment workflow with a new tagged
auth key, and re-approve the Service host if auto-approval is not configured.

## Troubleshooting

- **Container runs but the node is not enrolled:** Check `docker logs
  tailscale`. Before enrollment the logs may show a login URL; complete the
  one-time tagged auth key workflow above. Confirm no auth key is expected in
  the container environment.
- **Enrollment key rejected or expired:** Generate a new key with the tag
  configured by `tailscale_tag` in the admin console and repeat the enrollment
  command. Auth-key expiry does not invalidate an already enrolled node with
  preserved state.
- **Service host is pending approval or not advertising:** Confirm the Service
  is defined with endpoint `tcp:443` and the configured tag, then check
  **Services** in the admin console for a pending host advertisement. Approve
  it or add an `autoApprovers` policy. If the host shows "Not advertising the
  service" after a raw container restart, run
  `docker exec tailscale tailscale serve advertise svc:jellyfin` or redeploy
  the Tailscale role. Inspect `docker exec tailscale tailscale serve status`
  and `docker exec tailscale tailscale status --json`.
- **The tailnet Service HTTPS URL has no valid certificate:** Confirm MagicDNS
  and HTTPS certificates are enabled in the admin console, the Service is
  defined, the node has the configured tag, and the Service host is approved.
  Inspect `docker exec tailscale tailscale status` and
  `docker exec tailscale tailscale serve status`.
- **Service returns an error or 502:** Confirm Jellyfin is reachable at the
  configured `tailscale_jellyfin_upstream` address from the NAS host, the
  rendered `{{ tailscale_config_directory }}/serve.json` contains the
  `services` configuration, and `TS_SERVE_CONFIG=/config/serve.json` is
  active. Check `docker exec tailscale tailscale serve status` and
  `docker exec tailscale tailscale serve get-config --all`.
- **Access denied from a tailnet device:** Review the manually applied tailnet
  policy for the Service grant on TCP 443 and confirm the direct node/tag grant
  was removed. Default-deny blocks any destination or port not explicitly
  granted.
- **Service does not resolve or connect from a tailnet device:** Use a Tailscale
  client version 1.94 or later. Linux clients running 1.93 or earlier need
  `tailscale set --accept-routes`.
- **The old node URL no longer serves Jellyfin:** This is expected; open the
  Service URL `https://<service-name>.<tailnet-domain>/` instead.
- **Kernel/TUN mode fails to start:** Confirm `/dev/net/tun` exists on the NAS
  host and the container has `NET_ADMIN` and `NET_RAW` capabilities with
  `TS_USERSPACE=false`. The container is not intended to use host networking or
  userspace networking.

See the [Tailscale documentation](/docs/applications/system-tools/tailscale/)
for the full role reference, manual acceptance checks on the NAS host, and
additional troubleshooting.

## Naming movies and TV shows

jellyfin is very fussy about how movies and TV shows must be named to enable
automatic downloads of cover art and metadata. In short, movie files should
follow how movies are listed in the [IMDb](https://www.imdb.com/), including the
year of publication:

```raw
        movies/Bride of Frankenstein (1935).mp4
```

Note the spaces. You should probably remove colons and other special characters
TV shows require a folder structure with the name of the series - again if
possible with the year of publication - followed by sub-folders for the
individual seasons. For example, the first episode of the first season of
the original "Doctor Who" could be stored as:

```raw
        tv/Doctor Who (1963)/Season 1/Doctor Who - s01e01.mp4
```

The [TVDB](https://www.thetvdb.com/) is one source for the exact names of TV
shows.

Unfortunately, there are number of special cases, especially related to split
movies and older series. See the [movie
naming](https://github.com/MediaBrowser/Wiki/wiki/Movie%20naming) and [TV
naming](https://github.com/MediaBrowser/Wiki/wiki/TV-naming) guides for further
information.
