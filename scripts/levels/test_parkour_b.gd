extends Node3D
## Escena auxiliar para probar parkour_b de forma aislada.
## Añade una repisa de entrada al oeste del Entry y coloca al Player en ella.

const LEVEL_PATH: String = "res://levels/test_parkour_b.tscn"

@onready var player: Player = $Player


func _ready() -> void:
	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
