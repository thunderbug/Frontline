# Server configuration

`server.cfg.example` is an INI-style template. Copy it to `server.cfg` and edit the values:

```ini
[server]
hostname="Frontline Siltworks Server"
bind="0.0.0.0"
port=24580
mode="objective"
bots=4
telemetry=false

[maps]
rotation="siltworks"

[map.siltworks]
name="Siltworks"
version="1.0.0"
rules="res://resources/match/siltworks.tres"
download_url=""
sha256=""
entry_scene="res://scenes/networking/network_session.tscn"
```

Use `--config=<path>` to select a different file. Direct command-line values override the file. The server validates the bind address, port, mode, bot count and map package metadata before opening its UDP socket.
