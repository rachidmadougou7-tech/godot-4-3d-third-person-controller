extends RefCounted
class_name WaterRegionBuilder
## Converts a terrain heightmap into a deterministic biome-aware water plan.
## Geometry placement can consume the returned grid paths without re-sampling
## terrain or inventing a second, unrelated elevation field.

static func plan_from_heightmap(
	heightmap: Texture2D,
	world_origin: Vector3,
	terrain_size: Vector2,
	height_scale: float,
	biome: StringName,
	seed_value: int,
	sea_level: float
) -> Dictionary:
	if heightmap == null:
		return {"valid": false, "error": "heightmap is null"}
	var image := heightmap.get_image()
	if image == null or image.is_empty():
		return {"valid": false, "error": "heightmap image is not ready"}
	var width := image.get_width()
	var depth := image.get_height()
	if width < 3 or depth < 3:
		return {"valid": false, "error": "heightmap must be at least 3 by 3"}
	var cell_x := terrain_size.x / float(width - 1)
	var cell_z := terrain_size.y / float(depth - 1)
	if cell_x <= 0.0 or cell_z <= 0.0 or absf(cell_x - cell_z) > 0.001:
		return {"valid": false, "error": "water planner requires square heightmap cells"}

	var elevations := PackedFloat32Array()
	elevations.resize(width * depth)
	for z in range(depth):
		for x in range(width):
			var normalized_height := image.get_pixel(x, z).r
			elevations[z * width + x] = world_origin.y + normalized_height * height_scale

	var plan := WaterDistributionPlanner.build_plan(
		elevations,
		width,
		depth,
		cell_x,
		biome,
		seed_value,
		sea_level
	)
	plan["world_origin"] = world_origin
	plan["region_size"] = terrain_size
	plan["height_scale"] = height_scale
	plan["grid_width"] = width
	plan["grid_depth"] = depth
	plan["cell_size"] = cell_x
	plan["sea_level"] = sea_level
	plan["elevations"] = elevations
	return plan

