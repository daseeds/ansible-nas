---
title: "Media paths and permissions"
---

The qBittorrent, Sonarr, and Radarr roles each bind-mount the same host
`media_stack_data_root` once at `/data`. It defaults to `samba_shares_root`, so
the existing directories remain in place and appear under these paths:

| Host path, relative to `media_stack_data_root` | qBittorrent | Sonarr | Radarr |
| --- | --- | --- | --- |
| `.` (the one shared bind mount) | `/data` | `/data` | `/data` |
| `downloads/` | `/data/downloads` | `/data/downloads` | `/data/downloads` |
| `movies/` | — | — | `/data/movies` |
| `tv/` | — | `/data/tv` | — |

Keep `downloads_root`, `movies_root`, and `tv_root` directly beneath the common
host parent with those directory names. If their common parent changes, override
`media_stack_data_root` to that parent as well. The roles validate these paths
before starting and fail rather than creating separate mount points. The common
parent must be the mounted host data root: a single bind mount keeps downloads
and libraries on the same filesystem for hardlinks and atomic moves. The
qBittorrent role manages its default save path as `/data/downloads`. Deployment
does not move media or rewrite paths for existing torrents.

The media roles default to non-root UID/GID `1000:1000`. Override the shared `media_stack_user_id` and `media_stack_group_id` in your inventory to values that have the required access to your existing host directories. Role-specific `*_user_id` and `*_group_id` variables remain available when an application needs a different identity, but the shared group permissions must still allow imports.

Jellyfin mounts its media libraries read-only by default. Set an individual `jellyfin_*_permissions` variable to `"rw"` only when a specific workflow needs write access. Its config mount remains writable.

## Preflight host permissions

Check the numeric IDs and permissions on the NAS host **before** applying the new container identities. For example:

```sh
getent passwd 1000
getent group 1000
stat -c '%n %u:%g %a' /path/to/downloads /path/to/movies /path/to/tv
getfacl /path/to/downloads /path/to/movies /path/to/tv
```

Replace `1000` with the configured media UID/GID. Confirm that these IDs can write downloads and can create and rename files in the relevant library directories for imports. Jellyfin needs read access only unless a library's write override is enabled. Account for existing ACLs and the ownership of files already present; directory access alone does not guarantee access to every existing file. Do not apply a recursive `chown` as part of deployment. If permissions need migration, plan and review that separately before enabling the roles.

Also review the existing application config directories for qBittorrent, Sonarr,
Radarr, Jellyfin, and Prowlarr before switching their container identities.
Config files may still be owned by a previous UID/GID and may need an
operator-planned permission or ownership adjustment for the new identity. The
deployment does not recursively change config-directory ownership; review and
perform any required migration separately.

When switching an existing root-owned installation to the default `1000:1000`
identity, make sure the application config trees are writable by that identity.
For example, after reviewing the paths, adjust only the application config
directories (not the media libraries):

```sh
sudo chown -R 1000:1000 /home/ansible-nas/docker/jellyfin/config \
  /home/ansible-nas/docker/prowlarr/config
```

Adjust the paths to match your inventory and configured UID/GID. Do not use the
same command on media directories without a separately approved migration.
