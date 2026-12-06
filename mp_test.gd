extends Node3D

@export var player_scene: PackedScene # перетащи сюда player.tscn в Инспекторе
var peer = ENetMultiplayerPeer.new()

func _ready():
	$CanvasLayer/HostButton.pressed.connect(_on_host_pressed)
	$CanvasLayer/JoinButton.pressed.connect(_on_join_pressed)

func _on_host_pressed():
	peer.create_server(9999)
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_add_player)
	_add_player() # спавним самого хоста
	$CanvasLayer.hide()

func _on_join_pressed():
	peer.create_client("127.0.0.1", 9999)
	multiplayer.multiplayer_peer = peer
	$CanvasLayer.hide()

func _add_player(id = 1):
	var player = player_scene.instantiate()
	player.name = str(id)
	add_child(player)
