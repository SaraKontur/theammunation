extends Area3D

# Сидящий чувак (Артём)
@export var anim_player: AnimationPlayer
@export var laugh_sound: AudioStreamPlayer3D

# Сергей Николаевич
@export var sn_anim_player: AnimationPlayer

enum SNState { LYING, GETTING_UP, DRINKING, FALLING }
var sn_state = SNState.LYING
var player_inside := false

func _ready():
	# Подключаем сигналы зоны, если они ещё не подключены в редакторе
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	# Старт для сидящего
	if anim_player:
		anim_player.play("sit_idle")
		anim_player.animation_finished.connect(_on_anim_finished)

	# Старт для Сергея Николаевича (лежит на 0-м кадре)
	if sn_anim_player:
		sn_anim_player.animation_finished.connect(_on_sn_anim_finished)
		sn_anim_player.play("stand_up")
		sn_anim_player.seek(0.0, true)
		sn_anim_player.pause()

func _on_body_entered(body):
	if body is CharacterBody3D:
		player_inside = true
		
		# Сидящий начинает ржать
		if anim_player and anim_player.current_animation != "laugh":
			anim_player.play("laugh", 0.3)
			if laugh_sound:
				laugh_sound.play()
				
		# Сергей Николаевич встаёт
		if sn_anim_player and sn_state == SNState.LYING:
			sn_state = SNState.GETTING_UP
			sn_anim_player.play("stand_up", 0.2)

func _on_body_exited(body):
	if body is CharacterBody3D:
		player_inside = false
		
		# Если Сергей Николаевич уже стоит и пьёт — начинает падать
		if sn_anim_player and sn_state == SNState.DRINKING:
			sn_state = SNState.FALLING
			sn_anim_player.play("fall", 0.3)

func _on_anim_finished(anim_name):
	if anim_name == "laugh":
		if player_inside:
			anim_player.play("laugh", 0.2)
			if laugh_sound:
				laugh_sound.play()
		else:
			anim_player.play("sit_idle", 0.4)

func _on_sn_anim_finished(anim_name):
	if anim_name == "stand_up":
		if player_inside:
			sn_state = SNState.DRINKING
			sn_anim_player.play("drink", 0.3)
		else:
			sn_state = SNState.FALLING
			sn_anim_player.play("fall", 0.3)
			
	elif anim_name == "fall":
		if player_inside:
			sn_state = SNState.GETTING_UP
			sn_anim_player.play("stand_up", 0.3)
		else:
			sn_state = SNState.LYING
