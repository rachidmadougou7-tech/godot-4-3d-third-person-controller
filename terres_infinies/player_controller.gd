extends CharacterBody3D

enum MoveState { GROUNDED, AIRBORNE, FREEFALL, CLIMBING, SWIMMING, DIVING }
const WALK_SPEED := 5.2
const RUN_SPEED := 8.0
const JUMP_IMPULSE := 8.6
const GRAVITY := 22.0
const WATER_LEVEL := 0.02

var world_ref
var state: MoveState = MoveState.GROUNDED
var camera_yaw := 0.0
var camera_pitch := -0.18
var wind := Vector3(0.8, 0.0, 0.15)
var _time := 0.0
var _visual: Node3D
var _camera_pivot: Node3D
var _camera: Camera3D
var _body_mesh: MeshInstance3D
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _touch_look := false
var _water_surface_height := WATER_LEVEL
var _water_depth_limit := -2.55
var _water_current := Vector3.ZERO
var _underwater_overlay: ColorRect
var _underwater_bubbles: CPUParticles3D

func _ready() -> void:
	_make_input_actions()
	_build_collision()
	_build_avatar()
	_build_camera()
	_build_underwater_overlay()
	_build_underwater_bubbles()
	_build_water_feedback_audio()


func _build_underwater_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	var overlay := ColorRect.new()
	overlay.name = "UnderwaterTint"
	overlay.color = Color(0.015, 0.13, 0.22, 0.32)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false
	var caustics := ShaderMaterial.new()
	caustics.shader = load("res://terres_infinies/underwater_caustics.gdshader")
	caustics.set_shader_parameter("water_tint", Color(0.015, 0.13, 0.22, 1.0))
	caustics.set_shader_parameter("opacity", 0.30)
	caustics.set_shader_parameter("caustic_strength", 0.085)
	overlay.material = caustics
	layer.add_child(overlay)
	add_child(layer)
	_underwater_overlay = overlay



func _build_underwater_bubbles() -> void:
	var bubbles := CPUParticles3D.new()
	bubbles.name = "UnderwaterBubbles"
	bubbles.amount = 14
	bubbles.lifetime = 1.35
	bubbles.emitting = false
	bubbles.direction = Vector3.UP
	bubbles.spread = 22.0
	bubbles.gravity = Vector3(0.0, 0.75, 0.0)
	bubbles.initial_velocity_min = 0.35
	bubbles.initial_velocity_max = 0.95
	bubbles.scale_amount_min = 0.45
	bubbles.scale_amount_max = 1.0
	bubbles.position = Vector3(0.0, 1.0, 0.0)
	var bubble_mesh := SphereMesh.new()
	bubble_mesh.radius = 0.025
	bubble_mesh.height = 0.05
	var bubble_material := StandardMaterial3D.new()
	bubble_material.albedo_color = Color(0.58, 0.86, 0.91, 0.48)
	bubble_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bubble_mesh.material = bubble_material
	bubbles.mesh = bubble_mesh
	add_child(bubbles)
	_underwater_bubbles = bubbles


func _build_water_feedback_audio() -> void:
	var entry_audio := AudioStreamPlayer3D.new()
	entry_audio.name = "WaterEntrySplash"
	entry_audio.stream = preload("res://terres_infinies/water_ambience.gd").make_splash(21001, 0.34)
	entry_audio.volume_db = -7.0
	entry_audio.max_distance = 24.0
	entry_audio.unit_size = 5.0
	add_child(entry_audio)

	var dive_audio := AudioStreamPlayer3D.new()
	dive_audio.name = "WaterDiveSound"
	dive_audio.stream = preload("res://terres_infinies/water_ambience.gd").make_splash(21002, 0.15, 0.62)
	dive_audio.volume_db = -10.0
	dive_audio.max_distance = 20.0
	dive_audio.unit_size = 4.0
	add_child(dive_audio)


