extends Node3D

const LAKE_CENTER := Vector2(19.0, 0.0)
const LAKE_HALF_SIZE := Vector2(8.0, 9.0)
var wind_strength := 0.7
var time_of_day := 0.32

func _ready() -> void:
	_build_sky()
	_build_ground()
	_build_lake()
	_build_waterways()
	_build_generated_biome_regions()
	_build_forest()
	_build_landmarks()
	_build_lighting()

func _build_sky() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.30, 0.42)
	sky_mat.sky_horizon_color = Color(0.78, 0.69, 0.48)
	sky_mat.ground_bottom_color = Color(0.10, 0.15, 0.12)
	sky_mat.ground_horizon_color = Color(0.34, 0.37, 0.25)
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.57, 0.68, 0.65)
	environment.fog_density = 0.0018
	env.environment = environment
	add_child(env)

func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _build_ground() -> void:
	var soil := _mat(Color(0.22, 0.28, 0.18), 1.0)
	var rock := _mat(Color(0.31, 0.34, 0.31), 1.0)
	_add_box("Deep bed", Vector3(0, -4.0, 0), Vector3(120, 1, 120), soil)
	# Four walkable land shelves leave a real low basin for the lake.
	_add_box("North bank", Vector3(0, -0.25, -34), Vector3(100, 0.5, 48), soil)
	_add_box("South bank", Vector3(0, -0.25, 18), Vector3(100, 0.5, 16), soil)
	var coastal_sand := _mat(Color(0.62, 0.53, 0.36), 0.95)
	_add_box("Upper beach", Vector3(0, -0.05, 29), Vector3(100, 0.3, 6), coastal_sand)
	_add_box("Shallow shoreline", Vector3(0, -0.25, 35), Vector3(100, 0.2, 6), coastal_sand)
	_add_box("West bank", Vector3(-20, -0.25, 0), Vector3(60, 0.5, 20), soil)
	_add_box("East bank", Vector3(39, -0.25, 0), Vector3(22, 0.5, 20), soil)
	for n in range(7):
		var p := Vector3(-38.0 + n * 12.0, 1.1 + (n % 3) * 0.45, -29.0 - (n % 2) * 5.0)
		_add_rock("Ridge stone", p, Vector3(5.0, 2.5 + (n % 3), 4.0), rock)

func _build_lake() -> void:
	# Use Boujie for the lake surface too, with a calmer wave profile than the ocean preset.
	var water_mat := (load("res://addons/boujie_water_shader/prefabs/outset_ocean_material.tres") as ShaderMaterial).duplicate() as ShaderMaterial
	water_mat.set_shader_parameter("albedo", Color(0.06, 0.34, 0.40, 0.42))
	water_mat.set_shader_parameter("roughness", 0.22)
	water_mat.set_shader_parameter("specular", 0.32)
	water_mat.set_shader_parameter("refraction", 0.025)
	water_mat.set_shader_parameter("refraction_opacity", 0.25)
	water_mat.set_shader_parameter("shore_start_blend", 0.3)
	water_mat.set_shader_parameter("shore_end_blend", 1.4)
	water_mat.set_shader_parameter("color_deep", Color(0.02, 0.10, 0.16, 0.65))
	water_mat.set_shader_parameter("color_shallow", Color(0.07, 0.38, 0.42, 0.25))
	water_mat.set_shader_parameter("beers_law", 0.65)
	water_mat.set_shader_parameter("WaveSteepnesses", PackedFloat32Array([0.055, 0.035, 0.02, 0.012, 0.008]))
	water_mat.set_shader_parameter("WaveAmplitudes", PackedFloat32Array([0.9, 0.8, 0.6, 0.45, 0.35]))
	water_mat.set_shader_parameter("WaveFrequencies", PackedFloat32Array([0.03, 0.055, 0.08, 0.12, 0.18]))
	water_mat.set_shader_parameter("WaveSpeeds", PackedFloat32Array([0.65, 0.8, 0.55, 0.35, 0.25]))
	water_mat.set_shader_parameter("WaveDirectionsDegrees", PackedFloat32Array([12.0, 78.0, 145.0, 210.0, 300.0]))
	water_mat.set_shader_parameter("FoamWaveDirectionsDegrees", PackedFloat32Array([25.0, 95.0, 185.0, 275.0]))
	water_mat.set_shader_parameter("FoamWaveSteepnesses", PackedFloat32Array([0.05, 0.03, 0.02, 0.01]))
	water_mat.set_shader_parameter("FoamWaveAmplitudes", PackedFloat32Array([0.6, 0.5, 0.4, 0.3]))
	water_mat.set_shader_parameter("FoamWaveFrequencies", PackedFloat32Array([0.02, 0.04, 0.08, 0.12]))
	water_mat.set_shader_parameter("FoamWaveSpeeds", PackedFloat32Array([0.4, 0.6, 0.45, 0.3]))
	var water := MeshInstance3D.new()
	water.name = "Boujie lake surface"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(16.0, 18.0)
	mesh.subdivide_width = 64
	mesh.subdivide_depth = 72
	water.mesh = mesh
	water.material_override = water_mat
	water.position = Vector3(LAKE_CENTER.x, 0.02, LAKE_CENTER.y)
	add_child(water)
	# A low-poly underwater floor and shoreline stones.
	_add_box("Lake bed", Vector3(LAKE_CENTER.x, -3.55, LAKE_CENTER.y), Vector3(16, 0.5, 18), _mat(Color(0.17, 0.27, 0.24)))
	for n in range(22):
		var angle := TAU * float(n) / 22.0
		var pos := Vector3(LAKE_CENTER.x + cos(angle) * 9.0, -0.05, sin(angle) * 10.0)
		_add_rock("Shore rock", pos, Vector3(1.2, 0.7, 1.0), _mat(Color(0.34, 0.38, 0.33)))


