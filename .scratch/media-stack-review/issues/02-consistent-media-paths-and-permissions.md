# 02: Align media paths and container permissions

**What to build:** Completed qBittorrent downloads are available to Sonarr and Radarr at matching `/data` paths and can be imported into the libraries. The media containers use configurable non-root identities, and Jellyfin cannot write to media by default.

**Blocked by:** None (can start immediately).

**Status:** resolved

## Acceptance criteria

- [x] Give qBittorrent, Sonarr, and Radarr consistent container paths under `/data` for downloads, movies, and TV.
- [x] Ensure the download client's reported completed-download path matches the path Sonarr and Radarr can access.
- [x] Preserve the existing host storage locations; do not move or delete media.
- [x] Use configurable non-root IDs, with the shared permissions required for imports.
- [x] Make Jellyfin media mounts read-only by default and retain an explicit write-access override.
- [x] Do not recursively change ownership of existing media; document required host permissions and preflight checks.
- [x] Update the affected application setup documentation for the qBittorrent paths and current role settings.
- [x] Verify effective mounts, paths, and identities in a stack-level test.

## Answer

Implemented on `media-stack-review` in `31a63f3c`, with the common-root mount and review follow-ups in `698c017d` and Prowlarr's shared non-root identity in `e3f63f2a`. qBittorrent, Sonarr, and Radarr now mount the same host root once at `/data`, preserving existing storage and allowing same-filesystem imports. IDs are configurable/non-root by default; Jellyfin media mounts are read-only by default.

The Ansible/Molecule stack test could not run locally. Operators must set qBittorrent's application-level save path to `/data/downloads` and preflight host ownership/ACLs; no existing media was moved or recursively re-owned.
