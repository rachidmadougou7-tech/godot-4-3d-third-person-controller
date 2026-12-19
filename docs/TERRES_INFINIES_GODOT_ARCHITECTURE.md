# TERRES INFINIES 3D — Godot Architecture & Preview Plan

## 1. Product definition

Build a natural, cinematic, third-person open-world exploration game. The target experience is broad, varied and immersive rather than a futuristic city or shooter. References such as Where Winds Meet, Zelda and Uncharted are used only to communicate ambition and traversal feel; the game must have its own geography, art direction, characters and identity.

The world should feel continuous and expandable. “Infinite” means new authored and procedurally assisted regions can be added over time; it does not mean promising unlimited unique hand-authored content.

## 2. Non-negotiable gameplay pillars

1. Exploration across interconnected, visually distinct biomes.
2. Organic traversal: walking, running, jumping, climbing, ledge transitions, falling, swimming and diving.
3. Continuous movement transitions driven by a shared movement state machine and physics, not disconnected animation clips.
4. Alive natural environments: weather, wind, water, vegetation, wildlife and spatial sound.
5. Strong verticality and discovery: cliffs, caves, waterfalls, underwater routes, ruins and hidden settlements.
6. Performance-conscious delivery for iPhone XR-class hardware.

## 3. World systems

### Region and biome framework

Use a region/chunk architecture with explicit biome definitions and streaming boundaries. Initial preview should contain a compact, hand-authored showcase region rather than an enormous empty procedural map.

Required biome families:
- Tropical rainforest and dense forest
- Dry woodland, savanna and arid/desert zones
- Wetlands, marshes and river deltas
- Rivers, lakes, waterfalls and coastal/ocean zones
- Mountains, cliffs, ravines and hidden valleys
- Caves, ancient ruins, temples and forgotten villages

Each biome needs a distinctive terrain profile, vegetation palette, ambient audio, lighting/weather response and landmark set. Avoid repeating a small tree set across the entire world.

### Terrain and streaming

- Split the world into streamable regions/chunks.
- Use distance-based LOD and vegetation density tiers.
- Use deterministic seeds for reproducible procedural detail.
- Keep important landmarks and traversal routes authored.
- Avoid loading every biome and every asset at once.
- Track memory, draw calls, visible instances and frame time.

## 4. Player controller and continuous motion

Implement one explicit state machine with shared velocity and transition rules. Initial states:

- Grounded: idle, walk, run, turn, slope movement.
- Jump preparation and takeoff: anticipation, crouch/weight shift, impulse.
- Airborne: gravity, air steering, wind influence and landing prediction.
- Freefall: spread body pose, drag, lateral sway, directional lean and controlled horizontal steering.
- Climbing: attach, ascend, traverse, mantle and detach.
- Water entry: surface contact, splash, buoyancy handoff and momentum preservation.
- Swimming: surface movement, turns, strokes and stamina/oxygen hooks if later needed.
- Diving: descent, underwater steering, buoyancy, ascent and surfacing.
- Landing: impact response, recovery and seamless return to locomotion.

Transition requirements:
- Preserve velocity and momentum where physically appropriate.
- Blend animation pose and root/body orientation without snapping.
- Use coyote time and jump buffering where suitable.
- Let air control influence direction without cancelling gravity.
- Freefall must remain steerable; wind and drag influence horizontal and vertical motion.
- Water entry must transition from airborne velocity into buoyancy and swimming without a hard animation cut.
- Climbing must validate reachable surfaces and safe detach/landing conditions.
- Use animation blending as presentation layered over gameplay physics, not as a substitute for physics.

## 5. Water and underwater world

- Surface water with waves, shoreline/depth coloration and foam appropriate to the target renderer.
- Rivers, waterfalls, lakes and ocean zones.
- Swim, dive, surface and underwater locomotion.
- Underwater visibility, fog/color absorption, bubbles, caustics only where affordable.
- Underwater terrain, rocks, plants, fish and discoverable submerged landmarks.
- Audio filtering and muffling while submerged.
- Water interaction must be collision-aware and preserve player momentum.

## 6. Weather, sky and time

- Day/night cycle with sun and moon.
- Wind direction and intensity as shared environmental data.
- Rain, storms, thunder, fog and cloud variation.
- Region-specific weather probabilities and transitions.
- Weather affects vegetation motion, water surface, ambience and visibility.
- Tornadoes or extreme weather are later milestone features, not a prerequisite for the first preview.

## 7. Audio architecture

