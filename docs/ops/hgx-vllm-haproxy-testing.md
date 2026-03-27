# HGX vLLM + HAProxy Testing Stack

This runbook provisions a bootstrap-user project on host `0631-dsm-smh100sxm` at `~/local/src/testing`.

The deployment uses:

- `git init`
- `devenv init`
- `devenv up` to run vLLM serving `zai-org/GLM-4.7`
- HAProxy TLS termination on port `443`
- OpenAI-compatible API endpoint at `/v1/*`

## Vault Secret Setup

Create a local vault password file:

```bash
cd infra/ansible
printf '%s' 'your-vault-password-here' > .vault_pass.txt
chmod 600 .vault_pass.txt
```

Create encrypted vault vars from template:

```bash
cp inventories/lab/group_vars/all/vault.yml.example inventories/lab/group_vars/all/vault.yml
ansible-vault encrypt inventories/lab/group_vars/all/vault.yml --vault-password-file .vault_pass.txt
```

Edit encrypted value:

```bash
ansible-vault edit inventories/lab/group_vars/all/vault.yml --vault-password-file .vault_pass.txt
```

Set:

- `vault_hf_read_token`

## Deploy

```bash
cd infra/ansible
ansible-playbook playbooks/deploy-testing-inference.yml \
  --limit 0631-dsm-smh100sxm \
  --vault-password-file .vault_pass.txt
```

## Validate Endpoints

On host:

```bash
curl -k https://127.0.0.1:443/v1/models
```

From this machine (requires FQDN resolution):

```bash
curl -k https://ecs-sxm-0631.ecs.mc.comops.rocks:443/v1/models
```

## Notes

- Self-signed cert is generated at `/etc/haproxy/certs/hgx-testing.pem`.
- vLLM listens on localhost `127.0.0.1:8000`; HAProxy is the external surface.
- For first model pull, startup can take several minutes.
- If model access requires token, ensure vault contains `vault_hf_read_token`.
