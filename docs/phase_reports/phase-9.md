# Phase 9 — Expansion first increment

## Status

First expansion increment complete. Further expansion remains open.

## What was built

- Support class with two per-life teammate ammunition resupply charges, reserve caps and enemy exclusion.
- Scout class with server-validated narrow-aim sightings, world occlusion, four-second expiry and team-only delivery.
- Expanded telemetry role counters and combat snapshots for five roles.
- Regression coverage for Support charges, reserve limits, Scout occlusion, team privacy, expiry and telemetry.

## Test results

The three-client headless class regression and Siltworks objective regression passed. Graphical sighting marker appearance and balance remain owner review items.

## Known problems

Air strikes, progression, additional maps and final class art remain deferred. Support and Scout currently use the SMG and require matching client/server builds.

## Git commits

- `e164685 feat: add Support resupply and Scout team sightings`

## Proposed next step

Playtest the release menu and new classes, then decide whether to add air strikes or focus on final art, audio and distribution testing.