func _physics_process(delta: float) -> void:
	var previous_state := state
	_time += delta
	var water_sample: Dictionary = {}
	if world_ref != null and world_ref.has_method("get_water_sample"):
		water_sample = world_ref.get_water_sample(global_position)
	var in_water := bool(water_sample.get("in_water", false))
	_water_surface_height = float(water_sample.get("surface_height", WATER_LEVEL))
	_water_depth_limit = float(water_sample.get("depth_limit", -2.55))
	var sampled_current: Variant = water_sample.get("current", Vector3.ZERO)
	_water_current = sampled_current if sampled_current is Vector3 else Vector3.ZERO
	var underwater_now := bool(water_sample.get("underwater", false))
	if _underwater_overlay != null:
		_underwater_overlay.visible = underwater_now
	if _underwater_bubbles != null:
		_underwater_bubbles.emitting = underwater_now
	var near_cliff := false
	if world_ref != null and world_ref.has_method("is_near_cliff"):
		near_cliff = world_ref.is_near_cliff(global_position)
	var move_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var local_dir := Vector3(move_input.x, 0.0, move_input.y)
	var direction := local_dir.rotated(Vector3.UP, camera_yaw)
	direction.y = 0.0
	direction = direction.normalized()
	var running := Input.is_action_pressed("run")

	if in_water and state != MoveState.CLIMBING:
		if Input.is_action_pressed("dive"):
			state = MoveState.DIVING
		else:
			state = MoveState.SWIMMING
	elif state == MoveState.SWIMMING or state == MoveState.DIVING:
		state = MoveState.AIRBORNE

	if (state == MoveState.SWIMMING or state == MoveState.DIVING) and previous_state != MoveState.SWIMMING and previous_state != MoveState.DIVING:
		var entry_audio := get_node_or_null("WaterEntrySplash") as AudioStreamPlayer3D
		if entry_audio != null:
			entry_audio.play()
	elif state == MoveState.DIVING and previous_state == MoveState.SWIMMING:
		var dive_audio := get_node_or_null("WaterDiveSound") as AudioStreamPlayer3D
		if dive_audio != null:
			dive_audio.play()

	if near_cliff and Input.is_action_pressed("climb"):
		state = MoveState.CLIMBING
	elif state == MoveState.CLIMBING and not Input.is_action_pressed("climb"):
		state = MoveState.AIRBORNE

	match state:
		MoveState.GROUNDED:
			_ground_move(direction, running, delta)
			if not is_on_floor():
				state = MoveState.AIRBORNE
		MoveState.AIRBORNE:
			_air_move(direction, delta)
			if in_water:
				state = MoveState.SWIMMING
			elif velocity.y < -13.0:
				state = MoveState.FREEFALL
			elif is_on_floor():
				state = MoveState.GROUNDED
		MoveState.FREEFALL:
			_freefall_move(direction, delta)
			if in_water:
				state = MoveState.SWIMMING
			elif is_on_floor():
				state = MoveState.GROUNDED
		MoveState.CLIMBING:
			_climb_move(direction, delta)
		MoveState.SWIMMING, MoveState.DIVING:
			_swim_move(direction, delta, state == MoveState.DIVING)

	_animate_avatar(direction)
	move_and_slide()
	if is_on_floor() and state == MoveState.AIRBORNE:
		state = MoveState.GROUNDED
	_update_camera(delta)

