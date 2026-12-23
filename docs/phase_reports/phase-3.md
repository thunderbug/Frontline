# Phase 3 — Combat foundation

## Status

Approved by the owner's instruction to continue through the next two phases.

## What was built

- Server-authoritative rifle and SMG weapon Resources.
- Weapon selection, magazine ammunition and reload timing.
- Validated firing requests and shared server cooldowns.
- Damage, deaths, team score and respawn waves.
- Bounded hitbox history and lag-compensated hitscan checks.
- Headless combat integration test.

## Test results

| Test | Result | Notes |
|---|---|---|
| Two-client combat integration | PASS | Damage, kill, score, respawn, SMG selection, magazine use and reload. |
| Simulated network test | PASS | 100 ms RTT, jitter and 1% random packet loss. |
| Moving-target rewind | NOT TESTED | Stationary target coverage only. |

## Known problems

Remote movement still applies authoritative snapshots directly. Client prediction, reconciliation and interpolation remain deferred.

## Git commits

- `c8a1eb4 feat: add authoritative rifle and smg combat`

## Models and tools used

- GPT-5.6 Luna coordinated integration.
- GPT-6.2 Sol implemented combat.
- GPT-6.3 Astra reviewed authority and network impairment tests.

## Proposed next step

Complete Phase 4 Soldier, Medic and Engineer abilities.

## Owner approval

Approved by the owner's request to proceed through the next two phases.
