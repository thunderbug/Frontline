# Phase 7 — Art and audio polish increment

## Status

Owner review

## What was built

- Tuned Siltworks and skirmish lighting, fog, shadow distance and industrial color grading toward a near-realistic WWII industrial presentation.
- Added a small faction/class role marker to character presentation without changing hitboxes or server state.
- Added persistent Weapons, Foley, Objective and UI audio volume settings with runtime audio-bus creation.
- Routed weapon fire to Weapons and footsteps/reload mechanics to Foley while retaining headless safety.
- Added an F3 client presentation overlay showing FPS, smoothed frame time, player count and class.
- Added a headless presentation regression covering audio buses, role markers and mesh exclusion.

## How to test

1. Launch `tools/run_bot_server.bat --bots=4` on Windows or `tools/run_server.sh --bots=4` on Linux.
2. Join with `tools/run_client.bat` or `tools/run_client.sh`.
3. Open the menu and adjust Master, Weapons, Footsteps/reload, Objective and UI volumes; apply and restart to verify persistence.
4. In a match, inspect both factions and all classes, listen for weapon/footstep/reload balance, and press F3 to inspect FPS/frame time.
5. Run `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/integration/presentation_polish_check.gd`.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot 4.8 editor/import check | PASS | No script or parser errors; environment fontconfig/audio import warnings remain. |
| Presentation polish smoke | PASS | Audio buses, class marker and headless mesh budget. |
| Animation regression | PASS | Weapon actions, recoil, reload, walking and crouching. |
| Menu regression | PASS | Settings persistence, bindings, join/leave/rejoin. |
| Map presentation regression | PASS | Siltworks state transitions and headless presentation. |
| Objective regression | PASS | Bridge, arm, defuse, fuse victory and restart. |
| Class regression | PASS | Five classes and server-authoritative abilities. |
| Network smoke | PASS | Join, leave, movement and disconnect handling. |
| Objective cue generation | BLOCKED | Sound rejected clip settings before creating an audio file; no substitute asset was added. |
| Windows graphical review | OWNER REVIEW | Required for final art, audio mix and frame-time judgement. |

## Known problems

- No new objective-specific audio cue or industrial ambience was added because the Sound request was rejected before generation.
- Existing audio `.import` reimport warnings and missing `libfontconfig.so.1` are environment-level issues.
- Final 1080p/60 FPS performance is not measured on owner hardware.

## What was not tested

- Windows graphical client and actual category-volume listening.
- Human visual review of class markers, material scale and fog density.
- Hardware frame-time capture at 1080p.

## Important decisions

The increment uses existing original/CC0 assets and presentation-only code. It does not alter authoritative movement, combat, objective logic or the dedicated headless server. Audio buses are created at runtime so old installations and headless builds do not require a separate bus-layout migration.

## Files and documentation

- `scripts/ui/client_settings.gd`
- `scripts/ui/main_menu.gd`
- `scripts/art/combat_audio.gd`
- `scripts/art/faction_character.gd`
- `scripts/combat/combat_hud.gd`
- `scripts/networking/network_arena.gd`
- `scripts/networking/siltworks_arena.gd`
- `tests/integration/presentation_polish_check.gd`

## Git commits

To be recorded after this owner-review-ready step is committed.

## Models and tools used

- Codex primary coding model: implementation, integration and verification.
- Godot 4.8 stable local executable: editor scan and headless regressions.
- Sound generation tool: consulted for an original objective cue, but rejected the clip settings before any request or asset was created.

## Proposed next step

Owner reviews the graphical client at 1080p and confirms visual readability, audio balance and F3 frame-time results. Address review findings before adding new generated ambience/cues or further art scope.

## Owner approval

Awaiting approval before advancing the phase.
