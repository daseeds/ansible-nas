# Media stack deployment and validation findings

Findings from deploying and validating the media stack changes on the `own-server`
checkout through commit `839bcbd0`.

## Podman deployment

Use `nas-reorder.yml`, not `nas.yml`. The media-stack roles are selected with:

```sh
--tags jellyfin,prowlarr,radarr,sonarr,qbittorrent
```

Build and run the Ansible image from the repository root:

```sh
test -S "${SSH_AUTH_SOCK:?Load your SSH key into ssh-agent first}"

podman build -f .devcontainer/Containerfile -t ansible-nas-deployer:local .

podman run --rm -it \
  --userns=keep-id --user "$(id -u):$(id -g)" \
  --security-opt label=disable \
  -v "$PWD:/workspace" \
  -v "$HOME/.ssh:/workspace/.ssh:ro" \
  -v "$SSH_AUTH_SOCK:/run/ssh-agent.sock" \
  -e SSH_AUTH_SOCK=/run/ssh-agent.sock \
  -e ANSIBLE_SSH_ARGS="-o IdentityAgent=/run/ssh-agent.sock" \
  -e HOME=/tmp -w /workspace \
  ansible-nas-deployer:local \
  bash -lc 'ansible-galaxy role install -r requirements.yml &&
            ansible-galaxy collection install -r requirements.yml &&
            ansible-playbook -i inventories/<inventory>/inventory nas-reorder.yml \
              --tags jellyfin,prowlarr,radarr,sonarr,qbittorrent \
              -b -K --ask-vault-pass'
```

### SSH config in the container

The container keeps `--workdir /workspace` as the passwd home directory for the
container user. OpenSSH therefore reads `~/.ssh` from `/workspace/.ssh`, not from
`HOME=/tmp`. Mounting the host SSH directory at `/tmp/.ssh` does not load host
aliases and causes errors such as `Could not resolve hostname <alias>`.

Mount `$HOME/.ssh` at `/workspace/.ssh:ro` instead. Verify alias resolution inside
the container with `ssh -G <alias>` before running the playbook.

The host SSH configuration uses an alias and agent-based authentication in this
environment. Mounting the agent socket and passing
`-o IdentityAgent=/run/ssh-agent.sock` lets Ansible use that configuration
without copying private keys into the image.

### Vault handling

The deployment inventory's WireGuard values are stored in
`inventories/daseeds/group_vars/nas/vault.yml`. The file is encrypted with
`ansible-vault`, has restricted permissions, and is ignored by
`.gitignore`. Pass `--ask-vault-pass` when running the playbook; do not commit
plaintext values or place real credentials in examples.

Ansible loads `group_vars/<group>/` as a directory and ignores the sibling
`group_vars/<group>.yml` file when both exist. Creating
`group_vars/nas/vault.yml` while `group_vars/nas.yml` still existed caused the
Daseeds settings in `nas.yml` to disappear from the deployment run. The roles
then used their default `*_enabled: false` values, which ran the destructive
`Stop ... state: absent` tasks and skipped the start/configure tasks. The
Daseeds variables now live at
`inventories/daseeds/group_vars/nas/nas.yml` alongside the ignored Vault file.

### Stopped services after deployment

When inventory variables are shadowed or missing, each media role falls back
to its role default `*_enabled: false`:

- `roles/jellyfin/tasks/main.yml`
- `roles/prowlarr/tasks/main.yml`
- `roles/radarr/tasks/main.yml`
- `roles/sonarr/tasks/main.yml`
- `roles/qbittorrent/tasks/main.yml`

Each role's `Start` block is guarded by `*_enabled is true`, while its `Stop`
block is guarded by `*_enabled is false` and uses `state: absent`. As a result,
all five media containers were removed, no new images were pulled, and the
media-stack features (shared `/data` mounts, qBittorrent save-path update,
non-root IDs, Jellyfin read-only mounts, pinned images, and the Prowlarr VPN
gateway) were never created.

## Application behavior

### qBittorrent save path

The qBittorrent role now manages `Session\DefaultSavePath` in
`qBittorrent.conf` and sets it to `/data/downloads`. If the value differs, the
role checks for an existing container, stops it if it is running, updates the
configuration, and starts the container again.

The previous NAS configuration was observed with `Session\DefaultSavePath=/data`.
The role explicitly does not move existing media, rewrite existing torrent
paths, or recursively change ownership of existing files. Those remain operator
review items.

### Shared media layout

qBittorrent, Sonarr, and Radarr bind-mount the same host
`media_stack_data_root` at `/data`. By default this is the existing share root,
making downloads, movies, and TV visible under `/data/downloads`,
`/data/movies`, and `/data/tv` without separate filesystems for imports. The
roles validate that the configured directories are beneath the common root.

The media roles use configurable non-root identities (default `1000:1000`).
Jellyfin's media libraries are read-only by default. Preflight host ownership
and ACLs before applying new identities; no automatic recursive `chown` is
performed.

### Prowlarr Proton VPN

The Prowlarr-only WireGuard gateway is opt-in through `prowlarr_vpn_enabled`.
When enabled, Prowlarr shares the gateway network namespace, publishes its UI
through the gateway, blocks non-tunnel internet/DNS egress, and permits the
configured LAN exceptions for API access.

The safe UI default is `127.0.0.1`. With loopback binding, reach the UI through
an SSH tunnel, for example:

```sh
ssh -N -L 19696:127.0.0.1:9696 <nas-host>
```