func _build_waterways() -> void:
	var network := preload("res://terres_infinies/water_network.gd").new()
	network.name = "WaterNetwork"
	add_child(network)


func _build_generated_biome_regions() -> void:
	var terrain_script := load("res://addons/SimpleTerrain/SimpleTerrain.gd") as Script
	if terrain_script == null:
		push_warning("SimpleTerrain runtime script is unavailable; generated biome regions were skipped.")
		return
	var network := get_node_or_null("WaterNetwork")
	_build_biome_region(terrain_script, network, "CoastalReach", Vector3(82.0, -3.0, 6.0), &"coastal", 55201, true)
	_build_biome_region(terrain_script, network, "WesternDrylands", Vector3(-82.0, -3.0, -16.0), &"desert", 55202, false)
	_build_biome_region(terrain_script, network, "NorthernHighlands", Vector3(0.0, -3.0, -90.0), &"mountain", 47202, false)
	_build_biome_region(terrain_script, network, "EasternWetlands", Vector3(146.0, -3.0, 6.0), &"wetland", 55204, false)
	_build_biome_region(terrain_script, network, "SouthernCoast", Vector3(146.0, -3.0, 70.0), &"coastal", 55205, true)


func _build_biome_region(
	terrain_script: Script,
	network: Node,
	region_id: String,
	region_center: Vector3,
	biome: StringName,
	seed_value: int,
	coastal: bool
) -> void:
	# Four deterministic noise scales create landforms rather than a single
	# smooth noise sheet: broad geological masses, ridges, erosion and detail.
	var macro_noise := FastNoiseLite.new()
	macro_noise.seed = seed_value
	macro_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	macro_noise.frequency = 0.052
	macro_noise.fractal_octaves = 4
	macro_noise.fractal_lacunarity = 2.05
	macro_noise.fractal_gain = 0.48
	var ridge_noise := FastNoiseLite.new()
	ridge_noise.seed = seed_value + 101
	ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ridge_noise.frequency = 0.115
	ridge_noise.fractal_octaves = 3
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = seed_value + 307
	detail_noise.frequency = 0.31
	detail_noise.fractal_octaves = 2
	var height_image := Image.create(129, 129, false, Image.FORMAT_RF)
	for z in range(129):
		for x in range(129):
			var u := float(x) / 128.0
			var v := float(z) / 128.0
			var sx := float(x) * 0.25
			var sz := float(z) * 0.25
			var macro := macro_noise.get_noise_2d(sx, sz)
			var ridge := 1.0 - absf(ridge_noise.get_noise_2d(sx * 0.82, sz * 0.82))
			var detail := detail_noise.get_noise_2d(sx, sz)
			var boundary_height := 0.214 # Shared seam elevation keeps adjacent biome tiles aligned.
			var interior_height := 0.30 + macro * 0.075 + detail * 0.012
			match String(biome):
				"coastal":
					# Rolling headlands descend into a broad, gently terraced shore.
					var headland := maxf(0.0, ridge - 0.48)
					interior_height = 0.39 + macro * 0.105 + headland * 0.075 + detail * 0.012
				"desert":
					# Wind-shaped dune bands sit over a rocky, undulating basin.
					var dune := sin((u * 2.1 + v * 0.72 + macro * 0.16) * TAU * 2.0)
					interior_height = 0.31 + macro * 0.085 + dune * 0.045 + detail * 0.008
				"wetland":
					# Low floodplain with shallow braided drainage channels.
					var channel := absf(sin((u * 1.4 + macro * 0.12) * TAU * 2.0))
					interior_height = 0.245 + macro * 0.045 + channel * 0.018 + detail * 0.006
				"mountain":
					# A broad mountain spine, broken peaks and a deep lee-side valley.
					var spine := maxf(0.0, ridge - 0.30)
					var peak_mass := exp(-pow((u - 0.48) / 0.27, 2.0)) * 0.20
					var valley := exp(-pow((v - 0.73) / 0.17, 2.0)) * 0.075
					var escarpment := 0.0
					if z >= 64:
						escarpment = -0.19
					interior_height = 0.57 + peak_mass + spine * 0.16 + macro * 0.055 + detail * 0.018 - valley + escarpment
			var edge_distance := minf(minf(u, 1.0 - u), minf(v, 1.0 - v)) * 128.0
			var edge_blend := smoothstep(0.0, 15.0, edge_distance)
			var normalized_height := lerpf(boundary_height, interior_height, edge_blend)
			if coastal:
				var shore_blend := smoothstep(100.0, 124.0, float(z))
				var shore_height := 0.075 + macro_noise.get_noise_2d(sx + 71.0, sz - 29.0) * 0.014
				# Shape the open south-facing coast while fading out at the shared
				# east/west biome seams. The north edge remains available for joins.
				var coast_side_blend := smoothstep(0.0, 15.0, minf(float(x), 128.0 - float(x)))
				normalized_height = lerpf(normalized_height, shore_height, shore_blend * coast_side_blend)
			height_image.set_pixel(x, z, Color(clampf(normalized_height, 0.02, 0.98), 0.0, 0.0, 1.0))
	var terrain_origin := region_center + Vector3(-32.0, 0.0, -32.0)
	var source_heightmap := ImageTexture.create_from_image(height_image)
	var plan := WaterRegionBuilder.plan_from_heightmap(
		source_heightmap,
		terrain_origin,
		Vector2(64.0, 64.0),
		14.0,
		biome,
		seed_value,
		-0.43 if coastal else -1.0
	)
	if not bool(plan.get("valid", false)):
		push_warning("Biome region %s could not build its water plan: %s" % [region_id, str(plan.get("error", "unknown"))])
		return
	if biome == &"mountain":
		_ensure_highland_waterfall(plan)
	plan["region_id"] = region_id
	var heightmap := _carve_biome_water_beds(height_image, plan, terrain_origin, 14.0)

	var terrain := terrain_script.new() as Node3D
	terrain.name = region_id + "Terrain"
	terrain.set("centered", true)
	terrain.set("terrain_xz_scale", 32.0)
	terrain.set("terrain_height_scale", 14.0)
	terrain.set("chunk_count", Vector2i(2, 2))
	terrain.set("highest_lod_resolution", 6)
	terrain.set("collision_shape_resolution", 5)
	terrain.set("lod_dropoff_rate", 0.5)
	terrain.set("use_collision", true)
	terrain.set("heightmap_texture", heightmap)
	terrain.set("texture_0_albedo", _create_biome_albedo_texture(biome, seed_value))
	terrain.set("texture_0_normal", _create_biome_normal_texture(biome, seed_value))
	terrain.set("texture_0_uv_scale", Vector2(12.0, 12.0))
	terrain.position = region_center
	add_child(terrain)

	var water_nodes := WaterRegionBuilder.build_water_nodes(plan, null, coastal)
	if water_nodes != null:
		water_nodes.name = region_id + "Water"
		add_child(water_nodes)
	if network != null and network.has_method("register_generated_region"):
		network.call("register_generated_region", plan)
	_add_biome_trail(region_center, heightmap, biome, seed_value)
	_add_biome_scatter(heightmap, region_center, biome, seed_value)


