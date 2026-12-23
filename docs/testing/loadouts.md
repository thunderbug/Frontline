# Expanded loadouts

Tide and Ember use the same weapon rules. Choose your role at spawn and use the following default bindings. The settings menu can rebind them.

| Key | Equipment | Available to |
|---|---|---|
| 1 | Ridge Rifle | Soldier |
| 2 | Relay SMG | All roles |
| Z | Jetty Sidearm | All roles |
| X | Breaker Support Gun | Soldier |
| X | Spindle Carbine | Engineer |
| X | Surveyor Rifle | Scout |
| V | Echo Pulse | All roles |

The Breaker trades a larger magazine for a longer reload. The Spindle offers a slower alternative to the SMG while the Engineer retains the usual objective controls. The Surveyor rewards deliberate shots and the Scout retains the usual sighting controls. Medic and Support have no specialist selection.

Echo Pulse provides one short-range impact pulse per life. Nearby opponents take reduced damage with distance and solid cover blocks the pulse. Reloading and resupply do not replenish it.

Run `godot --headless --path . --script res://tests/integration/loadout_check.gd` from the project root after import for a loadout and pulse regression. For a graphical check, start a local skirmish server with `tools/run_server.sh --mode=skirmish` and connect from the menu on a desktop. Try each role near spawn, select its equipment and confirm its ammunition on the HUD. Use a matching client and server revision because combat snapshots include ammunition for the expanded catalog.
