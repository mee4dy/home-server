#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

ensure_docker

docker compose -f "${ROOT_DIR}/docker-compose.vps.yml" down --remove-orphans || true

rm -rf "${VPS_CONFIG_DIR}"
rm -f "${CONFIGS_DIR}/frps.toml" "${ROOT_DIR}/.env.vps" "${ROOT_DIR}/.env.external"
echo "vps: остановлен, конфиг удален"

# хвосты старого SSH-туннеля
SSHD_DROPIN="/etc/ssh/sshd_config.d/home-server.conf"
AUTH_KEYS="${HOME}/.ssh/authorized_keys"
KEY_COMMENT="home-server-tunnel"

if [ -f "$SSHD_DROPIN" ]; then
  if [ "$(id -u)" -eq 0 ]; then
    rm -f "$SSHD_DROPIN"
    echo "GatewayPorts dropin: удален"

    if command -v systemctl >/dev/null 2>&1; then
      systemctl restart sshd 2>/dev/null || systemctl restart ssh 2>/dev/null || true
    fi
  else
    echo "GatewayPorts dropin: найден, удали от root: ${SSHD_DROPIN}" >&2
  fi
fi

if [ -f "$AUTH_KEYS" ] && grep -qF "$KEY_COMMENT" "$AUTH_KEYS"; then
  grep -vF "$KEY_COMMENT" "$AUTH_KEYS" > "${AUTH_KEYS}.tmp" || true
  mv "${AUTH_KEYS}.tmp" "$AUTH_KEYS"
  chmod 600 "$AUTH_KEYS"
  echo "authorized_keys: ключи туннеля удалены"
fi

echo "uninstall: готово"
