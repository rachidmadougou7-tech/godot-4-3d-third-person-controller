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
	var lake_dive_sample: Dictionary = water_network.sample_water(Vector3(19.0, -1.0, 0.0))
	var river_sample: Dictionary = water_network.sample_water(Vector3(-6.0, 0.0, -6.7))
	var river_current: Vector3 = river_sample.get("current", Vector3.ZERO)
	var ocean_sample: Dictionary = water_network.sample_water(Vector3(0.0, -0.35, 50.0))
	var ocean_region := water_network.get_node_or_null("BoujieInfiniteOcean") as Node3D
	var waterfall := water_network.get_node_or_null("Cliff waterfall") as MeshInstance3D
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
	if not bool(ocean_sample.get("in_water", false)) or ocean_region == null:
		push_error("BOUJIE_WATER_LAB_FAILED: coastal ocean region was not detected.")
		get_tree().quit(1)
		return

	print("BOUJIE_WATER_LAB_OK ocean_meshes=%d lake=ok underwater=ok river=ok current=ok waterfall=ok coast=ok" % generated_meshes)
	get_tree().quit(0)
