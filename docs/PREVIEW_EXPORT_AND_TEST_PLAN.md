# Preview export and validation plan

## Active engine and export target

Godot 4.7.2 is the sole active engine for Terres Infinies 3D. The Web preview uses the Compatibility renderer and the Web export preset in `export_presets.cfg`. The active main scene is `res://terres_infinies/main.tscn`.

The GitHub Actions workflows run from the default `main` branch:
- `godot-validation.yml`: imports the project, parses scripts and starts the main scene headlessly.
- `godot-web-preview.yml`: installs Godot Web templates, exports the project and uploads a 7-day artifact.
- `deploy-cloudflare-preview.yml`: exports the same Web build and deploys it to the dedicated `terres-infinies-godot-preview` Worker.

## Cloudflare deployment requirement

The repository must contain an Actions secret named `CLOUDFLARE_API_TOKEN`. Its value must be the user's existing Cloudflare API token. Add it under GitHub repository Settings → Secrets and variables → Actions. Do not paste the token into source code, issues or chat. The Cloudflare connector authorization and the GitHub Actions secret are separate credential contexts.

## Automated export

1. Push a change to `main` or manually run **Build Godot Web preview** in GitHub Actions.
2. Wait for the workflow to finish successfully.
3. Download the `terres-infinies-godot-web-preview` artifact from the run.
4. Confirm that `index.html`, `index.wasm` and `index.pck` are present.
5. For Cloudflare, wait for **Deploy Terres Infinies Godot preview to Cloudflare Worker** to finish successfully.

## iPhone XR / Safari acceptance checks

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

A native iOS export is a separate route and requires a Mac with Xcode and the Godot export templates. It cannot be completed from iPhone Safari alone. The Web preview is the first test route; a native iOS package can be prepared later when a Mac/Xcode build environment is available.

## Verified status

- Godot headless validation: **passed** on the migration branch.
- Godot Web export: **passed** on the migration branch; a downloadable artifact was produced.
- Cloudflare Worker deployment: **not yet completed**. The export step passed, but the last deployment attempt failed because `CLOUDFLARE_API_TOKEN` was not available to GitHub Actions.
- Safari/iPhone XR runtime testing: **pending**.
- The player is still a temporary placeholder mannequin; it is not the final character.
- This is a first playable-slice foundation, not yet the complete open world.
