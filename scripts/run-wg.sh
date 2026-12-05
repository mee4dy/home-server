#!/usr/bin/env bash
set -euo pipefail

IFACE="${WG_IFACE:-hs0}"
CONF="/etc/wireguard/${IFACE}.conf"

if [ ! -f "$CONF" ]; then
  echo "нет конфига: ${CONF}" >&2
  exit 1
fi

cleanup() {
  wg-quick down "$IFACE" 2>/dev/null || true
}

trap cleanup EXIT INT TERM

wg-quick down "$IFACE" 2>/dev/null || true
wg-quick up "$IFACE"

echo "wireguard ${IFACE}: up"

while true; do
  sleep 3600
done
