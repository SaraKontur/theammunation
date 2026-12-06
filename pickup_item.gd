extends RigidBody3D

@export var is_loaded: bool = true
@export var skeleton: Skeleton3D # перетащи сюда Skeleton3D в Инспекторе
@export var slide_offset: Vector3 = Vector3(-0.05, 0, 0) # впиши сюда ось отката из шага 1

@onready var slide: MeshInstance3D = get_node_or_null("Slide")
@onready var bullet: MeshInstance3D = get_node_or_null("Bullet")

var holder_hand: Node3D = null
var slide_start_z: float
var slide_tween: Tween

var slide_bone_idx: int = -1
var bullet_bone_idx: int = -1
var slide_bone_start_pos: Vector3

func _ready():
	if skeleton:
		slide_bone_idx = skeleton.find_bone("joint_slide_02")
		bullet_bone_idx = skeleton.find_bone("joint_bullet_05")
		if slide_bone_idx != -1:
			slide_bone_start_pos = skeleton.get_bone_pose_position(slide_bone_idx)
		_update_bullet_visual()
	else:
		if slide:
			slide_start_z = slide.position.z
		if bullet:
			bullet.visible = is_loaded

	if not multiplayer.is_server():
		freeze = true

func _physics_process(_delta):
	if multiplayer.is_server() and holder_hand != null:
		global_transform = holder_hand.global_transform

func _update_bullet_visual():
	if skeleton and bullet_bone_idx != -1:
		var scale_val = Vector3.ONE if is_loaded else Vector3.ZERO
		skeleton.set_bone_pose_scale(bullet_bone_idx, scale_val)
	elif bullet:
		bullet.visible = is_loaded

@rpc("any_peer", "call_local", "reliable")
func pickup(player_path: NodePath):
	var player = get_node_or_null(player_path)
	if not player:
		return
	holder_hand = player.get_node("Head/Hand")
	freeze = true
	collision_layer = 0
	collision_mask = 0

@rpc("any_peer", "call_local", "reliable")
func drop(drop_pos: Vector3, throw_impulse: Vector3):
	holder_hand = null
	collision_layer = 1
	collision_mask = 1
	set_inspecting(false)
	if multiplayer.is_server():
		global_position = drop_pos
		freeze = false
		apply_central_impulse(throw_impulse)

@rpc("any_peer", "call_local", "reliable")
func set_inspecting(active: bool):
	if slide_tween:
		slide_tween.kill()
	slide_tween = create_tween()

	if skeleton and slide_bone_idx != -1:
		var target_pos = slide_bone_start_pos + slide_offset if active else slide_bone_start_pos
		var current_pos = skeleton.get_bone_pose_position(slide_bone_idx)
		slide_tween.tween_method(
			func(p: Vector3): skeleton.set_bone_pose_position(slide_bone_idx, p),
			current_pos, target_pos, 0.15
		)
	elif slide:
		var target_z = slide_start_z + 0.08 if active else slide_start_z
		slide_tween.tween_property(slide, "position:z", target_z, 0.15)

@rpc("any_peer", "call_local", "reliable")
func unload():
	if not is_loaded:
		return
	is_loaded = false
	_update_bullet_visual()
	print("Патрон выщелкнут! Пушка безопасна.")

@rpc("any_peer", "call_local", "reliable")
func shoot() -> bool:
	if not is_loaded:
		print("*Щёлк* — пусто! Надо было не разряжать...")
		return false

	is_loaded = false
	_update_bullet_visual()
	print("*БАХ!* Выстрел!")

	if slide_tween:
		slide_tween.kill()
	slide_tween = create_tween()

	if skeleton and slide_bone_idx != -1:
		var back_pos = slide_bone_start_pos + slide_offset
		slide_tween.tween_method(
			func(p: Vector3): skeleton.set_bone_pose_position(slide_bone_idx, p),
			slide_bone_start_pos, back_pos, 0.04
		)
		slide_tween.tween_method(
			func(p: Vector3): skeleton.set_bone_pose_position(slide_bone_idx, p),
			back_pos, slide_bone_start_pos, 0.08
		)
	elif slide:
		slide_tween.tween_property(slide, "position:z", slide_start_z + 0.08, 0.04)
		slide_tween.tween_property(slide, "position:z", slide_start_z, 0.08)
	return true
