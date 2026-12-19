# Boujie Water integration — Terres Infinies 3D

## Imported upstream component

The MIT-licensed Boujie Water Shader addon is isolated under
`addons/boujie_water_shader/`. The import contains the ocean LOD mesh generator,
camera follower, Gerstner wave resource, material designer, shader, one material
preset and the textures used by that preset.

The upstream sample ocean scenes were deliberately not copied as-is: they refer
to wave resources in the upstream `example/` directory. A small project-owned
smoke-test scene is used instead so the project does not depend on upstream demo
content.

## What this component provides

- Camera-following ocean surface with nested mesh LOD rings and far-plane meshes.
- Gerstner vertex waves and animated water texture waves.
- Foam, Fresnel, depth tint/fog and screen-space refraction features in the shader.

## Current prototype hookup

The existing showcase lake now loads a duplicated Boujie ShaderMaterial with a reduced
wave profile and a subdivided surface mesh. This is a first in-world integration,
not a finished water system; the player still uses the prototype lake bounds and
fixed water level for swim-state detection.

## Current water-network slice

The showcase region now includes a small meandering stream fed by a cliff-side
waterfall and flowing into the lake, plus a sandy southern coastline backed by
Boujie's camera-following infinite-ocean mesh. The ocean sits below the land
surface so it is hidden under terrain and appears beyond the beach. The water
network samples lake, river and coastal-ocean regions separately and returns
surface height, depth limit and current vectors. The player controller uses
those samples for buoyancy, diving depth and current influence. A depth threshold
also toggles a lightweight underwater color overlay; it does not yet include
underwater audio or volumetric particles. The current demo now has low-poly
procedural fish, seagrass clusters, submerged rocks and a small underwater ruin
as placeholders for later replacement with higher-quality assets. These are
prototype values for this showcase map, not yet a biome-wide procedural
distribution system.

## Biome-aware distribution planner

A deterministic height-grid planner now exposes separate water profiles for
tropical forest, wetland, savanna, arid, desert, mountain, coastal and volcanic
regions. It traces downhill drainage, identifies river paths and local lake
basins, marks waterfall candidates where the elevation drop is large enough,
and detects ocean edges only for coastal profiles. Dry-land ratio is returned
with each plan so regions are not filled indiscriminately. The showcase scene
runs a seeded smoke test against a synthetic terrain grid. The planner is ready
for the future streamed terrain generator; it does not yet populate every
biome in the playable world.

## Known limits and gates

- Upstream README reports testing on Godot 4.1.1; this project uses Godot 4.7.2.
- The project targets the GL Compatibility renderer and Godot Web export. Shader
  compilation and visual correctness still require a real browser/GPU check.
- The shader samples screen and depth textures. Refraction and depth effects may
  need a lower-cost mobile/Web profile if Safari/iPhone XR performance is poor.
- This addon is an ocean surface, not a complete hydrology system. Rivers,
  waterfalls, lakes, currents, underwater volumes, buoyancy and swimming remain
  separate systems to implement and validate.
- The addon import does not replace the current prototype lake or alter the
  production entry scene.

## Smoke test

`terres_infinies/water_ocean_lab.tscn` instantiates the ocean and camera follower.
The GitHub validation workflow runs it headlessly and checks that LOD meshes and
a ShaderMaterial are created. This is a geometry/resource smoke test, not proof
of correct rendered appearance or iPhone performance.
