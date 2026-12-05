#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-}"
PORTS="${PORTS:-}"
HOME_IP="${WG_SUBNET_HOME_IP:-10.66.66.2}"
IFACE="${WG_IFACE:-hs0}"
CHAIN_NAT="HOME_SERVER_DNAT"
CHAIN_FILTER="HOME_SERVER_FWD"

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

parse_port_mapping() {
  local mapping="$1"
  local proto="tcp"
  local remote local_port

  mapping="${mapping// /}"

  if [ -z "$mapping" ]; then
    return 1
  fi

  case "$mapping" in
    */udp)
      proto="udp"
      mapping="${mapping%/udp}"
      ;;
    */tcp)
      proto="tcp"
      mapping="${mapping%/tcp}"
      ;;
  esac

  if [[ "$mapping" == *:* ]]; then
    remote="${mapping%%:*}"
    local_port="${mapping##*:}"
  else
    remote="$mapping"
    local_port="$mapping"
  fi

  printf '%s %s %s' "$proto" "$remote" "$local_port"
}

up() {
  if [ -z "$PORTS" ]; then
    echo "PORTS пуст — DNAT не настроен" >&2
    exit 1
  fi

  if [ "$(cat /proc/sys/net/ipv4/ip_forward 2>/dev/null || echo 0)" != "1" ]; then
    echo "ip_forward=0: выполни на хосте: sysctl -w net.ipv4.ip_forward=1" >&2
    exit 1
  fi

  ensure_chain nat "$CHAIN_NAT"
  ensure_chain filter "$CHAIN_FILTER"
  flush_chain nat "$CHAIN_NAT"
  flush_chain filter "$CHAIN_FILTER"
  ensure_jump nat PREROUTING "$CHAIN_NAT"
  ensure_jump filter FORWARD "$CHAIN_FILTER"

  iptables -t filter -A "$CHAIN_FILTER" -d "${HOME_IP}/32" -j ACCEPT
  iptables -t filter -A "$CHAIN_FILTER" -s "${HOME_IP}/32" -j ACCEPT

  IFS=',' read -r -a mappings <<< "$PORTS"

  for mapping in "${mappings[@]}"; do
    mapping="${mapping// /}"

    if [ -z "$mapping" ]; then
      continue
    fi

    parsed="$(parse_port_mapping "$mapping")" || exit 1
    read -r proto remote local_port <<< "$parsed"

    iptables -t nat -A "$CHAIN_NAT" ! -i "$IFACE" -p "$proto" --dport "$remote" \
      -j DNAT --to-destination "${HOME_IP}:${local_port}"
  done
}

down() {
  remove_jump nat PREROUTING "$CHAIN_NAT"
  remove_jump filter FORWARD "$CHAIN_FILTER"
  flush_chain nat "$CHAIN_NAT"
  flush_chain filter "$CHAIN_FILTER"
  delete_chain nat "$CHAIN_NAT"
  delete_chain filter "$CHAIN_FILTER"
}

if [ "$ACTION" = "up" ]; then
  up
fi

if [ "$ACTION" = "down" ]; then
  down
fi
