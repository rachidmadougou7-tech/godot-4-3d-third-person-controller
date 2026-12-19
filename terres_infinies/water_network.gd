extends Node3D

const LAKE_CENTER := Vector2(19.0, 0.0)
const LAKE_HALF_SIZE := Vector2(8.0, 9.0)
const LAKE_SURFACE := 0.02
const LAKE_DEPTH_LIMIT := -2.55
const RIVER_SURFACE := 0.02
const RIVER_WIDTH := 2.4
const RIVER_DEPTH_LIMIT := -0.12
const OCEAN_SURFACE := -0.35
const OCEAN_START_Z := 38.0
const OCEAN_DEPTH_LIMIT := -3.0

var generated_region_plans: Array[Dictionary] = []

var river_points := PackedVector3Array([
	Vector3(-13.8, RIVER_SURFACE, -8.0),
	Vector3(-10.0, RIVER_SURFACE, -7.8),
	Vector3(-6.0, RIVER_SURFACE, -6.7),
	Vector3(-2.0, RIVER_SURFACE, -5.0),
	Vector3(2.5, RIVER_SURFACE, -3.6),
	Vector3(6.5, RIVER_SURFACE, -2.0),
	Vector3(10.8, RIVER_SURFACE, -0.5)
])

func _ready() -> void:
	_build_ocean()
	_build_river_surface()
	_build_waterfall()
	_build_underwater_ecology()
	_build_water_audio()
	_build_underwater_terrain()

func _build_underwater_terrain() -> void:
	_build_bed_mesh("LakebedTerrain", Vector3(19.0, 0.0, 0.0), Vector2(42.0, 30.0), 1.1, 1.8, 0.34, 12041, 24)
	_build_bed_mesh("OceanbedTerrain", Vector3(0.0, 0.0, 70.0), Vector2(190.0, 64.0), 4.0, 1.6, 0.72, 12042, 32)

func _build_bed_mesh(
	node_name: String,
	center: Vector3,
	terrain_size: Vector2,
	edge_depth: float,
	center_depth: float,
	relief: float,
	seed_value: int,
	resolution: int
) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.055
	noise.fractal_octaves = 3
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(resolution):
		for x in range(resolution):
			var u0 := float(x) / float(resolution)
			var u1 := float(x + 1) / float(resolution)
			var v0 := float(z) / float(resolution)
			var v1 := float(z + 1) / float(resolution)
			var p00 := _bed_vertex(noise, u0, v0, terrain_size, edge_depth, center_depth, relief)
			var p10 := _bed_vertex(noise, u1, v0, terrain_size, edge_depth, center_depth, relief)
			var p01 := _bed_vertex(noise, u0, v1, terrain_size, edge_depth, center_depth, relief)
			var p11 := _bed_vertex(noise, u1, v1, terrain_size, edge_depth, center_depth, relief)
			_add_bed_triangle(surface, p00, p01, p10)
			_add_bed_triangle(surface, p10, p01, p11)
	surface.generate_normals()
	var mesh := surface.commit()
	var bed := MeshInstance3D.new()
	bed.name = node_name
	bed.mesh = mesh
	bed.position = center
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.20, 0.18, 1.0) if node_name == "LakebedTerrain" else Color(0.055, 0.12, 0.15, 1.0)
	material.roughness = 0.96
	material.vertex_color_use_as_albedo = true
	bed.material_override = material
	add_child(bed)

	var body := StaticBody3D.new()
	body.name = node_name + "_CollisionBody"
	var collision := CollisionShape3D.new()
	collision.name = "BedCollisionShape"
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	collision.shape = shape
	body.add_child(collision)
	bed.add_child(body)

func _bed_vertex(
	noise: FastNoiseLite,
	u: float,
	v: float,
	terrain_size: Vector2,
	edge_depth: float,
	center_depth: float,
	relief: float
) -> Dictionary:
	var x := (u - 0.5) * terrain_size.x
	var z := (v - 0.5) * terrain_size.y
	var basin := sin(PI * u) * sin(PI * v)
	var elevation := -edge_depth - basin * center_depth + noise.get_noise_2d(x, z) * relief
	var sediment := clampf(0.28 + basin * 0.34 + noise.get_noise_2d(x + 91.0, z - 37.0) * 0.12, 0.0, 1.0)
	var color := Color(0.055 + sediment * 0.10, 0.12 + sediment * 0.12, 0.13 + sediment * 0.08, 1.0)
	return {"position": Vector3(x, elevation, z), "uv": Vector2(u, v), "color": color}

