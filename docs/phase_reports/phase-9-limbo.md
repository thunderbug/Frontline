# Phase 9 — Original limbo and match flow

## Status

Awaiting approval

## What was built

- Added an original Frontline limbo section to the match menu with team and class selectors, class descriptions, mission text, objective status and live team roster counts.
- Added a server-validated Deploy action. Team changes use the existing warm-up/team rules; class requests are applied at a safe spawn or queued for the next respawn wave.
- Connected limbo information to the selected map definition and replicated objective state instead of hard-coding it in the client.
- Preserved Escape/F10 toggling, Resume, Leave match, settings/rebinding, disconnect and Quit actions.
- Added public session roster/map accessors for the UI and kept the existing Tab scoreboard and in-game HUD intact.
- Added regression coverage for control construction, selection persistence while the menu is open and server acceptance of a valid team/class selection.

## How to test

1. Start a server with `tools/run_server.bat` or `tools/run_server.sh`.
2. Start a client with `tools/run_client.bat` or `tools/run_client.sh`.
3. Join the server, press Escape or F10, change Team and Class, and confirm the selection remains while the menu is open.
4. Press Deploy. Confirm the selected class appears at the next safe spawn and team changes are accepted during warm-up, while an active round still enforces the server rules.
5. Test Resume, Leave match, audio/settings controls, rebinding and Quit from the same menu.
6. Run `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://tests/integration/menu_check.gd`.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot 4.8 editor/import scan | PASS | No script or resource parse errors. The environment still reports missing `libfontconfig.so.1`. |
| Limbo/menu integration | PASS | Settings persistence, control construction, selection persistence, server selection, join, leave and rejoin. |
| Class regression | PASS | Soldier, Medic, Engineer, Support and Scout checks remain green. |
| Objective regression | PASS | Siltworks bridge, arm, defuse, fuse victory and restart remain green. |
| Collision/presentation/map checks | PASS | Existing focused checks remain green. |
| Graphical Windows review | NOT TESTED | Requires an owner-side desktop session. |
| Spectator camera/state | NOT IMPLEMENTED | Deferred to a focused follow-up so it is not represented as a cosmetic-only button. |

## Known problems

- The limbo screen is integrated into the existing Frontline menu rather than a separate full-screen command-map scene.
- There is one current map, Siltworks; map rotation and Cinderline Terminal remain future work.
- A true spectator state and spectator camera are not included in this increment.
- Fontconfig is unavailable in this Linux environment, so graphical font rendering was not reviewed here.

## What was not tested

- No Windows build or graphical desktop run was available.
- No human multiplayer session was run to judge limbo readability and class-choice feel.

## Important decisions

- Limbo choices are requests, never client authority. The server validates team and class values, applies team changes only under round rules and applies class changes at spawn-safe points.
- The menu re-reads authoritative state while hidden but does not overwrite choices while the user is actively selecting in the open menu.
- Spectator was deliberately left out until it can have a real server state and camera rather than a misleading UI control.

## Files and documentation

- `scripts/ui/main_menu.gd`
- `scripts/networking/network_session.gd`
- `scripts/classes/class_abilities.gd`
- `tests/integration/menu_check.gd`
- `DEVELOPMENT.md`
- `ROADMAP.md`
- `CHANGELOG.md`

## Git commits

To be recorded after this stage is committed.

## Models and tools used

- Codex primary coding model: UI/network integration, server-authority review and regression fixes.
- Godot 4.8 stable local executable: editor scan and headless integration tests.

## Proposed next step

Owner reviews the limbo and match-flow increment in a graphical client. After approval, implement a true spectator state if still desired, then build the separately approved second original objective map.

## Owner approval

Awaiting approval before advancing to the next stage.
