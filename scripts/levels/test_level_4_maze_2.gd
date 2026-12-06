extends Node3D
## Escena auxiliar para probar el Laberinto 2 del Nivel 4 de forma aislada.
## Coloca al Player en la casilla abierta de entrada (marcador Entry) y
## registra el inicio como checkpoint. De día no hace falta farol.
##
## Igual que en el Laberinto 1, el Player se congela un paso de física para que
## el primer move_and_slide no choque con colisiones aún no sincronizadas.

const LEVEL_PATH: String = "res://levels/level_4/tests/test_maze_2.tscn"

@onready var player: Player = $Player


func _ready() -> void:
	player.set_physics_process(false)

	await get_tree().physics_frame

	var entry := get_node_or_null("Maze2/Entry") as Node3D
	if entry != null:
		player.global_position = entry.global_position
	player.velocity = Vector3.ZERO

	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
	player.set_physics_process(true)
