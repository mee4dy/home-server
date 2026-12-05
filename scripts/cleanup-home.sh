#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

IFACE="${WG_IFACE}"
FWMARK="${WG_FWMARK}"
RT_TABLE="${WG_RT_TABLE}"

wg-quick down "$IFACE" 2>/dev/null || true
ip link del "$IFACE" 2>/dev/null || true

iptables_remove_chain filter INPUT HOME_SERVER_INPUT
iptables_remove_chain mangle PREROUTING HOME_SERVER_MARK_IN
iptables_remove_chain mangle OUTPUT HOME_SERVER_MARK_OUT

while ip rule show 2>/dev/null | grep -q "fwmark ${FWMARK} lookup ${RT_TABLE}"; do
  ip rule del fwmark "$FWMARK" lookup "$RT_TABLE" 2>/dev/null || break
done

ip route flush table "$RT_TABLE" 2>/dev/null || true