func _carve_biome_water_beds(height_image: Image, plan: Dictionary, terrain_origin: Vector3, height_scale: float) -> ImageTexture:
	var width := int(plan.get("grid_width", 0))
	var depth := int(plan.get("grid_depth", 0))
	var elevations: PackedFloat32Array = plan.get("elevations", PackedFloat32Array())
	if width < 3 or depth < 3 or elevations.size() != width * depth:
		return ImageTexture.create_from_image(height_image)
	var carve_depths := PackedFloat32Array()
	carve_depths.resize(width * depth)
	carve_depths.fill(0.0)

	for path in plan.get("river_paths", []):
		for cell_value in path:
			var cell: Vector2i = cell_value
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var x := cell.x + dx
					var z := cell.y + dz
					# Preserve the outer heightfield border after river/lake carving.
					if x <= 0 or x >= width - 1 or z <= 0 or z >= depth - 1:
						continue
					var index := z * width + x
					var depth_value := 0.48 if dx == 0 and dz == 0 else 0.18
					carve_depths[index] = maxf(carve_depths[index], depth_value)

	for lake_cell_value in plan.get("lake_cells", []):
		var lake_cell: Vector2i = lake_cell_value
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var x := lake_cell.x + dx
				var z := lake_cell.y + dz
				# Preserve the outer heightfield border after river/lake carving.
				if x <= 0 or x >= width - 1 or z <= 0 or z >= depth - 1:
					continue
				var index := z * width + x
				var depth_value := 0.72 if dx == 0 and dz == 0 else 0.28
				carve_depths[index] = maxf(carve_depths[index], depth_value)

	var terrain_elevations := elevations.duplicate()
	for index in range(carve_depths.size()):
		if carve_depths[index] <= 0.0:
			continue
		var x := index % width
		var z := index / width
		var pixel := height_image.get_pixel(x, z)
		var normalized_height := maxf(0.02, pixel.r - carve_depths[index] / height_scale)
		height_image.set_pixel(x, z, Color(normalized_height, pixel.g, pixel.b, pixel.a))
		terrain_elevations[index] = terrain_origin.y + normalized_height * height_scale
	plan["terrain_elevations"] = terrain_elevations
	return ImageTexture.create_from_image(height_image)


