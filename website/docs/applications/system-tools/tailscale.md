---
title: "Tailscale"
---

Homepage: [https://tailscale.com/](https://tailscale.com/)

The **Tailscale** application runs the official `tailscale/tailscale`
container on the NAS host as a tagged machine node (`tailscale_hostname`,
`tailscale_tag`) in a private tailnet (`tailscale_tailnet_domain`). The
container uses kernel/TUN networking for streaming throughput, persists its
node identity under the NAS host's Docker data directory, and publishes no host
ports or Traefik labels.

The role defaults are generic placeholders. For example, with the defaults
(`tailscale_hostname: nas`, `tailscale_tailnet_domain: example.ts.net`,
`tailscale_tag: tag:nas`, and
`tailscale_jellyfin_upstream: http://192.0.2.10:8096`), remote tailnet devices
use `https://nas.example.ts.net/`, while Jellyfin remains available on the LAN
at `http://192.0.2.10:8096`. Set deployment-specific values in
`inventories/<your_inventory>/group_vars/nas/nas.yml`; do not use the
placeholder defaults for a real deployment. Tailscale Serve publishes Jellyfin
only on that tailnet HTTPS endpoint, proxying to
`tailscale_jellyfin_upstream`. No public hostname, router port forwarding, or
reverse proxy is exposed. No enrollment auth key is stored in the repository,
Ansible Vault, inventory, or container configuration. Cloudflare Tunnel keeps
its existing Glances and Immich routes unchanged; do not add a Jellyfin public
hostname route to Cloudflare Tunnel.

## Usage

Set `tailscale_enabled: true` and the deployment-specific Tailscale values in
your `inventories/<your_inventory>/group_vars/nas/nas.yml` file. For example:

```yaml
tailscale_enabled: true
tailscale_hostname: "nas"
tailscale_tailnet_domain: "example.ts.net"
tailscale_tag: "tag:nas"
tailscale_jellyfin_upstream: "http://192.0.2.10:8096"
```

Replace the example values with your deployment's hostname, tailnet domain,
tag, and Jellyfin origin. The application role is disabled by default; when
disabled, it stops and removes the managed `tailscale` container while
preserving the state and configuration directories under
`{{ docker_home }}/tailscale/`.

## Tailnet admin-console prerequisites

Complete these one-time operator settings in the Tailscale admin console
before or during enrollment. The role does not automate admin-console or ACL
changes and stores no Tailscale API or OAuth credentials.

- Use the tailnet configured by `tailscale_tailnet_domain` (placeholder
  `example.ts.net`).
- Enable **MagicDNS** so the node's MagicDNS name
  `<tailscale_hostname>.<tailscale_tailnet_domain>` (for example
  `nas.example.ts.net`) resolves on tailnet devices.
- Enable **HTTPS certificates** so Tailscale Serve can serve a valid
  certificate for that MagicDNS name.
- Create and own the tag configured by `tailscale_tag` (placeholder
  `tag:nas`) for the NAS service host.
- Enable multi-factor authentication (MFA) on the tailnet account.
- Do not enable Tailscale Funnel, Tailscale SSH, subnet routes, or an exit node
  for this node. The container is configured to keep those features disabled
  and advertises no routes or exit node.
- Leave MagicDNS and split-tunnel client behavior in place. Do not select the
  NAS host as an exit node on remote devices, so ordinary internet traffic
  stays on each device's local connection.

### Tailnet policy

The tailnet ACL policy is applied manually in the Tailscale admin console.
Grant authorized tailnet members access only to the NAS node's tag on TCP 443
and keep the default-deny behavior for every other port and destination.
Replace `tag:nas` with the tag configured by `tailscale_tag` and replace
`autogroup:member` with a narrower user or group if only selected members
should reach Jellyfin. Example policy:

```json
{
  "tagOwners": {
    "tag:nas": ["autogroup:admin"]
  },
  "grants": [
    {
      "src": ["autogroup:member"],
      "dst": ["tag:nas"],
      "ip": ["tcp:443"]
    }
  ]
}
```

Do not add grants for Jellyfin's LAN HTTP port (`8096`) or any other service.
All paths not explicitly granted remain denied.

## One-time enrollment and fresh-state restore

The role starts the container without `TS_AUTHKEY` and injects no enrollment
credential from inventory, Vault, or the repository. On first start, or after a
fresh state directory, the operator enrolls the node once with a tagged auth
key generated in the Tailscale admin console. The auth key is supplied only to
this one-time command and is not saved by Ansible.

1. Ensure the role is enabled with your deployment-specific Tailscale values
   and deployed with the canonical `nas-reorder.yml` playbook so the
   `tailscale` container is running:

   ```sh
   ansible-playbook -i inventories/<your_inventory>/inventory \
     nas-reorder.yml -b -K
   ```

2. In the Tailscale admin console under **Settings > Keys**, generate an auth
   key with the tag configured by `tailscale_tag` (placeholder `tag:nas`).
   Keys expire after 1 to 90 days; choose an expiry that covers the enrollment
   window. Do not use an ephemeral key, because the NAS node must remain a
   persistent machine node.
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
   `--accept-dns=false`) so enrollment preserves the configured behavior. Do
   not store the key in plaintext inventory, Ansible Vault, a committed file,
   or container environment configuration.