static func build_water_nodes(plan: Dictionary, water_material: Material = null, include_ocean_surface: bool = true) -> Node3D:
	if not bool(plan.get("valid", false)):
		return null
	var container := Node3D.new()
	container.name = "GeneratedBiomeWater"
	container.position = plan.get("world_origin", Vector3.ZERO)
	var elevations: PackedFloat32Array = plan.get("elevations", PackedFloat32Array())
	var width := int(plan.get("grid_width", 0))
	var cell_size := float(plan.get("cell_size", 0.0))
	var origin: Vector3 = plan.get("world_origin", Vector3.ZERO)
	if width < 3 or cell_size <= 0.0 or elevations.is_empty():
		container.free()
		return null
	var material := water_material
	if material == null:
		var boujie_base := load("res://addons/boujie_water_shader/prefabs/outset_ocean_material.tres") as ShaderMaterial
		if boujie_base != null:
			var boujie_material := boujie_base.duplicate() as ShaderMaterial
			boujie_material.set_shader_parameter("albedo", Color(0.06, 0.34, 0.43, 0.58))
			boujie_material.set_shader_parameter("roughness", 0.24)
			boujie_material.set_shader_parameter("refraction", 0.018)
			boujie_material.set_shader_parameter("refraction_opacity", 0.22)
			boujie_material.set_shader_parameter("WaveDirectionsDegrees", PackedFloat32Array([8.0, 32.0, 95.0, 155.0, 220.0]))
			material = boujie_material
		else:
			var fallback := StandardMaterial3D.new()
			fallback.albedo_color = Color(0.06, 0.34, 0.43, 0.78)
			fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fallback.roughness = 0.22
			material = fallback

	var river_index := 0
	for path in plan.get("river_paths", []):
		var river_mesh := _create_river_mesh(path, elevations, width, cell_size, origin, cell_size * 1.15, 0.055)
		if river_mesh == null:
			continue
		var river := MeshInstance3D.new()
		river.name = "GeneratedRiver_%02d" % river_index
		river.mesh = river_mesh
		river.material_override = material
		river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(river)
		river_index += 1

	var lake_index := 0
	for lake_cell in plan.get("lake_cells", []):
		var lake_mesh := _create_lake_mesh(lake_cell, elevations, width, cell_size, origin, cell_size * 1.45, 0.16)
		if lake_mesh == null:
			continue
		var lake := MeshInstance3D.new()
		lake.name = "GeneratedLake_%02d" % lake_index
		lake.mesh = lake_mesh
		lake.material_override = material
		lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(lake)
		lake_index += 1

	var waterfall_index := 0
	for edge in plan.get("waterfall_edges", []):
		var waterfall_mesh := _create_waterfall_mesh(edge, elevations, width, cell_size, origin, cell_size * 1.35, 0.055)
		if waterfall_mesh == null:
			continue
		var waterfall := MeshInstance3D.new()
		waterfall.name = "GeneratedWaterfall_%02d" % waterfall_index
		waterfall.mesh = waterfall_mesh
		var waterfall_material := ShaderMaterial.new()
		waterfall_material.shader = load("res://terres_infinies/generated_waterfall.gdshader")
		waterfall_material.set_shader_parameter("water_tint", Color(0.18, 0.62, 0.72, 0.84))
		waterfall_material.set_shader_parameter("flow_speed", 2.6)
		waterfall_material.set_shader_parameter("streak_frequency", 24.0)
		waterfall_material.set_shader_parameter("turbulence_scale", 28.0)
		waterfall_material.set_shader_parameter("foam_strength", 0.42)
		waterfall.material_override = waterfall_material
		waterfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(waterfall)

		# Add a small foaming landing surface and restrained spray at the foot
		# of each generated drop. These remain local to the waterfall region.
		var from_cell: Vector2i = edge.get("from", Vector2i(-1, -1))
		var to_cell: Vector2i = edge.get("to", Vector2i(-1, -1))
		var from_index := from_cell.y * width + from_cell.x
		var to_index := to_cell.y * width + to_cell.x
		if from_index >= 0 and to_index >= 0 and from_index < elevations.size() and to_index < elevations.size():
			var landing_x := (float(from_cell.x) + float(to_cell.x)) * 0.5 * cell_size
			var landing_z := (float(from_cell.y) + float(to_cell.y)) * 0.5 * cell_size
			var landing_y := elevations[to_index] + 0.075 - origin.y

			var plunge_foam := MeshInstance3D.new()
			plunge_foam.name = "GeneratedWaterfallFoam_%02d" % waterfall_index
			var foam_mesh := PlaneMesh.new()
			foam_mesh.size = Vector2(cell_size * 2.1, cell_size * 1.35)
			plunge_foam.mesh = foam_mesh
			plunge_foam.position = Vector3(landing_x, landing_y, landing_z)
			var foam_material := ShaderMaterial.new()
			foam_material.shader = load("res://terres_infinies/plunge_pool_foam.gdshader")
			foam_material.set_shader_parameter("foam_color", Color(0.48, 0.78, 0.79, 1.0))
			foam_material.set_shader_parameter("foam_opacity", 0.31)
			foam_material.set_shader_parameter("foam_speed", 1.15)
			plunge_foam.material_override = foam_material
			plunge_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			container.add_child(plunge_foam)

			var spray := CPUParticles3D.new()
			spray.name = "GeneratedWaterfallSpray_%02d" % waterfall_index
			spray.amount = 10
			spray.lifetime = 0.72
			spray.explosiveness = 0.0
			spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			spray.emission_box_extents = Vector3(cell_size * 1.35 * 0.34, 0.06, cell_size * 1.35 * 0.34)
			spray.direction = Vector3(0.0, 1.0, 0.0)
			spray.spread = 48.0
			spray.gravity = Vector3(0.0, -3.8, 0.0)
			spray.initial_velocity_min = 0.65
			spray.initial_velocity_max = 1.65
			spray.scale_amount_min = 0.035
			spray.scale_amount_max = 0.075
			spray.position = Vector3(landing_x, landing_y + 0.08, landing_z)
			var spray_mesh := SphereMesh.new()
			spray_mesh.radius = 0.035
			spray_mesh.height = 0.07
			var spray_material := StandardMaterial3D.new()
			spray_material.albedo_color = Color(0.72, 0.91, 0.94, 0.68)
			spray_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			spray_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			spray_mesh.material = spray_material
			spray.mesh = spray_mesh
			container.add_child(spray)

			# Give each generated waterfall its own spatial sound source. The
			# deterministic loop keeps region builds reproducible and lets the
			# engine attenuate the rush naturally as the player moves away.
			var waterfall_audio := AudioStreamPlayer3D.new()
			waterfall_audio.name = "GeneratedWaterfallAmbience_%02d" % waterfall_index
			waterfall_audio.stream = preload("res://terres_infinies/water_ambience.gd").make_loop(
				13000 + waterfall_index,
				0.32,
				0.42,
				0.20
			)
			waterfall_audio.position = Vector3(
				landing_x,
				(elevations[from_index] + elevations[to_index]) * 0.5 - origin.y,
				landing_z
			)
			waterfall_audio.volume_db = -22.0
			waterfall_audio.max_distance = maxf(32.0, cell_size * 10.0)
			waterfall_audio.unit_size = maxf(6.0, cell_size * 2.0)
			container.add_child(waterfall_audio)
			waterfall_audio.call_deferred("play")
		waterfall_index += 1

	# Merge coastal edge cells into one mesh instead of creating hundreds
	# of separate plane nodes along a large shoreline.
	var ocean_edge_cells: Array = plan.get("ocean_cells", plan.get("ocean_edge_cells", []))
	if include_ocean_surface and not ocean_edge_cells.is_empty():
		var ocean := MeshInstance3D.new()
		ocean.name = "GeneratedCoastalOceanSurface"
		ocean.mesh = _create_ocean_edge_mesh(ocean_edge_cells, width, int(plan.get("grid_depth", 0)), cell_size, float(plan.get("sea_level", -0.35)) + 0.04 - origin.y)
		ocean.material_override = material
		ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(ocean)
	return container

