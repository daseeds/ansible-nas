# Manage the Cloudflare Tunnel with Ansible

Status: resolved

## Problem Statement

The NAS host `athena` runs a `cloudflared` container that publishes selected NAS services through Cloudflare for remote access, but the container was started manually and is unmanaged by Ansible-NAS. Its name is a random Docker name, its image uses the moving `latest` tag, its tunnel token is exposed in plain text in the container's command-line arguments, and updating or maintaining it requires manual Docker commands on the NAS host.

The operator wants the Cloudflare Tunnel to be managed repeatably by Ansible alongside the rest of the NAS host's services, with explicit control over image updates, secrets stored outside plain command-line arguments, documentation for token rotation and maintenance, and a safe cutover from the unmanaged container.

## Solution

Add an opt-in Cloudflare Tunnel application role to the canonical Ansible-NAS installation flow. When enabled for the `daseeds` deployment, the role runs a token-based, remotely managed `cloudflared` container named `cloudflare-tunnel` with a pinned, inventory-overridable image version, the tunnel token supplied from Ansible Vault through an environment variable, a modest memory limit, default Docker bridge networking, and no published ports or Traefik labels.

The tunnel's public hostname ingress rules remain managed in the Cloudflare Zero Trust dashboard rather than in Ansible. The role validates that a tunnel token is present before starting the container and removes the container when disabled. The operator rotates the exposed tunnel token in Cloudflare, stores the new token in the encrypted vault, deploys the role, and then removes the legacy unmanaged container after confirming the managed connector works. Documentation covers setup, token rotation, image updates, and migration.

## User Stories

1. As the NAS operator, I want the Cloudflare Tunnel managed by Ansible-NAS, so that I do not have to maintain its container manually on the NAS host.
2. As the NAS operator, I want the tunnel role disabled by default, so that other deployments are unaffected unless they opt in.
3. As the NAS operator, I want the tunnel role enabled in the `daseeds` deployment, so that `athena` receives the managed tunnel through the normal deployment flow.
4. As the NAS operator, I want the role included in the canonical installation playbook, so that a normal deployment applies it.
5. As the NAS operator, I want to enable or disable the tunnel through the role's `cloudflare_tunnel_enabled` setting, so that the service is controlled by one clear interface.
6. As the NAS operator, I want disabling the role to stop and remove the managed container, so that the disabled state is observable and reversible.
7. As the NAS operator, I want the managed container to have a stable, predictable name, so that it is distinguishable from manually created containers.
8. As the NAS operator, I want the tunnel to keep using a token-based, remotely managed configuration, so that existing dashboard-managed public hostname routes continue to work without migration.
9. As the NAS operator, I want public hostname ingress rules to stay in the Cloudflare Zero Trust dashboard, so that this change does not move routing configuration into Ansible.
10. As the NAS operator, I want the tunnel token stored in Ansible Vault, so that the secret is not committed to the repository in plaintext.
11. As the NAS operator, I want the role to reference the vault value through a role-level token variable, so that the role follows the repository's secret-handling conventions.
12. As the NAS operator, I want the token passed to the container through the `TUNNEL_TOKEN` environment variable instead of a command-line argument, so that the secret is not exposed in process arguments or container inspection output.
13. As the NAS operator, I want the role to fail clearly when the tunnel token is missing or still a placeholder, so that deployment does not start a misconfigured tunnel.
14. As the NAS operator, I want the role to use the `cloudflared` image with an explicit, inventory-overridable image version, so that deployments do not silently pull newer releases.
15. As the NAS operator, I want automatic in-container updates disabled, so that image version changes happen only through an operator-controlled deployment.
16. As the NAS operator, I want the container started with the image entrypoint's `--no-autoupdate` option and a simple `tunnel run` command, so that the duplicate `--no-autoupdate` argument from the manual setup is removed.
17. As the NAS operator, I want the container to use the default Docker bridge network, so that the migration preserves the current origin-resolution behavior for names such as `athena` and `immich.lan`.
18. As the NAS operator, I want the container to publish no ports and have no Traefik labels, so that the outbound-only connector is not exposed locally or through another reverse proxy.
19. As the NAS operator, I want the container to use a modest configurable memory limit, so that resource usage follows other application-role conventions.
20. As the NAS operator, I want the container restarted unless explicitly stopped, so that it reconnects automatically after host or daemon restarts.
21. As the NAS operator, I want token rotation instructions covering the Cloudflare dashboard, encrypted vault update, and redeployment, so that the exposed legacy token can be replaced safely.
22. As the NAS operator, I want migration instructions to tell me to confirm the managed container connects before removing the legacy unmanaged container, so that remote access is not interrupted.
23. As the NAS operator, I want the legacy container removal kept as a one-time manual cutover step rather than automated by the role, so that Ansible does not own cleanup of an ad-hoc container.
24. As the NAS operator, I want image update instructions, so that future `cloudflared` upgrades are deliberate and repeatable.
25. As the NAS operator, I want the dead `nextcloud.hivehub.fr` ingress route documented as removed from Cloudflare, so that the remote-access configuration reflects the disabled Nextcloud service.
26. As a remote user, I want existing public hostname routes for Glances and Immich to continue working after migration, so that remote access is unaffected.
27. As a future maintainer, I want a user-facing documentation page for the role, so that setup, secrets, updates, and migration are discoverable.
28. As a future maintainer, I want a Molecule scenario for the role, so that role changes are exercised against a real container in CI and local validation.
29. As a future maintainer, I want tests to verify observable behavior such as container presence, running state, and removal when disabled, rather than task names, so that refactoring does not break tests unnecessarily.
30. As a future maintainer, I want required-secret validation covered by tests, so that missing vault configuration fails clearly before container startup.
31. As a future maintainer, I want the role to follow existing application-role conventions for defaults, tasks, playground enablement, and tags, so that it fits the repository structure.
32. As a future maintainer, I want the **Cloudflare Tunnel** concept recorded in the project glossary, so that documentation and discussions use consistent terminology.
33. As a future maintainer, I want the repository's syntax, YAML lint, Ansible lint, Markdown lint, and Molecule checks run where the environment permits, so that new regressions are distinguished from the documented lint baseline.

