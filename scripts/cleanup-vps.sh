#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

IFACE="${WG_IFACE}"

wg-quick down "$IFACE" 2>/dev/null || true
ip link del "$IFACE" 2>/dev/null || true

iptables_remove_chain nat PREROUTING HOME_SERVER_DNAT
iptables_remove_chain filter FORWARD HOME_SERVER_FWD

ufw_delete_ours

rm -f "$SYSCTL_FILE"
