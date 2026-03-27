# HGX Bootstrap with Ansible

This repository now includes an Ansible-first bootstrap path for host `0631-dsm-smh100sxm`.

## Scope

The playbook performs the following on enabled HGX hosts:

1. Installs Nix in daemon mode using `sh <(curl -L https://nixos.org/nix/install) --daemon`.
2. Installs `devenv` using `nix profile add nixpkgs#devenv`.
3. Installs NVIDIA driver version `570.148.08` via NVIDIA runfile.
4. Reboots when needed.
5. Validates `nvidia-smi` output for:
   - exactly 8 GPUs
   - GPU model containing `H100`
   - driver version `570.148.08`

## Inventory and Targeting

Inventory file:

- `infra/ansible/inventories/lab/hosts.yml`

Both HGX hosts are declared under group `hgx`, but only `0631-dsm-smh100sxm` has `bootstrap_enabled: true` right now.

## Run Commands

From repository root:

```bash
cd infra/ansible
ansible-playbook \
  playbooks/bootstrap-hgx.yml \
  --limit 0631-dsm-smh100sxm \
  --check
```

Apply:

```bash
cd infra/ansible
ansible-playbook \
  playbooks/bootstrap-hgx.yml \
  --limit 0631-dsm-smh100sxm
```

## Notes

- The playbook supports Debian and RedHat-family targets.
- On RedHat, the playbook sets SELinux to permissive (`setenforce 0`) and updates `/etc/selinux/config` to `SELINUX=permissive` for Nix compatibility.
- Driver install uses the runfile URL pattern under `https://us.download.nvidia.com/tesla/<version>/`.
- SSH user is set to `bootstrap` in `infra/ansible/inventories/lab/group_vars/hgx.yml`.
- To activate the second HGX host later, set `bootstrap_enabled: true` in inventory or host vars and re-run with `--limit 0633-dsm-smh100sxm`.