func _ensure_highland_waterfall(plan: Dictionary) -> void:
	var waterfall_edges: Array = plan.get("waterfall_edges", [])
	if not waterfall_edges.is_empty():
		return
	var width := int(plan.get("grid_width", 0))
	var depth := int(plan.get("grid_depth", 0))
	var elevations: PackedFloat32Array = plan.get("elevations", PackedFloat32Array())
	if width < 33 or depth < 33 or elevations.size() != width * depth:
		return
	# Follow the central highland escarpment at the native heightmap resolution.
	# The spring stream crosses the ridge-to-valley break and remains deterministic.
	var ridge_x := width / 2
	var ridge_z := depth / 2
	var stream_path: Array[Vector2i] = []
	for z in range(maxi(0, ridge_z - 8), mini(depth, ridge_z + 9)):
		stream_path.append(Vector2i(ridge_x, z))
	var from_cell := Vector2i(ridge_x, ridge_z - 1)
	var to_cell := Vector2i(ridge_x, ridge_z)
	var from_index := from_cell.y * width + from_cell.x
	var to_index := to_cell.y * width + to_cell.x
	var drop := elevations[from_index] - elevations[to_index]
	if drop < 2.0:
		return
	var river_paths: Array = plan.get("river_paths", [])
	river_paths.append(stream_path)
	plan["river_paths"] = river_paths
	waterfall_edges.append({"from": from_cell, "to": to_cell, "drop": drop})
	plan["waterfall_edges"] = waterfall_edges

	var wet_cell_set: Dictionary = {}
	for path in river_paths:
		for cell in path:
			wet_cell_set[cell.y * width + cell.x] = true
	for lake_cell in plan.get("lake_cells", []):
		wet_cell_set[lake_cell.y * width + lake_cell.x] = true
	for ocean_cell in plan.get("ocean_cells", []):
		wet_cell_set[ocean_cell.y * width + ocean_cell.x] = true
	plan["wet_cell_count"] = wet_cell_set.size()
	plan["dry_land_ratio"] = clampf(1.0 - float(wet_cell_set.size()) / float(width * depth), 0.0, 1.0)


