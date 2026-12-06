extends CharacterBody3D

# Скорости и физика
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.5
@export var crouch_speed: float = 2.2
@export var jump_velocity: float = 4.8
@export var mouse_sensitivity: float = 0.0025

# Настройки «сочности» ходьбы
@export var headbob_freq: float = 2.4
@export var headbob_amp: float = 0.07
@export var strafe_tilt_deg: float = 2.5 # Наклон камеры при шаге вбок

@onready var camera: Camera3D = $Camera3D
@onready var col_shape: CollisionShape3D = $CollisionShape3D
@onready var raycast: RayCast3D = $Camera3D/RayCast3D
@onready var anim_player: AnimationPlayer = get_node_or_null("AnimationPlayer")

var stand_cam_y: float
var crouch_cam_y: float
var stand_height: float
var crouch_height: float

var bob_time: float = 0.0
var land_dip: float = 0.0
var was_on_floor: bool = true
var last_y_velocity: float = 0.0

# Сигареты
var cigarettes: int = 0
var is_smoking: bool = false

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	stand_cam_y = camera.position.y
	crouch_cam_y = stand_cam_y - 0.65

	if col_shape.shape is CapsuleShape3D:
		stand_height = col_shape.shape.height
		crouch_height = stand_height * 0.55

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -PI / 2.0, PI / 2.0)

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Подбор предметов (E) и курение (F)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			try_pickup()
		elif event.physical_keycode == KEY_F:
			if cigarettes > 0 and not is_smoking:
				smoke()

func try_pickup():
	if raycast and raycast.is_colliding():
		var obj = raycast.get_collider()
		if obj and obj.has_method("pickup"):
			cigarettes += obj.pickup()
			print("Подобрал пачку! Сигарет в кармане: ", cigarettes)

func smoke():
	is_smoking = true
	cigarettes -= 1
	print("Затяжка... Осталось сигарет: ", cigarettes)

	if anim_player and anim_player.has_animation("smoke"):
		anim_player.play("smoke")
		await anim_player.animation_finished
	else:
		await get_tree().create_timer(2.0).timeout

	is_smoking = false

func _physics_process(delta):
	var is_crouching = Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C)
	var is_sprinting = Input.is_physical_key_pressed(KEY_SHIFT) and not is_crouching

	# Гравитация
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Прыжок (из приседа не прыгаем, чтобы было реалистичнее)
	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor() and not is_crouching:
		velocity.y = jump_velocity

	# Ввод WASD
	var input_dir = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): input_dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S): input_dir.y += 1
	if Input.is_physical_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D): input_dir.x += 1
	input_dir = input_dir.normalized()

	var current_speed = walk_speed
	if is_crouching:
		current_speed = crouch_speed
	elif is_sprinting and input_dir.y < 0: # Бег только вперёд
		current_speed = sprint_speed

	# Плавный разгон и торможение (инерция)
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var accel = 10.0 if is_on_floor() else 2.5 # В воздухе управляемость слабее
	if direction:
		velocity.x = lerp(velocity.x, direction.x * current_speed, delta * accel)
		velocity.z = lerp(velocity.z, direction.z * current_speed, delta * accel)
	else:
		var friction = 12.0 if is_on_floor() else 1.0
		velocity.x = lerp(velocity.x, 0.0, delta * friction)
		velocity.z = lerp(velocity.z, 0.0, delta * friction)

	# Запоминаем скорость падения до касания земли
	if not is_on_floor():
		last_y_velocity = velocity.y

	move_and_slide()

	# Эффект проседания камеры при приземлении
	if is_on_floor() and not was_on_floor:
		land_dip = -clamp(abs(last_y_velocity) * 0.035, 0.04, 0.25)
	was_on_floor = is_on_floor()
	land_dip = lerp(land_dip, 0.0, delta * 10.0)

	# Плавный присед (капсула + камера)
	if col_shape.shape is CapsuleShape3D:
		var target_h = crouch_height if is_crouching else stand_height
		col_shape.shape.height = lerp(col_shape.shape.height, target_h, delta * 10.0)

	var base_cam_y = crouch_cam_y if is_crouching else stand_cam_y

	# Тряска камеры от шагов (Headbob)
	var horiz_speed = Vector2(velocity.x, velocity.z).length()
	var bob_y = 0.0
	var bob_x = 0.0
	if is_on_floor() and horiz_speed > 0.2:
		bob_time += delta * horiz_speed * headbob_freq
		var amp = headbob_amp * (0.5 if is_crouching else 1.0)
		bob_y = sin(bob_time) * amp
		bob_x = cos(bob_time * 0.5) * amp * 0.6

	camera.position.y = lerp(camera.position.y, base_cam_y + bob_y + land_dip, delta * 14.0)
	camera.position.x = lerp(camera.position.x, bob_x, delta * 14.0)

	# Наклон камеры при стрейфе (A / D)
	var target_tilt = -input_dir.x * deg_to_rad(strafe_tilt_deg)
	camera.rotation.z = lerp(camera.rotation.z, target_tilt, delta * 8.0)
