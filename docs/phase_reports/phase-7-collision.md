# Phase 7 — Collision pass

## Status

Owner review

## What was built

- Living authoritative player bodies collide with world geometry and other living players.
- Dead players are removed from both collision layers and can be passed through.
- Client replicas never become physical blockers; local prediction still collides with world geometry.
- Siltworks bridge rails and relay console/side structures have solid world collision in graphical and headless sessions.
- Existing lag-compensated hitbox history remains separate from physical collision.
- Objective test placements were separated to reflect the new player body radius without changing gameplay rules.

## How to test

1. Run `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/integration/collision_check.gd`.
2. Run `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/integration/map_presentation_check.gd`.
3. Run `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/integration/objective_check.gd`.
4. In a graphical client, walk two living players into one another, walk through a dead player, and test the bridge rails and relay structures as cover.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot editor/import check | PASS | Completes with environment fontconfig and stale audio import warnings. |
| Player collision regression | PASS | Living players separate; a dead player is pass-through. |
| Headless map collision/presentation | PASS | Solid prop exists without render meshes in headless mode. |
| Objective regression | PASS | Bridge, arm, defuse, fuse victory and round restart remain functional. |
| Class regression | PASS | Existing class and ability checks remain green. |
| Two-client network smoke | PASS | Join, leave and authoritative movement remain green. |
| Graphical feel/performance review | OWNER REVIEW | Requires a desktop run. |

## Known problems

- The environment does not provide `libfontconfig.so.1`, so Godot prints an environment warning in headless runs.
- Audio `.import` reimport messages are present in the clean headless editor check.
- Windows scripts were not executable in this Linux-only environment.

## What was not tested

- No Windows build or graphical frame-time measurement was performed.
- No 6–12-player human session was run for subjective collision feel.

## Important decisions

Physical player collision is authoritative-only. Client bodies retain world collision for prediction but are placed on no collision layer, preventing duplicate server/client bodies in the local test harness from pushing one another and preventing clients from authoritatively affecting gameplay.

## Files and documentation

- `scripts/combat/combat_match.gd`
- `scripts/networking/client_motion.gd`
- `scripts/networking/network_session.gd`
- `scripts/networking/network_arena.gd`
- `scripts/networking/siltworks_arena.gd`
- `tests/integration/collision_check.gd`
- `tests/integration/map_presentation_check.gd`
- `tests/integration/objective_check.gd`

## Git commits

- `d471c21` — `feat: add authoritative player and prop collision`
- Documentation/report commit follows this report update.

## Models and tools used

- Codex primary coding model in this session: implementation, diagnosis and verification.
- Godot 4.8 stable headless/editor executable: parsing, import and integration tests.
- Git: diff review and commit preparation.
- Available-model check found `gpt-6.3-astra`, `gpt-6.2-astra`, `gpt-6.2-sol` and other configured options; model switching was not available for this active session.

## Proposed next step

Owner performs a graphical Siltworks collision review. After approval, continue the Phase 7 art/audio review or address any collision feel issues found in that session.

## Owner approval

Awaiting approval before advancing the phase.
