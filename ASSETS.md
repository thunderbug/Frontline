# Assets

No third-party assets are used. The project uses Godot-native scene data, original procedural greybox geometry, original palette values and code-authored HUD presentation. No external licence or attribution entries are currently required.

The Breakwater and Ironbank rosters, uniform palettes and character geometry are original Frontline assets. See `resources/factions/` and `scripts/art/faction_character.gd` for their source.

The original mesh and texture resources in `resources/art/*.res` are generated offline with Godot 4.8. Run `godot --headless --path . --script res://tools/bake_models.gd` after editing their source. All dimensions in the loft profiles are millimetres. The client shares 1024 × 1024 wool, walnut, hide and steel maps and derives mipmapped normal maps from their height values. The character joints and weapon actions are animated in code using movement and combat snapshots.
