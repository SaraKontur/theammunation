extends Control

signal settings_opened
signal settings_closed

@export_file("*.tscn") var game_scene_path: String

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$SettingsMenu.visible = false
	
	$VBoxContainer/PlayButton.pressed.connect(_on_play_pressed)
	$VBoxContainer/SettingsButton.pressed.connect(_on_settings_pressed)
	$VBoxContainer/QuitButton.pressed.connect(_on_quit_pressed)
	$SettingsMenu/BackButton.pressed.connect(_on_back_pressed)

func _on_play_pressed():
	get_tree().change_scene_to_file("res://test/scenes/1st scene.tscn")

func _on_settings_pressed():
	$VBoxContainer.visible = false
	$SettingsMenu.visible = true
	settings_opened.emit()

func _on_back_pressed():
	$SettingsMenu.visible = false
	$VBoxContainer.visible = true
	settings_closed.emit()

func _on_quit_pressed():
	get_tree().quit()
