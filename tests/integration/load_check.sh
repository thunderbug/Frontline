#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
godot_command="${GODOT_COMMAND:-godot}"
port="${FRONTLINE_TEST_PORT:-24635}"
client_count="${1:-12}"
if [[ ! "$client_count" =~ ^([6-9]|1[0-2])$ ]]; then
  echo "Usage: bash tests/integration/load_check.sh [6-12]" >&2
  exit 2
fi

logs="$(mktemp -d)"
export XDG_CONFIG_HOME="$logs/config"
export XDG_DATA_HOME="$logs/data"
export XDG_CACHE_HOME="$logs/cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
declare -A running=()

cleanup() {
  for process in "${!running[@]}"; do
    kill "$process" 2>/dev/null || true
    wait "$process" 2>/dev/null || true
  done
  printf 'Load test logs are in %s\n' "$logs"
}
trap cleanup EXIT

godot=("$godot_command" --headless --path "$project_root" --max-fps 60)
timeout 35s "${godot[@]}" res://scenes/networking/network_session.tscn \
  -- --server --port="$port" --telemetry --objective-rules=res://tests/integration/load_rules.tres \
  >"$logs/server.log" 2>&1 &
server_pid="$!"
running[$server_pid]=server

for _ in {1..100}; do
  if grep -Fq "Frontline server listening" "$logs/server.log"; then
    break
  fi
  sleep 0.05
done
if ! grep -Fq "Frontline server listening" "$logs/server.log"; then
  tail -n 25 "$logs/server.log" >&2
  exit 1
fi

clients=()
for ((slot=0; slot<client_count; slot++)); do
  timeout 30s "${godot[@]}" --script res://tests/integration/load_check_client.gd \
    -- "$port" "$slot" "$client_count" >"$logs/client-$slot.log" 2>&1 &
  clients+=("$!")
  running[$!]="$slot"
done

result=0
for process in "${clients[@]}"; do
  slot="${running[$process]}"
  if ! wait "$process" || ! grep -Fq "PASS: client $slot " "$logs/client-$slot.log"; then
    tail -n 15 "$logs/client-$slot.log" >&2
    result=1
  fi
  unset 'running[$process]'
done
for _ in {1..40}; do
  if grep -Fq 'left (0/12)' "$logs/server.log"; then
    break
  fi
  sleep 0.05
done
if ! grep -Fq 'left (0/12)' "$logs/server.log" ||
   ! grep -Fq '"event":"server_window"' "$logs/server.log" ||
   ! grep -Fq '"winner":"Ironbank"' "$logs/server.log" ||
   grep -Eq 'SCRIPT ERROR|^ERROR:' "$logs"/*.log; then
  result=1
fi
grep -F 'PASS: client' "$logs"/client-*.log || true
tail -n 20 "$logs/server.log"
if [[ "$result" == 0 ]]; then
  printf 'PASS: Siltworks %s-client active load\n' "$client_count"
fi
exit "$result"
