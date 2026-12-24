#!/usr/bin/env bash

set -Eeuo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
cd "$repo_root"

inventory=${INVENTORY:-inventories/daseeds/inventory}
playbook=nas-reorder.yml
image=ansible-nas-deployer:local

usage() {
  cat <<EOF
Usage: ./deploy.sh [ansible-playbook options...]

Builds the Ansible deployment image and runs a full deployment with the
canonical playbook ($playbook).

Environment:
  INVENTORY   Inventory file to use (default: $inventory)
  SKIP_BUILD  Set to 1 to reuse the existing $image image

Examples:
  ./deploy.sh
  ./deploy.sh --tags jellyfin,sonarr,radarr,qbittorrent
  ./deploy.sh --check --diff
  INVENTORY=inventories/sample/inventory ./deploy.sh
EOF
}

if [[ ${1:-} == '-h' || ${1:-} == '--help' ]]; then
  usage
  exit 0
fi

if [[ ! -t 0 || ! -t 1 ]]; then
  echo 'Run this script from an interactive terminal; Ansible will prompt for the sudo and Vault passwords.' >&2
  exit 1
fi

if [[ ! -f "$inventory" ]]; then
  echo "Inventory file not found: $inventory" >&2
  exit 1
fi

if [[ -z "${SSH_AUTH_SOCK:-}" || ! -S "$SSH_AUTH_SOCK" ]]; then
  echo 'SSH_AUTH_SOCK is not set or is not a socket.' >&2
  echo 'Load your SSH key into ssh-agent first, then rerun this script.' >&2
  exit 1
fi

if [[ ! -d "${HOME:?}/.ssh" ]]; then
  echo "SSH configuration directory not found: $HOME/.ssh" >&2
  exit 1
fi

if ! command -v podman >/dev/null 2>&1; then
  echo 'Podman is required on the host. Run this script from a host terminal.' >&2
  exit 1
fi

if [[ ${SKIP_BUILD:-0} != 1 ]]; then
  echo 'Building the Ansible deployment image...'
  podman build --file .devcontainer/Containerfile --tag "$image" .
fi

echo "Deploying with inventory $inventory..."
podman run --rm -it \
  --userns=keep-id --user "$(id -u):$(id -g)" \
  --security-opt label=disable \
  --workdir /workspace \
  --volume "$repo_root:/workspace" \
  --volume "$HOME/.ssh:/workspace/.ssh:ro" \
  --volume "$SSH_AUTH_SOCK:/run/ssh-agent.sock" \
  --env SSH_AUTH_SOCK=/run/ssh-agent.sock \
  --env ANSIBLE_SSH_ARGS="-o IdentityAgent=/run/ssh-agent.sock" \
  --env HOME=/tmp \
  "$image" \
  bash -lc '
    ansible-galaxy role install -r requirements.yml &&
    ansible-galaxy collection install -r requirements.yml &&
    ansible-playbook -i "$1" "$2" -b -K --ask-vault-pass "${@:3}"
  ' bash "$inventory" "$playbook" "$@"
