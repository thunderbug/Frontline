# Phase 9 — ET-inspired map foundation

## Status

Owner review

## What was built

- Added a `MapDefinition` Resource for map ID, display name, mission text, rules, spawn slots, objective points and fall height.
- Added a map registry that resolves the current Siltworks definition and arena.
- Changed `NetworkSession` and `network_launch` to select and replicate the map ID.
- Changed `ObjectiveRound` to consume map-specific build and arm points.
- Moved Siltworks spawn slots and objective metadata into `resources/maps/siltworks.tres`.
- Added a focused map-definition integration test while preserving the existing Siltworks behavior.

## How to test

1. Run `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/integration/map_definition_check.gd`.
2. Run `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/integration/objective_check.gd`.
3. Run `GODOT_COMMAND="$PWD/tools/godot/Godot_v4.8-stable_linux.x86_64" FRONTLINE_TEST_PORT=24649 tests/integration/network_check.sh`.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot editor/import scan | PASS | No script or resource parse errors. Existing environment warnings remain. |
| Map definition registry | PASS | Siltworks metadata, 12 spawn slots, safe fallback and objective points. |
| Objective regression | PASS | Bridge, arm, defuse, fuse victory and restart remain green. |
| Network smoke | PASS | Join, leave, movement and map-ID RPC path remain green. |
| Second map gameplay | NOT TESTED | No second map has been built in this stage. |
| Limbo/match-flow overhaul | NOT TESTED | Planned next stage. |

## Known problems

- The registry currently contains only Siltworks; unknown map IDs safely fall back to Siltworks.
- The existing Siltworks arena still contains presentation labels tied to its known objective names; the next map stage will add map-specific presentation.
- Windows graphical review remains outstanding.

## What was not tested

- No Cinderline Terminal geometry or objective gameplay exists yet.
- No new limbo UI or ET-inspired movement rebalance was implemented in this stage.

## Important decisions

This is an original ET-inspired architecture pass. It supports later licensed adaptations through the map registry and the project’s permission-evidence policy, but it does not copy any Enemy Territory layout or asset.

## Files and documentation

- `scripts/maps/map_definition.gd`
- `scripts/maps/map_registry.gd`
- `resources/maps/siltworks.tres`
- `scripts/combat/objective_round.gd`
- `scripts/networking/network_session.gd`
- `tests/integration/map_definition_check.gd`

## Git commits

To be recorded after this stage is committed.

## Models and tools used

- Codex primary coding model: architecture, implementation and regression verification.
- Godot 4.8 stable local executable: editor scan and headless tests.

## Proposed next step

Owner approves the map foundation, then implement the ET-inspired limbo and match-flow overhaul before adding the second objective map.

## Owner approval

Awaiting approval before advancing to the next stage.
