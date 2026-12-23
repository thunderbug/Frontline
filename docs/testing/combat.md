# Combat playtest

Start a dedicated server and two graphical clients on a loopback or trusted LAN connection. Both clients need the same Frontline revision. Run these from the project directory.

```sh
godot --headless --path . --import
godot --headless --path . res://scenes/networking/network_session.tscn -- --server
godot --path . res://scenes/networking/network_session.tscn -- --client
```

By default the server binds to loopback UDP port 24580. On a LAN, provide the server's own LAN address as `--bind=ADDRESS` and give clients `--host=ADDRESS`.

- Join the same server with two clients. The clients spawn at opposite ends of the arena. Tide is teal and Ember is orange.
- Aim with the mouse. Hold the left mouse button to fire, press **R** to reload, and select the Ridge Rifle or Relay SMG with **1** or **2**. Release **Q** or **E** and let the view centre before firing.
- Aim through the centre of an opposing capsule. Check that the reticle briefly turns orange on a confirmed hit, magazine count drops, health changes, and a kill adds one to the team tally.
- Play another round behind solid cover and check that blocked shots use ammunition without damaging the target.
- Confirm that death stops movement and shots, a wave respawns the player, and the next life starts with full health and ammunition.

Run the dedicated-server integration test using the Godot 4.8 binary.

```sh
GODOT_COMMAND="$PWD/tools/godot/Godot_v4.8-stable_linux.x86_64" \
  FRONTLINE_TEST_CLIENT=combat_check_client bash tests/integration/network_check.sh
```

The skirmish uses a running team score and shared respawn timer. The server checks standing or crouching player hitboxes at an earlier snapshot tick, limited by observed round-trip time and a 150 ms cap. Prototype hitboxes are boxes surrounding the player capsule, and only static level geometry blocks that historical ray. The shot originates from the current authoritative eye position. Lag compensation under artificial delay and the graphical HUD need separate playtests.
