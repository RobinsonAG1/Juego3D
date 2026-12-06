extends Node3D
## Escena auxiliar para probar el Parkour A del Nivel 2 de forma aislada.
## El Player empieza en el centro del pad inicial.

const LEVEL_PATH: String = "res://levels/level_2/tests/test_parkour_a.tscn"

@onready var player: Player = $Player


func _ready() -> void:
	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
