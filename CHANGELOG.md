# Changelog

## Unreleased

- Added an original Frontline limbo/match-flow screen with team and class selection, class descriptions, mission/objective state, live roster counts and server-validated Deploy requests. Escape/F10, Resume, Leave match, settings/rebinding and Quit remain available; spectator state is intentionally deferred.

- Added the first near-realistic WWII industrial polish pass: tuned environment lighting/fog, added class role markers, separated weapon/foley/objective/UI audio buses with persisted controls, and added an F3 FPS/frame-time presentation overlay.

- Added the ET-inspired map foundation: map definitions and a registry now provide Siltworks metadata, spawn slots, objective points and selected-map replication without changing the existing round rules.

- Added server-authoritative player collision, pass-through dead bodies and solid collision for substantial bridge and relay props. Client replicas remain non-blocking while predicted movement still collides with map geometry.

- Upgraded the Siltworks and skirmish environments with original industrial geometry, materials, lighting, cover dressing and objective presentation. Bridge construction now reveals staged deck sections while progress advances; the relay shows its planted charge and alarm state.

- Gave Breakwater and Ironbank separate infantry models, uniforms and first-person arms.
- Added positional gunfire, footsteps and reload sounds, seven reload profiles and an optional per-weapon hand capture importer.

- Added skinned WWII infantry, first-person hands, 2K materials, Siltworks shadows and motion capture blended with the weapon and foot placement animations. See ASSETS.md for sources.

- Added reusable 3D meshes, 1024 × 1024 surface maps, jointed walking and crouching, recoil, moving actions and staged reloads in both player views.

- Added Windows and Linux bot server launchers with 11 bots by default.
- Reshaped characters, hands and weapons with contoured meshes, cloth and wood textures, and metal fittings.

- Remote characters now carry distinct models for all seven weapons and hide them when downed.

- Introduced the 1944 Siltworks setting, two original WWII faction rosters and their first in-match character models.

- Added dedicated headless ENet networking with authoritative movement, client join/leave handling and loopback integration tests.
- Added server-authoritative rifle and SMG combat, reloads, damage, deaths, scores and respawn waves.
- Added Soldier, Medic and Engineer Resources and authoritative class abilities.
- Added Siltworks objective map, round flow, load telemetry and balance test tooling.
- Added the initial Frontline faction palette and HUD presentation pass.
- Added client prediction, reconciliation, remote interpolation and release server scripts.
- Added desktop connection menu, persistent settings, Linux release presets, Support resupply and Scout team sightings.
- Added server-owned headless bots with configurable population and shared authoritative movement/combat simulation.
- Added INI-style server configuration with hostname, bind address, port, bots, telemetry and map rotation settings.
- Added the Phase 1 first-person movement prototype and greybox test course.
- Renamed the project to Frontline.
- Created the Phase 0 Godot project foundation.
