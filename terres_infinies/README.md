# Terres Infinies 3D — First playable slice

This folder contains the first isolated Godot exploration prototype.

## Open the project

Open the repository root in Godot 4.7. The root `project.godot` now points to `terres_infinies/main.tscn` on this dedicated branch.

## Current prototype contents

- Procedurally assembled natural showcase region.
- Walkable forest clearing, ridge stones, low-poly forest, lake basin, ancient stone gateway and climb test wall.
- Reuses selected inherited wind-ready pine tree and grass scenes where available.
- Third-person capsule-based explorer with a temporary placeholder body.
- Ground movement, running, jump anticipation, gravity, air steering and controlled freefall.
- Basic climb interaction near the test cliff.
- Surface swimming and basic dive movement in the lake.
- Touchscreen movement/action buttons and drag-to-orbit camera.
- Status HUD showing current movement state.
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
- On-screen directional buttons
- Jump, dive, climb and run buttons
- Drag the view to rotate the camera

## Important limitations

This is a first engineering prototype, not the final high-fidelity game. The explorer is a simple placeholder mannequin because the inherited fork contains a robot avatar, not a human wardrobe/character creator. The world uses a mixture of inherited licensed vegetation and generated primitive geometry. Swimming, diving and climbing are early movement prototypes and still need animation, collision, camera and transition refinement.

The inherited fork's art assets are CC BY-NC-SA 4.0. This preview is for non-commercial evaluation with attribution; do not use those assets in a commercial release without separate rights. The inherited source code is MIT.

## Export and validation

The project imported and ran headlessly in Godot 4.7.2 CI. A Web Compatibility export was generated successfully and uploaded as the `terres-infinies-web-preview` artifact in GitHub Actions. Safari/WebGL behavior and iPhone XR performance have not yet been tested on the actual device.
