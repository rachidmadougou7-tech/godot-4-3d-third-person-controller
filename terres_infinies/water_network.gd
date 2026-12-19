extends Node3D

const LAKE_CENTER := Vector2(19.0, 0.0)
const LAKE_HALF_SIZE := Vector2(8.0, 9.0)
const LAKE_SURFACE := 0.72
const LAKE_DEPTH_LIMIT := -2.55
const RIVER_SURFACE := 0.42
const RIVER_WIDTH := 2.4
const RIVER_DEPTH_LIMIT := -0.12
const OCEAN_SURFACE := -0.35
const OCEAN_START_Z := 38.0
const OCEAN_DEPTH_LIMIT := -3.0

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

func sample_water(position: Vector3) -> Dictionary:
	if absf(position.x - LAKE_CENTER.x) <= LAKE_HALF_SIZE.x and absf(position.z - LAKE_CENTER.y) <= LAKE_HALF_SIZE.y and position.y <= LAKE_SURFACE + 0.35:
		return {
			"in_water": true,
			"kind": "lake",
			"surface_height": LAKE_SURFACE,
			"depth_limit": LAKE_DEPTH_LIMIT,
			"current": Vector3.ZERO,
			"underwater": position.y < LAKE_SURFACE - 0.15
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
			"underwater": position.y < RIVER_SURFACE - 0.15
		}

	if position.z >= OCEAN_START_Z and position.y <= OCEAN_SURFACE + 0.35:
		return {
			"in_water": true,
			"kind": "ocean",
			"surface_height": OCEAN_SURFACE,
			"depth_limit": OCEAN_DEPTH_LIMIT,
			"current": Vector3(0.28, 0.0, 0.12),
			"underwater": position.y < OCEAN_SURFACE - 0.15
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
	material.set_shader_parameter("FoamWaveCount", 2)
	material.set_shader_parameter("FoamWaveSteepnesses", PackedFloat32Array([0.025, 0.015]))
	material.set_shader_parameter("FoamWaveAmplitudes", PackedFloat32Array([0.4, 0.25]))
	material.set_shader_parameter("FoamWaveFrequencies", PackedFloat32Array([0.035, 0.08]))
	material.set_shader_parameter("FoamWaveSpeeds", PackedFloat32Array([0.6, 0.4]))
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
