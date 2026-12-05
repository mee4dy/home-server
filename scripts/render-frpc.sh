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

if [ -z "${PORTS:-}" ]; then
  echo "PORTS is required" >&2
  exit 1
fi

SERVER_PORT="${SERVER_PORT:-7000}"

mkdir -p "$CONFIGS_DIR"

TMP_FILE="$(mktemp)"
trap 'rm -f "$TMP_FILE"' EXIT

cat > "$TMP_FILE" <<EOF
serverAddr = "${SERVER_HOST}"
serverPort = ${SERVER_PORT}
auth.method = "token"
auth.token = "${TUNNEL_TOKEN}"
EOF

IFS=',' read -r -a mappings <<< "$PORTS"
count=0

for mapping in "${mappings[@]}"; do
  mapping="${mapping// /}"

  if [ -z "$mapping" ]; then
    continue
  fi

  parsed="$(parse_port_mapping "$mapping")" || exit 1
  read -r proto remote local_port <<< "$parsed"

  count=$((count + 1))
  name="${proto}-${remote}-${local_port}-${count}"

  {
    printf '\n'
    printf '[[proxies]]\n'
    printf 'name = "%s"\n' "$name"
    printf 'type = "%s"\n' "$proto"
    printf 'localIP = "127.0.0.1"\n'
    printf 'localPort = %s\n' "$local_port"
    printf 'remotePort = %s\n' "$remote"
  } >> "$TMP_FILE"
done

if [ "$count" -eq 0 ]; then
  echo "PORTS is empty" >&2
  exit 1
fi

mv "$TMP_FILE" "${CONFIGS_DIR}/frpc.toml"
trap - EXIT

echo "frpc.toml: ${count} proxy -> ${SERVER_HOST}:${SERVER_PORT}"