func _create_biome_albedo_texture(biome: StringName, seed_value: int) -> ImageTexture:
	# A deterministic, multi-scale 512px material texture. Broad mineral/soil
	# patches are layered with fine grain so the terrain is not a flat tint.
	var broad_noise := FastNoiseLite.new()
	broad_noise.seed = seed_value + 700
	broad_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	broad_noise.frequency = 0.018
	broad_noise.fractal_octaves = 4
	broad_noise.fractal_gain = 0.52
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = seed_value + 1700
	detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail_noise.frequency = 0.12
	detail_noise.fractal_octaves = 3
	var grain_noise := FastNoiseLite.new()
	grain_noise.seed = seed_value + 2700
	grain_noise.frequency = 0.7
	var soil_dark := Color(0.105, 0.19, 0.105)
	var soil_light := Color(0.30, 0.34, 0.19)
	var rock_tone := Color(0.34, 0.33, 0.29)
	var sand_tone := Color(0.57, 0.46, 0.30)
	match String(biome):
		"desert":
			soil_dark = Color(0.30, 0.22, 0.13)
			soil_light = Color(0.66, 0.49, 0.29)
			rock_tone = Color(0.39, 0.32, 0.24)
			sand_tone = Color(0.72, 0.58, 0.37)
		"wetland":
			soil_dark = Color(0.105, 0.16, 0.105)
			soil_light = Color(0.30, 0.34, 0.20)
			rock_tone = Color(0.25, 0.29, 0.25)
			sand_tone = Color(0.39, 0.37, 0.25)
		"mountain":
			soil_dark = Color(0.20, 0.22, 0.20)
			soil_light = Color(0.43, 0.42, 0.37)
			rock_tone = Color(0.49, 0.48, 0.43)
			sand_tone = Color(0.34, 0.32, 0.27)
	var image := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	for y in range(512):
		for x in range(512):
			var broad := broad_noise.get_noise_2d(float(x), float(y))
			var detail := detail_noise.get_noise_2d(float(x), float(y))
			var grain := grain_noise.get_noise_2d(float(x), float(y))
			var patch := clampf(0.5 + broad * 0.72 + detail * 0.18, 0.0, 1.0)
			var color := soil_dark.lerp(soil_light, smoothstep(0.18, 0.82, patch))
			var exposed_rock := smoothstep(0.48, 0.82, absf(detail + broad * 0.42))
			color = color.lerp(rock_tone, exposed_rock * (0.24 if biome == &"mountain" else 0.10))
			if biome == &"desert" or biome == &"coastal":
				var sandy_patch := smoothstep(0.12, 0.72, broad + detail * 0.35)
				color = color.lerp(sand_tone, sandy_patch * (0.30 if biome == &"desert" else 0.18))
			elif biome == &"wetland":
				var damp_patch := smoothstep(-0.15, 0.55, -broad + detail * 0.25)
				color = color.lerp(Color(0.12, 0.19, 0.12), damp_patch * 0.22)
			var grain_amount := grain * 0.035
			color.r = clampf(color.r + grain_amount, 0.0, 1.0)
			color.g = clampf(color.g + grain_amount, 0.0, 1.0)
			color.b = clampf(color.b + grain_amount, 0.0, 1.0)
			image.set_pixel(x, y, Color(color.r, color.g, color.b, 1.0))
	return ImageTexture.create_from_image(image)