func _add_bed_triangle(surface: SurfaceTool, a: Dictionary, b: Dictionary, c: Dictionary) -> void:
	for vertex in [a, b, c]:
		surface.set_uv(vertex["uv"])
		surface.set_color(vertex["color"])
		surface.add_vertex(vertex["position"])

func _build_water_audio() -> void:
	_add_water_ambience("OceanAmbience", Vector3(0.0, -0.2, 54.0), 12031, 0.035, 0.22, 0.24, -25.0, 220.0, 18.0)
	_add_water_ambience("WaterfallAmbience", Vector3(-14.25, 2.0, -8.0), 12032, 0.24, 0.58, 0.25, -19.0, 42.0, 7.0)
	_add_water_ambience("RiverAmbience", Vector3(0.0, 0.02, -4.0), 12033, 0.12, 0.34, 0.17, -24.0, 48.0, 8.0)
	_add_water_ambience("LakeAmbience", Vector3(19.0, 0.02, 0.0), 12034, 0.075, 0.18, 0.12, -28.0, 34.0, 7.0)

func _add_water_ambience(
	node_name: String,
	position: Vector3,
	seed_value: int,
	filter_amount: float,
	swell_frequency: float,
	amplitude: float,
	volume_db: float,
	max_distance: float,
	unit_size: float
) -> void:
	var player := AudioStreamPlayer3D.new()
	player.name = node_name
	player.position = position
	player.stream = WaterAmbience.make_loop(seed_value, filter_amount, swell_frequency, amplitude)
	player.volume_db = volume_db
	player.max_distance = max_distance
	player.unit_size = unit_size
	add_child(player)
	player.play()

func register_generated_region(plan: Dictionary) -> bool:
	if not bool(plan.get("valid", false)):
		return false
	var region_id := String(plan.get("region_id", ""))
	if not region_id.is_empty():
		for existing_plan in generated_region_plans:
			if String(existing_plan.get("region_id", "")) == region_id:
				return false
	generated_region_plans.append(plan)
	return true

func sample_water(position: Vector3) -> Dictionary:
	for region_plan in generated_region_plans:
		var generated_sample := WaterRegionBuilder.sample_water(region_plan, position)
		if bool(generated_sample.get("in_water", false)):
			return generated_sample
	if absf(position.x - LAKE_CENTER.x) <= LAKE_HALF_SIZE.x and absf(position.z - LAKE_CENTER.y) <= LAKE_HALF_SIZE.y and position.y <= LAKE_SURFACE + 0.35:
		return {
			"in_water": true,
			"kind": "lake",
			"surface_height": LAKE_SURFACE,
			"depth_limit": LAKE_DEPTH_LIMIT,
			"current": Vector3.ZERO,
			"underwater": position.y < LAKE_SURFACE - 1.2
		}

	var nearest_distance := INF
	var flow_direction := Vector3.ZERO
	for index in range(river_points.size() - 1):
		var start := river_points[index]
		var finish := river_points[index + 1]
		var distance := _distance_to_segment_2d(
			Vector2(position.x, position.z),
			Vector2(start.x, start.z),
			Vector2(finish.x, finish.z)
		)
		if distance < nearest_distance:
			nearest_distance = distance
			flow_direction = Vector3(finish.x - start.x, 0.0, finish.z - start.z).normalized()

	if nearest_distance <= RIVER_WIDTH * 0.5 and position.y <= RIVER_SURFACE + 0.35:
		return {
			"in_water": true,
			"kind": "river",
			"surface_height": RIVER_SURFACE,
			"depth_limit": RIVER_DEPTH_LIMIT,
			"current": flow_direction * 1.35,
			"underwater": position.y < RIVER_SURFACE - 1.2
		}

	if position.z >= OCEAN_START_Z and position.y <= OCEAN_SURFACE + 0.35:
		return {
			"in_water": true,
			"kind": "ocean",
			"surface_height": OCEAN_SURFACE,
			"depth_limit": OCEAN_DEPTH_LIMIT,
			"current": Vector3(0.28, 0.0, 0.12),
			"underwater": position.y < OCEAN_SURFACE - 1.2
		}

	return {"in_water": false, "kind": "none", "current": Vector3.ZERO}

func _distance_to_segment_2d(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var segment := finish - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_to(start)
	var amount := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * amount)