static func sample_water(plan: Dictionary, world_position: Vector3) -> Dictionary:
	var dry_sample := {"in_water": false, "kind": "none", "current": Vector3.ZERO}
	if not bool(plan.get("valid", false)):
		return dry_sample
	var width := int(plan.get("grid_width", 0))
	var depth := int(plan.get("grid_depth", 0))
	var cell_size := float(plan.get("cell_size", 0.0))
	var origin: Vector3 = plan.get("world_origin", Vector3.ZERO)
	var elevations: PackedFloat32Array = plan.get("elevations", PackedFloat32Array())
	if width < 3 or depth < 3 or cell_size <= 0.0 or elevations.size() != width * depth:
		return dry_sample

	var local_position := world_position - origin
	# Water plans describe cell areas, not only heightmap sample points.
	# The final boundary cells extend one full cell beyond the last sample.
	var max_x := float(width) * cell_size
	var max_z := float(depth) * cell_size
	if local_position.x < 0.0 or local_position.z < 0.0 or local_position.x > max_x or local_position.z > max_z:
		return dry_sample
	var grid_x := clampi(floori(local_position.x / cell_size), 0, width - 1)
	var grid_z := clampi(floori(local_position.z / cell_size), 0, depth - 1)
	var grid_index := grid_z * width + grid_x
	var sea_level := float(plan.get("sea_level", -0.35))
	var ocean_lookup: Dictionary = plan.get("ocean_cell_lookup", {})
	var ocean_cells: Array = plan.get("ocean_cells", [])
	if ocean_lookup.has(grid_index) or ocean_cells.has(Vector2i(grid_x, grid_z)):
		var ocean_surface := sea_level + 0.04
		if world_position.y <= ocean_surface + 0.35:
			return {
				"in_water": true,
				"kind": "ocean",
				"surface_height": ocean_surface,
				"depth_limit": minf(elevations[grid_index] - 0.25, ocean_surface - 0.8),
				"current": Vector3(0.18, 0.0, 0.07),
				"underwater": world_position.y < ocean_surface - 1.2
			}

	for lake_cell_value in plan.get("lake_cells", []):
		var lake_cell: Vector2i = lake_cell_value
		var lake_index := lake_cell.y * width + lake_cell.x
		if lake_index < 0 or lake_index >= elevations.size():
			continue
		var lake_center := Vector2(float(lake_cell.x) * cell_size, float(lake_cell.y) * cell_size)
		if Vector2(local_position.x, local_position.z).distance_to(lake_center) > cell_size * 1.45:
			continue
		var lake_surface := elevations[lake_index] + 0.16
		if world_position.y <= lake_surface + 0.35:
			return {
				"in_water": true,
				"kind": "lake",
				"surface_height": lake_surface,
				"depth_limit": minf(elevations[lake_index] - 0.25, lake_surface - maxf(1.0, cell_size * 0.45)),
				"current": Vector3.ZERO,
				"underwater": world_position.y < lake_surface - 1.2
			}

	var nearest_river_distance := INF
	var nearest_river_surface := 0.0
	var nearest_river_depth := -1.0
	var nearest_river_current := Vector3.ZERO
	for path_value in plan.get("river_paths", []):
		var path: Array = path_value
		for segment_index in range(path.size() - 1):
			var from_cell: Vector2i = path[segment_index]
			var to_cell: Vector2i = path[segment_index + 1]
			var from_index := from_cell.y * width + from_cell.x
			var to_index := to_cell.y * width + to_cell.x
			if from_index < 0 or to_index < 0 or from_index >= elevations.size() or to_index >= elevations.size():
				continue
			var from_xz := Vector2(float(from_cell.x) * cell_size, float(from_cell.y) * cell_size)
			var to_xz := Vector2(float(to_cell.x) * cell_size, float(to_cell.y) * cell_size)
			var segment := to_xz - from_xz
			var segment_length_squared := segment.length_squared()
			if segment_length_squared <= 0.0001:
				continue
			var amount := clampf((Vector2(local_position.x, local_position.z) - from_xz).dot(segment) / segment_length_squared, 0.0, 1.0)
			var closest_point := from_xz + segment * amount
			var distance := Vector2(local_position.x, local_position.z).distance_to(closest_point)
			if distance < nearest_river_distance:
				nearest_river_distance = distance
				nearest_river_surface = lerpf(elevations[from_index], elevations[to_index], amount) + 0.055
				nearest_river_depth = minf(nearest_river_surface - 0.75, minf(elevations[from_index], elevations[to_index]) - 0.2)
				nearest_river_current = Vector3(segment.x, 0.0, segment.y).normalized() * 0.85
	if nearest_river_distance <= cell_size * 0.575 and world_position.y <= nearest_river_surface + 0.35:
		return {
			"in_water": true,
			"kind": "river",
			"surface_height": nearest_river_surface,
			"depth_limit": nearest_river_depth,
			"current": nearest_river_current,
			"underwater": world_position.y < nearest_river_surface - 1.2
		}
	return dry_sample

