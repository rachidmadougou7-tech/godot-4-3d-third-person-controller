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
	return plan
