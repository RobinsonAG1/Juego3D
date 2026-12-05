extends Node3D
## Ensambla el Nivel 1 a partir de sus cuatro secciones.
##
## Cada sección conserva su propio marcador Entry/Exit. Este script encadena
## cada Entry con el Exit de la sección anterior, coloca la meta sobre el Exit
## final y elimina los entornos y luces duplicados.

const LEVEL_PATH: String = "res://levels/level_1.tscn"

@onready var maze_1: Node3D = $Maze1
@onready var parkour_a: Node3D = $ParkourA
@onready var maze_2: Node3D = $Maze2
@onready var parkour_b: Node3D = $ParkourB
@onready var goal: LevelGoal = $Goal


func _ready() -> void:
	_assemble_sections()
	_remove_duplicate_lighting()
	_place_goal()

	GameManager.register_level(LEVEL_PATH)

	var player: Player = maze_1.get_node_or_null("Player") as Player
	if player != null:
		GameManager.set_initial_checkpoint(player.global_transform)


## Encadena Laberinto 1 → Parkour A → Laberinto 2 → Parkour B.
func _assemble_sections() -> void:
	_align_to_previous_exit(parkour_a, maze_1.get_node("Exit"))
	_align_to_previous_exit(maze_2, parkour_a.get_node("Exit"))
	_align_to_previous_exit(parkour_b, maze_2.get_node("Exit"))


## Mueve la sección para que su Entry coincida con el Exit anterior.
func _align_to_previous_exit(section: Node3D, previous_exit: Node) -> void:
	var exit_marker: Node3D = previous_exit as Node3D
	var entry_marker: Node3D = section.get_node_or_null("Entry") as Node3D
	if exit_marker == null or entry_marker == null:
		push_error("Level1: falta un marcador Entry/Exit para alinear %s." % section.name)
		return

	section.global_position += exit_marker.global_position - entry_marker.global_position


## Solo se conserva el entorno y el sol del Laberinto 1.
func _remove_duplicate_lighting() -> void:
	for section: Node3D in [parkour_a, maze_2, parkour_b]:
		for node_name: String in ["WorldEnvironment", "Sun"]:
			var node: Node = section.get_node_or_null(node_name)
			if node != null:
				node.queue_free()


## Coloca la meta a ras del Mirador, en el Exit de Parkour B.
func _place_goal() -> void:
	var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
	if exit_marker == null:
		push_error("Level1: no se encontró el Exit de ParkourB.")
		return

	goal.global_position = exit_marker.global_position - Vector3(0.0, 0.1, 0.0)