func _build_ocean() -> void:
	var ocean := Node3D.new()
	ocean.name = "BoujieInfiniteOcean"
	ocean.position.y = OCEAN_SURFACE
	ocean.set_script(load("res://addons/boujie_water_shader/types/ocean.gd"))
	var material := (load("res://addons/boujie_water_shader/prefabs/outset_ocean_material.tres") as ShaderMaterial).duplicate() as ShaderMaterial
	material.set_shader_parameter("albedo", Color(0.03, 0.22, 0.32, 0.38))
	material.set_shader_parameter("roughness", 0.18)
	material.set_shader_parameter("refraction", 0.045)
	material.set_shader_parameter("refraction_opacity", 0.42)
	material.set_shader_parameter("shore_start_blend", 0.8)
	material.set_shader_parameter("shore_end_blend", 3.6)
	material.set_shader_parameter("WaveSteepnesses", PackedFloat32Array([0.3, 0.2, 0.12, 0.07, 0.04]))
	material.set_shader_parameter("WaveAmplitudes", PackedFloat32Array([1.2, 0.9, 0.65, 0.45, 0.3]))
	material.set_shader_parameter("WaveFrequencies", PackedFloat32Array([0.012, 0.025, 0.045, 0.08, 0.14]))
	material.set_shader_parameter("WaveSpeeds", PackedFloat32Array([0.9, 0.75, 0.55, 0.4, 0.28]))
	material.set_shader_parameter("WaveDirectionsDegrees", PackedFloat32Array([0.0, 315.0, 90.0, 150.0, 225.0]))
	material.set_shader_parameter("FoamWaveDirectionsDegrees", PackedFloat32Array([25.0, 315.0, 77.0, 144.0]))
	ocean.set("material", material)
	ocean.set("levels_of_detail", 3)
	ocean.set("unit_size", 4.0)
	ocean.set("far_edge", 1200.0)
	ocean.set("outermost_resolution", 10)

	var follower := Node3D.new()
	follower.name = "CameraFollower3D"
	follower.set_script(load("res://addons/boujie_water_shader/types/camera_follower_3d.gd"))
	follower.set("target_path", NodePath(".."))
	follower.set("follow_axes", 5)
	follower.set("snap", true)
	follower.set("snap_unit", 32.0)
	ocean.add_child(follower)
	add_child(ocean)


func _build_river_surface() -> void:
	var samples: Array[Vector3] = []
	for index in range(river_points.size() - 1):
		var start := river_points[index]
		var finish := river_points[index + 1]
		for step in range(8):
			samples.append(start.lerp(finish, float(step) / 8.0))
	samples.append(river_points[river_points.size() - 1])

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(samples.size() - 1):
		var start := samples[index]
		var finish := samples[index + 1]
		var tangent := (finish - start).normalized()
		tangent.y = 0.0
		var side := Vector3.UP.cross(tangent).normalized() * (RIVER_WIDTH * 0.5)
		var left_start := start - side
		var right_start := start + side
		var left_finish := finish - side
		var right_finish := finish + side
		var uv_start := float(index) / float(samples.size() - 1) * 5.0
		var uv_finish := float(index + 1) / float(samples.size() - 1) * 5.0

		surface.set_uv(Vector2(0.0, uv_start))
		surface.add_vertex(left_start)
		surface.set_uv(Vector2(1.0, uv_finish))
		surface.add_vertex(right_finish)
		surface.set_uv(Vector2(1.0, uv_start))
		surface.add_vertex(right_start)

		surface.set_uv(Vector2(0.0, uv_start))
		surface.add_vertex(left_start)
		surface.set_uv(Vector2(0.0, uv_finish))
		surface.add_vertex(left_finish)
		surface.set_uv(Vector2(1.0, uv_finish))
		surface.add_vertex(right_finish)

	surface.generate_normals()
	var river_mesh := MeshInstance3D.new()
	river_mesh.name = "Meandering river surface"
	river_mesh.mesh = surface.commit()
	river_mesh.material_override = _make_river_material()
	add_child(river_mesh)

