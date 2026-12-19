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

	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.06, 0.34, 0.43, 0.78)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.22
	var generated_water := WaterRegionBuilder.build_water_nodes(region_plan, water_material)
	if generated_water == null:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: water plan could not generate region water meshes.")
		quit(1)
		return
	scene_root.add_child(generated_water)
	var expected_water_meshes := (region_plan.get("river_paths", []) as Array).size() + (region_plan.get("lake_cells", []) as Array).size()
	if generated_water.get_child_count() != expected_water_meshes or expected_water_meshes == 0:
		push_error("SIMPLE_TERRAIN_LAB_FAILED: planned rivers/lakes did not become water mesh nodes.")
		quit(1)
		return
	for water_node in generated_water.get_children():
		var water_mesh := water_node as MeshInstance3D
		if water_mesh == null or water_mesh.mesh == null or water_mesh.mesh.get_surface_count() == 0:
			push_error("SIMPLE_TERRAIN_LAB_FAILED: generated river/lake mesh is empty.")
			quit(1)
			return

	print("SIMPLE_TERRAIN_LAB_OK chunks=", chunks.get_child_count(), " collision=", collision.shape.get_class(), " water_meshes=", generated_water.get_child_count())
	quit(0)
