extends Node3D

func _ready() -> void:
	var camera := get_node("Camera3D") as Camera3D
	camera.look_at(Vector3.ZERO, Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame

	var ocean := get_node("Ocean") as Node3D
	var generated_meshes := 0
	for child in ocean.get_children():
		if child is MeshInstance3D and String(child.name).begins_with("_gen_"):
			generated_meshes += 1

	var water_material := ocean.get("material") as ShaderMaterial
	if generated_meshes < 2:
		push_error("BOUJIE_WATER_LAB_FAILED: expected generated ocean LOD meshes.")
		get_tree().quit(1)
		return
	if water_material == null or water_material.shader == null:
		push_error("BOUJIE_WATER_LAB_FAILED: ocean ShaderMaterial is missing.")
		get_tree().quit(1)
		return

	var water_network := preload("res://terres_infinies/water_network.gd").new()
	water_network.name = "WaterNetworkSmokeTest"
	add_child(water_network)
	await get_tree().process_frame

	var lake_sample: Dictionary = water_network.sample_water(Vector3(19.0, 0.0, 0.0))
	var lake_dive_sample: Dictionary = water_network.sample_water(Vector3(19.0, -1.5, 0.0))
	var river_sample: Dictionary = water_network.sample_water(Vector3(-6.0, 0.0, -6.7))
	var river_current: Vector3 = river_sample.get("current", Vector3.ZERO)
	var ocean_sample: Dictionary = water_network.sample_water(Vector3(0.0, -0.35, 50.0))
	var ocean_region := water_network.get_node_or_null("BoujieInfiniteOcean") as Node3D
	var waterfall := water_network.get_node_or_null("Cliff waterfall") as MeshInstance3D
	if absf(float(lake_sample.get("surface_height", 99.0)) - 0.02) > 0.001:
		push_error("BOUJIE_WATER_LAB_FAILED: lake surface is not aligned with the shoreline datum.")
		get_tree().quit(1)
		return
	if absf(float(river_sample.get("surface_height", 99.0)) - 0.02) > 0.001:
		push_error("BOUJIE_WATER_LAB_FAILED: river surface is not aligned with the riverbank datum.")
		get_tree().quit(1)
		return
	if not bool(lake_sample.get("in_water", false)):
		push_error("BOUJIE_WATER_LAB_FAILED: lake sample was not detected.")
		get_tree().quit(1)
		return
	if bool(lake_sample.get("underwater", false)) or not bool(lake_dive_sample.get("underwater", false)):
		push_error("BOUJIE_WATER_LAB_FAILED: underwater depth threshold is incorrect.")
		get_tree().quit(1)
		return
	if not bool(river_sample.get("in_water", false)) or river_current.length() < 0.1:
		push_error("BOUJIE_WATER_LAB_FAILED: river sample or current was not detected.")
		get_tree().quit(1)
		return
	if waterfall == null or waterfall.mesh == null:
		push_error("BOUJIE_WATER_LAB_FAILED: waterfall mesh is missing.")
		get_tree().quit(1)
		return
	var waterfall_spray := water_network.get_node_or_null("WaterfallSprayFX") as CPUParticles3D
	var plunge_pool := water_network.get_node_or_null("WaterfallPlungePoolFoam") as MeshInstance3D
	if waterfall_spray == null or waterfall_spray.mesh == null or plunge_pool == null:
		push_error("BOUJIE_WATER_LAB_FAILED: waterfall spray or plunge-pool foam is missing.")
		get_tree().quit(1)
		return
	var foam_material := plunge_pool.material_override as ShaderMaterial
	if foam_material == null or foam_material.shader == null:
		push_error("BOUJIE_WATER_LAB_FAILED: animated plunge-pool foam shader is missing.")
		get_tree().quit(1)
		return
	for bed_name in ["LakebedTerrain", "OceanbedTerrain"]:
		var bed := water_network.get_node_or_null(bed_name) as MeshInstance3D
		var bed_body := bed.get_node_or_null(bed_name + "Collision") as StaticBody3D if bed != null else null
		var bed_collision := bed_body.get_node_or_null("CollisionShape3D") as CollisionShape3D if bed_body != null else null
		print("UNDERWATER_BED_CHECK ", bed_name, " node=", bed != null, " mesh=", bed.mesh != null if bed != null else false, " surfaces=", bed.mesh.get_surface_count() if bed != null and bed.mesh != null else -1, " faces=", bed.mesh.get_faces().size() if bed != null and bed.mesh != null else -1, " body=", bed_body != null, " collision=", bed_collision != null, " shape=", bed_collision.shape != null if bed_collision != null else false)
		if bed == null or bed.mesh == null or bed.mesh.get_faces().is_empty() or bed_collision == null or bed_collision.shape == null:
			push_error("BOUJIE_WATER_LAB_FAILED: underwater terrain mesh or collision is missing: " + bed_name)
			get_tree().quit(1)
			return
	for ambience_name in ["OceanAmbience", "WaterfallAmbience", "RiverAmbience", "LakeAmbience"]:
		var ambience := water_network.get_node_or_null(ambience_name) as AudioStreamPlayer3D
		var ambience_stream := ambience.stream as AudioStreamWAV if ambience != null else null
		if ambience == null or ambience_stream == null or ambience_stream.data.size() < 4 or ambience_stream.loop_mode != AudioStreamWAV.LOOP_FORWARD:
			push_error("BOUJIE_WATER_LAB_FAILED: procedural spatial water ambience is missing or not looped: " + ambience_name)
			get_tree().quit(1)
			return
		var audio_bytes := ambience_stream.data
		var last_sample := audio_bytes.size() - 2
		if audio_bytes[0] != audio_bytes[last_sample] or audio_bytes[1] != audio_bytes[last_sample + 1] or ambience_stream.loop_end != audio_bytes.size() / 2:
			push_error("BOUJIE_WATER_LAB_FAILED: water ambience loop boundary is not seamless: " + ambience_name)
			get_tree().quit(1)
			return
	if not bool(ocean_sample.get("in_water", false)) or ocean_region == null:
		push_error("BOUJIE_WATER_LAB_FAILED: coastal ocean region was not detected.")
		get_tree().quit(1)
		return

	var grid_width := 24
	var grid_depth := 24
	var elevations := PackedFloat32Array()
	for z in range(grid_depth):
		for x in range(grid_width):
			var height := 18.0 - float(z) * 0.7 + absf(float(x) - 12.0) * 0.18
			if x == 6 and z == 14:
				height -= 6.0
			if z == grid_depth - 1:
				height = -1.0 + absf(float(x) - 12.0) * 0.04
			elevations.append(height)

	var tropical_plan := WaterDistributionPlanner.build_plan(elevations, grid_width, grid_depth, 1.0, &"tropical_forest", 123, 0.0)
	var repeat_plan := WaterDistributionPlanner.build_plan(elevations, grid_width, grid_depth, 1.0, &"tropical_forest", 123, 0.0)
	var coastal_plan := WaterDistributionPlanner.build_plan(elevations, grid_width, grid_depth, 1.0, &"coastal", 123, 0.0)
	var tropical_profile := WaterRegionProfiles.get_profile(&"tropical_forest")
	var desert_profile := WaterRegionProfiles.get_profile(&"desert")
	var wetland_profile := WaterRegionProfiles.get_profile(&"wetland")
	var mountain_profile := WaterRegionProfiles.get_profile(&"mountain")
	var arid_profile := WaterRegionProfiles.get_profile(&"arid")
	var savanna_profile := WaterRegionProfiles.get_profile(&"savanna")
	var volcanic_profile := WaterRegionProfiles.get_profile(&"volcanic")
	var desert_plan := WaterDistributionPlanner.build_plan(elevations, grid_width, grid_depth, 1.0, &"desert", 123, 0.0)
	var wetland_plan := WaterDistributionPlanner.build_plan(elevations, grid_width, grid_depth, 1.0, &"wetland", 123, 0.0)
	if not bool(tropical_plan.get("valid", false)) or tropical_plan.get("river_paths", []).is_empty():
		push_error("BOUJIE_WATER_LAB_FAILED: biome planner did not produce a river path.")
		get_tree().quit(1)
		return
	if float(tropical_plan.get("dry_land_ratio", 0.0)) < 0.5:
		push_error("BOUJIE_WATER_LAB_FAILED: planner flooded too much of the region.")
		get_tree().quit(1)
		return
	if tropical_plan.get("river_paths", []).size() != repeat_plan.get("river_paths", []).size():
		push_error("BOUJIE_WATER_LAB_FAILED: seeded water plan is not deterministic.")
		get_tree().quit(1)
		return
	if float(desert_profile["river_roll"]) >= float(tropical_profile["river_roll"]):
		push_error("BOUJIE_WATER_LAB_FAILED: desert profile is not drier than tropical forest.")
		get_tree().quit(1)
		return
	if float(wetland_profile["river_roll"]) <= float(tropical_profile["river_roll"]) or float(wetland_profile["lake_roll"]) <= float(tropical_profile["lake_roll"]):
		push_error("BOUJIE_WATER_LAB_FAILED: wetland profile is not wetter than tropical forest.")
		get_tree().quit(1)
		return
	if int(mountain_profile["waterfall_min_drop"]) >= int(desert_profile["waterfall_min_drop"]):
		push_error("BOUJIE_WATER_LAB_FAILED: mountain waterfall threshold is not lower than desert threshold.")
		get_tree().quit(1)
		return
	if float(arid_profile["river_roll"]) >= float(savanna_profile["river_roll"]) or float(savanna_profile["river_roll"]) >= float(tropical_profile["river_roll"]):
		push_error("BOUJIE_WATER_LAB_FAILED: dry-biome water frequency ordering is incorrect.")
		get_tree().quit(1)
		return
	if float(volcanic_profile["river_roll"]) >= float(savanna_profile["river_roll"]) or not bool(WaterRegionProfiles.get_profile(&"coastal")["ocean_edge_enabled"]):
		push_error("BOUJIE_WATER_LAB_FAILED: volcanic or coastal water profile is incorrect.")
		get_tree().quit(1)
		return
	if not bool(desert_plan.get("valid", false)) or not bool(wetland_plan.get("valid", false)):
		push_error("BOUJIE_WATER_LAB_FAILED: dry/wet biome plans are invalid.")
		get_tree().quit(1)
		return
	if float(desert_plan.get("dry_land_ratio", 0.0)) <= float(wetland_plan.get("dry_land_ratio", 0.0)):
		push_error("BOUJIE_WATER_LAB_FAILED: desert did not retain more dry land than wetland.")
		get_tree().quit(1)
		return
	for plan in [tropical_plan, desert_plan, wetland_plan, coastal_plan]:
		var wet_count := int(plan.get("wet_cell_count", -1))
		var dry_ratio := float(plan.get("dry_land_ratio", -1.0))
		if wet_count < 0 or wet_count > grid_width * grid_depth or absf(dry_ratio - (1.0 - float(wet_count) / float(grid_width * grid_depth))) > 0.0001:
			push_error("BOUJIE_WATER_LAB_FAILED: biome water coverage is not a unique-cell ratio.")
			get_tree().quit(1)
			return
	if coastal_plan.get("ocean_edge_cells", []).is_empty():
		push_error("BOUJIE_WATER_LAB_FAILED: coastal biome did not detect an ocean edge.")
		get_tree().quit(1)
		return

	var fish_count := 0
	var vegetation_count := 0
	for child in water_network.get_children():
		if String(child.name).begins_with("Fish_"):
			fish_count += 1
		if String(child.name).begins_with("UnderwaterSeagrass_"):
			vegetation_count += 1
	var ruin_lintel := water_network.get_node_or_null("Submerged ruin lintel")
	print("ECOLOGY_DEBUG fish=%d vegetation=%d ruin=%s direct_children=%d" % [fish_count, vegetation_count, str(ruin_lintel != null), water_network.get_child_count()])
	if fish_count < 6:
		push_error("BOUJIE_WATER_LAB_FAILED: fish count is %d." % fish_count)
		get_tree().quit(1)
		return

	var test_fish := water_network.get_node_or_null("Fish_00") as Node3D
	var fish_tail := test_fish.get_node_or_null("Fish tail") as Node3D if test_fish != null else null
	if test_fish == null or fish_tail == null:
		push_error("BOUJIE_WATER_LAB_FAILED: animated fish tail is missing.")
		get_tree().quit(1)
		return
	test_fish.set("phase", 0.4)
	test_fish.call("_process", 0.05)
	if absf(fish_tail.rotation.y) < 0.001:
		push_error("BOUJIE_WATER_LAB_FAILED: fish tail animation did not move.")
		get_tree().quit(1)
		return
	var caustics_shader := load("res://terres_infinies/underwater_caustics.gdshader") as Shader
	if caustics_shader == null:
		push_error("BOUJIE_WATER_LAB_FAILED: underwater caustics shader failed to load.")
		get_tree().quit(1)
		return
	if vegetation_count < 20:
		push_error("BOUJIE_WATER_LAB_FAILED: seagrass count is %d." % vegetation_count)
		get_tree().quit(1)
		return
	if ruin_lintel == null:
		push_error("BOUJIE_WATER_LAB_FAILED: submerged ruin lintel is missing.")
		get_tree().quit(1)
		return

	# Exercise the actual player dive controller at the depth boundary, not only
	# the water sampler. This guards against the repeated down-impulse bug.
	var swimmer := preload("res://terres_infinies/player_controller.gd").new() as CharacterBody3D
	add_child(swimmer)
	var bubble_fx := swimmer.get_node_or_null("UnderwaterBubbles") as CPUParticles3D
	if bubble_fx == null:
		push_error("BOUJIE_WATER_LAB_FAILED: underwater bubble particles are missing.")
		get_tree().quit(1)
		return
	for feedback_name in ["WaterEntrySplash", "WaterDiveSound"]:
		var feedback := swimmer.get_node_or_null(feedback_name) as AudioStreamPlayer3D
		var feedback_stream := feedback.stream as AudioStreamWAV if feedback != null else null
		if feedback == null or feedback_stream == null or feedback_stream.data.is_empty() or feedback_stream.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			push_error("BOUJIE_WATER_LAB_FAILED: water transition sound is missing: " + feedback_name)
			get_tree().quit(1)
			return
	bubble_fx.emitting = true
	if not bubble_fx.emitting:
		push_error("BOUJIE_WATER_LAB_FAILED: underwater bubble particles could not be enabled.")
		get_tree().quit(1)
		return
	var left_arm := swimmer.get_node_or_null("TemporaryExplorerAvatar/Left arm") as MeshInstance3D
	var right_arm := swimmer.get_node_or_null("TemporaryExplorerAvatar/Right arm") as MeshInstance3D
	if left_arm == null or right_arm == null:
		push_error("BOUJIE_WATER_LAB_FAILED: player limb animation rig is missing.")
		get_tree().quit(1)
		return
	swimmer.set("_time", 0.5)
	swimmer.set("state", 4)
	swimmer.call("_animate_avatar", Vector3.ZERO)
	if absf(left_arm.rotation.x) + absf(right_arm.rotation.x) < 0.1:
		push_error("BOUJIE_WATER_LAB_FAILED: swimming arm cycle did not animate.")
		get_tree().quit(1)
		return
	swimmer.set("state", 5)
	swimmer.call("_animate_avatar", Vector3.ZERO)
	if absf(left_arm.rotation.x - right_arm.rotation.x) < 0.01:
		push_error("BOUJIE_WATER_LAB_FAILED: diving arm posture did not animate.")
		get_tree().quit(1)
		return
	swimmer.global_position = Vector3(19.0, -4.0, 0.0)
	swimmer.set("_water_depth_limit", -2.55)
	swimmer.set("_water_surface_height", 0.02)
	swimmer.set("velocity", Vector3(0.0, -1.0, 0.0))
	swimmer.call("_swim_move", Vector3.ZERO, 0.016, true)
	if absf(swimmer.global_position.y - (-2.51)) > 0.001 or absf(swimmer.velocity.y) > 0.001:
		push_error("BOUJIE_WATER_LAB_FAILED: dive controller did not clamp at the depth limit.")
		get_tree().quit(1)
		return

	print("BOUJIE_WATER_LAB_OK ocean_meshes=%d lake=ok underwater=ok river=ok current=ok waterfall=ok coast=ok biome_planner=ok ecology=ok dive_depth_clamp=ok" % generated_meshes)
	get_tree().quit(0)
