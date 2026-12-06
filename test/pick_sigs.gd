extends StaticBody3D

@export var cigs_amount: int = 5

func pickup() -> int:
	queue_free() # пачка исчезает со скамейки
	return cigs_amount
