@tool
extends EditorPlugin


func _enter_tree():
	add_custom_type(
		"CameraFollower3D",
		"Node3D",
		preload("res://addons/boujie_water_shader/types/camera_follower_3d.gd"),
		null
	)
	add_custom_type(
		"Ocean",
		"Node3D",
		preload("res://addons/boujie_water_shader/types/ocean.gd"),
		null
	)
	add_custom_type(
		"WaterMaterialDesigner",
		"Node",
		preload("res://addons/boujie_water_shader/types/water_material_designer.gd"),
		null
	)


func _exit_tree():
	remove_custom_type("CameraFollower3D")
	remove_custom_type("Ocean")
	remove_custom_type("WaterMaterialDesigner")
