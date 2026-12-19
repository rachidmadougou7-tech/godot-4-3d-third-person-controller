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
also toggles animated underwater caustics and lightweight bubble particles. The
water network now creates spatial ambience loops for the ocean, waterfall,
river and lake using short procedural PCM streams, with seamless loop-boundary
checks. The current demo now has separate uneven lakebed and ocean-floor meshes with
static collision, plus low-poly procedural fish with tail animation, seagrass
clusters, submerged rocks and a small underwater ruin as placeholders for later
replacement with higher-quality assets. These are
prototype values for this showcase map, not yet a biome-wide procedural
distribution system.


The showcase lake and coastal ocean now have separate procedurally
generated seabed meshes with vertex-colour sediment variation and concave static
collision. The water lab checks that both beds contain mesh faces and collision
shapes. This is local showcase-floor geometry, not yet a streamed underwater
terrain system for every biome.

## Spatial water ambience

`terres_infinies/water_ambience.gd` creates deterministic 16-bit PCM loops at
runtime; no external audio download is required. Four spatial emitters are
placed at the ocean, waterfall, stream and lake. Each stream has a loop range
and a matched start/end sample to avoid a click at the loop boundary. The
headless lab checks that every emitter has non-empty audio data, uses forward
looping and has matching first/last PCM samples. This verifies resource
construction and loop structure, not perceived sound quality on a device.

The waterfall plunge pool now uses an animated, broken-foam shader rather
than a static translucent disc; the headless lab verifies the material and shader
are attached.

## Terrain-heightmap water planning bridge

The isolated 64 m SimpleTerrain heightmap test produces three river paths and
two lake candidates for the seeded tropical-forest plan; `WaterRegionBuilder`
turns those into five non-empty water mesh nodes. The same heightmap is also
planned as desert and wetland, and the regression test confirms the desert
retains a higher dry-land ratio than the wetland. This validates the data-to-mesh
pipeline used by five playable prototype regions; the main world still needs
region streaming and additional biome coverage.


The CC0 SimpleTerrain runtime core has been staged under
`addons/SimpleTerrain/` for an isolated compatibility test. Its GDScript
heightmap terrain, four chunk LOD meshes and `HeightMapShape3D` collision
passed under the project's Godot 4.7.2 / GL Compatibility setup. The new
`WaterRegionBuilder` converts a real `NoiseTexture2D` heightmap into a
biome-aware `WaterDistributionPlanner` plan. The CI lab verifies that the
terrain chunks, collision and heightmap-to-water-plan pipeline all work.

This is now connected to the playable map as a five-region prototype, not yet
as the final streamed world. `CoastalReach`, `WesternDrylands`,
`NorthernHighlands`, `EasternWetlands` and `SouthernCoast` each use a 64 m
SimpleTerrain heightmap and register their water plans with `WaterNetwork`.
Generated player sampling returns ocean/lake/river state, surface height, depth
limit and current. The two coastal bands are flood-filled from their region
boundaries and merged into Boujie ocean surfaces; sealed inland basins are
excluded. A designed highland spring stream crosses an escarpment and produces
a tested waterfall mesh. Latest CI verifies five regions, 2 coastal river paths,
200 + 194 coastal ocean cells, 40 wetland wet cells versus 4 in the desert, and
one materialized highland waterfall. Infinite streaming and Safari device
performance remain unverified.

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


## Latest verified improvements

The water slice now also includes:

- Directional Gerstner wave fields tuned separately for the lake, stream and ocean.
- A moving waterfall sheet with a lightweight CPU-particle spray and a foaming plunge-pool surface.
- An animated fish-tail motion layered over the fish's swimming path.
- A lightweight animated caustics tint while the player is underwater.
- Small CPU-particle bubbles that emit only while the player is below the sampled water surface.
- A mobile HUD class-name fix for Godot 4.7.2: the custom joystick no longer collides with the engine's native `VirtualJoystick` class.

The headless water lab now checks the fish-tail animation, caustics shader loading, underwater bubble emitter, waterfall spray/foam nodes, and the biome water-profile ordering. It compares wetland, tropical, savanna, arid, desert, mountain, volcanic and coastal profiles, including a seeded comparison that asserts the desert plan keeps more dry land than the wetland plan.

Latest full validation: commit `46d6296a8007902f20160d39704e379ad9bca4eb` passed Godot 4.7.2 import, main-scene launch, Boujie water smoke test, SimpleTerrain compatibility, player swimming/diving physics and five-region world integration on GitHub Actions. The player regression checks buoyancy, directional currents, downward dive, seabed clamping and ascent input. The world regression also checks the outermost coastal water cell and rejects samples beyond the generated water-cell grid.

## Remaining water work

- The planner is still a tested planning component; it does not yet generate the full streamed biome map or place all river/lake/ocean networks in the playable world.
- The current showcase has one main lake, one stream, one waterfall and one coast. It is not yet the intended multi-region hydrology system.
- The four spatial ambience loops and splash/dive transition sounds are wired; perceived sound quality and mix still need device checks. Shoreline foam distribution, expanded underwater terrain detail and polished swim/dive animation assets remain outstanding.
- The current particle, shader, movement and generated-audio effects are functional prototypes;
  their appearance, audibility and frame-time cost still need browser rendering
  checks on Safari/iPhone XR.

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

### Generated waterfall sheet, foam and spray — latest CI

`WaterRegionBuilder` now assigns `terres_infinies/generated_waterfall.gdshader` to generated highland waterfall sheets. Each generated waterfall also receives a lightweight animated plunge-pool foam plane and a small `CPUParticles3D` spray emitter. These effects intentionally use dedicated materials rather than Boujie: Boujie remains the shader for generated river, lake and ocean water surfaces. The world integration test checks the waterfall shader, one foam node and one spray node per planned waterfall, while separately checking Boujie materials on river/lake/ocean meshes.

Commit `f878960cbff4e4a915bd077f5a0b04677bbcfaa1` passed the full GitHub Actions validation on Godot 4.7.2: Boujie water lab, SimpleTerrain compatibility, player water physics and five-region world integration. The generated world reported 2 CoastalReach river paths, 200 CoastalReach ocean cells, 194 SouthernCoast ocean cells, 40 wetland wet cells versus 4 desert wet cells, and one materialized highland waterfall. These are headless resource/logic checks; rendered waterfall appearance, audible mix and Safari/iPhone XR performance still require device validation.
