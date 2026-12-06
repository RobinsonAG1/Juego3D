extends Node3D
## Verificación de la Fase 7: ensamblado completo del Nivel 2.
## Comprueba el encadenado por marcadores, la continuidad del suelo, el Player,
## la iluminación única, las KillZone y la meta final.

const SCENE_PATH: String = "res://levels/level_2.tscn"
const OFFSET: Vector3 = Vector3(1.5, 0.0, 0.0)
const SECTION_NAMES: Array[String] = ["Maze1", "ParkourA", "Maze2", "ParkourB"]

var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	await _test_level()

	print("RESULTADO FASE 7: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _test_level() -> void:
	GameManager.current_level_path = ""
	GameManager.has_checkpoint = false

	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	_check("Nivel: escena carga", packed != null)
	if packed == null:
		return

	var level := packed.instantiate() as Node3D
	add_child(level)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame

	var maze_1 := level.get_node_or_null("Maze1") as Node3D
	var parkour_a := level.get_node_or_null("ParkourA") as Node3D
	var maze_2 := level.get_node_or_null("Maze2") as Node3D
	var parkour_b := level.get_node_or_null("ParkourB") as Node3D
	_check("Nivel: Maze1", maze_1 != null)
	_check("Nivel: ParkourA", parkour_a != null)
	_check("Nivel: Maze2", maze_2 != null)
	_check("Nivel: ParkourB", parkour_b != null)
	if maze_1 == null or parkour_a == null or maze_2 == null or parkour_b == null:
		return

	var assembler := level.get_node_or_null("Assembler") as LevelAssembler
	_check("Nivel: Assembler", assembler != null)
	if assembler != null:
		_check_int("Nivel: secciones del ensamblador", assembler.sections.size(), 4)
		_check_vector("Nivel: desfase del ensamblador", assembler.offset, OFFSET)

	_check_vector("Ensamblado: Maze1", maze_1.position, Vector3.ZERO)
	_check_vector("Ensamblado: ParkourA", parkour_a.position, Vector3(46.5, 0, 24))
	_check_vector("Ensamblado: Maze2", maze_2.position, Vector3(86, 0, 24))
	_check_vector("Ensamblado: ParkourB", parkour_b.position, Vector3(114.5, 0, 36))

	_check_chain("Maze1 → ParkourA", maze_1, parkour_a)
	_check_chain("ParkourA → Maze2", parkour_a, maze_2)
	_check_chain("Maze2 → ParkourB", maze_2, parkour_b)

	_check_continuity(level, maze_1, parkour_a, maze_2, parkour_b)

	if assembler != null:
		var before: Array[Vector3] = [parkour_a.position, maze_2.position, parkour_b.position]
		_check("Ensamblado: reensamblar devuelve true", assembler.assemble())
		_check_vector("Ensamblado: ParkourA idempotente", parkour_a.position, before[0])
		_check_vector("Ensamblado: Maze2 idempotente", maze_2.position, before[1])
		_check_vector("Ensamblado: ParkourB idempotente", parkour_b.position, before[2])

	await _check_player(level, maze_1)
	_check_lighting(level)
	_check_kill_zones(level, parkour_a, parkour_b)
	_check_checkpoints(level)

	var goal := level.get_node_or_null("ParkourB/Generated/Meta") as Level2Goal
	_check("Nivel: meta de Parkour B", goal != null)
	if goal != null:
		_check_vector("Nivel: meta posición", goal.global_position,
			Vector3(154.5, 0.5, 36))

	await get_tree().process_frame
	level.queue_free()
	await get_tree().process_frame


func _check_chain(label: String, previous: Node3D, next: Node3D) -> void:
	var exit_marker := previous.get_node_or_null("Exit") as Node3D
	var entry := next.get_node_or_null("Entry") as Node3D
	_check("%s: marcadores" % label, exit_marker != null and entry != null)
	if exit_marker == null or entry == null:
		return
	_check_vector("%s: Entry = Exit + desfase" % label,
		entry.global_position, exit_marker.global_position + OFFSET)


## Comprueba que el suelo/pasarela y la siguiente plataforma se tocan en X.
func _check_continuity(level: Node3D, maze_1: Node3D, parkour_a: Node3D,
		maze_2: Node3D, parkour_b: Node3D) -> void:
	var maze_1_floor := maze_1.get_node_or_null("Maze/Generated/Floor") as StaticBody3D
	var pad := parkour_a.get_node_or_null("Generated/Pad") as LevelPlatform
	var pasarela := parkour_a.get_node_or_null("Generated/Pasarela") as LevelPlatform
	var maze_2_floor := maze_2.get_node_or_null("Maze/Generated/Floor") as StaticBody3D
	var cp2_platform := parkour_b.get_node_or_null("Generated/PlataformaCP2") as LevelPlatform

	_check("Continuidad: suelo Maze1", maze_1_floor != null)
	_check("Continuidad: pad ParkourA", pad != null)
	_check("Continuidad: pasarela ParkourA", pasarela != null)
	_check("Continuidad: suelo Maze2", maze_2_floor != null)
	_check("Continuidad: plataforma CP2", cp2_platform != null)
	if maze_1_floor == null or pad == null or pasarela == null or maze_2_floor == null:
		return
	if cp2_platform == null:
		return

	var maze_1_edges: Vector2 = _box_x_edges(maze_1_floor)
	var pad_edges: Vector2 = _box_x_edges(pad)
	var pasarela_edges: Vector2 = _box_x_edges(pasarela)
	var maze_2_edges: Vector2 = _box_x_edges(maze_2_floor)
	var cp2_edges: Vector2 = _box_x_edges(cp2_platform)

	_check_float("Continuidad: Maze1 → Pad", pad_edges.x, maze_1_edges.y)
	_check_float("Continuidad: Pasarela → Maze2", maze_2_edges.x, pasarela_edges.y)
	_check_float("Continuidad: Maze2 → CP2", cp2_edges.x, maze_2_edges.y)

	_check_float("Continuidad: superficie Maze1", _box_top_y(maze_1_floor), 0.0)
	_check_float("Continuidad: superficie Pad", pad.global_position.y + pad.size.y * 0.5, 0.0)
	_check_float("Continuidad: superficie Pasarela",
		pasarela.global_position.y + pasarela.size.y * 0.5, 0.0)
	_check_float("Continuidad: superficie Maze2", _box_top_y(maze_2_floor), 0.0)
	_check_float("Continuidad: superficie CP2",
		cp2_platform.global_position.y + cp2_platform.size.y * 0.5, 0.0)


func _check_player(level: Node3D, maze_1: Node3D) -> void:
	var player := level.get_node_or_null("Player") as Player
	var spawn := maze_1.get_node_or_null("Maze/Generated/SpawnPoint") as Node3D
	_check("Player: nodo", player != null)
	_check("Player: SpawnPoint generado", spawn != null)
	if player == null or spawn == null:
		return

	_check_float("Player: X del SpawnPoint", player.global_position.x, spawn.global_position.x, 0.02)
	_check_float("Player: Z del SpawnPoint", player.global_position.z, spawn.global_position.z, 0.02)
	_check("Player: sobre el SpawnPoint", player.global_position.y >= -0.1, str(player.global_position))
	_check_float("Player: mira al este", player.global_rotation.y, -PI / 2.0, 0.01)

	_check("GameManager: nivel registrado", GameManager.current_level_path == SCENE_PATH)
	_check("GameManager: checkpoint inicial", GameManager.has_checkpoint)
	_check_vector("GameManager: checkpoint en el SpawnPoint",
		GameManager.checkpoint_transform.origin, spawn.global_position)

	for i: int in 30:
		await get_tree().physics_frame

	_check("Player: no cae al empezar", player.global_position.y > -0.2, str(player.global_position))
	_check("Player: sigue en el laberinto", player.global_position.y < 0.4, str(player.global_position))


func _check_lighting(level: Node3D) -> void:
	var environments := level.find_children("*", "WorldEnvironment", true, false)
	var suns := level.find_children("*", "DirectionalLight3D", true, false)
	_check_int("Luces: WorldEnvironment único", environments.size(), 1)
	_check_int("Luces: Sol único", suns.size(), 1)

	var world_environment := level.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check("Luces: entorno raíz", world_environment != null)
	if world_environment != null and world_environment.environment != null:
		_check("Luces: niebla activa", world_environment.environment.fog_enabled)
		_check("Luces: densidad de niebla", world_environment.environment.fog_density > 0.0)

	var sun := level.get_node_or_null("Sun") as DirectionalLight3D
	_check("Luces: sol raíz", sun != null)
	if sun != null:
		_check("Luces: sol cálido", sun.light_color.r > sun.light_color.b,
			str(sun.light_color))
		_check("Luces: sombras", sun.shadow_enabled)

	for section_name: String in SECTION_NAMES:
		var section := level.get_node_or_null(section_name) as Node3D
		if section == null:
			continue
		_check("Luces: %s sin entorno duplicado" % section_name,
			section.get_node_or_null("WorldEnvironment") == null)
		_check("Luces: %s sin sol duplicado" % section_name,
			section.get_node_or_null("Sun") == null)


func _check_kill_zones(level: Node3D, parkour_a: Node3D, parkour_b: Node3D) -> void:
	var global_zone := level.get_node_or_null("KillZone") as KillZone
	_check("KillZone: global", global_zone != null)
	if global_zone != null:
		_check_vector("KillZone: global posición", global_zone.position, Vector3(78.25, -30, 18))
		_check_vector("KillZone: global tamaño", global_zone.size, Vector3(196.5, 2, 76))
		_check_int("KillZone: global capa", global_zone.collision_layer, 4)
		_check_int("KillZone: global máscara", global_zone.collision_mask, 2)

	var safety := parkour_a.get_node_or_null("SafetyKillZone") as KillZone
	_check("KillZone: seguridad de Parkour A", safety != null)
	if safety != null:
		_check_vector("KillZone: seguridad local", safety.position, Vector3(17.5, -15, 0))

	var local := parkour_b.get_node_or_null("KillZone") as KillZone
	_check("KillZone: local de Parkour B", local != null)
	if local != null:
		_check_vector("KillZone: local de Parkour B posición", local.position, Vector3(21, -6, 0))
		_check_vector("KillZone: local de Parkour B tamaño", local.size, Vector3(80, 2, 40))


func _check_checkpoints(level: Node3D) -> void:
	var cp2 := level.get_node_or_null("ParkourB/Generated/CP2") as Level2Checkpoint
	var cp3 := level.get_node_or_null("ParkourB/Generated/CP3") as Level2Checkpoint
	_check("Checkpoints: CP2", cp2 != null)
	_check("Checkpoints: CP3", cp3 != null)
	if cp2 != null:
		_check_vector("Checkpoints: CP2 posición", cp2.global_position, Vector3(116.5, 0, 36))
	if cp3 != null:
		_check_vector("Checkpoints: CP3 posición", cp3.global_position, Vector3(137, 0, 36))


func _box_x_edges(body: StaticBody3D) -> Vector2:
	var collision := body.get_node_or_null("Collision") as CollisionShape3D
	var box: BoxShape3D = null
	if collision != null:
		box = collision.shape as BoxShape3D
	if box == null:
		return Vector2(body.global_position.x, body.global_position.x)
	var half: float = box.size.x * 0.5
	return Vector2(body.global_position.x - half, body.global_position.x + half)


func _box_top_y(body: StaticBody3D) -> float:
	var collision := body.get_node_or_null("Collision") as CollisionShape3D
	var box: BoxShape3D = null
	if collision != null:
		box = collision.shape as BoxShape3D
	if box == null:
		return body.global_position.y
	return body.global_position.y + box.size.y * 0.5


func _check(label: String, condition: bool, detail: String = "") -> void:
	if not condition:
		_failures += 1
	print("%s: %s%s" % [
		label,
		"OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail,
	])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float = 0.01) -> void:
	_check("%s (%.4f, esperado %.4f)" % [label, actual, expected],
		absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3,
		tolerance: float = 0.01) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected],
		actual.distance_to(expected) <= tolerance, str(actual))