func _create_biome_normal_texture(biome: StringName, seed_value: int) -> ImageTexture:
	# Procedural tangent-space normal detail derived from the same biome noise
	# family as the albedo, giving soil and exposed rock subtle surface relief.
	var broad_noise := FastNoiseLite.new()
	broad_noise.seed = seed_value + 700
	broad_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	broad_noise.frequency = 0.018
	broad_noise.fractal_octaves = 4
	broad_noise.fractal_gain = 0.52
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = seed_value + 1700
	detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail_noise.frequency = 0.12
	detail_noise.fractal_octaves = 3
	var strength := 1.35 if biome == &"mountain" else (0.72 if biome == &"wetland" else 1.0)
	var image := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	for y in range(512):
		for x in range(512):
			var left := broad_noise.get_noise_2d(float(x - 1), float(y)) * 0.72 + detail_noise.get_noise_2d(float(x - 1), float(y)) * 0.18
			var right := broad_noise.get_noise_2d(float(x + 1), float(y)) * 0.72 + detail_noise.get_noise_2d(float(x + 1), float(y)) * 0.18
			var up := broad_noise.get_noise_2d(float(x), float(y - 1)) * 0.72 + detail_noise.get_noise_2d(float(x), float(y - 1)) * 0.18
			var down := broad_noise.get_noise_2d(float(x), float(y + 1)) * 0.72 + detail_noise.get_noise_2d(float(x), float(y + 1)) * 0.18
			var normal := Vector3(-(right - left) * strength, 1.0, -(down - up) * strength).normalized()
			image.set_pixel(x, y, Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, normal.z * 0.5 + 0.5, 1.0))
	return ImageTexture.create_from_image(image)


func _add_biome_scatter(heightmap: Texture2D, region_center: Vector3, biome: StringName, seed_value: int) -> void:
	var image := heightmap.get_image()
	if image == null or image.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 900
	var region_origin := region_center + Vector3(-32.0, 0.0, -32.0)
	# The biome heightmaps are 129x129 at 0.5m spacing. Sampling them as
	# 33x33 used to leave most of every region completely undecorated.
	var scatter_count := 44
	match String(biome):
		"coastal":
			scatter_count = 48
		"wetland":
			scatter_count = 56
		"desert":
			scatter_count = 42
		"mountain":
			scatter_count = 58
	for index in range(scatter_count):
		var grid_x := rng.randi_range(4, 124)
		var grid_z := rng.randi_range(4, 124)
		# Keep heavy coastal vegetation away from the tidal/sandy edge.
		if biome == &"coastal" and grid_z > 101:
			continue
		var normalized_height := image.get_pixel(grid_x, grid_z).r
		var world_position := Vector3(
			region_origin.x + float(grid_x) * 0.5,
			region_center.y + normalized_height * 14.0,
			region_origin.z + float(grid_z) * 0.5
		)
		if biome == &"coastal":
			if index % 4 == 0:
				_add_tree(world_position, rng.randf_range(0.62, 1.08), rng)
			else:
				_add_bush(world_position, rng.randf_range(0.58, 1.12))
		elif biome == &"wetland":
			if normalized_height > 0.22:
				_add_bush(world_position, rng.randf_range(0.52, 1.0))
		elif biome == &"desert":
			var desert_size := Vector3(rng.randf_range(0.8, 2.1), rng.randf_range(0.45, 1.25), rng.randf_range(0.8, 2.0))
			_add_rock("Desert outcrop", world_position, desert_size, _mat(Color(0.55, 0.42, 0.27)))
		else:
			var mountain_size := Vector3(rng.randf_range(1.0, 2.5), rng.randf_range(0.8, 1.9), rng.randf_range(1.0, 2.4))
			_add_rock("Highland outcrop", world_position, mountain_size, _mat(Color(0.40, 0.41, 0.39)))


func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 82471
	# Reuse the fork's existing wind-ready pine tree and grass scenes where available.
	var inherited_tree: PackedScene = load("res://level/trees/tree.tscn")
	var inherited_grass: PackedScene = load("res://level/grass/grass_chunk.tscn")
	for i in range(45):
		var x := rng.randf_range(-44.0, 9.0)
		var z := rng.randf_range(-28.0, 27.0)
		if absf(x) < 5.0 and absf(z) < 5.0:
			continue
		var scale := rng.randf_range(0.72, 1.42)
		if inherited_tree != null and i % 3 == 0:
			var tree_instance := inherited_tree.instantiate() as Node3D
			tree_instance.position = Vector3(x, 0.0, z)
			tree_instance.scale = Vector3.ONE * scale
			add_child(tree_instance)
		else:
			_add_tree(Vector3(x, 0.0, z), scale, rng)
	if inherited_grass != null:
		for i in range(12):
			var grass_instance := inherited_grass.instantiate() as Node3D
			grass_instance.position = Vector3(rng.randf_range(-42.0, 9.0), 0.02, rng.randf_range(-28.0, 27.0))
			grass_instance.scale = Vector3.ONE * rng.randf_range(0.65, 1.15)
			add_child(grass_instance)
	for i in range(20):
		var x := rng.randf_range(-42.0, 9.0)
		var z := rng.randf_range(-28.0, 27.0)
		_add_bush(Vector3(x, 0.0, z), rng.randf_range(0.65, 1.35))
	for i in range(18):
		var x := rng.randf_range(-38.0, 42.0)
		var z := rng.randf_range(-28.0, 27.0)
		if absf(x - LAKE_CENTER.x) < 10.0 and absf(z) < 11.0:
			continue
		_add_rock("Forest boulder", Vector3(x, 0.0, z), Vector3(rng.randf_range(0.5, 1.6), rng.randf_range(0.4, 1.2), rng.randf_range(0.5, 1.5)), _mat(Color(0.30, 0.34, 0.31)))

