#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

load_env_file "${ROOT_DIR}/.env"

if [ -z "${TUNNEL_TOKEN:-}" ]; then
  echo "TUNNEL_TOKEN is required" >&2
  exit 1
fi

if [ -z "${SERVER_HOST:-}" ]; then
  echo "SERVER_HOST is required" >&2
  exit 1
fi

SERVER_PORT="${SERVER_PORT:-51820}"

decode_tunnel_token "$TUNNEL_TOKEN"

mkdir -p "$HOME_CONFIG_DIR"
rm -f "${HOME_CONFIG_DIR}/wg0.conf"

cat > "${HOME_CONFIG_DIR}/${WG_IFACE}.conf" <<EOF
[Interface]
Address = ${WG_SUBNET_HOME_IP}/24
PrivateKey = ${CLIENT_PRIVATE_KEY}
Table = off
PostUp = WG_IFACE='${WG_IFACE}' bash /hooks/policy.sh up
PostDown = WG_IFACE='${WG_IFACE}' bash /hooks/policy.sh down

[Peer]
PublicKey = ${SERVER_PUBLIC_KEY}
Endpoint = ${SERVER_HOST}:${SERVER_PORT}
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF

chmod 600 "${HOME_CONFIG_DIR}/${WG_IFACE}.conf"

echo "home: ${SERVER_HOST}:${SERVER_PORT}"