Use region and environment tags to drive layered ambient sound:
- Wind through foliage and open terrain
- Birds, insects and distant wildlife
- Rain, thunder, rivers, waterfalls and ocean
- Footsteps by surface type
- Jump, landing, climbing, swimming, diving and underwater movement
- Music layers that respond to exploration and discoveries

Use spatial audio and distance/occlusion where supported. Every audio asset must have a verified license suitable for the intended distribution. Do not assume a free download is commercially reusable.

## 8. Mobile and Safari target

The existing project declares Godot 4.7 and Forward Plus. Do not assume that configuration is suitable for iPhone XR. Evaluate the Mobile renderer and a compatibility fallback, then test actual exported builds.

Performance principles:
- Chunk streaming and conservative view distance
- LOD for terrain, vegetation and distant landmarks
- Instancing for repeated natural props
- Reduced real-time lights and shadow cascades
- Scalable effects for water, fog, particles and weather
- Texture compression and memory budgets
- Touch-first movement and camera controls
- Pause/resume and orientation behavior for mobile Safari
- Test on the target iPhone; editor success alone is not proof of device performance

A Godot web export may have browser, memory, graphics and audio limitations. Validate Safari compatibility before choosing it as the preview delivery method. A native iOS build may require a macOS/Xcode export workflow.

## 9. Preview milestone — first playable slice

The first preview is a deliberately small but polished vertical slice:

1. A connected natural area with a forest, rocky height variation, a stream/waterfall, a small lake and one discoverable ruin.
2. A controllable third-person character with touch-friendly controls.
3. Walk/run, jump, fall, basic climbing, swimming, diving and surfacing.
4. At least one continuous jump-to-fall and fall-to-water-to-swim transition.
5. Daylight, wind and one weather effect.
6. Basic spatial ambience and movement sounds using cleared assets or original placeholders.
7. A simple start/pause interface and a visible performance/debug overlay for testing.
8. A browser/mobile preview build only after export and device checks.

The first preview is not the full open world. It proves the core gameplay loop and technical pipeline.

## 10. Integration and license gates

Before adopting any external plugin, asset pack or demo:
- Confirm exact Godot version and renderer compatibility.
- Read the complete license and attribution requirements.
- Check dependencies, platform support and maintenance status.
- Test isolated before integrating.
- Remove shooter-specific systems and unrelated assets from the final game.
- Replace inherited CC BY-NC-SA art assets before commercial distribution unless separate permission is obtained.

## 11. Delivery sequence

### Phase A — Foundation audit
Inspect inherited scenes, scripts, dependencies, renderer, asset licenses and export presets. Identify what can be reused safely.

### Phase B — Clean exploration foundation
Create the Terres Infinies project structure, new main scene, player controller base, environment data and mobile input layer. Preserve upstream files until replacements are verified.

### Phase C — Traversal prototype
Implement grounded movement, jump, airborne steering, controlled freefall, climbing and the continuous transition architecture.

### Phase D — Water and environment
Implement the first water body, swimming/diving, sky/time, wind and a first weather state.

### Phase E — Showcase region and sound
Build the compact biome showcase with authored landmarks, vegetation variation and licensed/original ambience.

### Phase F — Preview and device validation
Export, test in Safari and on iPhone XR, profile performance, fix blockers and publish a preview separate from production.

### Phase G — Godot migration (approved and in progress)

Godot is now the sole active engine. The Godot foundation is promoted to the repository's default `main` line after the migration commit is validated. The former Three.js implementation remains in its separate repository as an archive/rollback reference; it is no longer part of the active build or deployment path. The migration branch is retained as a checkpoint.

## 12. Current status

- Godot 4.7.2 project configured with the Compatibility renderer and `terres_infinies/main.tscn` as the main scene.
- First procedural showcase slice exists: forest clearing, lake basin, shoreline, rock formations, stone gateway/ruins and a climb-test cliff.
- Temporary mannequin controller includes ground movement, running, jumping, air steering, freefall, basic climbing, swimming and diving, plus touch HUD and camera drag.
- GitHub Actions headless validation passed on the migration branch.
- GitHub Actions Web export passed and produced the `terres-infinies-web-preview` artifact.
- Cloudflare deployment is configured for the isolated `terres-infinies-godot-preview` Worker. The last deploy attempt exported successfully but failed because the repository Actions secret `CLOUDFLARE_API_TOKEN` was unavailable.
- Safari/iPhone XR runtime and performance testing remain pending; a successful CI export is not proof of device compatibility.
- The inherited upstream art assets include CC BY-NC-SA 4.0 material and must be replaced or separately cleared before commercial distribution.
