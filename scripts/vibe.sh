#!/usr/bin/env bash
set -euo pipefail

# Launch mistral-vibe preconfigured for HGX vLLM endpoint.
#
# Usage:
#   scripts/vibe.sh
#   scripts/vibe.sh --host ecs-sxm-0633.ecs.mc.comops.rocks
#   VLLM_HOST=ecs-sxm-0633.ecs.mc.comops.rocks scripts/vibe.sh

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cert_file="${repo_root}/.vibe/hgx-ca.pem"
config_file="${repo_root}/.vibe/config.toml"
default_host="ecs-sxm-0631.ecs.mc.comops.rocks"

# ── Parse flags ───────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --host) VLLM_HOST="$2"; shift 2 ;;
    *)      break ;;
  esac
done

VLLM_HOST="${VLLM_HOST:-${default_host}}"
VLLM_PORT="${VLLM_PORT:-443}"
export VLLM_API_KEY="${VLLM_API_KEY:-sk-no-auth-required}"

# ── SSL: use fetched cert if available, otherwise disable verification ────────
if [[ -f "${cert_file}" ]]; then
  export SSL_CERT_FILE="${cert_file}"
else
  export PYTHONHTTPSVERIFY=0
fi

# ── Host override: rewrite api_base in a temp config if non-default ───────────
if [[ "${VLLM_HOST}" != "${default_host}" ]] || [[ "${VLLM_PORT}" != "443" ]]; then
  override_dir="${repo_root}/.vibe-override"
  mkdir -p "${override_dir}"
  trap 'rm -rf "${override_dir}"' EXIT
  sed "s|${default_host}:443|${VLLM_HOST}:${VLLM_PORT}|" \
    "${config_file}" > "${override_dir}/config.toml"
  export VIBE_HOME="${override_dir}"
fi

cd "${repo_root}"
exec vibe "$@"
