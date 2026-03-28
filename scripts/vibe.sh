#!/usr/bin/env bash
set -euo pipefail

# Launch mistral-vibe preconfigured for HGX vLLM endpoint.
#
# Usage:
#   scripts/vibe.sh                        # direct connect (requires DNS)
#   scripts/vibe.sh --tunnel               # SSH tunnel to default host
#   scripts/vibe.sh --tunnel --host FQDN   # SSH tunnel to specific host
#   VLLM_HOST=FQDN scripts/vibe.sh        # env var override

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cert_file="${repo_root}/.vibe/hgx-ca.pem"
config_file="${repo_root}/.vibe/config.toml"
default_host="ecs-sxm-0631.ecs.mc.comops.rocks"
ssh_user="${VLLM_SSH_USER:-bootstrap}"
use_tunnel=false

# ── Parse flags ───────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --host)   VLLM_HOST="$2"; shift 2 ;;
    --tunnel) use_tunnel=true; shift ;;
    *)        break ;;
  esac
done

VLLM_HOST="${VLLM_HOST:-${default_host}}"
VLLM_PORT="${VLLM_PORT:-443}"
export VLLM_API_KEY="${VLLM_API_KEY:-sk-no-auth-required}"

# ── SSH tunnel mode ───────────────────────────────────────────────────────────
if [[ "${use_tunnel}" == "true" ]]; then
  # Pick a random local port to avoid collisions
  local_port=$(( 10000 + RANDOM % 50000 ))

  echo "Opening SSH tunnel: localhost:${local_port} -> ${VLLM_HOST}:${VLLM_PORT} (${ssh_user}@${VLLM_HOST})"
  ssh -fNL "${local_port}:127.0.0.1:${VLLM_PORT}" "${ssh_user}@${VLLM_HOST}"
  tunnel_pid="$(lsof -ti "tcp:${local_port}" -sTCP:LISTEN 2>/dev/null || true)"

  cleanup_tunnel() {
    if [[ -n "${tunnel_pid:-}" ]]; then
      kill "${tunnel_pid}" 2>/dev/null || true
    fi
    rm -rf "${repo_root}/.vibe-override" 2>/dev/null || true
  }
  trap cleanup_tunnel EXIT

  # Rewrite config to use the tunnel endpoint (plain HTTP via tunnel)
  override_dir="${repo_root}/.vibe-override"
  mkdir -p "${override_dir}"
  sed "s|https://${default_host}:443|https://127.0.0.1:${local_port}|" \
    "${config_file}" > "${override_dir}/config.toml"
  export VIBE_HOME="${override_dir}"

  echo "Tunnel ready. Connecting vibe to https://127.0.0.1:${local_port}/v1"
fi

# ── SSL: use fetched cert if available, otherwise disable verification ────────
if [[ -f "${cert_file}" ]]; then
  export SSL_CERT_FILE="${cert_file}"
else
  export PYTHONHTTPSVERIFY=0
fi

# ── Host override (non-tunnel): rewrite api_base if non-default ───────────────
if [[ "${use_tunnel}" == "false" ]]; then
  if [[ "${VLLM_HOST}" != "${default_host}" ]] || [[ "${VLLM_PORT}" != "443" ]]; then
    override_dir="${repo_root}/.vibe-override"
    mkdir -p "${override_dir}"
    trap 'rm -rf "${override_dir}"' EXIT
    sed "s|${default_host}:443|${VLLM_HOST}:${VLLM_PORT}|" \
      "${config_file}" > "${override_dir}/config.toml"
    export VIBE_HOME="${override_dir}"
  fi
fi

cd "${repo_root}"
exec vibe "$@"
