# hgx-fastlane

```
       █     █     █▄   ▄█
 ▄▄ ▄█ █     █     █ ▀▄▀ █
  █▄█▀ █     █     █     █
   ▀▀  ▀▀▀▀▀ ▀▀▀▀▀ ▀     ▀
```

Ansible-driven vLLM inference on NVIDIA HGX (H100 SXM) systems.

## Deploy

```bash
ANSIBLE_CONFIG=infra/ansible/ansible.cfg ansible-playbook \
  -i infra/ansible/inventories/lab/hosts.yml \
  infra/ansible/playbooks/deploy-testing-inference.yml \
  --vault-password-file infra/ansible/.vault_pass.txt \
  -l 0631-dsm-smh100sxm
```

## Monitor (on remote host)

```bash
# Probe progress (updated every 10s during deploy)
tail -f /home/bootstrap/local/src/testing/.vllm-probe.log

# vLLM stdout / stderr
tail -f /run/user/$(id -u)/devenv-*/processes/logs/vllm.stdout.log
tail -f /run/user/$(id -u)/devenv-*/processes/logs/vllm.stderr.log

# GPU utilization
watch -n 2 nvidia-smi
```
