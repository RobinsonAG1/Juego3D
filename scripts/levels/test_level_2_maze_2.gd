extends Node3D
## Escena auxiliar para probar el Laberinto 2 del Nivel 2 de forma aislada.
## Coloca al Player en la casilla abierta de entrada y registra el inicio.

const LEVEL_PATH: String = "res://levels/level_2/tests/test_maze_2.tscn"

@onready var player: Player = $Player


func _ready() -> void:
	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