func _make_river_material() -> ShaderMaterial:
	var source := load("res://addons/boujie_water_shader/prefabs/outset_ocean_material.tres") as ShaderMaterial
	var material := source.duplicate() as ShaderMaterial
	material.set_shader_parameter("albedo", Color(0.05, 0.36, 0.43, 0.38))
	material.set_shader_parameter("roughness", 0.24)
	material.set_shader_parameter("refraction", 0.018)
	material.set_shader_parameter("refraction_opacity", 0.16)
	material.set_shader_parameter("WaveCount", 3)
	material.set_shader_parameter("WaveSteepnesses", PackedFloat32Array([0.018, 0.012, 0.008]))
	material.set_shader_parameter("WaveAmplitudes", PackedFloat32Array([0.35, 0.25, 0.18]))
	material.set_shader_parameter("WaveFrequencies", PackedFloat32Array([0.035, 0.07, 0.13]))
	material.set_shader_parameter("WaveSpeeds", PackedFloat32Array([0.8, 0.55, 0.35]))
	material.set_shader_parameter("WaveDirectionsDegrees", PackedFloat32Array([18.0, 28.0, 8.0]))
	material.set_shader_parameter("FoamWaveCount", 2)
	material.set_shader_parameter("FoamWaveSteepnesses", PackedFloat32Array([0.025, 0.015]))
	material.set_shader_parameter("FoamWaveAmplitudes", PackedFloat32Array([0.4, 0.25]))
	material.set_shader_parameter("FoamWaveFrequencies", PackedFloat32Array([0.035, 0.08]))
	material.set_shader_parameter("FoamWaveSpeeds", PackedFloat32Array([0.6, 0.4]))
	material.set_shader_parameter("FoamWaveDirectionsDegrees", PackedFloat32Array([18.0, 32.0]))
	return material

func _build_waterfall() -> void:
	var waterfall := MeshInstance3D.new()
	waterfall.name = "Cliff waterfall"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(3.4, 4.1)
	mesh.subdivide_width = 18
	mesh.subdivide_depth = 36
	waterfall.mesh = mesh
	waterfall.position = Vector3(-14.25, 2.46, -8.0)
	waterfall.rotation_degrees = Vector3(90.0, 90.0, 0.0)
	var material := ShaderMaterial.new()
	material.shader = load("res://terres_infinies/waterfall_flow.gdshader")
	material.set_shader_parameter("water_tint", Color(0.13, 0.55, 0.66, 0.88))
	material.set_shader_parameter("flow_speed", 2.8)
	material.set_shader_parameter("streak_frequency", 22.0)
	waterfall.material_override = material
	add_child(waterfall)

	var spray := CPUParticles3D.new()
	spray.name = "WaterfallSprayFX"
	spray.amount = 28
	spray.lifetime = 0.85
	spray.direction = Vector3(0.0, 1.0, 0.0)
	spray.spread = 62.0
	spray.gravity = Vector3(0.0, -5.5, 0.0)
	spray.initial_velocity_min = 1.1
	spray.initial_velocity_max = 2.8
	spray.scale_amount_min = 0.35
	spray.scale_amount_max = 0.85
	spray.position = Vector3(-14.25, 0.28, -8.0)
	var droplet_mesh := SphereMesh.new()
	droplet_mesh.radius = 0.035
	droplet_mesh.height = 0.07
	var droplet_material := StandardMaterial3D.new()
	droplet_material.albedo_color = Color(0.42, 0.78, 0.84, 0.62)
	droplet_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	droplet_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	droplet_mesh.material = droplet_material
	spray.mesh = droplet_mesh
	add_child(spray)

	var plunge_pool := MeshInstance3D.new()
	plunge_pool.name = "WaterfallPlungePoolFoam"
	var foam_mesh := CylinderMesh.new()
	foam_mesh.top_radius = 1.75
	foam_mesh.bottom_radius = 1.75
	foam_mesh.height = 0.045
	plunge_pool.mesh = foam_mesh
	plunge_pool.position = Vector3(-13.8, 0.055, -8.0)
	var foam_material := ShaderMaterial.new()
	foam_material.shader = load("res://terres_infinies/plunge_pool_foam.gdshader")
	foam_material.set_shader_parameter("foam_color", Color(0.48, 0.78, 0.79, 1.0))
	foam_material.set_shader_parameter("foam_opacity", 0.38)
	foam_material.set_shader_parameter("foam_speed", 1.0)
	plunge_pool.material_override = foam_material
	add_child(plunge_pool)

