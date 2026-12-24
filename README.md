# Frontline

An original, class-based WWII objective FPS built with Godot 4. In the first operation, Breakwater Section and Ironbank Detachment fight over Siltworks, a fictional Western European waterfront in 1944. [Siltworks playtest guide](docs/testing/siltworks.md)

## Run

For a local match on Windows, double-click **tools/run_bot_server.bat**, then **tools/run_client.bat**. Keep the server window open while playing. The default is 11 bots and one human slot. To leave more room for friends, run `tools\run_bot_server.bat --bots=6` from the project directory. On Linux use `bash tools/run_bot_server.sh --bots=6`. Both launchers use the existing server options and bind to localhost by default.

Open this directory in Godot 4.8 and run the project to open the Frontline menu. Start the server with `tools/run_server.sh`. The client defaults to the loopback address `127.0.0.1` and UDP port `24580`.

Godot 4.8 is the selected engine version. A local executable is installed under `tools/godot/` in this workspace. Set `GODOT_COMMAND` to select another copy for the launch and export scripts.

Open `scenes/testing/movement_course.tscn` directly for offline movement practice. See the [release guide](docs/RELEASE.md) for Linux builds and the [server guide](docs/SERVER.md) for hosting.

## Project documents

- `../AGENTS.md` contains the complete development instructions.
- `ARCHITECTURE.md` describes the initial technical plan.
- `ASSETS.md` records asset licensing.
- `DEVELOPMENT.md` records current session state.
- `ROADMAP.md` tracks approved phases.
