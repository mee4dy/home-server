#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

TOKEN_FILE="${VPS_CONFIG_DIR}/token"

if [ ! -f "$TOKEN_FILE" ]; then
  echo "Токен еще не создан. Сначала: make vps-up" >&2
  exit 1
fi

TUNNEL_TOKEN="$(tr -d '\n' < "$TOKEN_FILE")"

if [ -z "$TUNNEL_TOKEN" ]; then
  echo "Токен еще не создан. Сначала: make vps-up" >&2
  exit 1
fi

echo
echo "Токен (вставьте в .env на home как TUNNEL_TOKEN):"
echo
echo "$TUNNEL_TOKEN"
echo
