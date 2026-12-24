# Frontline server bots

The dedicated server can add server-owned bots to fill a match while testing or waiting for players.

Start four bots in a headless skirmish server:

```sh
tools/run_server.sh --mode=skirmish --bots=4
```

Bots use negative internal IDs, are created only by the server and never receive client authority. They use the same validated movement, weapon, damage and respawn systems as human players. Their current behaviour is intentionally simple. They patrol when no enemy is nearby, move toward the nearest opposing player and fire at short to medium range.

The `--bots` value is clamped to the 12-player server capacity. Human connections continue to use positive ENet peer IDs. Bots are included in snapshots and become visible to clients when they join.

Windows users can run:

```bat
tools\run_server.bat --mode=skirmish --bots=4
```

Bot aim and tactics are prototype quality and require balance and gameplay review.
