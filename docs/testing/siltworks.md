# Siltworks objective playtest

Start a Godot 4.8 server from the project root.

```sh
godot --headless --path . res://scenes/networking/network_session.tscn -- --server
```

Each player launches a graphical client. Use the server's IP address in place of `127.0.0.1` for a remote connection and pass `--bind=<server-ip>` to the server if it should accept remote clients. The default port is 24580 UDP.

```sh
godot --path . res://scenes/networking/network_session.tscn -- --client --host=127.0.0.1
```

1. Leave a player on each team to start warm-up. Press 8 for Tide or 9 for Ember between rounds. Each team has six slots.
2. Press 7 for Engineer near spawn. There's a central bridge control on the Tide bank and two outer crossings that stay open from the start.
3. As a Tide Engineer, face the bridge control and hold F. Once built, the bridge opens a direct route and unlocks the relay core. Teammates can cover the Engineer during construction.
4. On the Ember bank, face the relay core from the channel side and hold F to arm it. An Ember Engineer can hold F at the same control to defuse it. The HUD shows the objective and match clocks.
5. Tide wins if the relay is destroyed before the round clock expires. Ember wins when the clock expires, including if the fuse is still running. Check that the next round starts with the bridge closed and scores cleared.

Run the headless objective regression with `godot --headless --path . --script res://tests/integration/objective_check.gd`. The test uses loopback UDP and shortened round timers.

Use `--mode=skirmish` on the server to run the original practice arena and class station.
