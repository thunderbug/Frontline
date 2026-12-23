# Phase 4 — Classes and teamwork

## Status

Awaiting owner review.

## What was built

- Soldier, Medic and Engineer class Resources.
- Soldier-only Ridge Rifle loadout restriction.
- Medic health-pack deployment, allied pickup and revive interaction.
- Engineer staged build, repair, arm and defuse interaction at the practice station.
- Class selection near a player's spawn or queued for the next respawn wave.
- Server-side range, line-of-sight, team, life-state and cooldown validation.
- HUD class and ability status integration.

## How to test

Run the headless server and connect two clients using the Phase 2 commands. Select class keys 5, 6 or 7 near spawn. Medic uses F to deploy a pack and G to revive. Engineer holds F at the central station to build, repair or arm, while the opposing team can defuse. Soldier receives the heavy rifle loadout.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot 4.8 import and class registration | PASS | Class scripts and Resources imported successfully. |
| Server authority review | PASS | Abilities validate team, range, line of sight, life state and cooldown. |
| Medic and Engineer headless interactions | PASS | Three-client loopback test covered role selection, packs, revive, construction, repair, arming and defusal. |
| Graphical class feel | OWNER REVIEW | Requires interactive two-team playtest. |
| 12-player class balance | NOT TESTED | Balance is deferred to Phase 6. |

## Known problems

The Engineer station is a prototype interaction point for the later objective map. It resets after its fuse timer and does not yet damage players or decide a round. Prediction and interpolation remain deferred from networking.

## What was not tested

Interactive class feel, revive timing under network impairment and class balance were not tested.

## Git commits

- `a8babe8 feat: add authoritative soldier medic and engineer classes`
- `9ed0226 test: verify class abilities over loopback UDP`

## Models and tools used

- GPT-5.6 Luna coordinated integration and documentation.
- GPT-6.2 Sol implemented the class systems.
- GPT-6.3 Astra reviewed authority and interaction safeguards.

## Proposed next step

Perform the class playtest, then begin Phase 5 with the original bridge-building and demolition objective map.

## Owner approval

Awaiting approval.
