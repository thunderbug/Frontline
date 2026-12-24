# Siltworks objective playtest

The fictional Siltworks operation takes place in Western Europe in 1944. Breakwater Section fights on the Allied side and Ironbank Detachment on the Axis side.

Start a Godot 4.8 server from the project root.

```sh
godot --headless --path . res://scenes/networking/network_session.tscn -- --server
```

Each player launches a graphical client. Use the server's IP address in place of `127.0.0.1` for a remote connection and pass `--bind=<server-ip>` to the server if it should accept remote clients. The default port is 24580 UDP.

```sh
godot --path . res://scenes/networking/network_session.tscn -- --client --host=127.0.0.1
```

1. Leave a player on each team to start warm-up. Press 8 for Breakwater or 9 for Ironbank between rounds. Each team has six slots.
2. Press 7 for Engineer near spawn. There's a central bridge control on the Breakwater bank and two outer crossings that stay open from the start. The bridge frame fills in section by section as construction progresses, but its collision stays closed until the build completes.
3. As a Breakwater Engineer, face the bridge control and hold F. Once built, the bridge opens a direct route and unlocks the relay core. Teammates can cover the Engineer during construction.
4. On the Ironbank bank, face the relay core from the channel side and hold F to arm it. The relay console shows the planted charge and alarm state. An Ironbank Engineer can hold F at the same control to defuse it. The HUD shows the objective and match clocks.
5. Breakwater wins if the relay is destroyed before the round clock expires. Ironbank wins when the clock expires, including if the fuse is still running. Check that the next round starts with the bridge closed and scores cleared.
6. With a second client, cycle through classes 3–7 at spawn. Watch for a class-specific silhouette and gear on the other client. Confirm that the HUD displays the character name for the selected class and squad.

Run the headless objective regression with `godot --headless --path . --script res://tests/integration/objective_check.gd`. The test uses loopback UDP and shortened round timers.

Use `--mode=skirmish` on the server to run the original practice arena and class station.
