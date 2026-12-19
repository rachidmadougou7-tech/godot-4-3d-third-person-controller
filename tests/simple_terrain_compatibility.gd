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
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true
	scene_root.add_child(camera)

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

	print("SIMPLE_TERRAIN_LAB_OK chunks=", chunks.get_child_count(), " collision=", collision.shape.get_class())
	quit(0)
