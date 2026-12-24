# Phase 7 — Map presentation and objective polish

## Status

Owner review

## What was built

- Added original industrial materials, cover dressing, trim geometry, fog and lighting to the Siltworks and skirmish environments.
- Added a staged Siltworks bridge presentation. Deck sections reveal as construction progresses, while the authoritative bridge collider remains closed until completion.
- Added relay-console presentation with visible planted charge, armed lighting and destruction/reset visibility.
- Kept objective transitions, collision changes and fuse timing server-authoritative. Updated map metadata to version 1.1.0.

## How to test

1. Run `tools/run_bot_server.bat` and `tools/run_client.bat` on Windows, or use `GODOT_COMMAND=tools/godot/Godot_v4.8-stable_linux.x86_64 tools/run_server.sh` and a graphical client on Linux.
2. Join both teams and select Engineer near spawn.
3. Hold `F` at the bridge control. Confirm sections appear progressively, but players cannot cross until construction completes.
4. Arm the relay, confirm the charge and alarm presentation, then defuse it as Ironbank or allow detonation.
5. Restart the round and confirm the bridge and relay return to their initial states.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot 4.8 editor/import check | PASS | Pinned local executable used. |
| Siltworks objective regression | PASS | Both winners, partial construction, defuse and reset. |
| Map presentation smoke test | PASS | Geometry nodes, bridge collision and relay visibility. |
| Class integration regression | PASS | Existing class interactions remain functional. |
| Two-client network smoke test | PASS | Movement and disconnect handling. |
| Windows map package build | NOT TESTED | PowerShell is unavailable in this environment. |
| Graphical owner review | OWNER REVIEW | No display server is available here. |

## Known problems

- The map remains procedural rather than using authored texture assets; this pass improves geometry, materials and readability without introducing external assets.
- Runtime emits the existing missing `libfontconfig.so.1` warning and stale audio import warnings in this environment.
- Clients and servers must be updated together because the map geometry is built into the executable; the downloadable package currently carries metadata rather than gameplay scripts.

## Important decisions

The existing bridge → relay mission was retained. The skirmish arena receives the visual upgrade but remains a non-objective practice map. Objective state is replicated through the existing packet format.

## Files and documentation

Map geometry and presentation are in `scripts/networking/network_arena.gd` and `scripts/networking/siltworks_arena.gd`. Objective progress is passed through `scripts/networking/network_session.gd`. Tests are in `tests/integration/objective_check.gd` and `tests/integration/map_presentation_check.gd`.

## Git commits

- `00a68c3 feat: upgrade map presentation and objective visuals`

## Models and tools used

Primary Codex agent implemented the integration. A `gpt-6.2-sol` review agent checked Godot syntax, objective state handling and regression risks. Godot 4.8 was run from the pinned local executable.

## Proposed next step

Owner performs a graphical Siltworks and skirmish review focused on route readability, bridge staging, relay visibility and cover before further art production.

## Owner approval

Awaiting approval before beginning another phase.
