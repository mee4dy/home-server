#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-}"
IFACE="${WG_IFACE:-hs0}"
FWMARK="${WG_FWMARK:-0x666}"
RT_TABLE="${WG_RT_TABLE:-666}"
CHAIN_IN="HOME_SERVER_MARK_IN"
CHAIN_OUT="HOME_SERVER_MARK_OUT"
CHAIN_INPUT="HOME_SERVER_INPUT"

if [ -z "$ACTION" ]; then
  echo "usage: $0 up|down" >&2
  exit 1
fi

ensure_chain() {
  local table="$1"
  local chain="$2"

  if ! iptables -t "$table" -L "$chain" >/dev/null 2>&1; then
    iptables -t "$table" -N "$chain"
  fi
}

ensure_jump() {
  local table="$1"
  local parent="$2"
  local chain="$3"

  if ! iptables -t "$table" -C "$parent" -j "$chain" 2>/dev/null; then
    iptables -t "$table" -I "$parent" 1 -j "$chain"
  fi
}

remove_jump() {
  local table="$1"
  local parent="$2"
  local chain="$3"

  while iptables -t "$table" -C "$parent" -j "$chain" 2>/dev/null; do
    iptables -t "$table" -D "$parent" -j "$chain"
  done
}

flush_chain() {
  local table="$1"
  local chain="$2"

  if iptables -t "$table" -L "$chain" >/dev/null 2>&1; then
    iptables -t "$table" -F "$chain"
  fi
}

delete_chain() {
  local table="$1"
  local chain="$2"

  if iptables -t "$table" -L "$chain" >/dev/null 2>&1; then
    iptables -t "$table" -X "$chain"
  fi
}

up() {
  ensure_chain filter "$CHAIN_INPUT"
  flush_chain filter "$CHAIN_INPUT"
  ensure_jump filter INPUT "$CHAIN_INPUT"
  iptables -t filter -A "$CHAIN_INPUT" -i "$IFACE" -j ACCEPT

  ensure_chain mangle "$CHAIN_IN"
  ensure_chain mangle "$CHAIN_OUT"
  flush_chain mangle "$CHAIN_IN"
  flush_chain mangle "$CHAIN_OUT"
  ensure_jump mangle PREROUTING "$CHAIN_IN"
  ensure_jump mangle OUTPUT "$CHAIN_OUT"

  iptables -t mangle -A "$CHAIN_IN" -i "$IFACE" -j CONNMARK --set-mark "$FWMARK"
  iptables -t mangle -A "$CHAIN_OUT" -m connmark --mark "$FWMARK" -j MARK --set-mark "$FWMARK"

  if ! ip rule show | grep -q "fwmark ${FWMARK} lookup ${RT_TABLE}"; then
    ip rule add fwmark "$FWMARK" lookup "$RT_TABLE"
  fi

  ip route replace default dev "$IFACE" table "$RT_TABLE"

  sysctl -w "net.ipv4.conf.${IFACE}.rp_filter=0" >/dev/null 2>&1 || true
  sysctl -w net.ipv4.conf.all.rp_filter=0 >/dev/null 2>&1 || true
}

down() {
  remove_jump filter INPUT "$CHAIN_INPUT"
  remove_jump mangle PREROUTING "$CHAIN_IN"
  remove_jump mangle OUTPUT "$CHAIN_OUT"
  flush_chain filter "$CHAIN_INPUT"
  flush_chain mangle "$CHAIN_IN"
  flush_chain mangle "$CHAIN_OUT"
  delete_chain filter "$CHAIN_INPUT"
  delete_chain mangle "$CHAIN_IN"
  delete_chain mangle "$CHAIN_OUT"

  if ip rule show | grep -q "fwmark ${FWMARK} lookup ${RT_TABLE}"; then
    ip rule del fwmark "$FWMARK" lookup "$RT_TABLE" || true
  fi

  ip route flush table "$RT_TABLE" 2>/dev/null || true
}

if [ "$ACTION" = "up" ]; then
  up
fi

if [ "$ACTION" = "down" ]; then
  down
fi
