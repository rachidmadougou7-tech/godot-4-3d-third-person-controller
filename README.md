# TERRES INFINIES 3D — Godot Foundation

This branch prepares the existing Godot 4 fork as the isolated foundation for **Terres Infinies 3D**.

## Project direction

A natural, cinematic, third-person open-world exploration game. The world combines distinct forests, tropical and dry regions, wetlands, rivers, lakes, oceans, mountains, cliffs, caves, ruins, forgotten villages and hidden valleys. Exploration, traversal, swimming, diving, climbing, controlled freefall, weather and environmental audio are core systems.

## Repository safety

- This work is isolated on the `terres-infinies-godot-foundation` branch.
- The original Three.js repository `rachidmadougou7-tech/terres-infinies-3d` remains separate and untouched.
- Do not replace or delete the inherited demo until the Terres Infinies preview is built and explicitly validated.
- Do not merge this branch into `main` or deploy it without a separate validation step.

## Important inherited-project notice

The upstream fork is a Godot 4.7 RoboBlast/TPS demo, not yet the Terres Infinies game. Its source code is MIT-licensed, while its included art assets are CC BY-NC-SA 4.0. The included art assets must not be treated as cleared for commercial distribution. Replace them with original or commercially compatible assets, or obtain separate permission, before any commercial release.

The inherited project currently declares the **Forward Plus** renderer. The target includes iPhone XR and Safari, so renderer choice, mobile controls, memory use, frame pacing and browser export must be tested before deciding the final runtime configuration.

## Build documents

- [Godot architecture and preview plan](docs/TERRES_INFINIES_GODOT_ARCHITECTURE.md)

## Current status

A first source-level prototype has now been committed under `terres_infinies/`: one natural showcase region, a temporary explorer controller, jump/air/freefall, basic climb/swim/dive logic, touch HUD and a Web export test plan. This prototype has **not yet been imported or run in Godot**, and no playable preview export has been validated.