func _build_landmarks() -> void:
	var stone := _mat(Color(0.48, 0.45, 0.35))
	# Ancient gateway and broken columns on the eastern ridge.
	_add_box("Temple pillar L", Vector3(31, 2.0, -17), Vector3(1.1, 4.0, 1.1), stone)
	_add_box("Temple pillar R", Vector3(38, 2.0, -17), Vector3(1.1, 4.0, 1.1), stone)
	_add_box("Temple lintel", Vector3(34.5, 4.1, -17), Vector3(8.0, 0.8, 1.4), stone)
	_add_box("Broken column", Vector3(41, 1.2, -12), Vector3(0.9, 2.4, 0.9), stone)
	# A climbable rock face is a traversal test wall.
	_add_box("Cliff face", Vector3(-15.0, 3.0, -8.0), Vector3(1.2, 6.0, 10.0), _mat(Color(0.30, 0.35, 0.32)))
	_add_box("Cliff ledge", Vector3(-12.8, 5.8, -8.0), Vector3(3.2, 0.7, 10.0), stone)

func _add_tree(pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * s
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.2
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.6
	trunk.material_override = _mat(Color(0.22, 0.15, 0.10))
	tree.add_child(trunk)
	for j in range(3):
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.55 - j * 0.16
		crown_mesh.height = 2.2
		crown.mesh = crown_mesh
		crown.position = Vector3(rng.randf_range(-0.35, 0.35), 3.0 + j * 0.72, rng.randf_range(-0.3, 0.3))
		crown.material_override = _mat(Color(0.12 + rng.randf_range(0.0, 0.08), 0.28 + rng.randf_range(0.0, 0.16), 0.16))
		tree.add_child(crown)

func _add_bush(pos: Vector3, s: float) -> void:
	var bush := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.85
	mesh.height = 1.1
	bush.mesh = mesh
	bush.position = pos + Vector3(0, 0.48 * s, 0)
	bush.scale = Vector3(s * 1.25, s, s)
	bush.material_override = _mat(Color(0.16, 0.31, 0.15))
	add_child(bush)

func _add_rock(label: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos + Vector3(0, size.y * 0.35, 0)
	add_child(body)
	var mesh_node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh_node.mesh = mesh
	mesh_node.scale = size
	mesh_node.material_override = material
	body.add_child(mesh_node)
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = maxf(size.x, maxf(size.y, size.z)) * 0.72
	shape_node.shape = shape
	shape_node.scale = Vector3(size.x, size.y, size.z) / maxf(size.x, maxf(size.y, size.z))
	body.add_child(shape_node)

func _add_box(label: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	add_child(body)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

func _mat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	return material

func is_in_lake(pos: Vector3) -> bool:
	return absf(pos.x - LAKE_CENTER.x) <= LAKE_HALF_SIZE.x and absf(pos.z - LAKE_CENTER.y) <= LAKE_HALF_SIZE.y

func is_near_cliff(pos: Vector3) -> bool:
	return absf(pos.x + 15.0) < 2.7 and absf(pos.z + 8.0) < 6.0 and pos.y < 7.0

func get_water_sample(pos: Vector3) -> Dictionary:
	var network := get_node_or_null("WaterNetwork")
	if network != null and network.has_method("sample_water"):
		return network.sample_water(pos)
	if is_in_lake(pos) and pos.y <= 0.37:
		return {
			"in_water": true,
			"kind": "lake",
			"surface_height": 0.02,
			"depth_limit": -2.55,
			"current": Vector3.ZERO,
			"underwater": pos.y < -1.18
		}
	return {"in_water": false, "kind": "none", "current": Vector3.ZERO}


func _add_biome_trail(region_center: Vector3, heightmap: Texture2D, biome: StringName, seed_value: int) -> void:
	var image := heightmap.get_image()
	if image == null or image.is_empty():
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var main_phase := 1.35 + float(seed_value % 97) * 0.08
	var main_start := Vector2(-27.0, -21.0)
	var main_finish := Vector2(27.0, 21.0)
	var main_side := Vector2(-42.0, 54.0).normalized()
	# Compute branch origins from the exact trunk curve so the three paths
	# physically meet instead of merely appearing close in the landscape.
	var junction_a := main_start.lerp(main_finish, 0.38) + main_side * sin(0.38 * TAU * 1.35 + main_phase) * 3.2
	var junction_b := main_start.lerp(main_finish, 0.68) + main_side * sin(0.68 * TAU * 1.35 + main_phase) * 3.2
	# One traversable trunk and two connected spurs create a small route
	# network instead of a single decorative line across each biome.
	var routes: Array[Dictionary] = [
		{"start": main_start, "finish": main_finish, "curve": 3.2, "width": 0.72, "segments": 80, "phase": main_phase},
		{"start": junction_a, "finish": Vector2(-27.0, 18.0), "curve": -2.4, "width": 0.54, "segments": 42, "phase": 1.0},
		{"start": junction_b, "finish": Vector2(27.0, -18.0), "curve": 2.8, "width": 0.52, "segments": 42, "phase": 1.0}
	]
	if biome == &"mountain":
		for route in routes:
			route["width"] = float(route["width"]) * 0.86
	elif biome == &"wetland":
		for route in routes:
			route["width"] = float(route["width"]) * 0.92
	for route_index in range(routes.size()):
		var route: Dictionary = routes[route_index]
		var start: Vector2 = route["start"]
		var finish: Vector2 = route["finish"]
		var curve_amount := float(route["curve"])
		var half_width := float(route["width"])
		var segments := int(route["segments"])
		var previous_left := Vector3.ZERO
		var previous_right := Vector3.ZERO
		for i in range(segments + 1):
			var t := float(i) / float(segments)
			var tangent := finish - start
			var side := Vector2(-tangent.y, tangent.x).normalized()
			var center := start.lerp(finish, t) + side * sin(t * PI) * curve_amount
			# Gentle unevenness makes the path follow the local terrain rather
			# than reading as a perfectly geometric spline.
			center += side * sin(t * TAU * 2.0 + float(seed_value % 31)) * 0.18
			var left_point := center + side * half_width
			var right_point := center - side * half_width
			var left_x := clampi(roundi((left_point.x + 32.0) * 2.0), 0, 128)
			var left_z := clampi(roundi((left_point.y + 32.0) * 2.0), 0, 128)
			var right_x := clampi(roundi((right_point.x + 32.0) * 2.0), 0, 128)
			var right_z := clampi(roundi((right_point.y + 32.0) * 2.0), 0, 128)
			var left_height := image.get_pixel(left_x, left_z).r * 14.0 + 0.065
			var right_height := image.get_pixel(right_x, right_z).r * 14.0 + 0.065
			var left := Vector3(left_point.x, left_height, left_point.y)
			var right := Vector3(right_point.x, right_height, right_point.y)
			if i > 0:
				surface.add_vertex(previous_left)
				surface.add_vertex(previous_right)
				surface.add_vertex(left)
				surface.add_vertex(previous_right)
				surface.add_vertex(right)
				surface.add_vertex(left)
			previous_left = left
			previous_right = right
	surface.generate_normals()
	var trail := MeshInstance3D.new()
	trail.name = "BiomeTrail_%d_%d" % [roundi(region_center.x), roundi(region_center.z)]
	trail.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.30, 0.23, 0.15) if biome != &"wetland" else Color(0.24, 0.23, 0.16)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.uv1_scale = Vector3(1.8, 1.8, 1.8)
	trail.material_override = material
	trail.position = region_center
	add_child(trail)
