# Phase 2 — Multiplayer foundation

## Status

Awaiting owner review.

## What was built

- Dedicated headless Godot 4.8 server using ENet.
- Configurable bind address and UDP port.
- Client connections, server-assigned peer identities and disconnect handling.
- Authoritative player spawning, movement simulation and snapshots.
- Server-side input sequencing, redundancy and timeout resynchronisation.
- Separate movement-body and local-view scenes for headless operation.
- Two-client loopback integration and 12-client idle capacity smoke tests.

## How to test

From `project/`, launch the server with `tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . res://scenes/networking/network_session.tscn -- --server --port=24580`. Use `--bind=0.0.0.0` for LAN binding. A client uses `-- --client --host=<server-address> --port=24580`.

Run the integration test with `GODOT_COMMAND="$PWD/tools/godot/Godot_v4.8-stable_linux.x86_64" bash tests/integration/network_check.sh`.

## Test results

| Test | Result | Notes |
|---|---|---|
| Godot 4.8 | PASS | `4.8.stable.official.6b1d9928d`. |
| Movement regression | PASS | Phase 1 regression still passes. |
| Two-client loopback | PASS | Authoritative movement and disconnect removal observed. |
| Twelve-client idle capacity | PASS | All 12 clients joined and left cleanly. |
| Simulated latency and packet loss | NOT TESTED | Impairment proxy is not implemented. |
| Prediction and reconciliation | NOT TESTED | Deferred to the next networking step. |
| Remote interpolation | NOT TESTED | Deferred to the next networking step. |

## Known problems

Clients currently snap to authoritative snapshots. The 12-client test checks connection handling, not active movement performance. Godot also reports a missing `libfontconfig.so.1` warning in this environment.

## What was not tested

Latency, packet loss, jitter, prediction correction, interpolation and active 12-player performance remain untested.

## Important decisions

The server advances movement authoritatively and clients send input requests. Headless sessions use the same network scene while presentation is separated from movement bodies. Prediction and interpolation remain a separate step.

## Git commits

- `23f96d9 feat: run authoritative movement on a dedicated headless server`
- `cc7bf58 fix: defer roster announcements until peer setup`

## Models and tools used

- GPT-5.6 Luna coordinated integration and testing.
- GPT-6.2 Sol implemented the networking foundation.
- GPT-6.3 Astra reviewed authority, headless operation and 12-client capacity.

## Proposed next step

Implement client prediction, server reconciliation and remote interpolation, then test with simulated 100 ms latency and packet loss.

## Owner approval

Awaiting approval.