## Implementation Decisions

- Add one application role for the Cloudflare Tunnel with a default-off enablement flag, role defaults, tasks, Molecule scenario, and user-facing documentation, following existing Ansible-NAS application-role conventions.
- Include the role in the canonical installation playbook and enable it only in the `daseeds` deployment inventory; keep the role default disabled.
- The role's container is named `cloudflare-tunnel`.
- Keep the tunnel token-based and remotely managed. Public hostname routes remain edited in the Cloudflare Zero Trust dashboard and are not templated or managed by Ansible.
- Represent the tunnel secret as a vault-prefixed variable in the deployment's encrypted vault, referenced through a role-level token variable with an empty default. Validate before startup that the token is non-empty and not a placeholder.
- Pass the token to the container through the `TUNNEL_TOKEN` environment variable rather than the command-line `--token` argument.
- Use the official `cloudflare/cloudflared` image with an explicit pinned image version that is overridable in inventory. The initial pinned version is the current Cloudflare-recommended release identified during review.
- Start the container with the image entrypoint unchanged and the command `tunnel run`, relying on the entrypoint's built-in `--no-autoupdate` behavior rather than passing it twice.
- Keep the default Docker bridge network, publish no ports, add no Traefik labels, set a configurable memory limit (default 256 MB), and use an unless-stopped restart policy.
- The current origin hostnames resolve through the host's DNS and `/etc/hosts`; the bridge-network choice preserves that behavior.
- Rotate the exposed legacy tunnel token manually in Cloudflare while keeping the existing tunnel and ingress rules, store the new token in Ansible Vault, deploy the role, and remove the legacy unmanaged container manually only after the managed connector is confirmed working.
- The role does not remove or rename arbitrary legacy containers.
- Remove the dead Nextcloud public hostname route manually in Cloudflare; this has already been completed during review.
- Add a user-facing application documentation page covering enablement, vault setup, token creation and rotation, dashboard-managed ingress, image updates, and migration from an unmanaged container.
- Record **Cloudflare Tunnel** in the single-context glossary as the outbound-only `cloudflared` connector on the NAS host publishing selected NAS services through Cloudflare, with routes managed in Cloudflare.
- Do not add ADRs; the selected decisions are operational conventions rather than hard-to-reverse domain architecture.

