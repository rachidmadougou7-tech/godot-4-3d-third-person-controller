# Terres Infinies 3D — build ledger

This file is the persistent project handoff. Update it when a fork is inspected,
a feature is integrated, a test changes status, or a release gate changes. Do not
treat a repository discovery as an integration.

## Project invariants

- Target: Godot 4.7.2, GL Compatibility renderer, Godot Web export, Safari on iPhone XR.
- Source of truth: this repository and the active feature branch below.
- Active work branch: `feature/ocean-boujie-integration`.
- Production branch: `main`; do not merge or deploy production until the feature
  slice is complete and the user has tested the preview.
- Mobile-first controls and performance; avoid GDExtensions, compute-only
  rendering paths and Forward+-only dependencies unless a Web-compatible fallback
  is proven.
- The game is a natural-world exploration adventure. Do not turn it into a city,
  sci-fi or vehicle game.
- Keep water balanced by biome and landform: multiple coastal/ocean regions,
  rivers that may have long dry gaps, rare terrain-appropriate waterfalls, lakes
  in basins, and broad dry/arid/desert areas. No water everywhere and no single
  universal ocean/river.
- Never report a feature as finished based only on source presence. Require
  runtime checks and, for visual/mobile behaviour, browser/device validation.

## Verified work

### Repository and build

- Godot 4.7.2 headless import, main-scene launch and water lab are run by
  `.github/workflows/godot-validation.yml`.
- Preview deployment is separate from production. Production deployment remains
  blocked pending completion and user preview testing.
- Current branch includes the explicit touch-control bounds and a focus-loss
  reset to avoid stuck movement actions.
- The nested joystick class is named `TerresInfiniesVirtualJoystick` to avoid
  collision with Godot 4.7.2's native `VirtualJoystick` class.

### Water slice

- Boujie Water Shader addon imported and hooked into the showcase ocean and lake.
- Showcase water regions: lake, meandering stream, waterfall and southern coast.
- Water sampling returns water kind, surface height, depth limit, current and
  underwater state. Player movement consumes these samples for swim/dive logic.
- Underwater visual effects: animated caustic tint and conditional CPU bubble
  particles.
- Underwater ecology prototypes: moving fish path with animated tails, seagrass,
  submerged rocks and ruins.
- Waterfall prototype: animated sheet, CPU spray particles and plunge-pool foam.
- Lake, river and ocean wave directions have separate tuning.
- Deterministic biome water profiles exist for tropical forest, wetland, savanna,
  arid, desert, mountain, coastal and volcanic regions.
- Generated river channels and lake basins are carved into the actual SimpleTerrain heightmap before terrain chunks and collision are built. The world integration test compares the baked heightmap against the planner's carved elevations and verifies the river surface clears its carved bed.
- The water distribution planner traces downhill flow and returns river paths,
  local lake candidates, waterfall edges, coastal ocean-edge cells, connected
  ocean cells and dry-land ratio. Coastal ocean cells are flood-filled inward
  from the region boundary, so connected bays become sea while enclosed inland
  basins remain separate. Coverage counts unique wet cells across overlapping
  river/lake/coast features.
- `WaterRegionBuilder` materializes planned river, lake and waterfall meshes,
  plus one merged Boujie ocean surface for all connected submerged coastal cells.
  The runtime sampler detects generated ocean, lake and river water and returns
  surface height, depth limit, underwater state and river/ocean current.
- The playable world now includes five 64 m SimpleTerrain regions: CoastalReach,
  WesternDrylands, NorthernHighlands, EasternWetlands and SouthernCoast. Their
  seeded heightmaps feed the biome water planner and register with `WaterNetwork`.
  The two coasts produce connected sea bands, the wetland has more generated wet
  cells than the desert, and the desert remains 99.6% dry in the seeded CI plan.
  NorthernHighlands includes a spring-fed stream crossing a designed escarpment.
