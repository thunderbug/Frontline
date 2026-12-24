# Phase 7 — Near-realistic environment materials

## Status

Owner review

## What was built

- Added four CC0 1K PBR material sets for concrete, factory brick, brick wall and worn metal plates.
- Connected triplanar albedo, OpenGL normal, roughness and metalness maps to client-side presentation meshes in both map environments.
- Enabled normal-map import flags and mipmaps for the new surface textures to reduce distance shimmer and preserve correct normal interpretation.
- Kept the broad-desktop GL Compatibility target and left headless collision geometry and objective networking unchanged.
- Recorded source pages, creators, licences, download resolution, project paths and MD5 checksums in `ASSETS.md`.

## How to test

1. Launch the dedicated server and a graphical client using the normal Frontline scripts.
2. Enter Siltworks and inspect concrete banks, brick structures, metal bridge parts, timber cover and the relay bunker at normal gameplay distance.
3. Run the skirmish arena and verify the same PBR material language appears there.
4. Check for texture scale, repetition, normal-map direction, objective readability and frame time at 1080p.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot 4.8 editor/import check | PASS | New JPG assets imported successfully. |
| Siltworks objective regression | PASS | Both winners, partial construction, defuse and reset. |
| Class integration regression | PASS | Existing abilities remain functional. |
| Textured map presentation smoke test | PASS | Siltworks state transitions and skirmish PBR material assignment. |
| Two-client network smoke test | PASS | Movement and disconnect handling. |
| Windows map package build | NOT TESTED | PowerShell is unavailable in this environment. |
| Graphical owner review | OWNER REVIEW | Requires a desktop display and target hardware. |

## Known problems

- Materials are 1K JPGs chosen for the broad-desktop target; hero surfaces may need 2K revisions after owner review.
- Procedural geometry remains in place; this step improves material realism rather than replacing every structure with bespoke meshes.
- The runtime still reports the environment-level missing `libfontconfig.so.1` warning and stale audio import warnings.

## Important decisions

Only CC0/public-domain assets were used. Poly Haven materials were downloaded from official asset pages; Metal Plates 001 was downloaded from the official ambientCG page. No attribution-restricted assets were introduced.

## Files and documentation

Material files are under `resources/art/maps/`. Presentation integration is in `scripts/networking/network_arena.gd` and `scripts/networking/siltworks_arena.gd`. The material source ledger is in `ASSETS.md`; the focused regression is `tests/integration/map_presentation_check.gd`.

## Git commits

- `14d949d feat: add CC0 near-realistic map materials`

## Models and tools used

Primary Codex agent implemented the material integration. A `gpt-6.1-terra` research agent verified CC0 sources and recommended the material shortlist. Godot 4.8 was run from the pinned local executable.

## Proposed next step

Owner reviews the maps on a graphical desktop at 1080p, then decide whether to promote hero materials to 2K or proceed to original high-detail props and structures.

## Owner approval

Awaiting approval before beginning another phase.
