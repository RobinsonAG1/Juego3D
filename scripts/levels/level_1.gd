extends Node3D
## Ensambla el Nivel 1 a partir de sus cuatro secciones.
##
## Cada sección conserva su propio marcador Entry/Exit. Este script encadena
## cada Entry con el Exit de la sección anterior, coloca la meta sobre el Exit
## final y elimina los entornos y luces duplicados.

const LEVEL_PATH: String = "res://levels/level_1.tscn"
const KILL_ZONE_MARGIN: float = 12.0
const KILL_ZONE_Y: float = -4.0

@onready var maze_1: Node3D = $Maze1
@onready var parkour_a: Node3D = $ParkourA
@onready var maze_2: Node3D = $Maze2
@onready var parkour_b: Node3D = $ParkourB
@onready var goal: LevelGoal = $Goal
@onready var kill_zone: KillZone = $KillZone


func _ready() -> void:
	# Las secciones se mueven aquí, pero el servidor de física tarda un paso en
	# enterarse: hasta entonces sus colisiones siguen en el origen, sobre el
	# jugador, y lo empujan 0,4 m. Se congela su física durante ese paso
	# (igual que en los Niveles 2 a 5).
	var player: Player = maze_1.get_node_or_null("Player") as Player
	if player != null:
		player.set_physics_process(false)

	_assemble_sections()
	_remove_duplicate_lighting()
	_remove_section_kill_zones()
	_place_kill_zone()
	_place_goal()

	GameManager.register_level(LEVEL_PATH)

	if player != null:
		GameManager.set_initial_checkpoint(player.global_transform)
		await get_tree().physics_frame
		if is_instance_valid(player):
			player.set_physics_process(true)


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


## Las KillZone locales se solapan al ensamblar; se sustituyen por una global.
func _remove_section_kill_zones() -> void:
	for section: Node3D in [maze_1, parkour_a, maze_2, parkour_b]:
		var local_zone: Node = section.get_node_or_null("KillZone")
		if local_zone != null:
			local_zone.queue_free()


## Coloca una única KillZone por debajo del foso recuperable (top −2 m).
func _place_kill_zone() -> void:
	var points: Array[Vector3] = [
		(maze_1.get_node("Entry") as Node3D).global_position,
		(maze_1.get_node("Exit") as Node3D).global_position,
		(parkour_a.get_node("Exit") as Node3D).global_position,
		(maze_2.get_node("Exit") as Node3D).global_position,
		(parkour_b.get_node("Exit") as Node3D).global_position,
	]

	var minimum: Vector3 = points[0]
	var maximum: Vector3 = points[0]
	for point: Vector3 in points:
		minimum.x = minf(minimum.x, point.x)
		minimum.z = minf(minimum.z, point.z)
		maximum.x = maxf(maximum.x, point.x)
		maximum.z = maxf(maximum.z, point.z)

	var center: Vector3 = (minimum + maximum) * 0.5
	kill_zone.global_position = Vector3(center.x, KILL_ZONE_Y, center.z)
	kill_zone.size = Vector3(
		maximum.x - minimum.x + KILL_ZONE_MARGIN * 2.0,
		2.0,
		maximum.z - minimum.z + KILL_ZONE_MARGIN * 2.0
	)


## Coloca la meta a ras del Mirador, en el Exit de Parkour B.
func _place_goal() -> void:
	var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
	if exit_marker == null:
		push_error("Level1: no se encontró el Exit de ParkourB.")
		return

	goal.global_position = exit_marker.global_position - Vector3(0.0, 0.1, 0.0)
