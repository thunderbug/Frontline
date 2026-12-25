# Frontline assets

## Permission requirements for adaptations

Frontline may use a remake or adaptation of an existing map or asset only when the project has documented permission or a licence that explicitly covers modification, redistribution and the intended commercial use. Each such entry must record the source URL, creator, licence or permission evidence, attribution requirements, modifications, and project path. A file being downloadable is not evidence of redistribution rights. Enemy Territory or ET: Legacy source code, protected trademarks, and unlicensed commercial assets remain excluded.

## Infantry and first-person arms

[Mint's World War II Soldier](https://mint.gg/free-3d-models/world-war-ii-soldier) is a CC0 static GLB. Breakwater uses this body and face, an olive uniform and a netted helmet. The rigging tool separates the arms from the jacket, assigns fourteen joint weights, extracts both first-person hands and saves the 2048 x 2048 color and normal maps. The generated files are in `resources/art/` under `infantry.res`, `arm0.res`, `arm1.res` and `uniform*.jpg`.

To rebuild from the original GLB, run `godot --headless --path . --script res://tools/rig_infantry.gd -- path/to/soldier.glb` in Godot 4.8, then reimport the textures. Ironbank uses a separate CC0 [Mint World War I Soldier](https://mint.gg/free-3d-models/world-war-i-soldier) adapted to a WWII-inspired field-grey uniform. The baker removes the original helmet, adjusts the arm pose and masks the equipment. Frontline adds a flared steel helmet, leather straps, dark boots and pouches. The uniform is a fictional adaptation. To regenerate the separate body, hands and maps with the `iron_` prefix, append `--iron` after the second model's GLB path.

## Motion capture

Sam Lazarus performed the motions in Rokoko's [walk and run cycles](https://www.rokoko.com/resources/rokoko-mocap-16-free-walk-and-run-cycle-animations) and [gun animations](https://www.rokoko.com/resources/rokoko-mocap-11-free-gun-animations). Rokoko permits use in games including commercial projects. The raw packs are not included. The retargeted curves in `scripts/art/capture.gd` use the following samples, indexed from zero at 30 Hz using Godot FBXDocument and AnimationPlayer.

- `02-walkforward.fbx`, frames 153-188. The feet use hip-relative travel, ankle clearance and toe direction. The pelvis uses lateral movement, vertical displacement and thigh separation. The game removes forward root motion and drives playback from movement speed.
- `RifleFight_mixamo.fbx`, frames 372-410. Detrended trigger-hand motion relative to hips and support-hand motion relative to the trigger hand drive the reload pose and reach. This is an adaptation of a gun-handling performance. The source does not identify a discrete reload. Magazine travel, contact alignment and charging are animated in code.
- The same gun performance, frames 411-415. Detrended trigger-hand movement drives the recoil impulse alongside procedural kick and recovery. The seven weapons share the performance with individual recoil and reload timing. The muzzle flash and mechanical action are procedural.

### Dedicated reload takes

The shipped weapon profiles adapt the shared performance with separate release, seating, charging, travel and roll parameters. To replace a profile's hand motion with a licensed take, run `godot --headless --path . --script res://tools/import_reload.gd -- ridge path/to/take.fbx`. The available names are ridge, relay, sidearm, heavy, carbine, marksman and pulse. The tool writes or replaces `resources/art/reload_<name>.res`. Both cameras pick it up on weapon assembly.

Use one trimmed FBX or GLB animation with a single skeleton in metres, Y up, forward along negative Z, and bone names ending in Hips, LeftHand and RightHand. Start and end at the ready pose. The tool samples hand translations at 60 Hz and removes endpoint drift. Match the grip and align the three normalized timing markers in `scripts/art/weapon_motion.gd` to the take. The server still sets the duration. Arm IK, magazine roll and bolt travel remain procedural.

## Combat sounds

The eight mono WAVs in `resources/audio` are trimmed, normalized effects generated with the Sound plugin for Frontline. Three reports share weapon-specific pitch settings. Steps alternate with gait, and magazine release, seating and charging follow the reload markers. Remote effects use 3D distance attenuation.

## Weapon materials and original assets

The weapon finishes use Poly Haven's CC0 [Fine Grained Wood](https://polyhaven.com/a/fine_grained_wood) and [Metal Plate 02](https://polyhaven.com/a/metal_plate_02) in 2K JPG format. The diffuse, OpenGL normal and roughness textures are in `resources/art/wood_*.jpg` and `resources/art/metal_*.jpg`.

The weapon geometry, Siltworks greybox, HUD, faction rosters and palettes are original Frontline work. Run `godot --headless --path . --script res://tools/bake_models.gd` to rebuild the original mesh profiles and 1024 x 1024 procedural height maps. This does not rebuild the imported infantry or Poly Haven maps.

## Map presentation

The detailed Siltworks waterfront and skirmish-yard presentation pass is original Frontline work created in GDScript with Godot primitive meshes and `StandardMaterial3D` materials. It contains no external map geometry, sounds or trademarks; the CC0 surface textures used by those meshes are listed below. The construction frame, dock dressing, relay console, warning markings and lighting setup are generated at runtime by `scripts/networking/network_arena.gd` and `scripts/networking/siltworks_arena.gd`.

### CC0 PBR map materials

These materials were downloaded on 24 December 2026 from their official source pages. All are used as 1K JPG PBR maps for the broad-desktop 1080p/60 FPS target. Files were renamed for Frontline and are used without source modifications.

| Asset | Creator/source | Licence and URL | Project files | Checksums |
|---|---|---|---|---|
| Factory Brick | Rob Tuytel / Poly Haven | CC0 — https://polyhaven.com/a/factory_brick | `resources/art/maps/map_factory_brick_diff.jpg`, `map_factory_brick_nor_gl.jpg`, `map_factory_brick_rough.jpg` | `bc502c7667ac15f641c57e18bd725cce`, `fba45dbffac876040ceadfcf82207f68`, `a659f07dfcfcd1e6cbda12398020a59e` |
| Concrete | Rob Tuytel / Poly Haven | CC0 — https://polyhaven.com/a/concrete | `resources/art/maps/map_concrete_diff.jpg`, `map_concrete_nor_gl.jpg`, `map_concrete_rough.jpg` | `795b1fbb460fb38d29c5859ff2c4b5d4`, `17d4bd534e153db3ff469fdfc4484355`, `2e491629157a6d2a2c915d2b2753798c` |
| Brick Wall 02 | Dimitrios Savva / Poly Haven | CC0 — https://polyhaven.com/a/brick_wall_02 | `resources/art/maps/map_brick_wall_diff.jpg`, `map_brick_wall_nor_gl.jpg`, `map_brick_wall_rough.jpg` | `d4c28c3edba875937e01d635a470b5c1`, `9fbe3b878365729ddd54c3510f8e6ec6`, `d1a41d2cf18ac9c8562ebac2706dee77` |
| Metal Plates 001 | ambientCG / StruffelProductions | CC0 — https://ambientcg.com/view?id=MetalPlates001 | `resources/art/maps/map_metal_plates_color.jpg`, `map_metal_plates_normal.jpg`, `map_metal_plates_roughness.jpg`, `map_metal_plates_metalness.jpg` | `4bb3ef03733438d28060ca391b3be4c4`, `71335592a752621f53342eb1f541784e`, `2e92ea96e9a8ba757d807708e32482c4`, `bcb56e7e3a9c62d833afc14f29dbd1b0` |

The original page licences permit commercial use and redistribution. Frontline still records the source, licence, download resolution and checksums so the release can be audited or rebuilt.