static func _create_river_mesh(
	path: Array,
	elevations: PackedFloat32Array,
	grid_width: int,
	cell_size: float,
	origin: Vector3,
	river_width: float,
	surface_offset: float
) -> ArrayMesh:
	if path.size() < 2:
		return null
	var points: Array[Vector3] = []
	for cell in path:
		var grid_cell: Vector2i = cell
		var index := grid_cell.y * grid_width + grid_cell.x
		if index < 0 or index >= elevations.size():
			return null
		points.append(Vector3(
			float(grid_cell.x) * cell_size,
			elevations[index] + surface_offset - origin.y,
			float(grid_cell.y) * cell_size
		))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_width := river_width * 0.5
	for i in range(points.size() - 1):
		var previous := points[maxi(0, i - 1)]
		var following := points[mini(points.size() - 1, i + 2)]
		var tangent := Vector2(following.x - previous.x, following.z - previous.z).normalized()
		if tangent.length_squared() < 0.001:
			continue
		var side := Vector2(-tangent.y, tangent.x) * half_width
		var left_a := points[i] + Vector3(side.x, 0.0, side.y)
		var right_a := points[i] - Vector3(side.x, 0.0, side.y)
		var left_b := points[i + 1] + Vector3(side.x, 0.0, side.y)
		var right_b := points[i + 1] - Vector3(side.x, 0.0, side.y)
		var u0 := float(i) / float(points.size() - 1)
		var u1 := float(i + 1) / float(points.size() - 1)
		_add_triangle(surface, left_a, left_b, right_a, Vector2(0.0, u0), Vector2(0.0, u1), Vector2(1.0, u0))
		_add_triangle(surface, right_a, left_b, right_b, Vector2(1.0, u0), Vector2(0.0, u1), Vector2(1.0, u1))
	surface.generate_normals()
	return surface.commit()