- Latest CI reports 2 CoastalReach river paths, 200 connected CoastalReach ocean
  cells, 194 SouthernCoast ocean cells, 40 EasternWetlands wet cells versus 4 in
  WesternDrylands, and one materialized highland waterfall. These are deterministic
  geometry/planner checks, not yet visual or Safari-device performance results.
- CI checks terrain chunks/collision, generated waterfall geometry, merged coast
  meshes, connected-bay versus sealed-basin classification, runtime water
  sampling and world-level registration. The world remains five fixed prototype
  regions, not an infinite streamed biome system.
- Procedural PCM ambience loops now feed four spatial emitters: ocean, waterfall,
  river and lake. The water lab checks non-empty streams, forward looping and
  identical first/last PCM samples to guard against loop clicks.
- Generated non-looping splash and dive sounds are wired to water-entry and
  swim-to-dive transitions; the lab checks that both player audio resources load.
- A dedicated player-physics regression verifies surface buoyancy, directional water-current influence, downward diving, seabed depth clamping and ascent control. This validates controller calculations headlessly, not the final in-browser feel.
- Water sampling follows the generated water-cell grid, including final coastal boundary cells; the world test verifies the outermost ocean cell samples as water and positions beyond the grid remain dry.
- Full validation on commit `46d6296a8007902f20160d39704e379ad9bca4eb` passed all CI stages, including the new player and coastal-edge regressions.
- The complete water-audio resource set passed on commit
  `9fe9fd07d8d78eef60572d183e1e4fcce328b4a8`.
- Animated waterfall plunge-pool foam passed the water lab on commit
  `4d4f3354edc965c42505d302e515def18c017a8a`.
- Distinct swim, dive and climb limb cycles passed the water-lab animation
  assertions on commit `d727644a85df8b80d0689724737fd9c33384e219`.
- Separate uneven lakebed and ocean-floor meshes with concave collision passed
  the water lab on commit `d2de57627d3639666395381b9deeca030e4b7c17`.

### Latest validation checkpoint

- Commit `3f7a2352d16407d7d720284d2ea0c6761edef569` passed the full Godot 4.7.2 validation pipeline, including the new carved-riverbed alignment assertion. The run reported 5 biome regions, 2 CoastalReach river paths, 200 connected CoastalReach ocean cells, 194 SouthernCoast ocean cells, 40 EasternWetlands wet cells versus 4 in WesternDrylands, and one materialized highland waterfall.
- Removed stale external resource UID metadata from the SimpleTerrain normal-map baker scene; the subsequent CI import and runtime checks no longer emit the previous invalid-UID warnings.

- Commit `11fb678494ccb6586257e48ca78d48aa3f09b408` passed Godot 4.7.2 import,
  main-scene headless launch and the water lab, including the biome water-balance
  regression checks.
- The combined waterfall/joystick fixes were validated at commit
  `d235720bf92259b71cad4b82da0fd01613896b31`.
- Commit `c5c1373f304976e0a8a449f6d17725c7cc0e5cc1` passed the combined
  water lab with four spatial ambience loops and seamless PCM loop boundaries.
- Commit `9fe9fd07d8d78eef60572d183e1e4fcce328b4a8` passed Godot 4.7.2 import,
  main-scene launch and water lab checks for player splash/dive audio resources.

## Fork and addon review ledger

