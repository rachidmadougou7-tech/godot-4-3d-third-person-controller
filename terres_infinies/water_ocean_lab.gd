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

	print("BOUJIE_WATER_LAB_OK generated_meshes=%d" % generated_meshes)
	get_tree().quit(0)
