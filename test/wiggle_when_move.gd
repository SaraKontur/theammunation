extends Node3D

@export var aim_offset: Vector3 = Vector3(-0.2, 0.06, 0.1)
@export var aim_rotation: Vector3 = Vector3(0.0, 12.0, 0.0) # Поворот в градусах (Y = +12 влево)
@export var normal_fov: float = 75.0
@export var aim_fov: float = 55.0

var bob_time = 0.0
var default_pos: Vector3
var default_rot: Vector3
var fire_timer = 0.0
var flash_timer = 0.0

const FIRE_RATE = 0.1

@onready var camera = $".."
@onready var raycast = $"../RayCast3D"
@onready var flash = $OmniLight3D
@onready var shoot_sound = $AudioStreamPlayer

func _ready():
	default_pos = position
	default_rot = rotation
	flash.visible = false

func _process(delta):
	if fire_timer > 0:
		fire_timer -= delta
	if flash_timer > 0:
		flash_timer -= delta
		if flash_timer <= 0:
			flash.visible = false

	var is_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and fire_timer <= 0:
		shoot(is_aiming)

	var target_fov = aim_fov if is_aiming else normal_fov
	camera.fov = lerp(camera.fov, target_fov, delta * 10.0)

	var target_pos = default_pos + aim_offset if is_aiming else default_pos
	var target_rot = default_rot
	if is_aiming:
		target_rot += Vector3(
			deg_to_rad(aim_rotation.x),
			deg_to_rad(aim_rotation.y),
			deg_to_rad(aim_rotation.z)
		)

	var is_moving = (
		Input.is_physical_key_pressed(KEY_W) or
		Input.is_physical_key_pressed(KEY_S) or
		Input.is_physical_key_pressed(KEY_A) or
		Input.is_physical_key_pressed(KEY_D)
	)

	if is_moving:
		var bob_mult = 0.2 if is_aiming else 1.0
		bob_time += delta * 10.0
		target_pos.y += sin(bob_time) * 0.025 * bob_mult
		target_pos.x += cos(bob_time * 0.5) * 0.015 * bob_mult

	position = position.lerp(target_pos, delta * 12.0)
	rotation = rotation.lerp(target_rot, delta * 12.0)

func shoot(is_aiming: bool):
	fire_timer = FIRE_RATE

	flash.visible = true
	flash.rotation.z = randf() * TAU
	flash_timer = 0.04

	if shoot_sound.stream:
		shoot_sound.pitch_scale = randf_range(0.9, 1.1)
		shoot_sound.play()

	var recoil_mult = 0.5 if is_aiming else 1.0
	position.z += 0.08 * recoil_mult
	rotation.x += 0.05 * recoil_mult

	if raycast.is_colliding():
		var hit_pos = raycast.get_collision_point()
		var hit_normal = raycast.get_collision_normal()
		spawn_bullet_hole(hit_pos, hit_normal)

func spawn_bullet_hole(pos: Vector3, normal: Vector3):
	var hole = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.08, 0.08, 0.01)
	hole.mesh = mesh

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.05, 0.05)
	hole.material_override = mat

	get_tree().current_scene.add_child(hole)
	hole.global_position = pos + normal * 0.01

	var up = Vector3.UP
	if abs(normal.y) > 0.99:
		up = Vector3.RIGHT
	hole.look_at(pos + normal, up)

	get_tree().create_timer(10.0).timeout.connect(hole.queue_free)
