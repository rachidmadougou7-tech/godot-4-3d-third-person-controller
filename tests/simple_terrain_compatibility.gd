extends SceneTree

func _initialize() -> void:
	call_deferred("_run_terrain_test")

func _run_terrain_test() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "SimpleTerrainCompatibilityLab"
	get_root().add_child(scene_root)
	current_scene = scene_root

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 28.0, 38.0)
	camera.current = true
	scene_root.add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)

	var terrain_script: Script = preload("res://addons/SimpleTerrain/SimpleTerrain.gd")
	var terrain := terrain_script.new() as Node3D
	terrain.name = "ProceduralHeightmapTerrain"
	terrain.set("centered", true)
	terrain.set("terrain_xz_scale", 32.0)
	terrain.set("terrain_height_scale", 14.0)
	terrain.set("chunk_count", Vector2i(2, 2))
	terrain.set("highest_lod_resolution", 4)
	terrain.set("collision_shape_resolution", 3)
	terrain.set("lod_dropoff_rate", 0.5)
	terrain.set("use_collision", true)

	var noise := FastNoiseLite.new()
	noise.seed = 47201
	noise.frequency = 0.075
	noise.fractal_octaves = 4
	var heightmap := NoiseTexture2D.new()
	heightmap.width = 33
	heightmap.height = 33
	heightmap.seamless = true
	heightmap.noise = noise
	terrain.set("heightmap_texture", heightmap)
	terrain.position = Vector3(0.0, -3.0, 0.0)
	scene_root.add_child(terrain)

	await process_frame
	await create_timer(0.6).timeout
	await process_frame

	var chunks := terrain.get_node_or_null("ST_ChunksContainer") as Node3D
	if chunks == null or chunks.get_child_count() != 4:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: expected four terrain LOD chunks.")
		quit(1)
		return

	var body := terrain.call("get_collision_body") as StaticBody3D
	if body == null or body.get_child_count() == 0:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: runtime heightmap collision body is missing.")
		quit(1)
		return
	var collision := body.get_child(0) as CollisionShape3D
	if collision == null or not (collision.shape is HeightMapShape3D):
		push_error("SIMPLE_TERRAIN_LAB_FAILED: collision is not a HeightMapShape3D.")
		quit(1)
		return

	var terrain_origin := terrain.global_position + Vector3(-32.0, 0.0, -32.0)
	var region_plan := WaterRegionBuilder.plan_from_heightmap(
		heightmap,
		terrain_origin,
		Vector2(64.0, 64.0),
		14.0,
		&"tropical_forest",
		47201,
		0.0
	)
	if not bool(region_plan.get("valid", false)):
		push_error("SIMPLE_TERRAIN_LAB_FAILED: terrain heightmap could not produce a biome water plan: " + str(region_plan.get("error", "unknown")))
		quit(1)
		return
	var dry_ratio := float(region_plan.get("dry_land_ratio", -1.0))
	print("WATER_HEIGHTMAP_PLAN_STATS rivers=", (region_plan.get("river_paths", []) as Array).size(), " lakes=", (region_plan.get("lake_cells", []) as Array).size(), " waterfalls=", (region_plan.get("waterfall_edges", []) as Array).size(), " dry_land=", dry_ratio)
	if dry_ratio < 0.0 or dry_ratio > 1.0:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: water plan returned an invalid dry-land ratio.")
		quit(1)
		return

	var desert_plan := WaterRegionBuilder.plan_from_heightmap(
		heightmap,
		terrain_origin,
		Vector2(64.0, 64.0),
		14.0,
		&"desert",
		47201,
		0.0
	)
	var wetland_plan := WaterRegionBuilder.plan_from_heightmap(
		heightmap,
		terrain_origin,
		Vector2(64.0, 64.0),
		14.0,
		&"wetland",
		47201,
		0.0
	)
	if not bool(desert_plan.get("valid", false)) or not bool(wetland_plan.get("valid", false)):
		push_error("SIMPLE_TERRAIN_LAB_FAILED: dry/wet biome heightmap plans are invalid.")
		quit(1)
		return
	if float(desert_plan.get("dry_land_ratio", 0.0)) <= float(wetland_plan.get("dry_land_ratio", 0.0)):
		push_error("SIMPLE_TERRAIN_LAB_FAILED: desert plan did not preserve more dry land than wetland.")
		quit(1)
		return

	var generated_water := WaterRegionBuilder.build_water_nodes(region_plan)
	if generated_water == null:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: water plan could not generate region water meshes.")
		quit(1)
		return
	scene_root.add_child(generated_water)
	var expected_water_meshes := (region_plan.get("river_paths", []) as Array).size() + (region_plan.get("lake_cells", []) as Array).size() + (region_plan.get("waterfall_edges", []) as Array).size()
	if generated_water.get_child_count() != expected_water_meshes or expected_water_meshes == 0:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: planned rivers/lakes did not become water mesh nodes.")
		quit(1)
		return
	for water_node in generated_water.get_children():
		var water_mesh := water_node as MeshInstance3D
		var boujie_material := water_mesh.material_override as ShaderMaterial if water_mesh != null else null
		if water_mesh == null or water_mesh.mesh == null or water_mesh.mesh.get_surface_count() == 0 or boujie_material == null or boujie_material.shader == null:
			push_error("SIMPLE_TERRAIN_LAB_FAILED: generated river/lake mesh or Boujie material is empty.")
			quit(1)
			return

	var cliff_image := Image.create(33, 33, false, Image.FORMAT_RF)
	for z in range(33):
		var v := float(z) / 32.0
		for x in range(33):
			var u := float(x) / 32.0
			var height := 0.90 - v * 0.25 + absf(u - 0.5) * 0.06
			if v >= 0.5:
				height -= 0.28
			cliff_image.set_pixel(x, z, Color(height, 0.0, 0.0, 1.0))
	var cliff_heightmap := ImageTexture.create_from_image(cliff_image)
	var mountain_plan := WaterRegionBuilder.plan_from_heightmap(
		cliff_heightmap,
		terrain_origin,
		Vector2(64.0, 64.0),
		14.0,
		&"mountain",
		47202,
		0.0
	)
	var waterfall_edges: Array = mountain_plan.get("waterfall_edges", [])
	if not bool(mountain_plan.get("valid", false)) or waterfall_edges.is_empty():
		push_error("SIMPLE_TERRAIN_LAB_FAILED: mountain cliff heightmap did not produce waterfall edges.")
		quit(1)
		return
	var mountain_water := WaterRegionBuilder.build_water_nodes(mountain_plan)
	if mountain_water == null:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: mountain water plan could not generate meshes.")
		quit(1)
		return
	var generated_waterfalls := 0
	for water_node in mountain_water.get_children():
		if String(water_node.name).begins_with("GeneratedWaterfall_"):
			generated_waterfalls += 1
			var waterfall_mesh := water_node as MeshInstance3D
			if waterfall_mesh == null or waterfall_mesh.mesh == null or waterfall_mesh.mesh.get_surface_count() == 0:
				push_error("SIMPLE_TERRAIN_LAB_FAILED: generated waterfall mesh is empty.")
				quit(1)
				return
	if generated_waterfalls != waterfall_edges.size():
		push_error("SIMPLE_TERRAIN_LAB_FAILED: not every planner waterfall edge became a mesh.")
		quit(1)
		return

	var coast_image := Image.create(33, 33, false, Image.FORMAT_RF)
	coast_image.fill(Color(0.82, 0.0, 0.0, 1.0))
	for edge_index in range(33):
		coast_image.set_pixel(edge_index, 0, Color(0.10, 0.0, 0.0, 1.0))
		coast_image.set_pixel(edge_index, 32, Color(0.10, 0.0, 0.0, 1.0))
		coast_image.set_pixel(0, edge_index, Color(0.10, 0.0, 0.0, 1.0))
		coast_image.set_pixel(32, edge_index, Color(0.10, 0.0, 0.0, 1.0))
	var coast_heightmap := ImageTexture.create_from_image(coast_image)
	var coastal_plan := WaterRegionBuilder.plan_from_heightmap(
		coast_heightmap,
		terrain_origin,
		Vector2(64.0, 64.0),
		14.0,
		&"coastal",
		47203,
		-1.0
	)
	var ocean_edge_cells: Array = coastal_plan.get("ocean_cells", [])
	if not bool(coastal_plan.get("valid", false)) or ocean_edge_cells.is_empty():
		push_error("SIMPLE_TERRAIN_LAB_FAILED: coastal heightmap did not produce ocean-edge cells.")
		quit(1)
		return
	var coastal_water := WaterRegionBuilder.build_water_nodes(coastal_plan)
	if coastal_water == null:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: coastal plan could not generate ocean geometry.")
		quit(1)
		return
	# A connected submerged bay must extend inland from the coast, while an
	# enclosed low basin must not be misclassified as open ocean.
	var ocean_test_elevations := PackedFloat32Array()
	ocean_test_elevations.resize(49)
	ocean_test_elevations.fill(5.0)
	for edge_index in range(7):
		ocean_test_elevations[edge_index] = 0.0
		ocean_test_elevations[42 + edge_index] = 0.0
		ocean_test_elevations[edge_index * 7] = 0.0
		ocean_test_elevations[edge_index * 7 + 6] = 0.0
	ocean_test_elevations[1 * 7 + 3] = 0.0
	ocean_test_elevations[2 * 7 + 3] = 0.0
	ocean_test_elevations[4 * 7 + 3] = 0.0
	var ocean_flood_plan := WaterDistributionPlanner.build_plan(
		ocean_test_elevations, 7, 7, 1.0, &"coastal", 47204, 1.0
	)
	var connected_ocean_cells: Array = ocean_flood_plan.get("ocean_cells", [])
	if not bool(ocean_flood_plan.get("valid", false)) or not connected_ocean_cells.has(Vector2i(3, 2)) or connected_ocean_cells.has(Vector2i(3, 4)):
		push_error("SIMPLE_TERRAIN_LAB_FAILED: coastal flood-fill included a sealed basin or missed a connected bay.")
		quit(1)
		return

	var ocean_surface := coastal_water.get_node_or_null("GeneratedCoastalOceanSurface") as MeshInstance3D
	var ocean_material := ocean_surface.material_override as ShaderMaterial if ocean_surface != null else null
	if ocean_surface == null or ocean_surface.mesh == null or ocean_surface.mesh.get_faces().size() != ocean_edge_cells.size() * 6 or ocean_material == null or ocean_material.shader == null:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: coastal edge cells were not merged into a complete ocean surface.")
		quit(1)
		return
	var generated_ocean_tiles := ocean_edge_cells.size()

	# Runtime sampling contract for generated ocean, lake and river regions.
	var sample_elevations := PackedFloat32Array()
	sample_elevations.resize(25)
	sample_elevations.fill(2.0)
	var sample_plan_base := {
		"valid": true,
		"world_origin": Vector3.ZERO,
		"grid_width": 5,
		"grid_depth": 5,
		"cell_size": 2.0,
		"sea_level": 0.0,
		"elevations": sample_elevations,
		"ocean_cells": [],
		"ocean_cell_lookup": {},
		"lake_cells": [],
		"river_paths": []
	}
	var sample_river_plan := sample_plan_base.duplicate(true)
	sample_river_plan["river_paths"] = [[Vector2i(1, 2), Vector2i(3, 2)]]
	var river_sample := WaterRegionBuilder.sample_water(sample_river_plan, Vector3(4.0, 2.055, 4.0))
	if not bool(river_sample.get("in_water", false)) or String(river_sample.get("kind", "")) != "river":
		push_error("SIMPLE_TERRAIN_LAB_FAILED: generated river water sampling did not detect the river.")
		quit(1)
		return

	var sample_lake_plan := sample_plan_base.duplicate(true)
	sample_lake_plan["lake_cells"] = [Vector2i(2, 2)]
	var lake_sample := WaterRegionBuilder.sample_water(sample_lake_plan, Vector3(4.0, 2.10, 4.0))
	if not bool(lake_sample.get("in_water", false)) or String(lake_sample.get("kind", "")) != "lake":
		push_error("SIMPLE_TERRAIN_LAB_FAILED: generated lake water sampling did not detect the lake.")
		quit(1)
		return

	var sample_ocean_plan := sample_plan_base.duplicate(true)
	var ocean_elevations := PackedFloat32Array()
	ocean_elevations.resize(25)
	ocean_elevations.fill(-2.0)
	sample_ocean_plan["elevations"] = ocean_elevations
	sample_ocean_plan["ocean_cells"] = [Vector2i(0, 0)]
	sample_ocean_plan["ocean_cell_lookup"] = {0: true}
	var ocean_sample := WaterRegionBuilder.sample_water(sample_ocean_plan, Vector3(1.0, 0.0, 1.0))
	if not bool(ocean_sample.get("in_water", false)) or String(ocean_sample.get("kind", "")) != "ocean":
		push_error("SIMPLE_TERRAIN_LAB_FAILED: generated coastal ocean sampling did not detect the ocean.")
		quit(1)
		return
	var dry_sample := WaterRegionBuilder.sample_water(sample_river_plan, Vector3(20.0, 2.0, 20.0))
	if bool(dry_sample.get("in_water", false)):
		push_error("SIMPLE_TERRAIN_LAB_FAILED: generated region sampler reported water outside the region.")
		quit(1)
		return

	# Verify the actual world builder registers and samples its generated
	# coastal and dryland regions, not only isolated hand-built plans.
	var world_builder_script: Script = preload("res://terres_infinies/world_builder.gd")
	var generated_world := world_builder_script.new() as Node3D
	scene_root.add_child(generated_world)
	await process_frame
	await create_timer(0.6).timeout
	var coastal_terrain := generated_world.get_node_or_null("CoastalReachTerrain") as Node3D
	var dryland_terrain := generated_world.get_node_or_null("WesternDrylandsTerrain") as Node3D
	var generated_network := generated_world.get_node_or_null("WaterNetwork")
	if coastal_terrain == null or dryland_terrain == null or generated_network == null:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: world builder did not create both procedural biome regions.")
		quit(1)
		return
	var registered_plans: Array = generated_network.get("generated_region_plans")
	if registered_plans.size() != 2:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: generated biome water plans were not registered with the world water network.")
		quit(1)
		return
	var registered_coast: Dictionary = registered_plans[0]
	var registered_dryland: Dictionary = registered_plans[1]
	var registered_coast_ocean_cells: Array = registered_coast.get("ocean_cells", [])
	var registered_dryland_ocean_cells: Array = registered_dryland.get("ocean_cells", [])
	if registered_coast_ocean_cells.size() < 99 or not registered_dryland_ocean_cells.is_empty():
		push_error("SIMPLE_TERRAIN_LAB_FAILED: coastal and desert region water balance is incorrect.")
		quit(1)
		return
	var registered_coast_cell: Vector2i = registered_coast["ocean_cells"][0]
	var registered_origin: Vector3 = registered_coast["world_origin"]
	var registered_cell_size := float(registered_coast["cell_size"])
	var world_coast_sample := generated_network.call(
		"sample_water",
		registered_origin + Vector3((float(registered_coast_cell.x) + 0.5) * registered_cell_size, -0.9, (float(registered_coast_cell.y) + 0.5) * registered_cell_size)
	) as Dictionary
	if not bool(world_coast_sample.get("in_water", false)) or String(world_coast_sample.get("kind", "")) != "ocean":
		push_error("SIMPLE_TERRAIN_LAB_FAILED: world water network did not sample its generated coastal region.")
		quit(1)
		return

	print("SIMPLE_TERRAIN_LAB_OK chunks=", chunks.get_child_count(), " collision=", collision.shape.get_class(), " water_meshes=", generated_water.get_child_count(), " mountain_waterfalls=", generated_waterfalls, " coastal_ocean_tiles=", generated_ocean_tiles, " runtime_sampling=ok", " world_regions=2")
	mountain_water.free()
	coastal_water.free()
	scene_root.queue_free()
	await process_frame
	quit(0)
