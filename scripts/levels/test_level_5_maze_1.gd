extends Node3D
## Escena auxiliar para probar el Laberinto 1 del Nivel 5 de forma aislada.
## Coloca al Player en la S y registra el inicio como checkpoint. Sin farol:
## el eclipse es oscuro, pero las guías y el remate dorado iluminan el camino.
##
## El laberinto genera sus colisiones en _ready y el servidor de física tarda un
## paso en sincronizarlas: el Player se congela hasta ese paso para que el
## primer move_and_slide no lo empuje contra muros fantasma.

const LEVEL_PATH: String = "res://levels/level_5/tests/test_maze_1.tscn"

@onready var player: Player = $Player


func _ready() -> void:
	player.set_physics_process(false)

	await get_tree().physics_frame

	var spawn := get_node_or_null("Maze1/Maze/Generated/SpawnPoint") as Node3D
	if spawn != null:
		player.global_position = spawn.global_position
	player.velocity = Vector3.ZERO

	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
	player.set_physics_process(true)
