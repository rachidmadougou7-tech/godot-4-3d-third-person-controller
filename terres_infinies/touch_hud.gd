extends CanvasLayer

var player_ref
var status_label: Label
var _joystick: TerresInfiniesVirtualJoystick

class TerresInfiniesVirtualJoystick extends Control:
	signal vector_changed(value: Vector2)
	var _active := false
	var _value := Vector2.ZERO
	var _finger := -1
	const RADIUS := 66.0

	func _ready() -> void:
		custom_minimum_size = Vector2(164.0, 164.0)
		mouse_filter = Control.MOUSE_FILTER_STOP
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and _finger == -1:
				_finger = event.index
				_active = true
				_update_value(event.position)
				accept_event()
			elif not event.pressed and event.index == _finger:
				_reset()
				accept_event()
		elif event is InputEventScreenDrag and event.index == _finger:
			_update_value(event.position)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_active = event.pressed
			if _active:
				_update_value(event.position)
			else:
				_reset()
			accept_event()
		elif event is InputEventMouseMotion and _active:
			_update_value(event.position)
			accept_event()

	func _update_value(position: Vector2) -> void:
		var center := size * 0.5
		var offset := position - center
		_value = offset.limit_length(RADIUS) / RADIUS
		vector_changed.emit(_value)
		queue_redraw()

	func _reset() -> void:
		_active = false
		_finger = -1
		_value = Vector2.ZERO
		vector_changed.emit(_value)
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		draw_circle(center, RADIUS + 8.0, Color(0.02, 0.07, 0.08, 0.42))
		draw_arc(center, RADIUS, 0.0, TAU, 48, Color(0.72, 0.88, 0.82, 0.72), 2.0)
		draw_circle(center + _value * RADIUS, 30.0, Color(0.30, 0.72, 0.63, 0.78))
		draw_arc(center + _value * RADIUS, 30.0, 0.0, TAU, 32, Color(0.90, 1.0, 0.94, 0.9), 2.0)

func _ready() -> void:
	_build_hud()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _joystick != null:
			_joystick.call("_reset")
		for action in ["move_left", "move_right", "move_up", "move_down", "jump", "run", "dive", "climb"]:
			Input.action_release(action)

func _process(_delta: float) -> void:
	if player_ref == null or status_label == null:
		return
	var state_names := ["EXPLORATION", "SAUT / AIR", "CHUTE LIBRE", "ESCALADE", "NAGE", "PLONGÉE"]
	status_label.text = "TERRES INFINIES 3D  •  " + state_names[player_ref.state]

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	status_label = Label.new()
	status_label.position = Vector2(18, 16)
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color(0.92, 0.97, 0.91))
	status_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.08, 0.07, 0.95))
	status_label.add_theme_constant_override("shadow_offset_x", 2)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(status_label)

	var region_hint := Label.new()
	region_hint.text = "EXPLORATION  •  FORÊT / LAC / RUINES"
	region_hint.position = Vector2(18, 43)
	region_hint.add_theme_font_size_override("font_size", 10)
	region_hint.add_theme_color_override("font_color", Color(0.72, 0.86, 0.78))
	root.add_child(region_hint)

	_joystick = TerresInfiniesVirtualJoystick.new()
	_joystick.anchor_left = 0.0
	_joystick.anchor_top = 1.0
	_joystick.anchor_right = 0.0
	_joystick.anchor_bottom = 1.0
	_joystick.position = Vector2(24.0, -188.0)
	_joystick.size = Vector2(164.0, 164.0)
	_joystick.vector_changed.connect(_on_joystick_changed)
	root.add_child(_joystick)

	_add_action_button(root, "SAUT", Vector2(-112, -188), "jump", Vector2(76, 58))
	_add_action_button(root, "SPRINT", Vector2(-198, -126), "run", Vector2(76, 48))
	_add_action_button(root, "PLONGÉE", Vector2(-112, -118), "dive", Vector2(76, 48))
	_add_action_button(root, "GRIMPER", Vector2(-198, -66), "climb", Vector2(76, 48))

func _on_joystick_changed(value: Vector2) -> void:
	_set_action_strength("move_left", maxf(0.0, -value.x))
	_set_action_strength("move_right", maxf(0.0, value.x))
	_set_action_strength("move_up", maxf(0.0, -value.y))
	_set_action_strength("move_down", maxf(0.0, value.y))

func _set_action_strength(action: String, strength: float) -> void:
	if strength <= 0.04:
		if Input.is_action_pressed(action):
			Input.action_release(action)
	else:
		Input.action_press(action, strength)

func _add_action_button(parent: Control, label_text: String, offset: Vector2, action: String, button_size: Vector2) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = button_size
	button.size = button_size
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.position = offset
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_color_override("font_color", Color(0.94, 1.0, 0.96))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.05, 0.17, 0.17, 0.78)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.12, 0.42, 0.35, 0.94)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.08, 0.28, 0.25, 0.88)))
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.50, 0.82, 0.72, 0.78)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 5.0
	style.content_margin_right = 5.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style
