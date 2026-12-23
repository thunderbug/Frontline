# Movement playtest

Open the project in Godot 4.8 and run `scenes/testing/movement_course.tscn`. The top-left readout shows speed, stamina, stance and floor contact. Press Escape to release the mouse. Left-click in the window to resume.

| Input | Action |
|---|---|
| W, A, S, D | Run and strafe |
| Mouse | Look |
| Shift + forward | Sprint while grounded and standing |
| Space | Jump from the ground while standing |
| Ctrl | Crouch while held |
| Q / E | Lean left / right while held |

1. Run and sprint along the marked lane on the left. Expect sharp acceleration and stopping. Hold sprint until stamina runs out, then release Shift. Expect recovery after a short delay and a fresh sprint when Shift is held again.
2. Climb the teal stairs and green ramp ahead. Expect smooth travel up and down. Jump onto the staggered violet boxes across the course and try changing direction in midair.
3. Walk towards the amber tunnel left of the stairs. Expect the roof to stop a standing player. Hold Ctrl to enter, release it under the roof, and walk out. Expect to stay crouched until the body clears the ceiling.
4. Walk next to a solid wall and lean towards it. Expect the camera shift and tilt to be limited. Repeat by the violet corner. Report any view through a wall or sudden motion that feels wrong.
5. Walk through the doorway and try the narrow passage beyond it. Run the same flat route at two rendering frame limits and compare controls and elapsed time.

Run the automated physics regression from the project root using the Godot 4.8 executable.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/integration/movement_check.gd
```

Editable movement defaults live in `resources/movement/default_movement.tres`. The course uses a sloped collider beneath the stair meshes to test continuous climbing. Separate physics settings for steps on arbitrary geometry can be evaluated when designing the first map.
