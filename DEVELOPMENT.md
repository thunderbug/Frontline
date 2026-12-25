# Development state

## Current phase

Phase 9 — Original limbo and match flow — owner review.

## Completed

- Implemented the Phase 1 movement controller and greybox course.
- Implemented the dedicated headless ENet server and authoritative player session.
- Implemented server-authoritative rifle and SMG combat, damage, death, score and respawn waves.
- Implemented Soldier, Medic and Engineer class definitions and server-authoritative abilities.
- Implemented the original Siltworks bridge-and-relay objective map and round flow.
- Added server telemetry and 6/12-client load checks for balance work.
- Added the initial procedural faction palette and HUD presentation pass.
- Upgraded the Siltworks and skirmish environments with original industrial map dressing, lighting and materials. Siltworks now presents staged bridge construction and a visible relay console/charge state while retaining server-authoritative objective transitions.
- Added CC0 near-realistic PBR map materials from Poly Haven and ambientCG. Client-side presentation now uses triplanar concrete, factory brick, brick wall, metal plate and wood surfaces with normal, roughness and metalness maps; headless collision geometry is unchanged.
- Added server-authoritative collision for living players and substantial Siltworks props. Client replicas remain non-blocking while local prediction still collides with world geometry; dead players become pass-through. Bridge rails and relay structures now provide collision for movement, hitscan and line-of-sight.
- Added the first near-realistic WWII industrial polish increment: tuned Siltworks/skirmish lighting and fog, added readable class role markers, added separate Weapons/Foley/Objective/UI audio buses with persisted volume controls, and added an F3 presentation debug overlay for FPS/frame time.
- Added the first ET-inspired overhaul foundation: Siltworks now loads through a map definition and registry, objective points and spawn slots are map data, and the selected map ID replicates to clients without changing the existing objective behavior.
- Added the original Frontline limbo/match-flow increment: team and class selection, class descriptions, mission/objective state, live roster counts and server-validated Deploy requests. Escape/F10, Resume, Leave match, settings/rebinding and Quit remain available.
- Set Siltworks in fictional Western Europe in 1944. Added Breakwater Section on the Allied side and Ironbank Detachment on the Axis side, with five original character models and names per faction.
- Added client prediction, server reconciliation and remote-player interpolation.
- Added desktop connection menu, persistent settings and Linux client/server build presets.
- Added Support resupply and Scout team-only sighting abilities.
- Renamed the project to Frontline after Phase 0 approval.
- Created the Godot project skeleton.
- Selected and documented Godot 4.8.
- Added an empty `Node3D` test scene.
- Added initial architecture and project documentation.

## Verification

Godot 4.8 was run from `tools/godot/Godot_v4.8-stable_linux.x86_64`. The map-definition, presentation polish, animation, menu, player/map collision, objective, class, textured map-presentation and two-client network smoke tests pass. The editor import check completes; the runtime reports environment-level missing `libfontconfig.so.1` and stale audio `.import` reimport messages. The Sound generator rejected the new objective-cue request before creating a clip, so no new audio asset was added. PowerShell is unavailable in this environment, so the Windows map-package command was not tested here. A graphical desktop review is still required for final realism, audio mix and performance judgement.

## Next action

Review the limbo/match-flow screen in a graphical match: team/class selection, mission readability, roster counts, Deploy, Escape/F10, settings, disconnect and Quit. A true spectator state and the second objective map remain deliberately deferred until this increment is approved. Windows package creation remains an owner-side verification item.
