# 02: Enable the role for `daseeds` and document the tunnel workflow

**What to build:** The `daseeds` deployment enables the managed Cloudflare Tunnel role, and user-facing documentation explains how to configure, maintain, and migrate the tunnel. Docs cover enabling via inventory, storing the token as the vault secret, rotating a compromised token in the Cloudflare dashboard, keeping ingress rules dashboard-managed, updating the pinned image version deliberately, and the manual cutover that confirms the managed connector works before removing the legacy unmanaged container. The documentation records that the dead Nextcloud hostname route was removed. The **Cloudflare Tunnel** term is added to the project glossary. The delivered result is a deployable inventory configuration plus documentation that passes Markdown and website build checks; vault updates, token rotation, and legacy container removal remain documented operator steps.

**Blocked by:** 01 — Manage the Cloudflare Tunnel container with a new opt-in role

**Status:** resolved

- [x] `daseeds` deployment enables the Cloudflare Tunnel role with the vault secret reference noted for the operator.
- [x] User-facing application documentation covers enablement, vault token setup, token rotation, dashboard-managed ingress, pinned image updates, and migration from an unmanaged `cloudflared` container.
- [x] Documentation records the removed dead Nextcloud hostname route and states that vault updates, rotation, and legacy container removal are manual operator steps.
- [x] **Cloudflare Tunnel** is defined in the project glossary consistent with repository vocabulary.
- [x] Markdown lint and website documentation build pass where the validation environment permits.

## Answer

Implemented on `cloudflare-tunnel` in `a0fad902` and merged in `9494ec1d`, with documentation and test corrections from code review in `97208699`, `3e9e83a2`, and `004cd612`.

`inventories/daseeds/group_vars/nas/nas.yml` enables `cloudflare_tunnel_enabled` with an operator note to store `vault_cloudflare_tunnel_token` in the encrypted group-vars vault. The role and website documentation cover enablement, vault setup, dashboard-managed ingress, token rotation, pinned image updates, and manual legacy-container cutover, and record that `nextcloud.hivehub.fr` was removed. `GLOSSARY.md` defines **Cloudflare Tunnel**, and `README.md` lists the application.

Markdown lint on changed files and the Node 18 website build passed. Vault updates, token rotation, and legacy container removal remain manual operator steps; Molecule still needs a container runtime to execute.
