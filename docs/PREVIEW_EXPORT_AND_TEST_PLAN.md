# Preview export and validation plan

## Current export target

The first browser preview should use Godot's **Web export with the Compatibility renderer**. Godot 4 Web exports use WebGL 2.0; Forward+ and Mobile renderers are not supported on the Web target. Safari/WebKit has known WebGL 2.0 issues, so the preview must be tested in Safari on the target iPhone and also in a desktop Chromium/Firefox browser for diagnosis.

## Automated Web preview export\n\nA Web export preset is committed in `export_presets.cfg`. The GitHub Actions workflow `.github/workflows/godot-web-preview.yml` downloads the Godot 4.7.2 editor and Web templates, imports the project, exports `build/web/index.html`, and uploads `terres-infinies-web-preview` as a 7-day artifact. This provides a repeatable build from the phone without requiring Godot to run locally on the iPhone. Wait for the workflow to finish successfully before treating the artifact as a preview build.\n\n## Export steps in Godot 4.7.2

1. Open the repository root in the native Godot 4.7 editor.
2. Wait for all imported assets to finish processing.
3. Run the project from `terres_infinies/main.tscn` and fix any parser/import errors first.
4. Open Project > Export.
5. Add a Web preset.
6. Keep the Compatibility renderer; export the main HTML as `index.html`.
7. Export to a local folder such as `build/web/`.
8. Host the contents of that folder on a static host with correct WebAssembly MIME types and HTTPS.
9. Open the preview on desktop first, then on iPhone Safari.

## iPhone XR acceptance checks

- Initial load completes without a blank screen or WebGL error.
- Touch buttons respond and do not block camera drag.
- Camera remains controllable while moving.
- Ground movement, jump and landing do not jitter.
- Freefall steering works and the character remains controllable.
- Climb interaction starts and ends predictably at the test cliff.
- Lake entry transitions to swimming without a hard stop.
- Dive and return to surface work without falling through the lake floor.
- No crash, tab reload or memory warning during a 10-minute session.
- Check frame pacing, draw calls and memory on the actual device.
- Check orientation, pause/resume and audio unlock behavior in Safari.

## Native iOS route

A native iOS export is a separate route and requires a Mac with Xcode and the Godot export templates. It cannot be completed from the iPhone Safari editor alone. The web preview is therefore the first test route; a native iOS package can be prepared later when a Mac/Xcode build environment is available.

## Current validation status

- Project files and first region committed to the dedicated branch.
- Godot executable is not available in the current build environment.
- Godot editor import, GDScript parser validation, Web export, hosting and iPhone Safari tests are still pending.
- Do not label this as a tested playable preview until those checks pass.
