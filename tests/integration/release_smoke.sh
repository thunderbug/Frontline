#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
godot_command="${GODOT_COMMAND:-$project_root/tools/godot/Godot_v4.8-stable_linux.x86_64}"

"$godot_command" --headless --path "$project_root" --import --quit-after 2
"$godot_command" --headless --path "$project_root" --script res://tests/integration/movement_check.gd
"$godot_command" --headless --path "$project_root" --script res://tests/integration/prediction_check.gd
"$godot_command" --headless --path "$project_root" --script res://tests/integration/classes_check.gd
"$godot_command" --headless --path "$project_root" --script res://tests/integration/objective_check.gd
