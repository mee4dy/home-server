#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIGS_DIR="${ROOT_DIR}/configs"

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

generate_token() {
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex 24
    return
  fi

  tr -dc 'a-f0-9' </dev/urandom | head -c 48
}
