extends RefCounted
class_name WaterDistributionPlanner

static func build_plan(
	elevations: PackedFloat32Array,
	width: int,
	depth: int,
	cell_size: float,
	biome: StringName,
	region_seed: int,
	sea_level: float = -0.35
) -> Dictionary:
	var cell_count := width * depth
	if width < 3 or depth < 3 or elevations.size() != cell_count or cell_size <= 0.0:
		return {"valid": false, "error": "Invalid elevation grid or cell size."}

	var profile := WaterRegionProfiles.get_profile(biome)
	var downstream := PackedInt32Array()
	downstream.resize(cell_count)
	downstream.fill(-1)
	var flow := PackedInt32Array()
	flow.resize(cell_count)
	flow.fill(1)
	var upstream_count := PackedInt32Array()
	upstream_count.resize(cell_count)
	upstream_count.fill(0)
	var order: Array[int] = []

	for z in range(depth):
		for x in range(width):
			var index := z * width + x
			order.append(index)
			var best_slope := 0.0
			var best_neighbor := -1
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dz == 0:
						continue
					var nx := x + dx
					var nz := z + dz
					if nx < 0 or nx >= width or nz < 0 or nz >= depth:
						continue
					var neighbor := nz * width + nx
					var distance := cell_size * (1.41421356 if dx != 0 and dz != 0 else 1.0)
					var slope := (elevations[index] - elevations[neighbor]) / distance
					if slope > best_slope:
						best_slope = slope
						best_neighbor = neighbor
			downstream[index] = best_neighbor
			if best_neighbor >= 0:
				upstream_count[best_neighbor] += 1

	order.sort_custom(func(a: int, b: int) -> bool: return elevations[a] > elevations[b])
	for index in order:
		var target := downstream[index]
		if target >= 0:
			flow[target] += flow[index]

	var rng := RandomNumberGenerator.new()
	rng.seed = region_seed
	var sources: Array[int] = []
	for index in range(cell_count):
		if upstream_count[index] == 0 and downstream[index] >= 0 and elevations[index] > sea_level:
			sources.append(index)

	var visited: Dictionary = {}
	var river_cells: Dictionary = {}
	var river_paths: Array = []
	var waterfall_edges: Array = []
	for source in sources:
		if river_paths.size() >= int(profile["max_river_paths"]):
			break
		if visited.has(source) or rng.randf() > float(profile["river_roll"]):
			continue
		var path: Array[Vector2i] = []
		var path_indices: Array[int] = []
		var cursor := source
		var steps := 0
		var has_sufficient_flow := false
		while cursor >= 0 and steps < cell_count:
			if visited.has(cursor):
				break
			path_indices.append(cursor)
			path.append(Vector2i(cursor % width, int(cursor / width)))
			if flow[cursor] >= int(profile["river_threshold"]):
				has_sufficient_flow = true
			var next := downstream[cursor]
			if next < 0 or elevations[next] <= sea_level:
				break
			cursor = next
			steps += 1
		if path.size() >= 3 and has_sufficient_flow:
			for path_index in path_indices:
				visited[path_index] = true
				river_cells[path_index] = true
			river_paths.append(path)
			for path_step in range(path_indices.size() - 1):
				var from_index := path_indices[path_step]
				var to_index := path_indices[path_step + 1]
				var drop := elevations[from_index] - elevations[to_index]
				if drop >= float(profile["waterfall_min_drop"]):
					waterfall_edges.append({
						"from": Vector2i(from_index % width, int(from_index / width)),
						"to": Vector2i(to_index % width, int(to_index / width)),
						"drop": drop
					})

	var lake_cells: Array[Vector2i] = []
	for z in range(1, depth - 1):
		for x in range(1, width - 1):
			var index := z * width + x
			if elevations[index] <= sea_level:
				continue
			var is_local_minimum := true
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dz == 0:
						continue
					var neighbor := (z + dz) * width + (x + dx)
					if elevations[neighbor] < elevations[index]:
						is_local_minimum = false
			if is_local_minimum and rng.randf() <= float(profile["lake_roll"]):
				lake_cells.append(Vector2i(x, z))

	var ocean_edge_cells: Array[Vector2i] = []
	var ocean_cells: Array[Vector2i] = []
	var ocean_cell_lookup: Dictionary = {}
	if bool(profile["ocean_edge_enabled"]):
		for x in range(width):
			if elevations[x] <= sea_level:
				ocean_edge_cells.append(Vector2i(x, 0))
			var south_index := (depth - 1) * width + x
			if elevations[south_index] <= sea_level:
				ocean_edge_cells.append(Vector2i(x, depth - 1))
		for z in range(1, depth - 1):
			if elevations[z * width] <= sea_level:
				ocean_edge_cells.append(Vector2i(0, z))
			var east_index := z * width + width - 1
			if elevations[east_index] <= sea_level:
				ocean_edge_cells.append(Vector2i(width - 1, z))

		# Flood-fill submerged cells connected to the region boundary. This
		# creates a continuous coastal sea while leaving enclosed inland basins
		# to the lake planner instead of turning every low cell into ocean.
		var ocean_queue: Array[Vector2i] = []
		var ocean_seen: Dictionary = {}
		var cardinal_directions: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
		for edge_cell in ocean_edge_cells:
			var edge_index := edge_cell.y * width + edge_cell.x
			if not ocean_seen.has(edge_index):
				ocean_seen[edge_index] = true
				ocean_queue.append(edge_cell)
		while not ocean_queue.is_empty():
			var current: Vector2i = ocean_queue.pop_back()
			ocean_cells.append(current)
			for direction in cardinal_directions:
				var neighbor_cell: Vector2i = current + direction
				if neighbor_cell.x < 0 or neighbor_cell.x >= width or neighbor_cell.y < 0 or neighbor_cell.y >= depth:
					continue
				var neighbor_index: int = neighbor_cell.y * width + neighbor_cell.x
				if ocean_seen.has(neighbor_index) or elevations[neighbor_index] > sea_level:
					continue
				ocean_seen[neighbor_index] = true
				ocean_queue.append(neighbor_cell)
		ocean_cell_lookup = ocean_seen.duplicate()

	# Count unique wet cells: river/lake/ocean regions can overlap at
	# confluences and coastlines, and must not be double-counted as extra water.
	var wet_cell_set: Dictionary = river_cells.duplicate()
	for lake_cell in lake_cells:
		wet_cell_set[lake_cell.y * width + lake_cell.x] = true
	for ocean_cell in ocean_cells:
		wet_cell_set[ocean_cell.y * width + ocean_cell.x] = true
	var wet_cells := wet_cell_set.size()
	var dry_ratio := clampf(1.0 - float(wet_cells) / float(cell_count), 0.0, 1.0)
	var max_flow_accumulation := 0
	for flow_value in flow:
		max_flow_accumulation = maxi(max_flow_accumulation, flow_value)
	return {
		"valid": true,
		"biome": String(biome),
		"river_paths": river_paths,
		"lake_cells": lake_cells,
		"waterfall_edges": waterfall_edges,
		"ocean_edge_cells": ocean_edge_cells,
		"ocean_cells": ocean_cells,
		"ocean_cell_lookup": ocean_cell_lookup,
		"dry_land_ratio": dry_ratio,
		"wet_cell_count": wet_cells,
		"max_flow_accumulation": max_flow_accumulation
	}
