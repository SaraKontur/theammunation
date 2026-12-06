extends Area3D

@export var buyer: Node3D # перетащи сюда TestBuyer в Инспекторе

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D):
	# Сделку и проверку всегда считает только хост (сервер)
	if not multiplayer.is_server():
		return
		
	# Проверяем, что на прилавок положили именно оружие
	if "is_loaded" in body:
		_process_sale(body)

func _process_sale(gun: Node3D):
	# Небольшая пауза — покупатель «крутит ствол в руках»
	await get_tree().create_timer(1.2).timeout
	
	# На случай, если игрок передумал и успел забрать пушку обратно
	if not is_instance_valid(gun) or not overlaps_body(gun):
		return
		
	if gun.is_loaded:
		_trigger_accident.rpc(gun.get_path())
	else:
		_trigger_success.rpc(gun.get_path())

@rpc("authority", "call_local", "reliable")
func _trigger_success(gun_path: NodePath):
	var gun = get_node_or_null(gun_path)
	if gun:
		gun.queue_free()
	print("Покупатель: «Отличный ствол, беру!» (+100$)")

@rpc("authority", "call_local", "reliable")
func _trigger_accident(gun_path: NodePath):
	print("Покупатель: «О, какой тяжёлый... *БАХ!*» — пизда копчённому")
	if buyer:
		# Комично роняем капсулу покупателя на спину
		var tween = create_tween()
		tween.tween_property(buyer, "rotation_degrees:x", -90.0, 0.25)
