#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot_command="${GODOT_COMMAND:-$project_root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
mkdir -p "$project_root/exports/linux-client" "$project_root/exports/linux-server"
"$godot_command" --headless --path "$project_root" --import
"$godot_command" --headless --path "$project_root" --export-release "Linux Client"
"$godot_command" --headless --path "$project_root" --export-release "Linux Dedicated Server"
test -x "$project_root/exports/linux-client/Frontline.x86_64"
test -x "$project_root/exports/linux-server/FrontlineServer.x86_64"
