extends Node3D

@export var center: Vector3 = Vector3.ZERO
@export var swim_radius: Vector2 = Vector2(2.0, 1.5)
@export var swim_speed: float = 0.6
@export var phase: float = 0.0

var _elapsed := 0.0
var _tail: Node3D

func _ready() -> void:
	_tail = get_node_or_null("Fish tail") as Node3D

func _process(delta: float) -> void:
	_elapsed += delta * swim_speed
	var angle := _elapsed + phase
	global_position = center + Vector3(
		cos(angle) * swim_radius.x,
		sin(angle * 2.0) * 0.08,
		sin(angle) * swim_radius.y
	)
	var direction := Vector3(-sin(angle), 0.0, cos(angle)).normalized()
	if direction.length_squared() > 0.001:
		look_at(global_position + direction, Vector3.UP)
	if _tail != null:
		_tail.rotation.y = sin(_elapsed * 8.5 + phase) * 0.38
