extends SceneTree

func _initialize() -> void:
	call_deferred("_run_world_water_test")

func _run_world_water_test() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "WorldWaterIntegrationLab"
	get_root().add_child(scene_root)

	var world_script: Script = preload("res://terres_infinies/world_builder.gd")
	var world := world_script.new() as Node3D
	scene_root.add_child(world)
	await process_frame
	await create_timer(0.6).timeout
	await process_frame

	var coastal_terrain := world.get_node_or_null("CoastalReachTerrain") as Node3D
	var dryland_terrain := world.get_node_or_null("WesternDrylandsTerrain") as Node3D
	var coastal_water := world.get_node_or_null("CoastalReachWater") as Node3D
	var dryland_water := world.get_node_or_null("WesternDrylandsWater") as Node3D
	var network := world.get_node_or_null("WaterNetwork")
	if coastal_terrain == null or dryland_terrain == null or coastal_water == null or dryland_water == null or network == null:
		push_error("WORLD_WATER_LAB_FAILED: both generated biome regions and their water nodes must exist.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	var coastal_chunks := coastal_terrain.get_node_or_null("ST_ChunksContainer") as Node3D
	var dryland_chunks := dryland_terrain.get_node_or_null("ST_ChunksContainer") as Node3D
	if coastal_chunks == null or dryland_chunks == null or coastal_chunks.get_child_count() != 4 or dryland_chunks.get_child_count() != 4:
		push_error("WORLD_WATER_LAB_FAILED: coastal and dryland terrain LOD chunks are incomplete.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	# Every biome now uses a 129x129 heightfield; verify meaningful relief
	# instead of accepting a flat placeholder plane as a completed landscape.
	for region_name in ["CoastalReachTerrain", "WesternDrylandsTerrain", "NorthernHighlandsTerrain", "EasternWetlandsTerrain", "SouthernCoastTerrain"]:
		var terrain_node := world.get_node_or_null(region_name) as Node3D
		var terrain_heightmap := terrain_node.get("heightmap_texture") as Texture2D if terrain_node != null else null
		var terrain_normal := terrain_node.get("texture_0_normal") as Texture2D if terrain_node != null else null
		if terrain_normal == null or terrain_normal.get_width() != 512 or terrain_normal.get_height() != 512:
			push_error("WORLD_WATER_LAB_FAILED: biome terrain normal map is missing or below 512x512: " + region_name)
			scene_root.queue_free()
			await process_frame
			quit(1)
			return
		var terrain_image := terrain_heightmap.get_image() if terrain_heightmap != null else null
		if terrain_image == null or terrain_image.get_width() != 129 or terrain_image.get_height() != 129:
			push_error("WORLD_WATER_LAB_FAILED: biome terrain must use a 129x129 high-resolution heightfield: " + region_name)
			scene_root.queue_free()
			await process_frame
			quit(1)
			return
		var lowest_height := 1.0
		var highest_height := 0.0
		for sample_z in range(0, 129, 4):
			for sample_x in range(0, 129, 4):
				var sample_height := terrain_image.get_pixel(sample_x, sample_z).r
				lowest_height = minf(lowest_height, sample_height)
				highest_height = maxf(highest_height, sample_height)
		if highest_height - lowest_height < 0.055:
			push_error("WORLD_WATER_LAB_FAILED: biome heightfield lacks meaningful hills, basins or ridges: " + region_name)
			scene_root.queue_free()
			await process_frame
			quit(1)
			return

	# Adjacent biome heightfields must meet at a shared elevation so the
	# generated world does not show open cracks or abrupt tile steps.
	var seam_pairs := [
		{"a": "CoastalReachTerrain", "b": "EasternWetlandsTerrain", "axis": "east_west"},
		{"a": "EasternWetlandsTerrain", "b": "SouthernCoastTerrain", "axis": "north_south"}
	]
	for seam in seam_pairs:
		var terrain_a := world.get_node_or_null(String(seam["a"])) as Node3D
		var terrain_b := world.get_node_or_null(String(seam["b"])) as Node3D
		var image_a := (terrain_a.get("heightmap_texture") as Texture2D).get_image()
		var image_b := (terrain_b.get("heightmap_texture") as Texture2D).get_image()
		for sample in range(129):
			var height_a := image_a.get_pixel(128, sample).r if seam["axis"] == "east_west" else image_a.get_pixel(sample, 128).r
			var height_b := image_b.get_pixel(0, sample).r if seam["axis"] == "east_west" else image_b.get_pixel(sample, 0).r
			if absf(height_a - height_b) > 0.06:
				push_error("WORLD_WATER_LAB_FAILED: adjacent biome borders contain a visible height discontinuity.")
				scene_root.queue_free()
				await process_frame
				quit(1)
				return

	# Each generated biome must receive a terrain-conforming main trail with connected route spurs.
	var generated_trails := 0
	for world_node in world.get_children():
		if String(world_node.name).begins_with("BiomeTrail_"):
			var trail_mesh := world_node as MeshInstance3D
			if trail_mesh == null or trail_mesh.mesh == null or trail_mesh.mesh.get_surface_count() == 0 or trail_mesh.mesh.get_faces().size() < 900:
				push_error("WORLD_WATER_LAB_FAILED: biome route network is missing connected trail geometry.")
				scene_root.queue_free()
				await process_frame
				quit(1)
				return
			generated_trails += 1
	if generated_trails != 5:
		push_error("WORLD_WATER_LAB_FAILED: every generated biome must contain a terrain trail.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	var plans: Array = network.get("generated_region_plans")
	if plans.size() != 5:
		push_error("WORLD_WATER_LAB_FAILED: WaterNetwork did not register all five generated biome plans.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var coastal_plan: Dictionary = {}
	var dryland_plan: Dictionary = {}
	var mountain_plan: Dictionary = {}
	var wetland_plan: Dictionary = {}
	var southern_coast_plan: Dictionary = {}
	for plan_value in plans:
		var plan: Dictionary = plan_value
		match String(plan.get("region_id", "")):
			"CoastalReach":
				coastal_plan = plan
			"WesternDrylands":
				dryland_plan = plan
			"NorthernHighlands":
				mountain_plan = plan
			"EasternWetlands":
				wetland_plan = plan
			"SouthernCoast":
				southern_coast_plan = plan
	if coastal_plan.is_empty() or dryland_plan.is_empty() or mountain_plan.is_empty() or wetland_plan.is_empty() or southern_coast_plan.is_empty():
		push_error("WORLD_WATER_LAB_FAILED: generated region identifiers are missing.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var coastal_origin: Vector3 = coastal_plan.get("world_origin", Vector3.ZERO)
	var grid_cell_width := int(coastal_plan.get("grid_width", 0))
	var grid_cell_depth := int(coastal_plan.get("grid_depth", 0))
	var grid_cell_size := float(coastal_plan.get("cell_size", 0.0))
	var outside_coastal_sample := WaterRegionBuilder.sample_water(
		coastal_plan,
		coastal_origin + Vector3(float(grid_cell_width) * grid_cell_size + 0.1, 0.0, float(grid_cell_depth) * grid_cell_size * 0.5)
	)
	if bool(outside_coastal_sample.get("in_water", false)):
		push_error("WORLD_WATER_LAB_FAILED: water sampling extends beyond the generated water-cell grid.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var coastal_ocean_cells_for_boundary: Array = coastal_plan.get("ocean_cells", [])
	if coastal_ocean_cells_for_boundary.is_empty():
		push_error("WORLD_WATER_LAB_FAILED: coastal ocean edge cells are missing.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var last_ocean_cell: Vector2i = coastal_ocean_cells_for_boundary[coastal_ocean_cells_for_boundary.size() - 1]
	var last_ocean_sample := WaterRegionBuilder.sample_water(
		coastal_plan,
		coastal_origin + Vector3((float(last_ocean_cell.x) + 0.5) * grid_cell_size, float(coastal_plan.get("sea_level", -0.35)) + 0.04, (float(last_ocean_cell.y) + 0.5) * grid_cell_size)
	)
	if not bool(last_ocean_sample.get("in_water", false)) or String(last_ocean_sample.get("kind", "")) != "ocean":
		push_error("WORLD_WATER_LAB_FAILED: the outermost generated ocean cell is not sampled as water.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	var mountain_waterfalls: Array = mountain_plan.get("waterfall_edges", [])
	var wetland_wet_cells := int(wetland_plan.get("wet_cell_count", 0))
	var dryland_wet_cells := int(dryland_plan.get("wet_cell_count", 0))
	var southern_ocean_cells: Array = southern_coast_plan.get("ocean_cells", [])
	print("WORLD_WATER_STATS mountain_waterfalls=", mountain_waterfalls.size(), " wetland_wet_cells=", wetland_wet_cells, " desert_wet_cells=", dryland_wet_cells, " southern_ocean_cells=", southern_ocean_cells.size())
	if mountain_waterfalls.is_empty() or wetland_wet_cells <= dryland_wet_cells or southern_ocean_cells.is_empty():
		push_error("WORLD_WATER_LAB_FAILED: mountain waterfalls, wetland water and second coastal ocean are not balanced.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	var mountain_water := world.get_node_or_null("NorthernHighlandsWater") as Node3D
	var generated_mountain_waterfalls := 0
	if mountain_water == null:
		push_error("WORLD_WATER_LAB_FAILED: northern highland water geometry is missing.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	for mountain_water_node in mountain_water.get_children():
		if String(mountain_water_node.name).begins_with("GeneratedWaterfall_"):
			generated_mountain_waterfalls += 1
	if generated_mountain_waterfalls != mountain_waterfalls.size():
		push_error("WORLD_WATER_LAB_FAILED: planned highland waterfalls were not materialized.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var generated_waterfall_foam := 0
	var generated_waterfall_spray := 0
	var generated_waterfall_audio := 0
	for waterfall_node in mountain_water.get_children():
		var node_name := String(waterfall_node.name)
		if node_name.begins_with("GeneratedWaterfallFoam_"):
			generated_waterfall_foam += 1
		elif node_name.begins_with("GeneratedWaterfallSpray_"):
			generated_waterfall_spray += 1
		elif node_name.begins_with("GeneratedWaterfallAmbience_"):
			var waterfall_audio := waterfall_node as AudioStreamPlayer3D
			if waterfall_audio == null or waterfall_audio.stream == null or waterfall_audio.max_distance <= 0.0:
				push_error("WORLD_WATER_LAB_FAILED: generated waterfalls must have spatial ambience audio.")
				scene_root.queue_free()
				await process_frame
				quit(1)
				return
			generated_waterfall_audio += 1
		elif node_name.begins_with("GeneratedWaterfall_"):
			var waterfall_mesh := waterfall_node as MeshInstance3D
			var waterfall_material := waterfall_mesh.material_override as ShaderMaterial if waterfall_mesh != null else null
			if waterfall_material == null or waterfall_material.shader == null or not waterfall_material.shader.resource_path.ends_with("generated_waterfall.gdshader"):
				push_error("WORLD_WATER_LAB_FAILED: generated highland waterfalls must use their dedicated flowing-water shader.")
				scene_root.queue_free()
				await process_frame
				quit(1)
				return
	if generated_waterfall_foam != mountain_waterfalls.size() or generated_waterfall_spray != mountain_waterfalls.size() or generated_waterfall_audio != mountain_waterfalls.size():
		push_error("WORLD_WATER_LAB_FAILED: every generated waterfall must include plunge-pool foam, spray and spatial ambience audio.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	var extra_region_names := ["NorthernHighlandsTerrain", "EasternWetlandsTerrain", "SouthernCoastTerrain"]
	for region_name in extra_region_names:
		var region_terrain := world.get_node_or_null(region_name) as Node3D
		var region_chunks := region_terrain.get_node_or_null("ST_ChunksContainer") as Node3D if region_terrain != null else null
		if region_chunks == null or region_chunks.get_child_count() != 4:
			push_error("WORLD_WATER_LAB_FAILED: extra biome terrain chunks are incomplete: " + region_name)
			scene_root.queue_free()
			await process_frame
			quit(1)
			return

	var river_paths: Array = coastal_plan.get("river_paths", [])
	var ocean_cells: Array = coastal_plan.get("ocean_cells", [])
	if river_paths.is_empty() or ocean_cells.is_empty():
		push_error("WORLD_WATER_LAB_FAILED: coastal biome must contain a river and an ocean connection.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var path: Array = river_paths[0]
	if path.size() < 2:
		push_error("WORLD_WATER_LAB_FAILED: generated coastal river path is too short.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var from_cell: Vector2i = path[0]
	var to_cell: Vector2i = path[1]
	var grid_width := int(coastal_plan.get("grid_width", 0))
	var cell_size := float(coastal_plan.get("cell_size", 0.0))
	var origin: Vector3 = coastal_plan.get("world_origin", Vector3.ZERO)
	var elevations: PackedFloat32Array = coastal_plan.get("elevations", PackedFloat32Array())
	var from_index := from_cell.y * grid_width + from_cell.x
	var to_index := to_cell.y * grid_width + to_cell.x
	var river_position := Vector3(
		origin.x + (float(from_cell.x) + float(to_cell.x)) * 0.5 * cell_size,
		(elevations[from_index] + elevations[to_index]) * 0.5 + 0.055,
		origin.z + (float(from_cell.y) + float(to_cell.y)) * 0.5 * cell_size
	)
	var river_sample: Dictionary = world.call("get_water_sample", river_position)
	if not bool(river_sample.get("in_water", false)) or String(river_sample.get("kind", "")) != "river":
		push_error("WORLD_WATER_LAB_FAILED: player water sampling does not detect the generated coastal river.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var carved_elevations: PackedFloat32Array = coastal_plan.get("terrain_elevations", PackedFloat32Array())
	var coastal_heightmap := coastal_terrain.get("heightmap_texture") as Texture2D
	var carved_image := coastal_heightmap.get_image() if coastal_heightmap != null else null
	if carved_elevations.size() != elevations.size() or carved_image == null or carved_image.is_empty():
		push_error("WORLD_WATER_LAB_FAILED: carved riverbed heightmap data is missing.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return
	var carved_from_height := origin.y + carved_image.get_pixel(from_cell.x, from_cell.y).r * 14.0
	var carved_to_height := origin.y + carved_image.get_pixel(to_cell.x, to_cell.y).r * 14.0
	var expected_from_height := carved_elevations[from_index]
	var expected_to_height := carved_elevations[to_index]
	var riverbed_drop := ((elevations[from_index] - carved_from_height) + (elevations[to_index] - carved_to_height)) * 0.5
	var river_water_clearance := float(river_sample.get("surface_height", -INF)) - ((carved_from_height + carved_to_height) * 0.5)
	if absf(carved_from_height - expected_from_height) > 0.03 or absf(carved_to_height - expected_to_height) > 0.03 or riverbed_drop < 0.40 or river_water_clearance < 0.40:
		push_error("WORLD_WATER_LAB_FAILED: the generated river does not sit above its carved terrain bed.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	var ocean_cell: Vector2i = ocean_cells[0]
	var sea_level := float(coastal_plan.get("sea_level", -0.39))
	var ocean_position := Vector3(
		origin.x + (float(ocean_cell.x) + 0.5) * cell_size,
		sea_level + 0.04,
		origin.z + (float(ocean_cell.y) + 0.5) * cell_size
	)
	var ocean_sample: Dictionary = world.call("get_water_sample", ocean_position)
	if not bool(ocean_sample.get("in_water", false)) or String(ocean_sample.get("kind", "")) != "ocean":
		push_error("WORLD_WATER_LAB_FAILED: player water sampling does not detect the connected coastal ocean.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	var ocean_surface := coastal_water.get_node_or_null("GeneratedCoastalOceanSurface") as MeshInstance3D
	if ocean_surface == null or ocean_surface.mesh == null or ocean_surface.mesh.get_faces().size() != ocean_cells.size() * 6:
		push_error("WORLD_WATER_LAB_FAILED: coastal ocean cells were not rendered as a merged surface.")
		scene_root.queue_free()
		await process_frame
		quit(1)
		return

	for region_water in [coastal_water, dryland_water, world.get_node_or_null("NorthernHighlandsWater"), world.get_node_or_null("EasternWetlandsWater"), world.get_node_or_null("SouthernCoastWater")]:
		for water_node in region_water.get_children():
			var node_name := String(water_node.name)
			# Waterfalls and plunge-pool effects intentionally use dedicated
			# lightweight shaders/materials; Boujie is for river/lake/ocean sheets.
			if node_name.begins_with("GeneratedWaterfall_") or node_name.begins_with("GeneratedWaterfallFoam_") or node_name.begins_with("GeneratedWaterfallSpray_") or node_name.begins_with("GeneratedWaterfallAmbience_"):
				continue
			var water_mesh := water_node as MeshInstance3D
			var water_material := water_mesh.material_override as ShaderMaterial if water_mesh != null else null
			if water_mesh == null or water_mesh.mesh == null or water_mesh.mesh.get_surface_count() == 0 or water_material == null or water_material.shader == null:
				push_error("WORLD_WATER_LAB_FAILED: generated river, lake or ocean mesh is missing its Boujie shader.")
				scene_root.queue_free()
				await process_frame
				quit(1)
				return

	print("WORLD_WATER_LAB_OK regions=", plans.size(), " coastal_rivers=", river_paths.size(), " coastal_ocean_cells=", ocean_cells.size(), " desert_dry_land=", dryland_plan.get("dry_land_ratio", -1.0), " mountain_waterfalls=", generated_mountain_waterfalls, " wetland_wet_cells=", wetland_wet_cells, " southern_ocean_cells=", southern_ocean_cells.size())
	scene_root.queue_free()
	await process_frame
	quit(0)
