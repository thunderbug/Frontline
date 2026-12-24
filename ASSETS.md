# Frontline assets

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

The detailed Siltworks waterfront and skirmish-yard presentation pass is original Frontline work created in GDScript with Godot primitive meshes and `StandardMaterial3D` colours. It contains no external map geometry, textures, sounds or trademarks. The construction frame, dock dressing, relay console, warning markings and lighting setup are generated at runtime by `scripts/networking/network_arena.gd` and `scripts/networking/siltworks_arena.gd`.
