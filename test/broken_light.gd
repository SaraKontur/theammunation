extends OmniLight3D

@export var min_wait: float = 0.04   # Самое быстрое моргание
@export var max_wait: float = 1.2    # Максимальная пауза, пока горит стабильно
@export var off_chance: float = 0.35 # Шанс, что лампочка погаснет или просядет

var base_energy: float
var timer: float = 0.0

func _ready():
	base_energy = light_energy

func _process(delta):
	timer -= delta
	if timer <= 0.0:
		if randf() < off_chance:
			# Либо гаснет наглухо, либо тускло мигает от просадки
			light_energy = 0.0 if randf() < 0.7 else base_energy * randf_range(0.1, 0.35)
			timer = randf_range(min_wait, min_wait * 4.0)
		else:
			# Горит нормально с лёгким дрожанием
			light_energy = base_energy * randf_range(0.9, 1.05)
			timer = randf_range(min_wait, max_wait)
