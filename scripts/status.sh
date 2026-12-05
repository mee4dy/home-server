#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$ROOT_DIR"
load_env_file "${ROOT_DIR}/.env"

COMPOSE_FILE="${ROOT_DIR}/docker-compose.home.yml"

print_ports() {
  local mapping proto remote local_port

  echo "=== ports ==="

  if [ -z "${PORTS:-}" ]; then
    echo "(PORTS не задан)"
    return
  fi

  echo "server: ${SERVER_HOST:-(не задан)}:${SERVER_PORT:-7000}"
  printf '%-8s %-12s -> %s\n' "proto" "vps" "home"

  IFS=',' read -r -a mappings <<< "$PORTS"

  for mapping in "${mappings[@]}"; do
    mapping="${mapping// /}"

    if [ -z "$mapping" ]; then
      continue
    fi

    if ! parsed="$(parse_port_mapping "$mapping")"; then
      continue
    fi

    read -r proto remote local_port <<< "$parsed"
    printf '%-8s %-12s -> %s\n' "$proto" ":${remote}" ":${local_port}"
  done
}

print_ports

echo
echo "=== container ==="
docker compose -f "$COMPOSE_FILE" ps

if ! docker compose -f "$COMPOSE_FILE" ps --status running --services 2>/dev/null | grep -qx "tunnel"; then
  echo
  echo "status: down"
  exit 1
fi

echo
echo "=== logs (tail) ==="
docker compose -f "$COMPOSE_FILE" logs --tail=20 tunnel

echo
echo "status: up"
