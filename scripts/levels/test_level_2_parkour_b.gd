extends Node3D
## Escena auxiliar para probar el Parkour B del Nivel 2 de forma aislada.
## Coloca al Player sobre CP2 y registra el nivel y el checkpoint inicial.

const LEVEL_PATH: String = "res://levels/level_2/tests/test_parkour_b.tscn"

@onready var player: Player = $Player


func _ready() -> void:
	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