## Testing Decisions

- Good tests exercise the role interface and assert observable behavior: the container exists and is running when enabled, is absent when disabled, and secret validation fails clearly for missing configuration. Tests must not assert task names or internal implementation details.
- The primary test seam is the role's enablement and configuration interface exercised through one Molecule scenario, matching the existing per-role application test pattern.
- The Molecule scenario uses a syntactically valid dummy tunnel token so the connector container can start without real Cloudflare credentials, and verifies observable container state only rather than tunnel connectivity.
- Verify the enabled path through the standard running-state check and the disabled path through the existing side-effect and stopped-verification pattern.
- Verify missing or placeholder token validation through an include-role assertion pattern similar to existing role validation tests.
- Run Ansible syntax check, YAML lint, Ansible lint, Markdown lint, and the role's Molecule scenario when the validation environment is available, preserving the documented existing Ansible-lint baseline.
- Perform manual acceptance on `athena`: confirm the managed container connects to Cloudflare, existing remote hostname routes still reach their origins, the token is not visible in container command-line arguments, and the legacy unmanaged container is removed after cutover.
- Prior art includes per-role Molecule scenarios, the stop/side-effect/stopped verification pattern, and the Prowlarr role's vault-secret include-role validation tests.

## Out of Scope

- Switching the tunnel to locally managed configuration or moving ingress rules into Ansible.
- Automating Cloudflare dashboard changes, including token creation/rotation or ingress rule edits.
- Automatically removing the legacy unmanaged container during an Ansible run.
- Changing router, firewall, DNS, or LAN configuration.
- Exposing any container ports or adding Traefik labels for the tunnel.
- Changing other Cloudflare-related roles such as Cloudflare DDNS.
- Continuing to publish or restoring the deleted Nextcloud hostname route.
- Implementing this spec as part of the spec-writing task.

## Further Notes

- The legacy unmanaged container currently runs from `cloudflare/cloudflared:latest` with a token visible in its command arguments; rotating that token is part of the migration.
- The current tunnel publishes Glances, Immich, and previously Nextcloud through dashboard-managed hostname routes; only the dead Nextcloud route has been removed.
- The repository's current validation baseline notes pre-existing Ansible-lint violations and that full validation requires the Podman dev container environment.

## Completion

Implemented on the `cloudflare-tunnel` integration branch through commits `393803bb`, `301d8365`, `246186ee`, `a0fad902`, `9494ec1d`, `97208699`, `3e9e83a2`, and `004cd612`.

The opt-in `cloudflare_tunnel` role manages the `cloudflare-tunnel` container from pinned `cloudflare/cloudflared:2026.12.2` with the vault-provided token in `TUNNEL_TOKEN`, bridge networking, a 256 MB limit, `tunnel run`, and no ports or Traefik labels; disabling removes it. `daseeds` enables the role with the vault secret reference noted, documentation covers setup, token rotation, dashboard-managed ingress, image updates, and manual legacy-container cutover, and the glossary defines **Cloudflare Tunnel**.

Ansible syntax check, role Ansible lint, YAML lint on the role, Markdown lint on changed files, and the Node 18 website build passed. Molecule could not run because no container runtime is available here; manual acceptance on `athena`, vault token rotation, and legacy container removal remain operator steps.
