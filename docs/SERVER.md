# Frontline dedicated server

Frontline's server is headless and authoritative. It owns movement, combat, classes, objectives, match timers and round outcomes.

For offline testing, add server-owned bots with `--bots=N`. See [BOTS.md](BOTS.md) for details.

Servers can advertise a verified downloadable map package. See [MAPS.md](MAPS.md).

The repository includes `tests/integration/release_smoke.sh`, which runs the import, movement, prediction, class and objective checks in sequence.

## Start a server

From the project directory:

```sh
tools/run_server.sh --bind=0.0.0.0 --port=24580
```

For persistent settings, copy `server.cfg.example` to `server.cfg` and run `tools/run_server.sh --config=res://server.cfg`. The file controls the hostname, bind address, port, mode, bots, telemetry and map rotation. Explicit command-line options override file values. The current production geometry is Siltworks, so additional rotation entries must have matching server-side objective scenes before they can be used in a live rotation.

The default bind address is `127.0.0.1`. Open UDP port `24580` on the host firewall when accepting remote clients.

## Connect a client

```sh
FRONTLINE_HOST=127.0.0.1 tools/run_client.sh --port=24580
```

Clients and server must use matching builds because movement snapshot fields are versioned together.

The default desktop menu provides the same direct connection flow with address and port fields. See the [release guide](RELEASE.md) for building and running the dedicated server executable.

If clients time out, check the bind address on the server, the destination address on the client and the host's UDP port rule. Loopback accepts connections from the server machine. To serve other machines, use the machine's LAN address as the bind address or bind all IPv4 interfaces with `--bind=0.0.0.0`.

## Verification

Run the release smoke suite with:

```sh
tests/integration/release_smoke.sh
```

Use `GODOT_COMMAND` to select another Godot 4.8 executable. The suite does not replace a graphical playtest or a real-network deployment test.
