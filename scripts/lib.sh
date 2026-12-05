#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIGS_DIR="${ROOT_DIR}/configs"
VPS_CONFIG_DIR="${CONFIGS_DIR}/vps"
HOME_CONFIG_DIR="${CONFIGS_DIR}/home"

WG_IMAGE="${WG_IMAGE:-lscr.io/linuxserver/wireguard:1.0.20260223}"
WG_SUBNET_VPS_IP="${WG_SUBNET_VPS_IP:-10.66.66.1}"
WG_SUBNET_HOME_IP="${WG_SUBNET_HOME_IP:-10.66.66.2}"
WG_IFACE="${WG_IFACE:-hs0}"
WG_FWMARK="${WG_FWMARK:-0x666}"
WG_RT_TABLE="${WG_RT_TABLE:-666}"
UFW_COMMENT="home-server-tunnel"
SYSCTL_FILE="/etc/sysctl.d/99-home-server.conf"

iptables_remove_chain() {
  local table="$1"
  local parent="$2"
  local chain="$3"

  while iptables -t "$table" -C "$parent" -j "$chain" 2>/dev/null; do
    iptables -t "$table" -D "$parent" -j "$chain" || true
  done

  if iptables -t "$table" -L "$chain" >/dev/null 2>&1; then
    iptables -t "$table" -F "$chain" || true
    iptables -t "$table" -X "$chain" || true
  fi
}

ufw_delete_ours() {
  local num

  if ! command -v ufw >/dev/null 2>&1; then
    return
  fi

  if ! ufw status 2>/dev/null | grep -qi 'Status: active'; then
    return
  fi

  while true; do
    num="$(ufw status numbered 2>/dev/null | grep -F "$UFW_COMMENT" | head -1 | sed -n 's/^\[\s*\([0-9][0-9]*\)\].*/\1/p')"

    if [ -z "$num" ]; then
      break
    fi

    ufw --force delete "$num" >/dev/null 2>&1 || break
  done
}

ensure_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    echo "docker не найден" >&2
    exit 1
  fi

  if ! docker info >/dev/null 2>&1; then
    echo "Нет доступа к docker (запусти: sudo make ...)" >&2
    exit 1
  fi
}

load_env_file() {
  local file="$1"

  if [ ! -f "$file" ]; then
    return
  fi

  set -a
  # shellcheck disable=SC1090
  source "$file"
  set +a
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

  if ! [[ "$remote" =~ ^[0-9]+$ && "$local_port" =~ ^[0-9]+$ ]]; then
    echo "Некорректный порт: $1" >&2
    return 1
  fi

  printf '%s %s %s' "$proto" "$remote" "$local_port"
}

base64_encode() {
  if base64 --help 2>&1 | grep -q -- '-w'; then
    base64 -w0
  else
    base64 | tr -d '\n'
  fi
}

base64_decode() {
  base64 -d 2>/dev/null || base64 -D
}

wg_bin() {
  ensure_docker
  docker run --rm -i --entrypoint wg "$WG_IMAGE" "$@"
}

wg_genkey() {
  wg_bin genkey
}

wg_pubkey() {
  local private_key="$1"

  printf '%s' "$private_key" | wg_bin pubkey
}

encode_tunnel_token() {
  local client_private_key="$1"
  local server_public_key="$2"

  printf 'v1\n%s\n%s\n' "$client_private_key" "$server_public_key" | base64_encode
}

decode_tunnel_token() {
  local token="$1"
  local decoded version

  decoded="$(printf '%s' "$token" | base64_decode)"
  version="$(printf '%s\n' "$decoded" | sed -n '1p')"

  if [ "$version" != "v1" ]; then
    echo "Неизвестный формат TUNNEL_TOKEN" >&2
    return 1
  fi

  CLIENT_PRIVATE_KEY="$(printf '%s\n' "$decoded" | sed -n '2p')"
  SERVER_PUBLIC_KEY="$(printf '%s\n' "$decoded" | sed -n '3p')"

  if [ -z "$CLIENT_PRIVATE_KEY" ] || [ -z "$SERVER_PUBLIC_KEY" ]; then
    echo "TUNNEL_TOKEN поврежден" >&2
    return 1
  fi
}
