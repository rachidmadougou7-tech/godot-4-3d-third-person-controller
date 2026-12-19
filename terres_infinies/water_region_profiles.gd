extends RefCounted
class_name WaterRegionProfiles

static func get_profile(biome: StringName) -> Dictionary:
	match String(biome):
		"tropical_forest":
			return {"river_threshold": 7, "river_roll": 0.62, "max_river_paths": 3, "lake_roll": 0.22, "waterfall_min_drop": 2.8, "ocean_edge_enabled": false}
		"wetland":
			return {"river_threshold": 5, "river_roll": 0.78, "max_river_paths": 4, "lake_roll": 0.42, "waterfall_min_drop": 6.0, "ocean_edge_enabled": false}
		"savanna":
			return {"river_threshold": 10, "river_roll": 0.38, "max_river_paths": 2, "lake_roll": 0.13, "waterfall_min_drop": 4.5, "ocean_edge_enabled": false}
		"arid":
			return {"river_threshold": 15, "river_roll": 0.18, "max_river_paths": 1, "lake_roll": 0.045, "waterfall_min_drop": 6.5, "ocean_edge_enabled": false}
		"desert":
			return {"river_threshold": 20, "river_roll": 0.08, "max_river_paths": 1, "lake_roll": 0.012, "waterfall_min_drop": 8.0, "ocean_edge_enabled": false}
		"mountain":
			return {"river_threshold": 8, "river_roll": 0.68, "max_river_paths": 3, "lake_roll": 0.18, "waterfall_min_drop": 2.0, "ocean_edge_enabled": false}
		"coastal":
			return {"river_threshold": 8, "river_roll": 0.52, "max_river_paths": 2, "lake_roll": 0.12, "waterfall_min_drop": 3.5, "ocean_edge_enabled": true}
		"volcanic":
			return {"river_threshold": 13, "river_roll": 0.28, "max_river_paths": 1, "lake_roll": 0.065, "waterfall_min_drop": 3.2, "ocean_edge_enabled": false}
		_:
			return {"river_threshold": 12, "river_roll": 0.25, "max_river_paths": 1, "lake_roll": 0.08, "waterfall_min_drop": 5.0, "ocean_edge_enabled": false}
