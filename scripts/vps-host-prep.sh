#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

load_env_file "${ROOT_DIR}/.env"

WG_PORT="${SERVER_PORT:-51820}"

sysctl -w net.ipv4.ip_forward=1 >/dev/null

if [ -d /etc/sysctl.d ]; then
  printf 'net.ipv4.ip_forward = 1\n' > "$SYSCTL_FILE"
fi

ufw_allow() {
  local spec="$1"

  if ! command -v ufw >/dev/null 2>&1; then
    return
  fi

  if ! ufw status 2>/dev/null | grep -qi 'Status: active'; then
    return
  fi

  ufw allow "$spec" comment "$UFW_COMMENT" >/dev/null 2>&1 || true
}

# сначала снимаем прошлые наши правила, потом ставим актуальные
ufw_delete_ours

ufw_allow "${WG_PORT}/udp"

if [ -n "${PORTS:-}" ]; then
  IFS=',' read -r -a mappings <<< "$PORTS"

  for mapping in "${mappings[@]}"; do
    mapping="${mapping// /}"

    if [ -z "$mapping" ]; then
      continue
    fi

    parsed="$(parse_port_mapping "$mapping")" || continue
    read -r proto remote _local <<< "$parsed"
    ufw_allow "${remote}/${proto}"
  done
fi
