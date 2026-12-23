# Phase 1 — Movement prototype

## Status

Awaiting owner review. Runtime verification is blocked until Godot 4.8 is available.

## What was built

- Typed `CharacterBody3D` movement with acceleration, braking, gravity, jumping and air control.
- Configurable movement values in `MovementConfig` and `default_movement.tres`.
- Sprinting with stamina drain, exhaustion and delayed recovery.
- Crouching with capsule resizing and standing-clearance checks.
- Mouse look with pitch limits.
- Leaning with collision-limited camera offset and wall clipping prevention.
- Original greybox course with ramps, stairs, low tunnel, doorway, narrow passage, jump blocks and lean obstacles.
- Movement debug overlay and automated physics regression script.
- Frontline project name and movement course as the default scene.

## How to test

From `project/`, with Godot 4.8 installed, run `godot --headless --path . --import` and then `godot --headless --path . --script res://tests/integration/movement_check.gd`. For manual testing, open `scenes/testing/movement_course.tscn` and follow `docs/testing/movement.md`.

## Test results

| Test | Result | Notes |
|---|---|---|
| Git diff check | PASS | Implementation commit had no whitespace errors. |
| Shell startup script syntax | PASS | Startup script remains syntactically valid. |
| Godot import | BLOCKED | No Godot executable is installed. |
| Movement physics regression | BLOCKED | Requires Godot 4.8 runtime. |
| Manual movement feel | OWNER REVIEW | Requires interactive playtest. |

## Known problems

Engine import, collision behaviour, stair traversal, camera clipping and responsiveness have not been runtime verified.

## What was not tested

All engine-dependent tests and manual feel checks were not tested because Godot is unavailable.

## Important decisions

Input sampling stays in `LocalPlayer`, while movement simulation is concentrated in `PlayerMovement` so a future server can reuse the simulation path. Movement values are Resources so balancing does not require code edits.

## Files and documentation

Movement code is under `scripts/`, tuning under `resources/movement/`, scenes under `scenes/`, regression checks under `tests/integration/` and the playtest guide is `docs/testing/movement.md`.

## Git commits

- `cba5f6d feat: add first-person movement and greybox course`
- `fb1de00 fix: improve greybox course ambient lighting`

## Models and tools used

- GPT-5.6 Luna coordinated integration and documentation.
- GPT-6.2 Sol implemented the movement prototype.
- GPT-6.3 Astra reviewed movement architecture and collision edge cases.

## Proposed next step

Install or provide Godot 4.8, run import and regression checks, perform the manual playtest, fix issues and request Phase 1 approval. After approval, begin Phase 2 networking.

## Owner approval

Awaiting approval.
