#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
cd "$repo_root"

vault_file=${VAULT_FILE:-inventories/daseeds/group_vars/nas/vault.yml}
runtime_dir=${XDG_RUNTIME_DIR:-/tmp/opencode}
state_file="$runtime_dir/ansible-nas-vault-session"
image=${ANSIBLE_NAS_IMAGE:-ansible-nas-deployer:local}

if [[ ! -f "$vault_file" ]]; then
  echo "Vault file not found: $vault_file" >&2
  exit 1
fi

mkdir -p "$runtime_dir"

if [[ -f "$state_file" ]]; then
  work_dir=$(cat "$state_file")
  plain_vault="$work_dir/vault.yml"
  if [[ -f "$plain_vault" ]]; then
    echo "Reusing decrypted vault: $plain_vault"
    echo "Run ./vault-encrypt.sh when you finish editing."
    "${EDITOR:-nano}" "$plain_vault"
    exit 0
  fi
  rm -f "$state_file"
fi

if ! podman image exists "$image" >/dev/null 2>&1; then
  echo "Building $image..."
  podman build --file .devcontainer/Containerfile --tag "$image" .
fi

work_dir=$(mktemp -d "$runtime_dir/ansible-nas-vault.XXXXXX")
plain_vault="$work_dir/vault.yml"

if ! podman run --rm -it \
  --userns=keep-id --user "$(id -u):$(id -g)" \
  --security-opt label=disable \
  --workdir /workspace \
  --volume "$repo_root:/workspace" \
  --volume "$work_dir:/vault-work" \
  --env HOME=/tmp \
  "$image" \
  ansible-vault decrypt --output /vault-work/vault.yml "$vault_file"; then
  rm -rf "$work_dir"
  exit 1
fi

chmod 600 "$plain_vault"
printf '%s\n' "$work_dir" > "$state_file"
chmod 600 "$state_file"

echo "Decrypted vault: $plain_vault"
echo "Opening editor. Run ./vault-encrypt.sh when you finish editing."
"${EDITOR:-nano}" "$plain_vault"
