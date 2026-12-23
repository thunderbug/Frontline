# Build and install Frontline

The initial release build targets Linux x86_64. Download [Godot 4.8 standard and its matching export templates](https://godotengine.org/download/archive/4.8-stable/). Use **Editor → Manage Export Templates → Install from File** for the downloaded template archive.

Windows launch scripts are included as `tools\run_server.bat`, `tools\run_client.bat` and `tests\integration\release_smoke.bat`. Set `GODOT_COMMAND` to a Godot 4.8 Windows executable when it is not at `tools\godot\Godot_v4.8-stable_win64.exe`.

From the repository root, run `tools/build_linux.sh`. Set `GODOT_COMMAND` to the Godot executable path if needed. The Linux client and Linux dedicated server binaries are written under `exports/linux-client/` and `exports/linux-server/`. Both contain their own project data.

## Play

1. Copy the client executable to a Linux x86_64 desktop.
2. Make it executable with `chmod +x Frontline.x86_64` and launch it.
3. Enter the server address and UDP port, then select **Join server**.
4. Open the match menu with **F10** to resume, leave or apply settings. The menu supports keyboard navigation with Tab, arrow keys and Enter. Press Escape to cancel key capture.
5. Match controls and objectives are listed in the [Siltworks playtest guide](testing/siltworks.md).

## Host

Copy the server executable to the headless Linux machine and make it executable. Run it with the address you intend to serve.

```sh
./FrontlineServer.x86_64 -- --server --bind=0.0.0.0 --port=24580
```

See the [server guide](SERVER.md) for a source checkout, loopback and troubleshooting. Use matching builds on the client and server. The server export starts headless and retains shared project resources.

## Check before distribution

Run `tests/integration/release_smoke.sh` from the source checkout. Connect with the exported client on a desktop and finish a round with a second player before marking the build ready. Include the [Godot copyright and license notices](https://godotengine.org/license/) with any distributed binaries.

On Windows, run `tests\integration\release_smoke.bat` from Command Prompt or PowerShell.

Settings are stored in `user://client.cfg` and include the last server address, mouse sensitivity, master volume, fullscreen and key bindings. Reset bindings in the menu and choose **Apply settings** to restore input defaults.
