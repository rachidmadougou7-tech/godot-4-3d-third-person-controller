extends Node3D

func _ready() -> void:
	var player = get_node("Player")
	var world = get_node("World")
	player.world_ref = world
	var hud = preload("res://terres_infinies/touch_hud.gd").new()
	hud.player_ref = player
	add_child(hud)
