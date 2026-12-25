---
title: "Tailscale"
---

Homepage: [https://tailscale.com/](https://tailscale.com/)

The **Tailscale** application runs the official `tailscale/tailscale`
container on the NAS host as a tagged machine node named `athena`
(`tag:athena`) in the private tailnet `kooka-pleco.ts.net`. The container uses
kernel/TUN networking for streaming throughput, persists its node identity
under the NAS host's Docker data directory, and publishes no host ports or
Traefik labels.

Jellyfin remains available on the LAN at `http://192.168.1.99:8096`, while
remote tailnet devices use `https://athena.kooka-pleco.ts.net/`. Tailscale
Serve publishes Jellyfin only on that tailnet HTTPS endpoint, proxying to
Jellyfin at `http://192.168.1.99:8096`. No public hostname, router port
forwarding, or reverse proxy is exposed. No enrollment auth key is stored in
the repository, Ansible Vault, inventory, or container configuration.
Cloudflare Tunnel keeps its existing Glances and Immich routes unchanged; do
not add a Jellyfin public hostname route to Cloudflare Tunnel.

## Usage

Set `tailscale_enabled: true` in your
`inventories/<your_inventory>/group_vars/nas/nas.yml` file. The role is
disabled by default; when disabled, it stops and removes the managed
`tailscale` container while preserving the state and configuration directories
under `{{ docker_home }}/tailscale/`.

## Tailnet admin-console prerequisites

Complete these one-time operator settings in the Tailscale admin console
before or during enrollment. The role does not automate admin-console or ACL
changes and stores no Tailscale API or OAuth credentials.

- Use the tailnet `kooka-pleco.ts.net` (`tailscale_tailnet_domain`).
- Enable **MagicDNS** so `athena.kooka-pleco.ts.net` resolves on tailnet
  devices.
- Enable **HTTPS certificates** so Tailscale Serve can serve a valid
  certificate for `athena.kooka-pleco.ts.net`.
- Create and own the tag `tag:athena` for the NAS service host.
- Enable multi-factor authentication (MFA) on the tailnet account.
- Do not enable Tailscale Funnel, Tailscale SSH, subnet routes, or an exit node
  for this node. The container is configured to keep those features disabled
  and advertises no routes or exit node.
- Leave MagicDNS and split-tunnel client behavior in place. Do not select
  `athena` as an exit node on remote devices, so ordinary internet traffic
  stays on each device's local connection.

### Tailnet policy

The tailnet ACL policy is applied manually in the Tailscale admin console.
Grant authorized tailnet members access only to `tag:athena` on TCP 443 and
keep the default-deny behavior for every other port and destination. Replace
`autogroup:member` with a narrower user or group if only selected members
should reach Jellyfin. Example policy:

```json
{
  "tagOwners": {
    "tag:athena": ["autogroup:admin"]
  },
  "grants": [
    {
      "src": ["autogroup:member"],
      "dst": ["tag:athena"],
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

1. Ensure the role is enabled and deployed with the canonical `nas-reorder.yml`
   playbook so the `tailscale` container is running:

   ```sh
   ansible-playbook -i inventories/<your_inventory>/inventory \
     nas-reorder.yml -b -K
   ```

2. In the Tailscale admin console under **Settings > Keys**, generate an auth
   key with the tag `tag:athena`. Keys expire after 1 to 90 days; choose an
   expiry that covers the enrollment window. Do not use an ephemeral key,
   because `athena` must remain a persistent machine node.
3. Run the one-time enrollment command, reading the key without echoing it so
   it is not written to a file or shell history:

   ```sh
   read -rs TS_AUTHKEY
   docker exec tailscale tailscale up \
     --auth-key="$TS_AUTHKEY" \
     --hostname=athena \
     --advertise-tags=tag:athena \
     --accept-routes=false \
     --advertise-exit-node=false \
     --ssh=false
   unset TS_AUTHKEY
   ```

   The key is passed only to this command. Do not store it in plaintext
   inventory, Ansible Vault, a committed file, or container environment
   configuration.
4. Confirm the node appears in the admin console as `athena` with the
   `tag:athena` tag, MagicDNS name `athena.kooka-pleco.ts.net`, and key expiry
   disabled.

### Auth-key expiry and persistent node authentication

Auth keys expire after at most 90 days, but key expiry only affects enrolling a
new node identity. The enrolled `athena` node authenticates with its node key
persisted under `{{ docker_home }}/tailscale/state` mounted at
`/var/lib/tailscale`, together with `TS_AUTH_ONCE=true`. Tagged nodes have node
key expiry disabled by default; verify in the admin console that `athena` shows
key expiry disabled. Container restarts and role re-runs keep the same node
identity and do not need an auth key.

If the state directory is intact, re-enabling the role reuses the existing node
identity without re-enrollment. If the state directory is lost or intentionally
removed, even after the auth key has expired, restore the node identity with a
new tagged auth key:

### Fresh-state restore

1. Set `tailscale_enabled: false` and redeploy with the canonical
   `nas-reorder.yml` playbook so the `tailscale` container stops and is removed
   while its state directory is preserved.
2. On `athena`, remove the stale state directory `{{ docker_home }}/tailscale/state`.
3. Set `tailscale_enabled: true` and redeploy with the canonical
   `nas-reorder.yml` playbook so the role recreates the empty state and
   configuration directories and starts a fresh container.
4. Generate a new auth key tagged `tag:athena` in the admin console and run the
   one-time enrollment command above. The operator supplies the key only when
   needed; it is never stored in the repository, Ansible Vault, inventory, or
   container configuration.

## Tailscale Serve and hardening

The role templates `{{ docker_home }}/tailscale/config/serve.json` and mounts
the configuration directory read-only at `/config`, with
`TS_SERVE_CONFIG=/config/serve.json`. The rendered configuration publishes
tailnet-only HTTPS port 443 for `athena.kooka-pleco.ts.net` and proxies `/` to
`http://192.168.1.99:8096`, with `AllowFunnel` set to `false`:

```json
{
  "TCP": {
    "443": {
      "HTTPS": true
    }
  },
  "Web": {
    "athena.kooka-pleco.ts.net:443": {
      "Handlers": {
        "/": {
          "Proxy": "http://192.168.1.99:8096"
        }
      }
    }
  },
  "AllowFunnel": {
    "athena.kooka-pleco.ts.net:443": false
  }
}
```

Ensure Jellyfin reaches `192.168.1.99:8096` as configured by
`tailscale_jellyfin_upstream`. Jellyfin authentication remains in place behind
the tailnet boundary; the role does not change Jellyfin application settings,
users, libraries, or media mounts.

The container runs with:

- `TS_USERSPACE=false` for kernel/TUN networking, with `/dev/net/tun` mapped
  into the container and only the `NET_ADMIN` and `NET_RAW` capabilities.
- Default Docker bridge networking with no published host ports, no exposed
  ports, and no Traefik labels. It does not use host networking.
- `TS_HOSTNAME=athena` and `TS_EXTRA_ARGS` requesting
  `--advertise-tags=tag:athena`, `--accept-routes=false`,
  `--advertise-exit-node=false`, and `--ssh=false`. No subnet routes, exit node,
  Tailscale SSH, or Funnel are configured.
- State persisted at `{{ docker_home }}/tailscale/state` mounted at
  `/var/lib/tailscale` with `TS_STATE_DIR=/var/lib/tailscale` and
  `TS_AUTH_ONCE=true`.

## Disabling and state preservation

When `tailscale_enabled` is `false`, the role stops and removes the `tailscale`
container, while preserving `{{ docker_home }}/tailscale/state` and
`{{ docker_home }}/tailscale/config`. Re-enabling the role recreates the
container using the preserved node identity when the state directory is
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
4. Confirm the `tailscale` container is running, the node remains connected as
   `athena` with `tag:athena`, and `https://athena.kooka-pleco.ts.net/` serves
   Jellyfin.

## Manual acceptance checks on `athena`

Live tailnet connectivity and ACL behavior are manual acceptance checks; the
Molecule scenario uses no real credentials or tailnet fixtures.

- [ ] The node appears in the tailnet as `athena` with `tag:athena` and node
  key expiry disabled.
- [ ] `https://athena.kooka-pleco.ts.net/` serves Jellyfin with a valid
  certificate from a remote device on the tailnet.
- [ ] LAN access at `http://192.168.1.99:8096` still works.
- [ ] Direct access to Jellyfin's HTTP port over the tailnet and access to
  other tailnet ports on `athena` are denied by policy.
- [ ] Cloudflare Tunnel routes remain unchanged and Jellyfin is not published
  through Cloudflare Tunnel.
- [ ] No public Jellyfin listener or router port forwarding is exposed.
- [ ] A container restart or redeploy keeps the same node identity without an
  auth key.
- [ ] Disabling the role removes the container while preserving state.
- [ ] Fresh-state restore with a new tagged auth key re-enrolls `athena`.
- [ ] Streaming throughput is verified in kernel/TUN mode without routing
  ordinary internet traffic through the NAS.

## Troubleshooting

- **Container runs but the node is not enrolled:** Check
  `docker logs tailscale`. Before enrollment the logs may show a login URL;
  complete the one-time tagged auth key workflow above. Confirm no auth key is
  expected in the container environment.
- **Enrollment key rejected or expired:** Generate a new key tagged
  `tag:athena` in the admin console and repeat the enrollment command. Auth key
  expiry does not invalidate an already enrolled node with preserved state.
- **`https://athena.kooka-pleco.ts.net/` has no valid certificate:** Confirm
  MagicDNS and HTTPS certificates are enabled in the admin console, the node
  is tagged `tag:athena`, and the node reports its MagicDNS name. Inspect
  `docker exec tailscale tailscale status` and Tailscale Serve status.
- **Serve returns an error or 502:** Confirm Jellyfin is reachable at
  `http://192.168.1.99:8096` from the NAS host, the rendered
  `{{ docker_home }}/tailscale/config/serve.json` is present, and
  `TS_SERVE_CONFIG=/config/serve.json` is active. Check
  `docker exec tailscale tailscale serve status`.
- **Access denied from a tailnet device:** Review the manually applied tailnet
  policy for `tag:athena` ownership and the TCP 443 grant. Default-deny blocks
  any destination or port not explicitly granted.
- **Kernel/TUN mode fails to start:** Confirm `/dev/net/tun` exists on the NAS
  host and the container has `NET_ADMIN` and `NET_RAW` capabilities with
  `TS_USERSPACE=false`. The container is not intended to use host networking or
  userspace networking.
- **Container disabled unexpectedly:** Check `tailscale_enabled` in the active
  inventory. When disabled, the container is removed by design while the state
  and configuration directories remain on disk.
- **State volume lost:** A fresh state directory requires re-enrollment with a
  new auth key tagged `tag:athena`; restore the preserved state directory when
  possible to keep the existing node identity.
- **Ordinary internet traffic appears to use the NAS:** Confirm the node does
  not advertise an exit node (`--advertise-exit-node=false`) and remote
  devices have not selected an exit node or accepted routes from `athena`.

## Specific Configuration

The main role variables are:

- `tailscale_enabled` (default `false`): opt in to the role and container.
- `tailscale_container_name` (default `tailscale`): managed container name.
- `tailscale_image_name` (default `tailscale/tailscale`): official image name.
- `tailscale_image_version` (default `v1.106.6`): pinned official image tag.
- `tailscale_memory` (default `256m`): container memory limit.
- `tailscale_hostname` (default `athena`): tailnet machine hostname.
- `tailscale_tailnet_domain` (default `kooka-pleco.ts.net`): tailnet MagicDNS
  domain.
- `tailscale_tag` (default `tag:athena`): tag requested for the node and its
  ACL policy.
- `tailscale_jellyfin_upstream` (default `http://192.168.1.99:8096`): Jellyfin
  origin proxied by Tailscale Serve.
- `tailscale_data_directory` (default `{{ docker_home }}/tailscale`): parent
  directory for persisted state and rendered configuration.
- `tailscale_state_directory` (default
  `{{ tailscale_data_directory }}/state`): persisted Tailscale state mounted at
  `/var/lib/tailscale`.
- `tailscale_config_directory` (default
  `{{ tailscale_data_directory }}/config`): rendered Serve configuration
  directory mounted read-only at `/config`.
