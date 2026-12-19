extends SceneTree

func _initialize() -> void:
	call_deferred("_run_player_water_test")

func _run_player_water_test() -> void:
	var player_script: Script = preload("res://terres_infinies/player_controller.gd")
	var player := player_script.new() as CharacterBody3D
	player.name = "PlayerWaterPhysicsLab"
	get_root().add_child(player)
	await process_frame

	player.set("_water_surface_height", 0.02)
	player.set("_water_depth_limit", -3.0)
	player.set("_water_current", Vector3(1.0, 0.0, 0.5))
	player.global_position = Vector3(0.0, -1.5, 0.0)
	player.velocity = Vector3.ZERO
	player.call("_swim_move", Vector3.ZERO, 0.1, false)
	if player.velocity.x <= 0.0 or player.velocity.z <= 0.0 or player.velocity.y <= 0.0:
		push_error("PLAYER_WATER_LAB_FAILED: surface swimming must respond to currents and buoyancy.")
		player.queue_free()
		await process_frame
		quit(1)
		return

	player.global_position = Vector3(0.0, -0.83, 0.0)
	player.velocity = Vector3.ZERO
	player.call("_swim_move", Vector3.ZERO, 0.1, true)
	if player.velocity.y >= 0.0:
		push_error("PLAYER_WATER_LAB_FAILED: diving must generate downward movement.")
		player.queue_free()
		await process_frame
		quit(1)
		return

	player.global_position.y = float(player.get("_water_depth_limit")) + 0.02
	player.velocity = Vector3(0.0, -2.0, 0.0)
	player.call("_swim_move", Vector3.ZERO, 0.1, true)
	if absf(player.global_position.y - (float(player.get("_water_depth_limit")) + 0.04)) > 0.001 or absf(player.velocity.y) > 0.001:
		push_error("PLAYER_WATER_LAB_FAILED: diving must stop cleanly at the sampled seabed limit.")
		player.queue_free()
		await process_frame
		quit(1)
		return

	Input.action_press("jump")
	var upward_velocity_seen := false
	for frame_index in range(12):
		player.call("_swim_move", Vector3.ZERO, 0.1, true)
		player.global_position.y += player.velocity.y * 0.1
		if player.velocity.y > 0.0:
			upward_velocity_seen = true
	Input.action_release("jump")
	if not upward_velocity_seen:
		push_error("PLAYER_WATER_LAB_FAILED: the jump control must allow the diver to ascend from the seabed.")
		player.queue_free()
		await process_frame
		quit(1)
		return

	player.queue_free()
	await process_frame
	print("PLAYER_WATER_LAB_OK buoyancy=true currents=true dive=true seabed_clamp=true ascent=true")
	quit(0)
