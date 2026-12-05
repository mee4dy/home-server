#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

load_env_file "${ROOT_DIR}/.env.vps"

SERVER_PORT="${SERVER_PORT:-7000}"
TOKEN_CREATED=0

if [ -z "${TUNNEL_TOKEN:-}" ]; then
  TUNNEL_TOKEN="$(generate_token)"
  TOKEN_CREATED=1

  cat > "${ROOT_DIR}/.env.vps" <<EOF
SERVER_PORT=${SERVER_PORT}
TUNNEL_TOKEN=${TUNNEL_TOKEN}
EOF
fi

mkdir -p "$CONFIGS_DIR"

cat > "${CONFIGS_DIR}/frps.toml" <<EOF
bindPort = ${SERVER_PORT}
auth.method = "token"
auth.token = "${TUNNEL_TOKEN}"
EOF

echo "frps.toml: bindPort=${SERVER_PORT}"

if [ "$TOKEN_CREATED" -eq 1 ]; then
  echo
  echo "Токен создан (вставьте в .env на home как TUNNEL_TOKEN):"
  echo
  echo "$TUNNEL_TOKEN"
  echo
  echo "Повторить вывод: make vps-token"
fi
