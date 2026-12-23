# Class playtest

Start a Godot 4.8 headless server from the project directory.

```sh
godot --headless --path . res://scenes/networking/network_session.tscn -- --server
```

On a desktop machine, start a graphical client. Use the actual server address if it is on another host, and set the server bind address accordingly. The default bind is loopback.

```sh
godot --path . res://scenes/networking/network_session.tscn -- --client --host=127.0.0.1
```

Use three clients to get two teammates and an opponent. The server assigns alternating teams. Use **5** for Soldier, **6** for Medic and **7** for Engineer. A class change takes effect inside your spawn area or at your next respawn wave.

- **Soldier:** Press **1** to equip the Soldier-only Ridge Rifle or **2** to equip the Relay SMG. Switch to Medic or Engineer at spawn, then try **1** again. The SMG stays equipped.
- **Medic:** Tap **F** to drop a pack ahead of you. An injured teammate can walk over it. The Medic who placed it and the opposing team cannot collect it. Each life provides two packs. Face a nearby downed teammate and press **G** before the wave to revive them with partial health and their remaining ammunition.
- **Engineer:** Approach the station in the centre of the arena and face it. Breakwater Engineers hold **F** to build the station, repair its damaged test module and arm the practice charge. Ironbank Engineers hold **F** to defuse it. If the countdown expires, the station returns to its unbuilt state. The HUD shows the station state, work progress and countdown.

The class tuning resources are in `resources/classes/`. The station is a practice fixture in the skirmish arena. It does not award a round win or damage players.

## Headless integration test

The test starts a loopback UDP server and three clients in one Godot process. It positions and injures players on the server to establish fixtures. It drives class abilities using actual client input commands and checks the resulting replicated state.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/integration/classes_check.gd
```

The test defaults to UDP port 24631. Append `-- 24632` to the second command to use another port.
