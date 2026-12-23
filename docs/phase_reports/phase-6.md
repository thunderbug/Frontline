# Phase 6 — Playtesting and balance

## Status

Technically verified. Human balance approval remains open.

## What was built

Added optional server telemetry, selectable objective timing profiles and repeatable 6-client and 12-client headless load checks.

## Test results

Both load levels sustained 60 ticks per second in the measured active windows with no session callback over the 16.7 ms budget. Siltworks objective and class regressions also passed after the load tooling changes.

## Known problems

The load runs did not simulate human combat or complete objectives. Human sessions are still required for weapon, class, spawn and objective balance.

## Git commits

- `0a98db3 feat: add playtest telemetry and client load checks`
