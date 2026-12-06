extends Camera3D

@onready var target_rot: Vector3 = rotation_degrees
var is_moving: bool = false

func _process(delta):
	if is_moving:
		return
	var mouse_pos = get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)
	rotation_degrees.y = lerp(rotation_degrees.y, target_rot.y - mouse_pos.x * 5.0, delta * 3.0)
	rotation_degrees.x = lerp(rotation_degrees.x, target_rot.x - mouse_pos.y * 5.0, delta * 3.0)