func _ground_move(direction: Vector3, running: bool, delta: float) -> void:
	var speed := RUN_SPEED if running else WALK_SPEED
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, 24.0 * delta)
	velocity.z = move_toward(velocity.z, target.z, 24.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		# A short crouch/anticipation pulse precedes the takeoff impulse.
		_visual.scale.y = 0.91
		velocity.y = JUMP_IMPULSE
		state = MoveState.AIRBORNE
	else:
		velocity.y = -0.2

func _air_move(direction: Vector3, delta: float) -> void:
	velocity.x = move_toward(velocity.x, direction.x * 5.0, 5.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * 5.0, 5.0 * delta)
	velocity.y -= GRAVITY * delta
	if Input.is_action_pressed("jump") and velocity.y > 0.0:
		velocity.y += 5.0 * delta

func _freefall_move(direction: Vector3, delta: float) -> void:
	# Spread body posture, aerodynamic drag and steerable lateral movement.
	velocity.x = move_toward(velocity.x, direction.x * 6.0 + wind.x, 3.8 * delta)
	velocity.z = move_toward(velocity.z, direction.z * 6.0 + wind.z, 3.8 * delta)
	velocity.y = maxf(velocity.y - GRAVITY * 0.72 * delta, -18.0)
	_visual.rotation.z = lerpf(_visual.rotation.z, -direction.x * 0.42 + sin(_time * 2.1) * 0.035, 4.0 * delta)
	_visual.rotation.x = lerpf(_visual.rotation.x, -0.24 - direction.z * 0.12, 3.0 * delta)

func _climb_move(direction: Vector3, delta: float) -> void:
	velocity = Vector3.ZERO
	var vertical := Input.get_action_strength("move_up") - Input.get_action_strength("move_down")
	velocity.y = vertical * 3.1
	velocity.x = direction.x * 1.1
	if Input.is_action_just_pressed("jump"):
		velocity.y = 6.0
		velocity.z = 3.0
		state = MoveState.AIRBORNE
	global_position.x = move_toward(global_position.x, -13.85, 5.0 * delta)

func _swim_move(direction: Vector3, delta: float, diving: bool) -> void:
	var target_speed := 3.5
	var current_velocity := Vector3(_water_current.x, 0.0, _water_current.z)
	var target_horizontal := direction * target_speed + current_velocity
	velocity.x = move_toward(velocity.x, target_horizontal.x, 7.0 * delta)
	velocity.z = move_toward(velocity.z, target_horizontal.z, 7.0 * delta)

	if diving:
		# Clamp the body to the sampled seabed/lakebed limit. Without positional
		# clamping, the next physics tick reapplies downward speed and produces
		# the visible lift/drop oscillation at the bottom.
		if global_position.y <= _water_depth_limit + 0.04 and not Input.is_action_pressed("jump"):
			global_position.y = _water_depth_limit + 0.04
			velocity.y = 0.0
		else:
			velocity.y = move_toward(velocity.y, -3.2, 4.5 * delta)
		if Input.is_action_pressed("jump"):
			velocity.y = move_toward(velocity.y, 1.8, 6.0 * delta)
			if global_position.y < _water_depth_limit + 0.04:
				global_position.y = _water_depth_limit + 0.04
	else:
		var surface_target := _water_surface_height - 0.85
		var buoyancy := (surface_target - global_position.y) * 7.0 - velocity.y * 2.4
		velocity.y = clampf(velocity.y + buoyancy * delta, -1.8, 2.0)
		if Input.is_action_pressed("jump"):
			velocity.y = maxf(velocity.y, 1.5)
		if global_position.y < _water_depth_limit:
			global_position.y = _water_depth_limit

	_visual.rotation.x = lerpf(_visual.rotation.x, -0.38 if diving else 0.0, 4.0 * delta)

func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	shape_node.shape = capsule
	shape_node.position.y = 0.9
	add_child(shape_node)

func _build_avatar() -> void:
	_visual = Node3D.new()
	_visual.name = "TemporaryExplorerAvatar"
	add_child(_visual)
	_body_mesh = _part("Torso", Vector3(0.0, 1.15, 0.0), Vector3(0.48, 0.72, 0.28), Color(0.20, 0.32, 0.29))
	_part("Head", Vector3(0.0, 1.78, 0.0), Vector3(0.34, 0.38, 0.34), Color(0.48, 0.31, 0.20))
	_left_arm = _part("Left arm", Vector3(-0.36, 1.17, 0.0), Vector3(0.16, 0.62, 0.17), Color(0.45, 0.30, 0.20))
	_right_arm = _part("Right arm", Vector3(0.36, 1.17, 0.0), Vector3(0.16, 0.62, 0.17), Color(0.45, 0.30, 0.20))
	_left_leg = _part("Left leg", Vector3(-0.15, 0.48, 0.0), Vector3(0.19, 0.65, 0.20), Color(0.17, 0.21, 0.23))
	_right_leg = _part("Right leg", Vector3(0.15, 0.48, 0.0), Vector3(0.19, 0.65, 0.20), Color(0.17, 0.21, 0.23))

func _part(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := CapsuleMesh.new()
	mesh.radius = minf(size.x, size.z) * 0.5
	mesh.height = size.y
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	node.material_override = mat
	_visual.add_child(node)
	return node

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.position = Vector3(0, 1.45, 0)
	add_child(_camera_pivot)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 1.0, 6.8)
	_camera.current = true
	_camera.fov = 70.0
	_camera_pivot.add_child(_camera)
	_camera.look_at(global_position + Vector3(0, 1.3, 0), Vector3.UP)

func _update_camera(delta: float) -> void:
	_camera_pivot.position = Vector3(0, 1.35, 0)
	_camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0)
	_camera.position = _camera.position.lerp(Vector3(0, 0.7, 6.8), 5.0 * delta)
	_camera.look_at(_camera_pivot.global_position + Vector3(0, 0.15, 0), Vector3.UP)

