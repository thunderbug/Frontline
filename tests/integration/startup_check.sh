#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
godot_command="${GODOT_COMMAND:-godot}"

command -v "$godot_command" >/dev/null 2>&1 || {
  echo "BLOCKED: Godot executable not found: $godot_command" >&2
  exit 2
}

"$godot_command" --headless --path "$project_root" --editor --quit