Then open `http://localhost:19696`. The gateway allows local Sonarr/Radarr
connections through `prowlarr_vpn_lan_subnets`; qBittorrent and the NAS remain on
their normal network. The live Proton egress, fail-closed, LAN API, and
qBittorrent-route checks remain a manual operator acceptance step.

Gluetun requires an IPv4 WireGuard interface address. If the Proton
configuration's `[Interface] Address` contains both IPv4 and IPv6 addresses,
store only the IPv4 `x.x.x.x/32` value in
`vault_prowlarr_vpn_wireguard_addresses`. The role rejects IPv6 addresses and
uses an IPv4-only default for `prowlarr_vpn_wireguard_allowed_ips`; otherwise
Gluetun logs `interface address is IPv6 but IPv6 is not supported` and exits.
Use LAN IP addresses or `prowlarr_etc_hosts` mappings for Prowlarr's Sonarr,
Radarr, Lidarr, and FlareSolverr settings because its DNS resolves through the
VPN gateway. The role renders the mappings into a hosts file and mounts it at
Prowlarr's `/etc/hosts`, avoiding Docker's `extra_hosts` restriction with
container network mode. The file is updated in place because an atomic rename
would leave a running container bind-mounted to the old inode; if a mapping
change is not picked up on an already-running container, restart Prowlarr.

Prowlarr shares the gateway network namespace, so the gateway container owns its
published UI port and Portainer shows no port mapping directly on Prowlarr. The
inventory now binds that published port to the NAS LAN address for direct LAN
access; outbound Prowlarr traffic still uses the VPN. Setting the bind back to
`127.0.0.1` restricts the UI to the NAS host and requires an SSH tunnel.

Jellyfin was downgraded from the newer `latest` image to `10.11.10`, whose
schema differs from the database created by the newer 12.4 release. The
inventory and role now pin `12.4ubu2604-ls64`, matching the existing database
and avoiding the `Permission_Permissions_Guid` query error.

The media share directories are owned by `ansible-nas:ansible-nas`
(`999:1001`) with group write access. The Daseeds inventory keeps container UID
`1000` but sets `media_stack_group_id: "1001"` so Radarr, Sonarr, and qBittorrent
can write the existing media directories without recursively changing media
ownership.

Prowlarr resolved the `.lan` names for Sonarr, Radarr, and Lidarr but
FlareSolverr timed out because its old 200 MB memory limit was too low for
Chromium, causing OOM kills and browser startup timeouts. The FlareSolverr role
now defaults to 1 GB of memory and 2 GB of memory-plus-swap. Managing
`memory_swap` alongside `memory` also lets Docker update the existing container
without the memoryswap-limit conflict.

FlareSolverr also originally used the NAS router DNS, which could not resolve
some indexer domains (for example `x1337x.eu`) and sent its browser traffic
outside the VPN. The Daseeds inventory now places FlareSolverr in the Prowlarr
VPN gateway network namespace with the gateway resolver, and maps
`flaresolverr.lan` to `127.0.0.1` inside that namespace. The playbook order was
updated so Prowlarr creates the gateway/resolver before FlareSolverr starts.

### Redeploy findings

After the inventory/Vault layout fix and IPv4 WireGuard address correction, the
Prowlarr VPN gateway became healthy. The Prowlarr role still had a templating
bug: its `volumes` entry wrapped a list expression in a single list item, so
Docker received a stringified list and created anonymous volumes instead of the
configured `/config` and `/etc/resolv.conf` bind mounts. The role now renders a
proper list and the VPN Molecule verification asserts bind mounts and source
paths.

Existing root-owned application config files also caused Jellyfin to fail with
`SQLite Error 8: attempt to write a readonly database` under the new
`1000:1000` identity. Jellyfin's config tree and other app config directories
must be reviewed and, where required, adjusted separately from media libraries.
The role does not recursively change existing config ownership.

### Media image versions

Jellyfin, Sonarr, Prowlarr, and Radarr now use explicit, inventory-overridable
image versions. Prowlarr uses a versioned upstream-supported tag rather than
assuming a floating channel. Prowlarr's supported channel and deliberate update
process are documented in `website/docs/applications/media-stack-image-updates.md`.

## Validation environment findings

- Ansible, Molecule, Docker, and Podman were not installed in the default
  sandbox. Host Podman was reachable through the Flatpak host bridge.
- Molecule in the validation image had an incompatible unpinned
  `ansible-compat` version (`Runtime` lacked `exec`). A disposable workaround
  used `ansible-compat==2.2.7`, `urllib3==1.26.20`, `requests==2.31.0`,
  `docker==6.1.3`, and `websocket-client==1.8.0`.
- Molecule's target preparation installed an unpinned Docker Python SDK that
  failed against Podman's Docker-compatible API with `http+docker`. The shared
  test preparation now pins `docker==6.1.3`, `requests==2.31.0`, and
  `urllib3==1.26.20`.
- The qBittorrent scenario's targeted converge, save-path assertions, peer-port
  side effect/verification, and stopped verification passed using the host
  Podman socket. The complete `molecule test` sequence still reports the media
  application container tasks as changed on its second pass, so the full
  idempotence gate is not green; the new save-path tasks themselves were
  unchanged on the second pass.
- The website build passed after using site-root links for shared media-stack
  documentation. YAML parsing and `git diff --check` passed for the inspected
  changes.

## Remaining manual checks

1. Run the Podman deployment command against the NAS with the Vault password.
2. Confirm qBittorrent's saved path becomes `/data/downloads` and review any
   existing torrent paths.
3. Verify the documented Prowlarr Proton acceptance checks on the NAS, including
   fail-closed behavior and normal qBittorrent routing.