| Candidate | Status | Decision / next action |
|---|---|---|
| Boujie Water Shader | Integrated | Keep; optimize and visually validate on Web/iPhone. |
| Terrain3D | Reviewed | MIT, but C++ GDExtension; do not assume Web export compatibility. Test only if a proven Web build exists. |
| MapGen by MarcelloMorettoni | Reviewed, not imported | Strong GDScript terrain/hydrology candidate, but repository metadata has no declared license and README targets Forward+; do not copy code/assets without explicit license clarification and renderer compatibility proof. |
| Procedural Terrain Generator by EmberNoGlow | Reviewed | CC0, GDScript, heightmap-driven and tested on Godot 4.4; candidate for isolated compatibility test, not a complete open-world solution. |
| SimpleTerrain by MajikayoGames | Staged and compatibility-tested | CC0, GDScript, chunked LOD and HeightMap collision. Isolated Godot 4.7.2 / GL Compatibility smoke test passed with four chunks and collision; the resulting heightmap now drives tested river/lake mesh generation. It is not an infinite biome streamer by itself. |
| SimpleXTerrain | Reviewed, rejected for current stack | MIT, but requires Godot .NET, .NET 8 and Terrain3D; this project is standard Godot/Web and avoids GDExtension dependencies. Do not import. |
| Clipmap3D | Reviewed | Compute-shader terrain and Mobile/Forward+ focus; likely incompatible with current Web/GL Compatibility target until proven otherwise. |
| TCA Weather System | Not yet integrated | Inspect license, Godot version, renderer and Web support before import. |
| Water Shader / Terrain3D combo | Not yet integrated | Dependency and renderer compatibility must be checked before use. |
| SimplexTerrain / MapGen alternatives | Not yet integrated | Inspect source, license, memory cost and Web support individually. |
| Character generation / rigging forks | Not yet integrated | Evaluate export format, animation retargeting, licence and mobile asset budget. |
| Spatial audio forks | Not yet integrated | Evaluate Web Audio support, licence, CPU cost and fallback behaviour. |

## Remaining work — water gate

1. Keep the current terrain, water geometry, sampler and world-region CI checks green.
2. Expand the five prototype regions into a streamed region system with stable
   seams, region loading/unloading and cross-region water continuity.
3. Extend the biome set with savanna, volcanic and additional dry/coastal zones,
   then lengthen hydrology networks without eliminating dry gaps.
4. Add real water audio, splash/entry/exit transitions, better shoreline foam,
   underwater terrain detail and polished swim/dive animations.
5. Validate rendering, touch interaction and frame time in Safari on iPhone XR.
6. Only after the water gate is complete, proceed to the next major fork/system.

## Remaining work — full game

- Streamed region/chunk world with connected biomes and landmarks.
- Main lobby, character selection, equipment, spawn selection and loading flow.
- Final human player model, rig, animation state machine and traversal animations.
- Climbing, jumping, falling, swimming, diving and sliding/skiing polish.
- Inventory, progression, map, minimap, markers and route guidance.
- Optional combat/weapon systems only where they fit the exploration design.
- Wildlife, ambience, weather, day/night and spatial audio.
- Mobile performance profiling, memory budgets, loading and save/resume.
- Full Web preview QA and release checks.

## Licence gate

The inherited GDQuest project identifies source code as MIT and art assets as
CC BY-NC-SA 4.0. Those inherited art assets are not cleared for commercial use.
Maintain attribution/share-alike obligations for non-commercial use, or replace
them / obtain separate commercial permission before commercial distribution.
Every newly imported fork must have its own verified licence recorded here.

### Waterfall effects and latest validation — 2026-12-19

- Generated highland waterfall sheets use the dedicated animated `generated_waterfall.gdshader`; every generated waterfall also receives plunge-pool foam and a lightweight CPU spray emitter. These intentionally use dedicated waterfall/effect materials; the world test requires Boujie shader materials only on generated river, lake and ocean surfaces.
- The integration test now checks one foam node and one spray node per planned waterfall, and excludes those dedicated effect nodes from the Boujie water-surface material assertion.
- Commit `f878960cbff4e4a915bd077f5a0b04677bbcfaa1` passed the complete Godot 4.7.2 GitHub Actions workflow: Boujie water smoke test, SimpleTerrain compatibility, player water physics and five-region world integration. Latest deterministic report: 2 CoastalReach river paths, 200 CoastalReach ocean cells, 194 SouthernCoast ocean cells, 40 EasternWetlands wet cells versus 4 WesternDrylands wet cells, and one generated NorthernHighlands waterfall.
- Documentation commits following the validated code are being checked independently; they do not change the runtime implementation. No merge to `main`, production deployment, Safari visual test or iPhone XR performance test has been performed.
