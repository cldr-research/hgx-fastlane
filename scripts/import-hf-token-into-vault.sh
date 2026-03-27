#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
ansible_dir="$repo_root/infra/ansible"
env_file="$repo_root/.env"
vault_pass_file="$ansible_dir/.vault_pass.txt"
vault_file="$ansible_dir/inventories/lab/group_vars/all/vault.yml"

if [[ ! -f "$env_file" ]]; then
  echo "Missing $env_file" >&2
  exit 1
fi

if [[ ! -f "$vault_pass_file" ]]; then
  echo "Missing $vault_pass_file" >&2
  echo "Create it with your vault password and chmod 600" >&2
  exit 1
fi

token="$(grep -E '^HF_READ_TOKEN=' "$env_file" | sed 's/^HF_READ_TOKEN=//' | tail -n1)"
if [[ -z "$token" ]]; then
  echo "HF_READ_TOKEN not found in $env_file" >&2
  exit 1
fi

cd "$ansible_dir"

tmp_file="$(mktemp)"
trap 'rm -f "$tmp_file"' EXIT

printf -- "---\nvault_hf_read_token: \"%s\"\n" "$token" > "$tmp_file"
cp "$tmp_file" "$vault_file"
ansible-vault encrypt "$vault_file" --vault-password-file "$vault_pass_file"

echo "Encrypted vault token written to $vault_file"
