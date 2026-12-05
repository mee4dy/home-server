#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$ROOT_DIR"
load_env_file "${ROOT_DIR}/.env"

COMPOSE_FILE="${ROOT_DIR}/docker-compose.home.yml"
WG_IFACE="${WG_IFACE:-hs0}"

echo "=== connection ==="
echo "server: ${SERVER_HOST:-(не задан)}:${SERVER_PORT:-51820}"

echo
echo "=== container ==="
docker compose -f "$COMPOSE_FILE" ps

if ! docker compose -f "$COMPOSE_FILE" ps --status running --services 2>/dev/null | grep -qx "tunnel"; then
  echo
  echo "status: down"
  exit 1
fi

echo
echo "=== wireguard ==="
docker compose -f "$COMPOSE_FILE" exec -T tunnel wg show "$WG_IFACE" 2>/dev/null || \
  docker compose -f "$COMPOSE_FILE" logs --tail=30 tunnel

echo
echo "status: up"