func _build_underwater_ecology() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60421

	var vegetation_material := StandardMaterial3D.new()
	vegetation_material.albedo_color = Color(0.12, 0.34, 0.20)
	vegetation_material.roughness = 0.92
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.25, 0.31, 0.29)
	rock_material.roughness = 1.0
	var ruin_material := StandardMaterial3D.new()
	ruin_material.albedo_color = Color(0.34, 0.37, 0.33)
	ruin_material.roughness = 1.0

	for cluster_index in range(12):
		var base_position: Vector3
		if cluster_index < 6:
			base_position = Vector3(rng.randf_range(12.0, 26.0), -3.28, rng.randf_range(-7.0, 7.0))
		else:
			base_position = Vector3(rng.randf_range(-28.0, 28.0), -3.72, rng.randf_range(43.0, 70.0))
		for blade_index in range(2):
			var blade := MeshInstance3D.new()
			blade.name = "UnderwaterSeagrass_%02d_%02d" % [cluster_index, blade_index]
			var blade_mesh := CylinderMesh.new()
			blade_mesh.top_radius = 0.012
			blade_mesh.bottom_radius = 0.028
			blade_mesh.height = rng.randf_range(0.35, 0.62)
			blade.mesh = blade_mesh
			blade.material_override = vegetation_material
			blade.position = base_position + Vector3(rng.randf_range(-0.18, 0.18), blade_mesh.height * 0.5, rng.randf_range(-0.18, 0.18))
			blade.rotation_degrees.z = rng.randf_range(-18.0, 18.0)
			add_child(blade)

	for rock_index in range(8):
		var rock := MeshInstance3D.new()
		rock.name = "Underwater rock"
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = rng.randf_range(0.25, 0.48)
		rock_mesh.height = rock_mesh.radius * 1.8
		rock.mesh = rock_mesh
		rock.material_override = rock_material
		if rock_index < 4:
			rock.position = Vector3(rng.randf_range(12.0, 26.0), -3.32, rng.randf_range(-8.0, 8.0))
		else:
			rock.position = Vector3(rng.randf_range(-26.0, 26.0), -3.78, rng.randf_range(42.0, 70.0))
		rock.scale = Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.55, 0.9), rng.randf_range(0.8, 1.4))
		add_child(rock)

	_add_underwater_ruins(ruin_material)

	for fish_index in range(6):
		var fish := _make_fish(fish_index)
		add_child(fish)

func _make_fish(index: int) -> Node3D:
	var fish := Node3D.new()
	fish.name = "Fish_%02d" % index
	fish.set_script(load("res://terres_infinies/fish_swim.gd"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9000 + index
	if index < 3:
		fish.set("center", Vector3(19.0, -1.8, 0.0))
		fish.set("swim_radius", Vector2(3.5, 2.8))
	else:
		fish.set("center", Vector3(0.0, -2.1, 57.0))
		fish.set("swim_radius", Vector2(5.5, 4.0))
	fish.set("swim_speed", rng.randf_range(0.35, 0.75))
	fish.set("phase", rng.randf_range(0.0, TAU))

	var body_material := StandardMaterial3D.new()
	var fish_colors := [Color(0.82, 0.55, 0.24), Color(0.22, 0.55, 0.58), Color(0.68, 0.72, 0.46)]
	body_material.albedo_color = fish_colors[index % fish_colors.size()]
	body_material.roughness = 0.48

	var body := MeshInstance3D.new()
	body.name = "Fish body"
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.2
	body_mesh.height = 0.42
	body.mesh = body_mesh
	body.scale = Vector3(1.0, 0.62, 1.35)
	body.material_override = body_material
	fish.add_child(body)

	var tail := MeshInstance3D.new()
	tail.name = "Fish tail"
	var tail_mesh := BoxMesh.new()
	tail_mesh.size = Vector3(0.16, 0.035, 0.20)
	tail.mesh = tail_mesh
	tail.position = Vector3(0.0, 0.0, 0.25)
	tail.material_override = body_material
	fish.add_child(tail)

	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.035, 0.04, 0.035)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.025
		eye_mesh.height = 0.05
		eye.mesh = eye_mesh
		eye.position = Vector3(0.12 * side, 0.045, -0.13)
		eye.material_override = eye_material
		fish.add_child(eye)
	return fish

func _add_underwater_ruins(material: StandardMaterial3D) -> void:
	_add_underwater_box("Submerged ruin left pillar", Vector3(-2.2, -2.55, 58.0), Vector3(0.7, 2.8, 0.8), material)
	_add_underwater_box("Submerged ruin right pillar", Vector3(2.2, -2.55, 58.0), Vector3(0.7, 2.8, 0.8), material)
	_add_underwater_box("Submerged ruin lintel", Vector3(0.0, -1.25, 58.0), Vector3(5.0, 0.55, 0.9), material)
	_add_underwater_box("Submerged ruin fallen stone", Vector3(3.4, -3.55, 60.0), Vector3(2.2, 0.35, 0.8), material)

func _add_underwater_box(node_name: String, position: Vector3, size: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	add_child(instance)
