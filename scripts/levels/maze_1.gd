extends Node3D
## Ensamblado del Laberinto 1 ("El Patio de Piedra").
##
## El generador crea el suelo, los muros y los marcadores a partir del mapa
## ASCII. Este script coloca al jugador en el SpawnPoint generado y registra el
## inicio como checkpoint por defecto.

const LEVEL_PATH: String = "res://levels/maze_1.tscn"

@onready var maze: MazeGenerator = $Maze
@onready var player: Player = $Player


func _ready() -> void:
	GameManager.register_level(LEVEL_PATH)
	_place_player_at_spawn()
	GameManager.set_initial_checkpoint(player.global_transform)


## Usa el SpawnPoint que genera el laberinto para no duplicar coordenadas.
func _place_player_at_spawn() -> void:
	var spawn: Node3D = maze.get_node_or_null("Generated/SpawnPoint") as Node3D
	if spawn == null:
		push_warning("Maze1: no se encontró el SpawnPoint generado; se usa la posición del Player.")
		return

	# Solo se mueve la posición: la orientación inicial está definida en la escena.
	player.global_position = spawn.global_position
