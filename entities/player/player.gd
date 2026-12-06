extends CharacterBody3D

@export var speed: float = 5.0
@export var mouse_sensitivity: float = 0.002

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var raycast: RayCast3D = $Head/RayCast3D
@onready var hand: Marker3D = $Head/Hand

enum HandState { CARRY, INSPECT, COMBAT }

var held_item = null
var hand_state: HandState = HandState.CARRY
var previous_hand_state: HandState = HandState.CARRY
var combat_unlocked: bool = true # для теста true; в игре изначально будет false до налёта
var hand_default_pos: Vector3
var hand_tween: Tween

func _enter_tree():
	set_multiplayer_authority(str(name).to_int())

func _ready():
	if not is_multiplayer_authority():
		return
	camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hand_default_pos = hand.position

func _unhandled_input(event):
	if not is_multiplayer_authority():
		return

	# Подбор предмета (E)
	if event.is_action_pressed("interact") and held_item == null:
		if raycast.is_colliding():
			var collider = raycast.get_collider()
			if collider.has_method("pickup"):
				held_item = collider
				held_item.pickup.rpc(get_path())
				_set_hand_state(HandState.CARRY)

	# Блок DROP — выброс предмета (G)
	if event.is_action_pressed("drop") and held_item != null:
		var throw_dir = -camera.global_transform.basis.z * 3.0
		_set_hand_state(HandState.CARRY)
		held_item.drop.rpc(hand.global_position, throw_dir)
		held_item = null

	# Действия с предметом в руках (Alt, R, Tab, ЛКМ)
	if held_item != null:
		if event.is_action_pressed("inspect"):
			previous_hand_state = hand_state
			_set_hand_state(HandState.INSPECT)
		elif event.is_action_released("inspect"):
			_set_hand_state(previous_hand_state)
			
		if event.is_action_pressed("unload") and hand_state == HandState.INSPECT:
			if held_item.has_method("unload"):
				held_item.unload.rpc()
				
		if event.is_action_pressed("toggle_combat") and combat_unlocked:
			if hand_state == HandState.COMBAT:
				_set_hand_state(HandState.CARRY)
			else:
				_set_hand_state(HandState.COMBAT)
				
		if event.is_action_pressed("shoot") and hand_state == HandState.COMBAT:
			if held_item.has_method("shoot"):
				if held_item.is_loaded:
					_apply_recoil()
				held_item.shoot.rpc()

	# Вращение камеры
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

	var input_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()

func _set_hand_state(new_state: HandState):
	hand_state = new_state
	
	if held_item and held_item.has_method("set_inspecting"):
		held_item.set_inspecting.rpc(hand_state == HandState.INSPECT)
		
	if hand_tween:
		hand_tween.kill()
	hand_tween = create_tween().set_parallel(true)
	
	var target_pos: Vector3
	var target_rot: Vector3
	
	match hand_state:
		HandState.CARRY:
			target_pos = hand_default_pos
			target_rot = Vector3(deg_to_rad(-25), deg_to_rad(25), 0)
		HandState.INSPECT:
			target_pos = Vector3(0.05, -0.1, -0.35)
			target_rot = Vector3(0, deg_to_rad(35), deg_to_rad(-20))
		HandState.COMBAT:
			target_pos = Vector3(0.22, -0.18, -0.5)
			target_rot = Vector3.ZERO
			
	hand_tween.tween_property(hand, "position", target_pos, 0.18)
	hand_tween.tween_property(hand, "rotation", target_rot, 0.18)

func _apply_recoil():
	var recoil_tween = create_tween()
	recoil_tween.tween_property(hand, "rotation:x", deg_to_rad(12), 0.04)
	recoil_tween.tween_property(hand, "rotation:x", 0.0, 0.12)
