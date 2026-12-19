# TERRES INFINIES 3D — Godot

**Godot 4.7 is the sole active game engine for Terres Infinies 3D.** Three.js is retired from the active development and deployment path.

## Game direction

A natural, cinematic, third-person open-world exploration game with distinct forests, tropical and dry regions, wetlands, rivers, lakes, oceans, mountains, cliffs, caves, ruins, forgotten villages and hidden valleys. Core gameplay includes continuous traversal, swimming, diving, climbing, controlled freefall, weather, wildlife and immersive environmental audio.

## Main project

- Godot project: `project.godot`
- Active main scene: `res://terres_infinies/main.tscn`
- Gameplay and world systems: `terres_infinies/`
- Web export preset: `export_presets.cfg`
- Cloudflare preview configuration: `wrangler.godot-preview.jsonc`
- Web preview URL target: `https://terres-infinies-godot-preview.rachidmadougou7.workers.dev`

## Build and validation

GitHub Actions runs three pipelines on `main`:
1. **Godot validation** — imports the project, parses scripts and launches the first scene headlessly.
2. **Build Web preview** — installs Godot 4.7.2 Web templates, exports the Compatibility-renderer build and stores a short-lived artifact.
3. **Deploy Godot preview** — exports the same build and deploys it to the dedicated Cloudflare Worker.

The Cloudflare deployment requires the repository Actions secret `CLOUDFLARE_API_TOKEN`, containing the existing Cloudflare API token. Never commit or share that token in source files or chat.

## Migration decision

- Godot is the active engine and the only engine used for new gameplay work.
- The previous Three.js implementation is retained in the separate repository `rachidmadougou7-tech/terres-infinies-3d` as a rollback/archive reference. It is not part of the active build or deployment.
- The branch `terres-infinies-godot-foundation` is retained as a migration checkpoint; `main` is the active Godot line.
- The old Three.js repository must not be deleted as part of this migration.

## Important asset-license notice

This repository originated as a Godot RoboBlast/TPS demo. Its source code is MIT-licensed, but some inherited art assets are CC BY-NC-SA 4.0 and are **not cleared for commercial distribution**. Replace those assets with original or commercially compatible assets, or obtain separate permission, before any commercial release.

## Mobile target

The project uses Godot's Compatibility renderer for Web export. A successful automated export does not prove Safari/iPhone XR compatibility or acceptable performance. Test loading, touch controls, memory, frame pacing, audio and pause/resume on the actual target device before calling the preview production-ready.

See:
- [Godot architecture](docs/TERRES_INFINIES_GODOT_ARCHITECTURE.md)
- [Preview export and test plan](docs/PREVIEW_EXPORT_AND_TEST_PLAN.md)