static func _create_lake_mesh(
	cell: Vector2i,
	elevations: PackedFloat32Array,
	grid_width: int,
	cell_size: float,
	origin: Vector3,
	radius: float,
	surface_offset: float
) -> ArrayMesh:
	var index := cell.y * grid_width + cell.x
	if index < 0 or index >= elevations.size():
		return null
	var center := Vector3(float(cell.x) * cell_size, elevations[index] + surface_offset - origin.y, float(cell.y) * cell_size)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 24
	for i in range(SEGMENTS):
		var angle_a := TAU * float(i) / float(SEGMENTS)
		var angle_b := TAU * float(i + 1) / float(SEGMENTS)
		var point_a := center + Vector3(cos(angle_a) * radius, 0.0, sin(angle_a) * radius)
		var point_b := center + Vector3(cos(angle_b) * radius, 0.0, sin(angle_b) * radius)
		_add_triangle(surface, center, point_b, point_a, Vector2(0.5, 0.5), Vector2(0.5 + cos(angle_b) * 0.5, 0.5 + sin(angle_b) * 0.5), Vector2(0.5 + cos(angle_a) * 0.5, 0.5 + sin(angle_a) * 0.5))
	surface.generate_normals()
	return surface.commit()

static func _create_waterfall_mesh(
	edge: Dictionary,
	elevations: PackedFloat32Array,
	grid_width: int,
	cell_size: float,
	origin: Vector3,
	waterfall_width: float,
	surface_offset: float
) -> ArrayMesh:
	var from_cell: Vector2i = edge.get("from", Vector2i(-1, -1))
	var to_cell: Vector2i = edge.get("to", Vector2i(-1, -1))
	var from_index := from_cell.y * grid_width + from_cell.x
	var to_index := to_cell.y * grid_width + to_cell.x
	if from_index < 0 or to_index < 0 or from_index >= elevations.size() or to_index >= elevations.size():
		return null
	var direction := Vector2(to_cell.x - from_cell.x, to_cell.y - from_cell.y).normalized()
	if direction.length_squared() < 0.001:
		return null
	var side := Vector2(-direction.y, direction.x) * waterfall_width * 0.5
	var center_x := (float(from_cell.x) + float(to_cell.x)) * 0.5 * cell_size
	var center_z := (float(from_cell.y) + float(to_cell.y)) * 0.5 * cell_size
	var top := Vector3(center_x, elevations[from_index] + surface_offset - origin.y, center_z)
	var bottom := Vector3(center_x, elevations[to_index] + surface_offset - origin.y, center_z)
	var left_top := top + Vector3(side.x, 0.0, side.y)
	var right_top := top - Vector3(side.x, 0.0, side.y)
	var left_bottom := bottom + Vector3(side.x, 0.0, side.y)
	var right_bottom := bottom - Vector3(side.x, 0.0, side.y)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_triangle(surface, left_top, left_bottom, right_top, Vector2(0.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 0.0))
	_add_triangle(surface, right_top, left_bottom, right_bottom, Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0))
	surface.generate_normals()
	return surface.commit()

static func _create_ocean_edge_mesh(
	edge_cells: Array,
	grid_width: int,
	grid_depth: int,
	cell_size: float,
	local_sea_level: float
) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell_value in edge_cells:
		var cell: Vector2i = cell_value
		if cell.x < 0 or cell.x >= grid_width or cell.y < 0 or cell.y >= grid_depth:
			continue
		var x0 := float(cell.x) * cell_size
		var x1 := x0 + cell_size
		var z0 := float(cell.y) * cell_size
		var z1 := z0 + cell_size
		var p00 := Vector3(x0, local_sea_level, z0)
		var p10 := Vector3(x1, local_sea_level, z0)
		var p01 := Vector3(x0, local_sea_level, z1)
		var p11 := Vector3(x1, local_sea_level, z1)
		var uv00 := Vector2(float(cell.x) / float(grid_width), float(cell.y) / float(grid_depth))
		var uv10 := uv00 + Vector2(1.0 / float(grid_width), 0.0)
		var uv01 := uv00 + Vector2(0.0, 1.0 / float(grid_depth))
		var uv11 := uv00 + Vector2(1.0 / float(grid_width), 1.0 / float(grid_depth))
		_add_triangle(surface, p00, p01, p10, uv00, uv01, uv10)
		_add_triangle(surface, p10, p01, p11, uv10, uv01, uv11)
	surface.generate_normals()
	return surface.commit()

static func _add_triangle(
	surface: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2
) -> void:
	surface.set_uv(uv_a)
	surface.add_vertex(a)
	surface.set_uv(uv_b)
	surface.add_vertex(b)
	surface.set_uv(uv_c)
	surface.add_vertex(c)
