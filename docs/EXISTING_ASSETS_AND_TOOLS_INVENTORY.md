# Existing assets and tools inventory

Read-only inventory of the inherited fork. This distinguishes reusable project resources from full content-creation tools.

## Confirmed reusable resources

- One animated/rigged robot player asset: `player/gdbot/model/gdbot.glb`, with face textures and animation resources.
- Two robot enemy models: bee bot and beetle bot.
- Existing low-poly tree, bush, grass, flower, mushroom and terrain assets.
- Terrain and vegetation PBR textures.
- A water caustics texture.
- Existing sky and terrain materials.
- Existing footsteps (grass), landing, robot/mechanical and UI/game sounds.
- Existing camera controller and third-person character movement scripts.
- Existing weapon gameplay: bullets, grenade launcher, melee attack and related UI.
- Existing environment scenes and a sample level.

## Not found in the inspected repository tree

- A human player character model with a full wardrobe.
- A clothing/garment customization editor.
- A character creation or sculpting tool.
- A general-purpose 3D modeling editor.
- A complete weapon crafting or customization studio.
- A complete swimming, diving, climbing or freefall controller.
- A biome/world authoring editor or open-world streaming framework.
- A complete natural wildlife and ambience library.

## Use decision

The first playable slice can reuse existing vegetation/terrain resources and the camera/controller ideas. The GDBot is a robot, so it is suitable only as a temporary technical avatar, not as the final natural-world hero. Existing weapon assets are not part of the core exploration loop and should remain optional/unused unless a later game-design decision calls for them.

## License gate

The repository states source code is MIT but art assets are CC BY-NC-SA 4.0. Those art assets may be used only within the non-commercial terms of that license and with required attribution/share-alike conditions. Obtain separate commercial rights or replace the assets before commercial distribution.
