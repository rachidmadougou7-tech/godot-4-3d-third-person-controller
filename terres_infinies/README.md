# Terres Infinies 3D — First playable slice

This folder contains the isolated Godot exploration prototype.

## Open the project

Open the repository root in Godot 4.7. The root `project.godot` points to `terres_infinies/main.tscn` on this branch.

## Current prototype contents

- Procedurally assembled natural showcase region.
- Walkable forest clearing, ridge stones, low-poly forest, lake basin, ancient stone gateway and climb test wall.
- Selected inherited vegetation scenes where available.
- Third-person explorer controller with a temporary placeholder body.
- Ground movement, running, jump anticipation, gravity, air steering and controlled freefall.
- Basic climb interaction near the test cliff.
- Surface swimming, dive movement and underwater state feedback.
- Boujie ocean shader, lake and river surfaces, a waterfall effect, underwater vegetation, rocks, ruins and fish prototypes.
- Biome water-distribution planner with deterministic seeded plans and region profiles. It is currently exercised by a smoke test; it is not yet connected to a production-scale streamed terrain generator.
- Mobile virtual joystick, hold-to-run/jump/dive/climb actions and drag-to-orbit camera.
- Status HUD showing the current movement state.
- Web-friendly Compatibility renderer configuration.

## Controls

Desktop:
- WASD: move
- Shift: run
- Space: jump / swim upward
- Ctrl: dive
- E: hold to climb near the cliff
- Right mouse drag: orbit camera

Touch:
- Drag the left virtual joystick to move in any direction.
- Hold SPRINT to run.
- Hold SAUT to jump or rise while swimming.
- Hold PLONGÉE to dive.
- Hold GRIMPER near the climb test wall.
- Drag the open right side of the screen to rotate the camera.

## Important limitations

This is an engineering prototype, not the final high-fidelity game. The explorer is a simple placeholder mannequin; a production character, rig, wardrobe, animation set and character-selection lobby have not yet been integrated. The world remains a small showcase region, not a seamless open world. The biome water planner is not yet driving real terrain generation. Swimming, diving, climbing, touch controls, camera behavior, sound, combat, progression, map, inventory and loading experience still require implementation and device testing.

The inherited fork's art assets are CC BY-NC-SA 4.0. This preview is for non-commercial evaluation with attribution; do not use those assets in a commercial release without separate rights. The inherited source code is MIT.

## Export and validation

Godot 4.7.2 headless validation and the Boujie water smoke test are configured in GitHub Actions. A Web Compatibility export has previously been generated as a workflow artifact. Safari/WebGL behavior and iPhone XR performance must still be tested on the actual device.
