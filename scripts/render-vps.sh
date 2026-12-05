#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

ensure_docker
load_env_file "${ROOT_DIR}/.env"

WG_PORT="${SERVER_PORT:-51820}"
TOKEN_CREATED=0

if [ -z "${PORTS:-}" ]; then
  echo "Задайте PORTS в .env" >&2
  exit 1
fi

mkdir -p "$VPS_CONFIG_DIR"
rm -f "${VPS_CONFIG_DIR}/wg0.conf"

if [ ! -f "${VPS_CONFIG_DIR}/server.key" ] || [ ! -f "${VPS_CONFIG_DIR}/client.key" ]; then
  SERVER_PRIVATE_KEY="$(wg_genkey)"
  CLIENT_PRIVATE_KEY="$(wg_genkey)"
  SERVER_PUBLIC_KEY="$(wg_pubkey "$SERVER_PRIVATE_KEY")"
  CLIENT_PUBLIC_KEY="$(wg_pubkey "$CLIENT_PRIVATE_KEY")"

  printf '%s\n' "$SERVER_PRIVATE_KEY" > "${VPS_CONFIG_DIR}/server.key"
  printf '%s\n' "$SERVER_PUBLIC_KEY" > "${VPS_CONFIG_DIR}/server.pub"
  printf '%s\n' "$CLIENT_PRIVATE_KEY" > "${VPS_CONFIG_DIR}/client.key"
  printf '%s\n' "$CLIENT_PUBLIC_KEY" > "${VPS_CONFIG_DIR}/client.pub"
  chmod 600 "${VPS_CONFIG_DIR}/server.key" "${VPS_CONFIG_DIR}/client.key"
  TOKEN_CREATED=1
fi

SERVER_PRIVATE_KEY="$(tr -d '\n' < "${VPS_CONFIG_DIR}/server.key")"
SERVER_PUBLIC_KEY="$(tr -d '\n' < "${VPS_CONFIG_DIR}/server.pub")"
CLIENT_PRIVATE_KEY="$(tr -d '\n' < "${VPS_CONFIG_DIR}/client.key")"
CLIENT_PUBLIC_KEY="$(tr -d '\n' < "${VPS_CONFIG_DIR}/client.pub")"

TUNNEL_TOKEN="$(encode_tunnel_token "$CLIENT_PRIVATE_KEY" "$SERVER_PUBLIC_KEY")"
printf '%s\n' "$TUNNEL_TOKEN" > "${VPS_CONFIG_DIR}/token"
chmod 600 "${VPS_CONFIG_DIR}/token"

cat > "${VPS_CONFIG_DIR}/${WG_IFACE}.conf" <<EOF
[Interface]
Address = ${WG_SUBNET_VPS_IP}/24
ListenPort = ${WG_PORT}
PrivateKey = ${SERVER_PRIVATE_KEY}
PostUp = PORTS='${PORTS}' WG_SUBNET_HOME_IP='${WG_SUBNET_HOME_IP}' WG_IFACE='${WG_IFACE}' bash /hooks/forward.sh up
PostDown = PORTS='${PORTS}' WG_SUBNET_HOME_IP='${WG_SUBNET_HOME_IP}' WG_IFACE='${WG_IFACE}' bash /hooks/forward.sh down

[Peer]
PublicKey = ${CLIENT_PUBLIC_KEY}
AllowedIPs = ${WG_SUBNET_HOME_IP}/32
EOF

chmod 600 "${VPS_CONFIG_DIR}/${WG_IFACE}.conf"

echo "vps: :${WG_PORT}, ports=${PORTS}"

if [ "$TOKEN_CREATED" -eq 1 ]; then
  echo
  echo "Токен создан (вставьте в .env на home как TUNNEL_TOKEN):"
  echo
  echo "$TUNNEL_TOKEN"
  echo
  echo "Повторить вывод: make vps-token"
fi
