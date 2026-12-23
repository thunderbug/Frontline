# Siltworks playtesting and balance

## Headless load test

Import the project with Godot 4.8 before the first run. Run each load separately to compare its server sample with the other player count.

```sh
godot --headless --path . --import
bash tests/integration/load_check.sh 6
bash tests/integration/load_check.sh 12
```

Set `GODOT_COMMAND` to the installed Godot executable when `godot` is absent from PATH. The test uses loopback UDP port 24635 by default. Override it with `FRONTLINE_TEST_PORT` when needed.

The test starts a dedicated server and a separate process for each client. Clients send movement, class and combat inputs, check that their commands are acknowledged, and observe a full roster, a defender timeout win and the start of the next round. The script checks disconnect cleanup, process exits, telemetry and engine errors. It keeps logs in the temporary directory printed on exit.

The test uses short clocks and scripted movement over loopback. The [objective regression](siltworks.md) covers bridge, arming, defusal and attacker victory. Human sessions are required to assess route choice, firefights, teamwork and enjoyment.

The initial Godot 4.8 runs passed at six and twelve clients. These samples come from a five-second window during active round one with all clients connected. Both runs reported 60 physics ticks per second and zero session callbacks over the 16.7 ms physics budget.

| Clients | Mean session callback | Maximum in sample | ENet send | ENet receive |
|---|---:|---:|---:|---:|
| 6 | 0.91 ms | 4.61 ms | 147 kB/s | 181 kB/s |
| 12 | 1.70 ms | 3.43 ms | 543 kB/s | 362 kB/s |

These are workspace measurements. The two test runs overlapped for part of their duration. Every client observed movement and the timeout result, and neither test recorded a kill or completed objective work.

## Human sessions

Follow the [Siltworks playtest guide](siltworks.md) and add `--telemetry` to the server command. Run at least one pair of rounds with six players and another with twelve when enough players are available. Swap players between Breakwater and Ironbank between rounds. Keep the same settings throughout each pair.

Capture the commit, player count, rule values, round winners, bridge and relay timings, and what stopped each failed attack. Record the route and class each player used, spawn pressure, confusing callouts, visible movement corrections, weapon feel and useful class actions. For bugs, capture the round time and steps to reproduce alongside the server log.

## Compare results

Server output with the `FRONTLINE_TELEMETRY` prefix contains JSON records. Objective records include state transitions and, on round end, the winner, elapsed active seconds, team population, class counts and kills. Team arrays are ordered Breakwater then Ironbank. Class counts are ordered Soldier, Medic, Engineer, Support and Scout and describe the roster at the end of the round.

Each five-second server window includes observed tick rate, average and maximum session callback times, ticks where that callback exceeded the physics budget, ENet send and receive bytes per second, and the player count at the end of the window. Session callback time covers game rules and snapshot preparation. It excludes physics engine work and ENet polling outside the callback. ENet byte counts exclude IP headers. Compare measurements on the same host and note whether clients were also running on it.

## Tune a playtest

Duplicate `resources/match/siltworks.tres`, change one objective timing at a time and pass the new resource to the dedicated server. The server applies the resource at startup and sends current clocks and work totals to clients.

```sh
godot --headless --path . res://scenes/networking/network_session.tscn \
  -- --server --telemetry --objective-rules=res://resources/match/siltworks-playtest.tres
```

Weapon and class tuning already lives under `resources/weapons/` and `resources/classes/`. Respawn timing is in `resources/match/skirmish.tres`, shared by skirmish and Siltworks. Keep the existing defaults as a baseline until comparable human rounds identify a change to test.
