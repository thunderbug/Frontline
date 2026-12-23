#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
godot_command="${GODOT_COMMAND:-godot}"
port="${FRONTLINE_TEST_PORT:-24581}"
client_script="${FRONTLINE_TEST_CLIENT:-network_check_client}"
logs="$(mktemp -d)"
export XDG_CONFIG_HOME="$logs/config"
export XDG_DATA_HOME="$logs/data"
export XDG_CACHE_HOME="$logs/cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"

server_pid=""
first_pid=""
second_pid=""
cleanup() {
  for process in "$server_pid" "$first_pid" "$second_pid"; do
    if [[ -n "$process" ]]; then
      kill "$process" 2>/dev/null || true
      wait "$process" 2>/dev/null || true
    fi
  done
  printf 'Network test logs are in %s\n' "$logs"
}
trap cleanup EXIT

"$godot_command" --headless --path "$project_root" res://scenes/networking/network_session.tscn \
  -- --server --mode=skirmish --port="$port" >"$logs/server.log" 2>&1 &
server_pid="$!"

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

"$godot_command" --headless --path "$project_root" --script "res://tests/integration/$client_script.gd" \
  -- "$port" leave-first >"$logs/first.log" 2>&1 &
first_pid="$!"
"$godot_command" --headless --path "$project_root" --script "res://tests/integration/$client_script.gd" \
  -- "$port" stay >"$logs/second.log" 2>&1 &
second_pid="$!"

result=0
wait "$first_pid" || result=1
first_pid=""
wait "$second_pid" || result=1
second_pid=""
tail -n 20 "$logs"/{first,second,server}.log
if grep -Eq 'SCRIPT ERROR|^ERROR:' "$logs"/*.log; then
  result=1
fi
exit "$result"
