#!/usr/bin/env bash
set -euo pipefail

# Fetch the self-signed TLS cert from HGX HAProxy for SSL verification.
#
# Usage:
#   scripts/fetch-hgx-cert.sh
#   VLLM_HOST=ecs-sxm-0633.ecs.mc.comops.rocks scripts/fetch-hgx-cert.sh

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cert_file="${repo_root}/.vibe/hgx-ca.pem"

VLLM_HOST="${VLLM_HOST:-ecs-sxm-0631.ecs.mc.comops.rocks}"
VLLM_PORT="${VLLM_PORT:-443}"

mkdir -p "$(dirname "${cert_file}")"

echo "Fetching TLS certificate from ${VLLM_HOST}:${VLLM_PORT}..."

openssl s_client -connect "${VLLM_HOST}:${VLLM_PORT}" \
  -servername "${VLLM_HOST}" </dev/null 2>/dev/null \
  | openssl x509 -outform PEM > "${cert_file}"

if [[ -s "${cert_file}" ]]; then
  echo "Saved to ${cert_file}"
  openssl x509 -in "${cert_file}" -noout -subject -enddate
else
  echo "Failed to fetch certificate" >&2
  rm -f "${cert_file}"
  exit 1
fi