func _animate_avatar(direction: Vector3) -> void:
	var moving := Vector2(velocity.x, velocity.z).length() > 0.6
	var swing := sin(_time * 9.0) * 0.48 if moving and is_on_floor() else 0.0
	_left_arm.rotation.x = swing
	_right_arm.rotation.x = -swing
	_left_leg.rotation.x = -swing
	_right_leg.rotation.x = swing

	if state == MoveState.SWIMMING:
		var swim_cycle := _time * 7.2
		_left_arm.rotation.x = sin(swim_cycle) * 0.62
		_right_arm.rotation.x = sin(swim_cycle + PI) * 0.62
		_left_leg.rotation.x = sin(swim_cycle + PI * 0.5) * 0.28
		_right_leg.rotation.x = sin(swim_cycle - PI * 0.5) * 0.28
		_left_arm.rotation.z = 0.18
		_right_arm.rotation.z = -0.18
	elif state == MoveState.DIVING:
		var dive_cycle := sin(_time * 5.2) * 0.09
		_left_arm.rotation.x = -0.34 + dive_cycle
		_right_arm.rotation.x = -0.34 - dive_cycle
		_left_leg.rotation.x = sin(_time * 5.2 + PI) * 0.16
		_right_leg.rotation.x = sin(_time * 5.2) * 0.16
		_left_arm.rotation.z = 0.34
		_right_arm.rotation.z = -0.34
	elif state == MoveState.CLIMBING:
		var climb_cycle := sin(_time * 5.5) * 0.52
		_left_arm.rotation.x = climb_cycle
		_right_arm.rotation.x = -climb_cycle
		_left_leg.rotation.x = -climb_cycle * 0.7
		_right_leg.rotation.x = climb_cycle * 0.7
		_left_arm.rotation.z = 0.08
		_right_arm.rotation.z = -0.08
	elif state == MoveState.FREEFALL:
		_left_arm.rotation.z = 0.95
		_right_arm.rotation.z = -0.95
	else:
		_left_arm.rotation.z = lerpf(_left_arm.rotation.z, 0.08, 5.0 * get_physics_process_delta_time())
		_right_arm.rotation.z = lerpf(_right_arm.rotation.z, -0.08, 5.0 * get_physics_process_delta_time())

	_visual.scale.y = lerpf(_visual.scale.y, 1.0, 8.0 * get_physics_process_delta_time())
	if Vector2(direction.x, direction.z).length() > 0.1 and state != MoveState.SWIMMING and state != MoveState.DIVING:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-direction.x, -direction.z), 8.0 * get_physics_process_delta_time())

func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var viewport_size := get_viewport().get_visible_rect().size
		if event.position.x > viewport_size.x * 0.48 and event.position.y < viewport_size.y * 0.70:
			camera_yaw -= event.relative.x * 0.004
			camera_pitch = clampf(camera_pitch - event.relative.y * 0.003, -0.85, 0.25)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_yaw -= event.relative.x * 0.004
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.003, -0.85, 0.25)

func _make_input_actions() -> void:
	var keys := {
		"move_up": KEY_W, "move_down": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
		"jump": KEY_SPACE, "run": KEY_SHIFT, "dive": KEY_CTRL, "climb": KEY_E
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = keys[action]
		InputMap.action_add_event(action, ev)
