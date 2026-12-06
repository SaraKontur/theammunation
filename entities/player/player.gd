extends CharacterBody3D

@export var speed: float = 5.0
@export var mouse_sensitivity: float = 0.002

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D


@onready var raycast: RayCast3D = $Head/RayCast3D
@onready var hand: Marker3D = $Head/Hand

var held_item = null
var is_inspecting: bool = false
var hand_default_pos: Vector3
var hand_tween: Tween

func _enter_tree():
	# Имя узла игрока будет равно его сетевому ID (например, "1" у хоста)
	set_multiplayer_authority(str(name).to_int())

func _ready():
	if not is_multiplayer_authority():
		return
	camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hand_default_pos = hand.position

func _unhandled_input(event):
	if held_item != null:
		if event.is_action_pressed("inspect"):
			_toggle_inspect(true)
		elif event.is_action_released("inspect"):
			_toggle_inspect(false)
			
		if event.is_action_pressed("unload") and is_inspecting:
			if held_item.has_method("unload"):
				held_item.unload.rpc()
				
	if not is_multiplayer_authority():
		return
		
	if event.is_action_pressed("interact") and held_item == null:
		if raycast.is_colliding():
			var collider = raycast.get_collider()
			if collider.has_method("pickup"):
				held_item = collider
				held_item.pickup.rpc(get_path())

	if event.is_action_pressed("drop") and held_item != null:
		var throw_dir = -camera.global_transform.basis.z * 3.0
		held_item.drop.rpc(hand.global_position, throw_dir)
		held_item = null
		
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
		
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _physics_process(delta):
	if not is_multiplayer_authority():
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	# Настрой в Project Settings -> Input Map клавиши move_left, move_right, move_up, move_down (WASD)
	var input_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
	
func _toggle_inspect(active: bool):
	is_inspecting = active
	if held_item and held_item.has_method("set_inspecting"):
		held_item.set_inspecting.rpc(active)
		
	if hand_tween:
		hand_tween.kill()
	hand_tween = create_tween().set_parallel(true)
	
	var target_pos = Vector3(0.05, -0.1, -0.35) if active else hand_default_pos
	var target_rot = Vector3(0, deg_to_rad(35), deg_to_rad(-20)) if active else Vector3.ZERO
	
	hand_tween.tween_property(hand, "position", target_pos, 0.2)
	hand_tween.tween_property(hand, "rotation", target_rot, 0.2)