4. Confirm the node appears in the admin console with the configured hostname
   and tag (for example `nas` with `tag:nas`), MagicDNS name
   `<tailscale_hostname>.<tailscale_tailnet_domain>` (for example
   `nas.example.ts.net`), and key expiry disabled.

### Auth-key expiry and persistent node authentication

Auth keys expire after at most 90 days, but key expiry only affects enrolling a
new node identity. The enrolled node authenticates with its node key persisted
under `tailscale_state_directory` (by default
`{{ docker_home }}/tailscale/state`, mounted at `/var/lib/tailscale`),
together with `TS_AUTH_ONCE=true`. Tagged nodes have node key expiry disabled
by default; verify in the admin console that the node shows key expiry
disabled. Container restarts and role re-runs keep the same node identity and
do not need an auth key.

If the state directory is intact, re-enabling the role reuses the existing node
identity without re-enrollment. If the state directory is lost or intentionally
removed, even after the auth key has expired, restore the node identity with a
new tagged auth key.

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
   admin console and run the one-time enrollment command above. The operator
   supplies the key only when needed; it is never stored in the repository,
   Ansible Vault, inventory, or container configuration.

## Tailscale Serve and hardening

The role templates `serve.json` into `tailscale_config_directory` (by default
`{{ docker_home }}/tailscale/config/serve.json`) from `serve.json.j2` and
mounts the configuration directory read-only at `/config`, with
`TS_SERVE_CONFIG=/config/serve.json`. The rendered configuration publishes
tailnet-only HTTPS port 443 for
`<tailscale_hostname>.<tailscale_tailnet_domain>` and proxies `/` to
`tailscale_jellyfin_upstream`, with `AllowFunnel` set to `false`. With the
placeholder defaults, the rendered configuration is:

```json
{
  "TCP": {
    "443": {
      "HTTPS": true
    }
  },
  "Web": {
    "nas.example.ts.net:443": {
      "Handlers": {
        "/": {
          "Proxy": "http://192.0.2.10:8096"
        }
      }
    }
  },
  "AllowFunnel": {
    "nas.example.ts.net:443": false
  }
}
```

Ensure Jellyfin is reachable at the address configured by
`tailscale_jellyfin_upstream` (placeholder `http://192.0.2.10:8096`). Jellyfin
authentication remains in place behind the tailnet boundary; the role does not
change Jellyfin application settings, users, libraries, or media mounts.

The container runs with:

- `TS_USERSPACE=false` for kernel/TUN networking, with `/dev/net/tun` mapped
  into the container and only the `NET_ADMIN` and `NET_RAW` capabilities.
- Default Docker bridge networking with no published host ports, no exposed
  ports, and no Traefik labels. It does not use host networking.
- `TS_HOSTNAME` set from `tailscale_hostname` (placeholder `nas`) and
  `TS_EXTRA_ARGS` requesting `--advertise-tags` from `tailscale_tag`
  (placeholder `tag:nas`), `--accept-dns=false`, `--accept-routes=false`,
  `--advertise-exit-node=false`, and `--ssh=false`. No subnet routes, exit
  node, Tailscale SSH, or Funnel are configured. `--accept-dns=false` prevents
  the container from taking over its own DNS resolver; MagicDNS still resolves
  the node on remote tailnet devices because it is enabled in the tailnet.
- State persisted at `tailscale_state_directory` (by default
  `{{ docker_home }}/tailscale/state`) mounted at `/var/lib/tailscale` with
  `TS_STATE_DIR=/var/lib/tailscale` and `TS_AUTH_ONCE=true`.

## Disabling and state preservation

When `tailscale_enabled` is `false`, the role stops and removes the `tailscale`
container, while preserving `tailscale_state_directory` (by default
`{{ docker_home }}/tailscale/state`) and `tailscale_config_directory` (by
default `{{ docker_home }}/tailscale/config`). Re-enabling the role recreates
the container using the preserved node identity when the state directory is
intact. To intentionally reset the node identity, disable the role, remove the
state directory manually, and repeat the one-time enrollment workflow with a
new tagged auth key.

## Pinned image updates

The role pins the official `tailscale/tailscale` image to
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
   with the configured hostname and tag, and the tailnet HTTPS URL serves
   Jellyfin.

## Manual acceptance checks on the NAS host

Live tailnet connectivity and ACL behavior are manual acceptance checks; the
Molecule scenario uses no real credentials or tailnet fixtures. Use the
hostname, tailnet domain, tag, and Jellyfin addresses from your deployment
inventory in place of the placeholders below.

