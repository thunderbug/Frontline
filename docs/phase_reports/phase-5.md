# Phase 5 — First objective map

## Status

Technically verified. Owner map-flow review remains recommended.

## What was built

Siltworks is an original greybox map with Tide attackers, Ember defenders, separate spawn screens, outer crossings, a buildable bridge, a relay target, planting, defusing, round timers, warm-up, respawn waves, HUD state, win/loss paths and restart handling.

## Test results

The headless objective regression passed both Tide and Ember victories, bridge construction, target arming, defusing and round restart. A separate-process late-join run passed with clean disconnects.

## Known problems

The map is still greybox and requires a human flow and readability review.

## Git commits

- `e1f5726 feat: add Siltworks objective map and round flow`
- `207bfb2 test: cover Siltworks round outcomes and restart`
