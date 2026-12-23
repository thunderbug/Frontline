# Frontline

An original, class-based, team objective FPS built with Godot 4.

## Phase 1 status

The first-person movement prototype and original greybox test course are implemented. Godot 4.8 is the selected engine version, based on the official Godot stable archive checked on 23 December 2026. Godot is not currently installed in this environment, so local engine execution is blocked until it is installed.

## Run

Open this directory in Godot 4.8 and run the project. The default scene is `scenes/testing/empty.tscn`, an empty `Node3D` startup scene.

The planned headless startup check is:

```sh
godot --headless --path . --editor --quit
```

## Project documents

- `../AGENTS.md` contains the complete development instructions.
- `ARCHITECTURE.md` describes the initial technical plan.
- `ASSETS.md` records asset licensing.
- `DEVELOPMENT.md` records current session state.
- `ROADMAP.md` tracks approved phases.
