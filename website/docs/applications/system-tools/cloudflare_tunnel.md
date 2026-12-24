---
title: "Cloudflare Tunnel"
---

Homepage: [https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/)

The **Cloudflare Tunnel** application runs a token-based, remotely managed
`cloudflared` connector on the NAS host. It publishes selected NAS services
through Cloudflare without opening inbound ports on your router. Public hostname
ingress rules remain managed in the Cloudflare Zero Trust dashboard rather than
in Ansible.

## Usage

Set `cloudflare_tunnel_enabled: true` in your
`inventories/<your_inventory>/group_vars/nas/nas.yml` file. The role is
disabled by default; when disabled, it stops and removes the managed
`cloudflare-tunnel` container.

## Store the tunnel token in Ansible Vault

The role reads the secret through `cloudflare_tunnel_token`, which defaults to
`vault_cloudflare_tunnel_token`. Store `vault_cloudflare_tunnel_token` in
`inventories/<your_inventory>/group_vars/nas/vault.yml` using `ansible-vault`
rather than in plaintext inventory, and do not commit the plaintext token.

Ansible ignores `group_vars/nas.yml` when a `group_vars/nas/` directory with
the same group exists. If your inventory still has a `nas.yml` file, move it
into the directory before adding `vault.yml`:

```sh
mkdir -p inventories/<your_inventory>/group_vars/nas
git mv inventories/<your_inventory>/group_vars/nas.yml \
  inventories/<your_inventory>/group_vars/nas/nas.yml
ansible-vault create inventories/<your_inventory>/group_vars/nas/vault.yml
```

Add the token key to the encrypted file, replacing the placeholder with the
tunnel token copied from Cloudflare:

```yaml
vault_cloudflare_tunnel_token: "REPLACE_WITH_CLOUDFLARE_TUNNEL_TOKEN"
```

Edit the file later with `ansible-vault edit`:

```sh
ansible-vault edit inventories/<your_inventory>/group_vars/nas/vault.yml
```

The role validates that the token is present and not a placeholder before
starting the container. Updating the vault is a manual operator step.

## Create or rotate the tunnel token

Create or inspect the tunnel in the Cloudflare Zero Trust dashboard under
**Networks > Tunnels**. A tunnel token can be copied from the existing tunnel
without recreating the tunnel or its public hostname routes. Keep the token out
of plaintext inventory and terminal history where practical.

The exposed legacy token should be rotated manually. Token rotation is an
operator workflow with three steps:

1. In the Cloudflare Zero Trust dashboard, open **Networks > Tunnels**, select
   the existing tunnel, and rotate or refresh its token. This creates a new
   token for the existing tunnel while preserving its public hostname routes.
   Copy the new token.
2. Update the encrypted vault file with
   `ansible-vault edit inventories/<your_inventory>/group_vars/nas/vault.yml`
   and replace `vault_cloudflare_tunnel_token` with the new token. Do not write
   the token to an unencrypted file or commit it.
3. Redeploy with the canonical playbook:

   ```sh
   ansible-playbook -i inventories/<your_inventory>/inventory \
     nas-reorder.yml -b -K --ask-vault-pass
   ```

   Confirm the managed `cloudflare-tunnel` container connects to Cloudflare and
   the existing public routes still work.

## Dashboard-managed ingress

Public hostname ingress rules are managed only in the Cloudflare Zero Trust
dashboard under the tunnel's **Public Hostname** settings. The role does not
template or change ingress rules. In the `daseeds` deployment, the Glances and
Immich routes stay dashboard-managed. The dead `nextcloud.hivehub.fr` route was
removed from Cloudflare because Nextcloud is disabled; do not restore it.

## Pinned image updates

The role pins the official `cloudflare/cloudflared` image to
`cloudflare_tunnel_image_version` (default `2026.12.2`). It starts the image
with `tunnel run`, relying on the image entrypoint's built-in
`--no-autoupdate` behavior, so automatic in-container updates are disabled and
image changes happen only during an operator-controlled deployment.

Update the image deliberately:

1. Review the Cloudflare `cloudflared` release notes and the available
   `cloudflare/cloudflared` image tags, then select a specific new tag.
2. Override `cloudflare_tunnel_image_version` in your deployment inventory,
   for example:

   ```yaml
   cloudflare_tunnel_image_version: "2026.12.2"
   ```

   Replace the example value with the selected tag.
3. Run the role checks available in your environment, then redeploy with the
   canonical `nas-reorder.yml` playbook. The role pulls the selected tag and
   recreates the container.
4. Confirm `cloudflare-tunnel` connects to Cloudflare and existing public routes
   still work.

## Cutover from an unmanaged container

The legacy deployment runs an unmanaged `cloudflared` container that was
started manually with a random Docker name, a moving `latest` image tag, and
its token exposed in command-line arguments. The role does not remove or rename
legacy containers; removing the legacy container is a one-time manual operator
step after cutover.

1. Rotate the tunnel token in Cloudflare, store the new token in the encrypted
   vault, set `cloudflare_tunnel_enabled: true`, and deploy with the canonical
   `nas-reorder.yml` playbook.
2. Confirm the managed `cloudflare-tunnel` container is running and connected to
   Cloudflare, for example with `docker logs cloudflare-tunnel` and the tunnel
   status in the Cloudflare dashboard. Confirm existing public routes such as
   Glances and Immich still reach their origins.
3. Verify the token is not present in the managed container's process
   arguments, for example with
   `docker inspect --format '{{.Config.Cmd}}' cloudflare-tunnel`. The command
   runs `tunnel run`, and the token is supplied through the `TUNNEL_TOKEN`
   environment variable.
4. Only after confirming the managed connector works, identify the legacy
   `cloudflared` container and remove it manually, for example with
   `docker ps --filter ancestor=cloudflare/cloudflared` followed by
   `docker rm -f <legacy-container>`. Keep this as a manual cutover step so
   remote access is not interrupted.

## Container details

- Container name: `cloudflare-tunnel` (`cloudflare_tunnel_container_name`).
- Image: `cloudflare/cloudflared` (`cloudflare_tunnel_image_name`) pinned by
  `cloudflare_tunnel_image_version`.
- Memory limit: `256m` by default (`cloudflare_tunnel_memory`).
- Network: default Docker bridge network.
- Ports and Traefik labels: none. The connector is outbound-only.
- Restart policy: `unless-stopped`.
- Secret handling: `vault_cloudflare_tunnel_token` provides
  `cloudflare_tunnel_token`, passed as the `TUNNEL_TOKEN` environment variable.

Vault updates, token rotation, dashboard ingress changes, and legacy container
removal are manual operator steps; the role only manages the `cloudflare-tunnel`
container.
