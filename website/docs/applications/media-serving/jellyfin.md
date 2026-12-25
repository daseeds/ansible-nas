---
title: "Jellyfin"
---

Homepage: [https://jellyfin.org/](https://jellyfin.org/)

Jellyfin is a Free Software Media System that puts you in control of managing and streaming your media. It is an alternative to the proprietary Emby and Plex, to provide media from a dedicated server to end-user devices via multiple apps. Jellyfin is descended from Emby's 3.5.2 release and ported to the .NET Core framework to enable full cross-platform support. There are no strings attached, no premium licenses or features, and no hidden agendas: just a team who want to build something better and work together to achieve it. We welcome anyone who is interested in joining us in our quest!

Note that [Plex](https://www.plex.tv/), also included in Ansible-NAS, has a very
similar functionality.

## Usage

Set `jellyfin_enabled: true` in your `inventories/<your_inventory>/group_vars/nas.yml` file. There are further
parameters you can edit such as `movies_root`, `tv_root` or `music_root` lower down

## Specific Configuration

The Jellyfin web interface is published on port `8096` by default. Configure `jellyfin_port_http` to change the host port.

By default Jellyfin publishes its HTTP port on all host interfaces. Set `jellyfin_bind_address` to a host IPv4 address to restrict the published port to that address. For example, setting `jellyfin_bind_address: "192.168.1.99"` publishes only `192.168.1.99:8096`, keeping Jellyfin reachable on the LAN at `http://192.168.1.99:8096` without listening on other host interfaces. Leave `jellyfin_bind_address` empty to preserve the all-interface default.

Jellyfin's media-library mounts are read-only by default. The media folders are configurable with `movies_root`, `tv_root`, `music_root`, `photos_root`, `books_root`, and `audiobooks_root`. To opt into write access for a particular library, set its `jellyfin_*_permissions` inventory variable to `"rw"` (for example, `jellyfin_movies_permissions: "rw"`). Keep the config directory read/write. See [media paths and permissions](/docs/applications/download-tools/media-stack/#preflight-host-permissions) before changing the container IDs or permissions.

With read-only mounts Jellyfin cannot delete or write metadata into the media directories; store metadata in its config directory or explicitly enable writes only where needed.

## LAN and tailnet access

The `daseeds` deployment binds Jellyfin to the NAS LAN address, so local access remains:

- **LAN:** `http://192.168.1.99:8096`
- **Remote tailnet:** `https://athena.kooka-pleco.ts.net/`

Remote access uses the private Tailscale tailnet `kooka-pleco.ts.net` through the opt-in [Tailscale](/docs/applications/system-tools/tailscale/) role, which `daseeds` enables. Tailscale Serve publishes Jellyfin only on `https://athena.kooka-pleco.ts.net/` over port 443 and proxies it to `http://192.168.1.99:8096`. Jellyfin publishes no public hostname, no router port forwarding is required, and Cloudflare Tunnel keeps its existing Glances and Immich routes with no Jellyfin route.

Before enrolling `athena`, complete these operator prerequisites in the Tailscale admin console:

- Enable **MagicDNS** and **HTTPS certificates** for the tailnet.
- Create and own `tag:athena` for the NAS service host.
- Apply a manual tailnet policy that grants authorized tailnet members only `tag:athena` on TCP 443, with default-deny for all other ports and destinations.
- Enable multi-factor authentication (MFA) on the tailnet account.

No enrollment auth key is stored in the repository, Ansible Vault, inventory, or container configuration. On first enrollment or after a fresh state directory, the operator supplies a tagged `tag:athena` auth key only for the documented one-time enrollment command. Auth keys expire after at most 90 days, but expiry only affects enrolling a new node identity: the authenticated `athena` node uses persisted state, and tagged nodes have node-key expiry disabled by default. Container restarts and redeploys preserve the node identity without an auth key; disabling the role stops and removes the container while preserving state. A lost state directory requires a new tagged auth key to restore the node.

See the [Tailscale documentation](/docs/applications/system-tools/tailscale/) for the full admin-console prerequisites, ACL policy example, one-time enrollment and fresh-state restore commands, pinned image updates, disabling behavior, troubleshooting, and manual acceptance checks on `athena`. Jellyfin authentication remains in place behind the tailnet boundary, and direct access to Jellyfin's HTTP port over the tailnet is denied by the tailnet policy.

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
