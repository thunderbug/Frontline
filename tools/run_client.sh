#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot_command="${GODOT_COMMAND:-$project_root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
host="${FRONTLINE_HOST:-127.0.0.1}"
exec "$godot_command" --path "$project_root" res://scenes/networking/network_session.tscn -- --client --host="$host" "$@"
