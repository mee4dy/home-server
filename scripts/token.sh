#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

load_env_file "${ROOT_DIR}/.env.vps"

if [ -z "${TUNNEL_TOKEN:-}" ]; then
  echo "Токен еще не создан. Сначала: make vps-up" >&2
  exit 1
fi

echo
echo "Токен (вставьте в .env на home как TUNNEL_TOKEN):"
echo
echo "$TUNNEL_TOKEN"
echo