- [ ] The node appears in the tailnet as `<tailscale_hostname>` (placeholder
  `nas`) with the configured tag (placeholder `tag:nas`) and node key expiry
  disabled.
- [ ] The tailnet HTTPS URL
  `https://<tailscale_hostname>.<tailscale_tailnet_domain>/` (placeholder
  `https://nas.example.ts.net/`) serves Jellyfin with a valid certificate from
  a remote device on the tailnet.
- [ ] LAN access at the configured Jellyfin address (placeholder
  `http://192.0.2.10:8096`) still works.
- [ ] Direct access to Jellyfin's HTTP port over the tailnet and access to
  other tailnet ports on the NAS host are denied by policy.
- [ ] Cloudflare Tunnel routes remain unchanged and Jellyfin is not published
  through Cloudflare Tunnel.
- [ ] No public Jellyfin listener or router port forwarding is exposed.
- [ ] A container restart or redeploy keeps the same node identity without an
  auth key.
- [ ] Disabling the role removes the container while preserving state.
- [ ] Fresh-state restore with a new tagged auth key re-enrolls the node.
- [ ] Streaming throughput is verified in kernel/TUN mode without routing
  ordinary internet traffic through the NAS.

## Troubleshooting

- **Container runs but the node is not enrolled:** Check
  `docker logs tailscale`. Before enrollment the logs may show a login URL;
  complete the one-time tagged auth key workflow above. Confirm no auth key is
  expected in the container environment.
- **Enrollment key rejected or expired:** Generate a new key with the tag
  configured by `tailscale_tag` in the admin console and repeat the enrollment
  command. Auth key expiry does not invalidate an already enrolled node with
  preserved state.
- **The tailnet HTTPS URL has no valid certificate:** Confirm MagicDNS and
  HTTPS certificates are enabled in the admin console, the node has the
  configured tag, and the node reports its MagicDNS name. Inspect
  `docker exec tailscale tailscale status` and Tailscale Serve status.
- **Serve returns an error or 502:** Confirm Jellyfin is reachable at the
  address configured by `tailscale_jellyfin_upstream` (placeholder
  `http://192.0.2.10:8096`) from the NAS host, the rendered
  `{{ tailscale_config_directory }}/serve.json` is present, and
  `TS_SERVE_CONFIG=/config/serve.json` is active. Check
  `docker exec tailscale tailscale serve status`.
- **Access denied from a tailnet device:** Review the manually applied tailnet
  policy for tag ownership and the TCP 443 grant. Default-deny blocks any
  destination or port not explicitly granted.
- **Kernel/TUN mode fails to start:** Confirm `/dev/net/tun` exists on the NAS
  host and the container has `NET_ADMIN` and `NET_RAW` capabilities with
  `TS_USERSPACE=false`. The container is not intended to use host networking or
  userspace networking.
- **Container disabled unexpectedly:** Check `tailscale_enabled` in the active
  inventory. When disabled, the container is removed by design while the state
  and configuration directories remain on disk.
- **State volume lost:** A fresh state directory requires re-enrollment with a
  new tagged auth key; restore the preserved state directory when possible to
  keep the existing node identity.
- **Ordinary internet traffic appears to use the NAS:** Confirm the node does
  not advertise an exit node (`--advertise-exit-node=false`) and remote
  devices have not selected an exit node or accepted routes from the NAS.

## Specific Configuration

The main role variables are:

- `tailscale_enabled` (default `false`): opt in to the role and container.
- `tailscale_container_name` (default `tailscale`): managed container name.
- `tailscale_image_name` (default `tailscale/tailscale`): official image name.
- `tailscale_image_version` (default `v1.106.6`): pinned official image tag.
- `tailscale_memory` (default `256m`): container memory limit.
- `tailscale_hostname` (default `nas`): tailnet machine hostname; set the
  deployment's hostname in inventory.
- `tailscale_tailnet_domain` (default `example.ts.net`): tailnet MagicDNS
  domain placeholder; set the deployment's tailnet domain in inventory.
- `tailscale_tag` (default `tag:nas`): tag requested for the node and its ACL
  policy placeholder; set the deployment's tag in inventory.
- `tailscale_jellyfin_upstream` (default `http://192.0.2.10:8096`): Jellyfin
  origin proxied by Tailscale Serve placeholder; set the deployment's Jellyfin
  URL in inventory.
- `tailscale_data_directory` (default `{{ docker_home }}/tailscale`): parent
  directory for persisted state and rendered configuration.
- `tailscale_state_directory` (default
  `{{ tailscale_data_directory }}/state`): persisted Tailscale state mounted at
  `/var/lib/tailscale`.
- `tailscale_config_directory` (default
  `{{ tailscale_data_directory }}/config`): rendered Serve configuration
  directory mounted read-only at `/config`.
