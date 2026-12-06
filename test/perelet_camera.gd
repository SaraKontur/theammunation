extends Node3D

@onready var camera: Camera3D = $Camera3D
@onready var settings_cam_pos: Camera3D = $SettingsCamPos
@onready var main_menu = $MainMenu # проверь, чтобы имя узла совпадало с твоим в дереве

var start_transform: Transform3D
var active_tween: Tween

func _ready():
	# Запоминаем, где камера стояла изначально (на Сергее Николаевиче)
	start_transform = camera.global_transform
	
	main_menu.settings_opened.connect(func(): _move_camera(settings_cam_pos.global_transform))
	main_menu.settings_closed.connect(func(): _move_camera(start_transform))

func _move_camera(target: Transform3D):
	if active_tween:
		active_tween.kill()
		
	camera.is_moving = true
	active_tween = create_tween()
	active_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	active_tween.tween_property(camera, "global_transform", target, 1.2)
	active_tween.finished.connect(func():
		camera.target_rot = camera.rotation_degrees
		camera.is_moving = false
	)
