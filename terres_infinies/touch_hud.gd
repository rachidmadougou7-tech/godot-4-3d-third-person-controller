extends CanvasLayer

var player_ref: CharacterBody3D
var status_label: Label

func _ready() -> void:
	_build_hud()

func _process(_delta: float) -> void:
	if player_ref == null or status_label == null:
		return
	var state_names := ["EXPLORATION", "SAUT / AIR", "CHUTE LIBRE", "ESCALADE", "NAGE", "PLONGÉE"]
	status_label.text = "TERRES INFINIES 3D  •  " + state_names[player_ref.state] + "\nWASD / joystick tactile  •  Glisser à droite pour orienter la caméra"

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	status_label = Label.new()
	status_label.position = Vector2(22, 18)
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.88))
	status_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.10, 0.08, 0.9))
	status_label.add_theme_constant_override("shadow_offset_x", 2)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(status_label)
	var hint := Label.new()
	hint.text = "LAC • FORÊT • RUINES • FALAISE"
	hint.position = Vector2(22, 62)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.78, 0.88, 0.79))
	root.add_child(hint)
	_add_hold_button(root, "↑", Vector2(92, -188), "move_up")
	_add_hold_button(root, "↓", Vector2(92, -82), "move_down")
	_add_hold_button(root, "←", Vector2(38, -135), "move_left")
	_add_hold_button(root, "→", Vector2(146, -135), "move_right")
	_add_hold_button(root, "SAUT", Vector2(-190, -170), "jump")
	_add_hold_button(root, "PLONGER", Vector2(-190, -112), "dive")
	_add_hold_button(root, "GRIMPER", Vector2(-190, -54), "climb")
	_add_hold_button(root, "COURIR", Vector2(-190, -228), "run")

func _add_hold_button(parent: Control, label_text: String, offset: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(52, 48) if label_text.length() == 1 else Vector2(104, 44)
	button.anchor_left = 1.0 if offset.x < 0 else 0.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.position = offset
	button.add_theme_font_size_override("font_size", 12)
	button.modulate = Color(0.85, 0.94, 0.88, 0.86)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)
