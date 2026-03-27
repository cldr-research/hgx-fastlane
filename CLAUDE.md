# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

hgx-fastlane provisions and manages NVIDIA HGX (H100 SXM) hosts for vLLM inference testing. It uses Ansible to automate a two-phase pipeline: OS/driver bootstrap, then vLLM + HAProxy deployment. Development environments use Nix via devenv.

## Repository Layout

- `infra/ansible/` — All Ansible automation (playbooks, roles, inventory, vault)
- `scripts/` — Helper scripts (vault import, platform diagnostics)
- `docs/` — mdbook documentation with operational runbooks in `docs/ops/`
- `devenv.nix` / `devenv.yaml` — Local development environment (Nix-based)

## Key Commands

All Ansible commands run from `infra/ansible/`:

```bash
# Bootstrap HGX host (dry-run)
cd infra/ansible
ansible-playbook playbooks/bootstrap-hgx.yml --limit 0631-dsm-smh100sxm --check

# Bootstrap HGX host (apply)
cd infra/ansible
ansible-playbook playbooks/bootstrap-hgx.yml --limit 0631-dsm-smh100sxm

# Deploy vLLM + HAProxy testing stack
cd infra/ansible
ansible-playbook playbooks/deploy-testing-inference.yml \
  --limit 0631-dsm-smh100sxm \
  --vault-password-file .vault_pass.txt

# Build docs
mdbook build docs
```

## Architecture: Two-Phase Pipeline

**Phase 1 — `hgx_bootstrap` role** (`bootstrap-hgx.yml`):
Installs Nix (daemon mode), devenv, NVIDIA driver 570.148.08, validates 8x H100 GPUs via nvidia-smi, reboots as needed. Supports Debian and RedHat families (SELinux set to permissive on RedHat).

**Phase 2 — `hgx_testing_inference` role** (`deploy-testing-inference.yml`):
Deploys a vLLM serving process via devenv process-compose, fronted by HAProxy with TLS termination. Includes multi-stage startup probing with fail-fast on known fatal patterns (engine init errors, NCCL failures, CUDA issues). Exposes an OpenAI-compatible API at `/v1/*` on port 443.

## Inventory Structure

- **Lab inventory**: `infra/ansible/inventories/lab/hosts.yml`
- Two host groups: `dell_lvcpu` (3 hosts) and `hgx` (2 H100 hosts)
- Currently only `0631-dsm-smh100sxm` has `bootstrap_enabled: true`
- Variable precedence: `group_vars/all.yml` → `group_vars/hgx.yml` → `host_vars/<host>.yml`
- SSH user is `bootstrap` (set in `group_vars/hgx.yml`)

## Secrets Management

- Ansible Vault encrypts `vault_hf_read_token` (HuggingFace access)
- Vault password file: `infra/ansible/.vault_pass.txt` (chmod 600, not committed)
- Import token from `.env`: `scripts/import-hf-token-into-vault.sh`

## Key Configuration Variables (host_vars)

- `vllm_model` — Model to serve (e.g., `zai-org/GLM-4.7`)
- `vllm_tensor_parallel_size` — GPU parallelism (default 8, per-host override)
- `vllm_cuda_visible_devices` — GPU selection
- `vllm_package_spec` — Pinned vLLM version
- `nvidia_driver_version` — Driver version to install

## Ansible Conventions

- `ansible.cfg` sets `host_key_checking = False` and enables SSH pipelining
- Default inventory is `inventories/lab/hosts.yml`
- Roles live in `infra/ansible/roles/`
- Templates use Jinja2 (`.j2`) in role `templates/` directories
- The `hgx_testing_inference` role's `tasks/main.yml` is ~550 lines with complex retry/probe logic — read carefully before modifying
