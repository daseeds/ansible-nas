#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
cd "$repo_root"

vault_file=${VAULT_FILE:-inventories/daseeds/group_vars/nas/vault.yml}
runtime_dir=${XDG_RUNTIME_DIR:-/tmp/opencode}
state_file="$runtime_dir/ansible-nas-vault-session"
image=${ANSIBLE_NAS_IMAGE:-ansible-nas-deployer:local}

if [[ ! -f "$state_file" ]]; then
  echo "No decrypted vault session found. Run ./vault-decrypt-edit.sh first." >&2
  exit 1
fi

work_dir=$(cat "$state_file")
plain_vault="$work_dir/vault.yml"

if [[ ! -f "$plain_vault" ]]; then
  echo "Decrypted vault file is missing: $plain_vault" >&2
  echo "Remove $state_file and run ./vault-decrypt-edit.sh again." >&2
  exit 1
fi

if ! podman image exists "$image" >/dev/null 2>&1; then
  echo "Building $image..."
  podman build --file .devcontainer/Containerfile --tag "$image" .
fi

if grep -q '^\$ANSIBLE_VAULT;' "$plain_vault"; then
  echo "Vault file is already encrypted; skipping encryption."
else
  podman run --rm -it \
    --userns=keep-id --user "$(id -u):$(id -g)" \
    --security-opt label=disable \
    --workdir /workspace \
    --volume "$repo_root:/workspace" \
    --volume "$work_dir:/vault-work" \
    --env HOME=/tmp \
    "$image" \
    ansible-vault encrypt /vault-work/vault.yml
fi

chmod 600 "$plain_vault"
install -m 600 "$plain_vault" "$vault_file"
rm -rf "$work_dir"
rm -f "$state_file"

echo "Encrypted and updated: $vault_file"
