extends RigidBody3D

@export var is_loaded: bool = true # потом будем задавать рандомно от поставщика

@onready var slide: MeshInstance3D = $Slide
@onready var bullet: MeshInstance3D = $Bullet

var holder_hand: Node3D = null
var slide_start_z: float
var slide_tween: Tween

func _ready():
	slide_start_z = slide.position.z
	bullet.visible = is_loaded
	if not multiplayer.is_server():
		freeze = true

func _physics_process(_delta):
	if multiplayer.is_server() and holder_hand != null:
		global_transform = holder_hand.global_transform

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
	set_inspecting(false) # закрываем затвор, если бросили во время осмотра
	if multiplayer.is_server():
		global_position = drop_pos
		freeze = false
		apply_central_impulse(throw_impulse)

@rpc("any_peer", "call_local", "reliable")
func set_inspecting(active: bool):
	if slide_tween:
		slide_tween.kill()
	slide_tween = create_tween()
	# Оттягиваем затвор назад на 8 см (если едет не туда, поменяй + на -)
	var target_z = slide_start_z + 0.08 if active else slide_start_z
	slide_tween.tween_property(slide, "position:z", target_z, 0.15)

@rpc("any_peer", "call_local", "reliable")
func unload():
	if not is_loaded:
		return
	is_loaded = false
	bullet.visible = false
	print("Патрон выщелкнут! Пушка безопасна.")
