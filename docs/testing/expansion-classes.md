# Support and Scout playtest

Start a dedicated server and join with three clients. Keep Support and Scout on the same team and put a third player on the other team. Siltworks class abilities become available once the active round begins. To test without a match timer, start the server with `tools/run_server.sh --mode=skirmish`.

| Default key | Class | Ability |
|---|---|---|
| 3 | Support | Face a nearby teammate and press F to replenish their equipped weapon's reserve |
| 4 | Scout | Aim at a visible opponent and press F to share the last observed position |

Change classes near your spawn or queue a change for the next respawn wave. The settings menu can rebind either class key and the ability key. Both classes use the Relay SMG.

1. Fire and reload as the teammate to spend reserve ammunition. Have Support resupply them and check that reserve increases up to the normal starting limit. The current magazine stays the same. Support has two successful resupplies per life by default.
2. Aim Scout at a visible opponent and activate the ability. Both allies should see a gold **Last sighting** marker at the position where the opponent was seen. The marker should remain at that position as the opponent moves and disappear after four seconds by default. The other team should see no marker.
3. Use a wall to break line of sight and try both abilities again. A wall should block the interaction.

With Godot 4.8 and loopback UDP available, run the three-client headless regression from the project directory.

```sh
godot --headless --path . --script res://tests/integration/classes_check.gd
```

Gameplay values live in `resources/classes/support.tres` and `resources/classes/scout.tres`. Use matching client and server builds because combat snapshots include Support's remaining charge state and team-specific sightings.
