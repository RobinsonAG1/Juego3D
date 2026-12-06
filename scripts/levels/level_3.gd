extends Node3D
## Ensambla y arranca el Nivel 3 completo — Las Minas de Cuarzo.
##
## Igual que level_2.gd: encadena las cuatro secciones por Entry/Exit con el
## desfase de media casilla, deja un único entorno de cueva y una sola luna,
## coloca al Player en el SpawnPoint del Laberinto 1 y crea la KillZone de
## seguridad bajo todo el recorrido. Además le añade el farol al Player (no se
## toca player.tscn).

const LEVEL_PATH: String = "res://levels/level_3.tscn"
const LANTERN_SCENE: PackedScene = preload("res://prefabs/world/lantern.tscn")
const KILL_ZONE_Y: float = -30.0
const KILL_ZONE_MARGIN: float = 20.0
const SECTIONS: Array[String] = ["Maze1", "ParkourA", "Maze2", "ParkourB"]

@onready var assembler: LevelAssembler = $Assembler
@onready var player: Player = $Player
@onready var kill_zone: KillZone = $KillZone


func _ready() -> void:
	# Las secciones generan sus colisiones en _ready y el servidor de física
	# tarda un paso en sincronizarlas: el Player se congela hasta entonces para
	# que el primer move_and_slide no lo empuje contra muros fantasma.
	player.set_physics_process(false)
	if player.get_node_or_null("Lantern") == null:
		player.add_child(LANTERN_SCENE.instantiate())

	# El Assembler ya se ejecuta al entrar en el árbol; repetirlo es seguro.
	assembler.assemble()
	_remove_duplicate_lighting()
	await get_tree().physics_frame

	_place_player_at_spawn()
	_place_global_kill_zone()

	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)

	player.set_physics_process(true)


## Solo se conservan el entorno y la luna propios de level_3.tscn.
func _remove_duplicate_lighting() -> void:
	for section_name: String in SECTIONS:
		var section := get_node_or_null(section_name) as Node3D
		if section == null:
			continue
		for node_name: String in ["WorldEnvironment", "Sun"]:
			var node: Node = section.get_node_or_null(node_name)
			if node != null:
				node.queue_free()


## Usa el SpawnPoint generado por el Laberinto 1 y la orientación de su Entry.
func _place_player_at_spawn() -> void:
	var spawn := get_node_or_null("Maze1/Maze/Generated/SpawnPoint") as Node3D
	if spawn == null:
		push_warning("Level3: no se encontró el SpawnPoint generado.")
		return

	player.global_position = spawn.global_position
	player.velocity = Vector3.ZERO

	var entry := get_node_or_null("Maze1/Entry") as Node3D
	if entry != null:
		player.global_rotation.y = entry.global_rotation.y


## Coloca una única KillZone de seguridad bajo todo el recorrido, calculada
## desde los marcadores Entry/Exit de las secciones ya ensambladas.
func _place_global_kill_zone() -> void:
	var points: Array[Vector3] = []
	for section_name: String in SECTIONS:
		var section := get_node_or_null(section_name) as Node3D
		if section == null:
			continue
		for marker_name: String in ["Entry", "Exit"]:
			var marker := section.get_node_or_null(marker_name) as Node3D
			if marker != null:
				points.append(marker.global_position)

	if points.is_empty():
		push_warning("Level3: no hay marcadores para calcular la KillZone global.")
		return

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
