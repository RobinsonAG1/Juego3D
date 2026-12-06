extends Node3D
## Verificación de la Fase 8: checklist final del Nivel 2.
##
## Comprueba los criterios de aceptación, el encadenamiento Nivel 1 → Nivel 2,
## la meta (mensaje de Nivel 3), las caídas recuperables de Parkour A, el vacío
## real de Parkour B, el respawn en CP2/CP3 y la ausencia de restos de
## depuración en el nivel final.

const LEVEL_1_PATH: String = "res://levels/level_1.tscn"
const LEVEL_2_PATH: String = "res://levels/level_2.tscn"
const LEVEL_3_PATH: String = "res://levels/level_3.tscn"
const GAP_MIDPOINTS_B: Array[float] = [5.0, 10.0, 19.0, 26.0, 32.0, 37.0]

var _failures: int = 0
var _respawn_done: bool = false


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_acceptance_data()
	await _test_level_1()
	await _test_level_2()

	print("RESULTADO FASE 8: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# ----------------------------------------------------------------------------
# Datos y criterios de aceptación
# ----------------------------------------------------------------------------

func _test_acceptance_data() -> void:
	var packed_player: PackedScene = load("res://prefabs/player/player.tscn") as PackedScene
	var probe := packed_player.instantiate() as Player
	var jump_velocity: float = probe.jump_velocity
	var gravity: float = probe.gravity
	var run_speed: float = probe.run_speed
	probe.free()

	var air_time: float = (2.0 * jump_velocity) / gravity
	var max_height: float = (jump_velocity * jump_velocity) / (2.0 * gravity)
	var max_distance: float = run_speed * air_time

	_check_float("Datos: tiempo de salto", air_time, 0.6818, 0.0002)
	_check_float("Datos: altura máxima", max_height, 1.2784, 0.0002)
	_check_float("Datos: alcance en llano", max_distance, 4.0909, 0.0002)

	_check_jumps("Parkour A", Level2Data.parkour_a_jumps(), max_distance,
		jump_velocity, gravity, run_speed)
	_check_jumps("Parkour B", Level2Data.parkour_b_jumps(), max_distance,
		jump_velocity, gravity, run_speed)

	_check_moving_table("Parkour A", Level2Data.parkour_a_moving_platforms(), air_time)
	_check_moving_table("Parkour B", Level2Data.parkour_b_moving_platforms(), air_time)

	var rows_1: PackedStringArray = Level2Data.parse_map(Level2Data.MAZE_1_MAP)
	var rows_2: PackedStringArray = Level2Data.parse_map(Level2Data.MAZE_2_MAP)
	_check_int("Datos: filas Maze1", rows_1.size(), 11)
	_check_int("Datos: ancho Maze1", rows_1[0].length(), 17)
	_check_int("Datos: filas Maze2", rows_2.size(), 7)
	_check_int("Datos: ancho Maze2", rows_2[0].length(), 11)
	_check_int("Datos: celdas libres Maze1", Level2Data.free_cells(rows_1).size(), 80)
	_check_int("Datos: celdas libres Maze2", Level2Data.free_cells(rows_2).size(), 31)
	_check("Datos: camino Maze1", not Level2Data.solve_map(rows_1).is_empty())
	_check("Datos: camino Maze2", not Level2Data.solve_map(rows_2).is_empty())

	# El foso de Parkour A está 2,5 m por debajo de las plataformas: no se
	# puede salir de él saltando; solo por la rampa del inicio.
	_check("Datos: el foso exige rampa", absf(Level2Data.PIT_TOP_Y) > max_height)


func _check_jumps(label: String, jumps: Array[Dictionary],
		max_distance: float, jump_velocity: float, gravity: float,
		run_speed: float) -> void:
	var worst_gap: float = 0.0
	for data: Dictionary in jumps:
		var gap: float = float(data.get("gap", 0.0))
		var rise: float = float(data.get("rise", 0.0))
		worst_gap = maxf(worst_gap, gap)
		_check("%s: %s dentro del 49 %% del alcance (%.1f %%)" % [
			label, data.get("name", "?"), gap / max_distance * 100.0],
			gap / max_distance <= 0.49 + 0.0001)
		_check("%s: %s sin subida mayor de 0,6 m" % [label, data.get("name", "?")],
			rise <= 0.6 + 0.001, "rise=%.2f" % rise)
		_check("%s: %s alcanzable" % [label, data.get("name", "?")],
			gap <= _reach_for_rise(rise, jump_velocity, gravity, run_speed) + 0.001)
	_check_float("%s: peor hueco 2,0 m" % label, worst_gap, 2.0, 0.001)


func _check_moving_table(label: String, table: Array[Dictionary], air_time: float) -> void:
	for data: Dictionary in table:
		var platform_name: String = String(data.get("name", "?"))
		_check("%s: %s sin smooth" % [label, platform_name], not bool(data.get("smooth", true)))
		_check("%s: %s pausa ≥ tiempo de salto" % [label, platform_name],
			float(data.get("pause_time", 0.0)) >= air_time,
			"pause=%.2f" % float(data.get("pause_time", 0.0)))


func _reach_for_rise(rise: float, jump_velocity: float, gravity: float,
		run_speed: float) -> float:
	var discriminant: float = jump_velocity * jump_velocity - 2.0 * gravity * rise
	if discriminant < 0.0:
		return 0.0
	var landing_time: float = (jump_velocity + sqrt(discriminant)) / gravity
	return run_speed * landing_time


# ----------------------------------------------------------------------------
# Nivel 1 → Nivel 2
# ----------------------------------------------------------------------------

func _test_level_1() -> void:
	GameManager.current_level_path = ""
	GameManager.has_checkpoint = false

	var packed: PackedScene = load(LEVEL_1_PATH) as PackedScene
	_check("Nivel 1: escena carga", packed != null)
	if packed == null:
		return

	var level := packed.instantiate() as Node3D
	add_child(level)
	await _settle()

	for section_name: String in ["Maze1", "ParkourA", "Maze2", "ParkourB"]:
		_check("Nivel 1: sección %s" % section_name,
			level.get_node_or_null(section_name) != null)

	var goal := level.get_node_or_null("Goal") as LevelGoal
	_check("Nivel 1: meta", goal != null)
	if goal != null:
		_check("Nivel 1: meta apunta al Nivel 2", goal.next_level == LEVEL_2_PATH)
		_check("Nivel 1: el Nivel 2 existe", ResourceLoader.exists(goal.next_level))

	_check_int("Nivel 1: un único Player", _players_in(level).size(), 1)
	_check_int("Nivel 1: una única cámara", _cameras_in(level).size(), 1)

	level.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


# ----------------------------------------------------------------------------
# Nivel 2 completo
# ----------------------------------------------------------------------------

func _test_level_2() -> void:
	GameManager.current_level_path = ""
	GameManager.has_checkpoint = false

	var packed: PackedScene = load(LEVEL_2_PATH) as PackedScene
	_check("Nivel 2: escena carga", packed != null)
	if packed == null:
		return

	var level := packed.instantiate() as Node3D
	add_child(level)
	await _settle()

	for section_name: String in ["Maze1", "ParkourA", "Maze2", "ParkourB"]:
		_check("Nivel 2: sección %s" % section_name,
			level.get_node_or_null(section_name) != null)

	_check_int("Nivel 2: un único Player", _players_in(level).size(), 1)
	_check_int("Nivel 2: una única cámara", _cameras_in(level).size(), 1)
	_check("Nivel 2: sin restos de depuración",
		_find_name_containing(level, ["debug", "verify", "test"]) == "",
		_find_name_containing(level, ["debug", "verify", "test"]))

	var players: Array[Player] = _players_in(level)
	var player: Player = players[0] if not players.is_empty() else null
	_check("Nivel 2: Player utilizable", player != null)
	if player == null:
		level.queue_free()
		return

	_check_checkpoints(level)
	_check_kill_zones(level)
	_check_voids(level, player)
	await _test_pit_fall(level, player)
	await _test_respawn(level, player, "CP2", "ParkourB/Generated/CP2")
	await _test_respawn(level, player, "CP3", "ParkourB/Generated/CP3")
	await _test_goal(level, player)

	level.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _check_checkpoints(level: Node3D) -> void:
	var paths: Array[String] = [
		"ParkourA/Generated/CP1",
		"ParkourB/Generated/CP2",
		"ParkourB/Generated/CP3",
	]
	for path: String in paths:
		var checkpoint := level.get_node_or_null(path) as Level2Checkpoint
		_check("Checkpoints: %s" % path.get_file(), checkpoint != null)
		if checkpoint == null:
			continue
		_check("Checkpoints: %s con sonido" % checkpoint.name, checkpoint.activation_sound != null)
		_check("Checkpoints: %s con luz" % checkpoint.name,
			checkpoint.get_node_or_null("Light") != null)
		_check("Checkpoints: %s con partículas" % checkpoint.name,
			checkpoint.get_node_or_null("Burst") != null)
		_check("Checkpoints: %s con reproductor" % checkpoint.name,
			checkpoint.get_node_or_null("Sound") != null)


func _check_kill_zones(level: Node3D) -> void:
	var zones: Array[KillZone] = []
	for node: Node in level.find_children("*", "Area3D", true, false):
		var zone := node as KillZone
		if zone != null:
			zones.append(zone)
	_check_int("KillZones: total (global + seguridad A + local B)", zones.size(), 3)

	var global_zone := level.get_node_or_null("KillZone") as KillZone
	_check("KillZones: global", global_zone != null)
	if global_zone != null:
		_check_vector("KillZones: global posición", global_zone.global_position,
			Vector3(78.25, -30, 18))
		_check_vector("KillZones: global tamaño", global_zone.size, Vector3(196.5, 2, 76))

	var safety := level.get_node_or_null("ParkourA/SafetyKillZone") as KillZone
	_check("KillZones: seguridad de Parkour A", safety != null)
	if safety != null:
		_check_vector("KillZones: seguridad A posición", safety.global_position,
			Vector3(64, -15, 24))
		_check_vector("KillZones: seguridad A tamaño", safety.size, Vector3(50, 2, 20))

	var local := level.get_node_or_null("ParkourB/KillZone") as KillZone
	_check("KillZones: local de Parkour B", local != null)
	if local != null:
		_check_vector("KillZones: local B posición", local.global_position,
			Vector3(135.5, -6, 36))
		_check_vector("KillZones: local B tamaño", local.size, Vector3(80, 2, 40))


## El foso de A tiene suelo recuperable; los huecos de B son vacío real.
func _check_voids(level: Node3D, player: Player) -> void:
	var parkour_a := level.get_node("ParkourA") as Node3D
	var parkour_b := level.get_node("ParkourB") as Node3D

	var pit_hit: Dictionary = _ray_down(player, parkour_a.global_position + Vector3(4.75, 1, 0))
	_check("Vacío: el foso de A tiene suelo", not pit_hit.is_empty())
	if not pit_hit.is_empty():
		var pit_position: Vector3 = pit_hit["position"]
		_check_float("Vacío: foso de A a Y = −2,5", pit_position.y, Level2Data.PIT_TOP_Y, 0.05)

	for i: int in GAP_MIDPOINTS_B.size():
		var point: Vector3 = parkour_b.global_position \
			+ Vector3(GAP_MIDPOINTS_B[i], 1, 0)
		var hit: Dictionary = _ray_down(player, point)
		var detail: String = ""
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			detail = str(hit_position)
		_check("Vacío: hueco B%d sin suelo" % (i + 1), hit.is_empty(), detail)


## Caer al foso de Parkour A no debe respawnear: se puede volver por la rampa.
func _test_pit_fall(level: Node3D, player: Player) -> void:
	var cp1 := level.get_node("ParkourA/Generated/CP1") as Level2Checkpoint
	GameManager.set_checkpoint(cp1.global_transform)

	var parkour_a := level.get_node("ParkourA") as Node3D
	player.global_position = parkour_a.global_position + Vector3(13.25, 1.0, 0.0)
	player.velocity = Vector3.ZERO

	for i: int in 90:
		await get_tree().physics_frame

	_check("Foso A: el jugador queda en el foso",
		absf(player.global_position.y - (parkour_a.global_position.y + Level2Data.PIT_TOP_Y)) < 0.1,
		str(player.global_position))
	_check("Foso A: no hay respawn automático",
		player.global_position.distance_to(cp1.global_position) > 2.0,
		str(player.global_position))
	await _escape_pit(player, parkour_a.global_position, "Foso A")


## Camina en la dirección del mundo indicada usando la acción de movimiento que
## mejor se alinea con la cámara del Player. Devuelve true si se cumple done.
func _walk_toward(player: Player, world_dir: Vector3, done: Callable,
		max_seconds: float) -> bool:
	var basis: Basis = player.camera_pivot.global_transform.basis
	var options: Dictionary = {
		"move_forward": -basis.z,
		"move_back": basis.z,
		"move_right": basis.x,
		"move_left": -basis.x,
	}
	var best_action: String = ""
	var best_dot: float = -INF
	for action: String in options:
		var dir: Vector3 = options[action]
		dir.y = 0.0
		var dot: float = dir.normalized().dot(world_dir.normalized())
		if dot > best_dot:
			best_dot = dot
			best_action = action
	Input.action_press(best_action)
	var ok: bool = false
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if done.call():
			ok = true
			break
	Input.action_release(best_action)
	for i: int in 15:
		await get_tree().physics_frame
	return ok


## Desde el foso de Parkour A: hacia el este hasta pasar el pie de la rampa,
## al sur hasta su carril, subida hacia el oeste y vuelta al pad.
## origin es la posición global de la sección.
func _escape_pit(player: Player, origin: Vector3, label: String) -> void:
	var local := func() -> Vector3: return player.global_position - origin
	var east: bool = await _walk_toward(player, Vector3.RIGHT,
		func() -> bool: return local.call().x >= 10.4, 4.0)
	_check("%s: camina por el foso hasta el pie de la rampa" % label, east,
		str(local.call()))
	var south: bool = await _walk_toward(player, Vector3.BACK,
		func() -> bool: return local.call().z >= 3.5, 3.0)
	_check("%s: se coloca frente a la rampa" % label, south, str(local.call()))
	var west: bool = await _walk_toward(player, Vector3.LEFT,
		func() -> bool: return local.call().x <= 2.5, 5.0)
	_check("%s: sube la rampa hasta la repisa" % label, west, str(local.call()))
	_check("%s: queda sobre la repisa a Y = 0" % label,
		absf(local.call().y) < 0.1 and player.is_on_floor(), str(local.call()))
	var north: bool = await _walk_toward(player, Vector3.FORWARD,
		func() -> bool: return local.call().z <= 0.5, 3.0)
	_check("%s: vuelve al pad inicial" % label,
		north and absf(local.call().y) < 0.1, str(local.call()))


func _test_respawn(level: Node3D, player: Player, label: String,
		checkpoint_path: String) -> void:
	var checkpoint := level.get_node(checkpoint_path) as Level2Checkpoint
	var zone := level.get_node("ParkourB/KillZone") as KillZone
	_check("%s: checkpoint para respawn" % label, checkpoint != null)
	if checkpoint == null:
		return

	GameManager.set_checkpoint(checkpoint.global_transform)
	_respawn_done = false
	if not GameManager.respawn_finished.is_connected(_on_respawn_finished):
		GameManager.respawn_finished.connect(_on_respawn_finished)

	var started: int = Time.get_ticks_msec()
	player.global_position = zone.global_position
	player.velocity = Vector3.ZERO

	var frames: int = 0
	while not _respawn_done and frames < 600:
		await get_tree().process_frame
		frames += 1

	var elapsed: int = Time.get_ticks_msec() - started
	if GameManager.respawn_finished.is_connected(_on_respawn_finished):
		GameManager.respawn_finished.disconnect(_on_respawn_finished)

	_check("%s: respawn completado" % label, _respawn_done,
		"frames=%d" % frames)
	_check("%s: respawn en menos de 5 s" % label, elapsed < 5000,
		"%d ms" % elapsed)
	_check_vector("%s: posición de respawn" % label,
		player.global_position, checkpoint.global_position, 0.05)


func _test_goal(level: Node3D, player: Player) -> void:
	var goal := level.get_node_or_null("ParkourB/Generated/Meta") as Level2Goal
	_check("Meta: nodo", goal != null)
	if goal == null:
		return

	_check("Meta: siguiente nivel", goal.next_level == LEVEL_3_PATH)
	_check("Meta: mensaje", goal.message == "Nivel 3 próximamente")
	# Desde la Fase 7 del Nivel 3 la escena existe: la meta la carga.
	_check("Meta: el Nivel 3 existe", ResourceLoader.exists(LEVEL_3_PATH))

	# Entrar en el portal dispara el sonido, espera 0,4 s y cambia de escena.
	var loaded: Node = await _expect_scene_change(func() -> void:
		player.global_position = goal.global_position + Vector3(0, 0.1, 0)
		player.velocity = Vector3.ZERO, LEVEL_3_PATH)
	_check("Meta: carga el Nivel 3", loaded != null)
	_check("Meta: el GameManager registra el Nivel 3",
		GameManager.current_level_path == LEVEL_3_PATH, GameManager.current_level_path)
	if loaded != null:
		var level_3_player := loaded.get_node_or_null("Player") as Player
		_check("Meta: el Nivel 3 arranca con su Player en la S",
			level_3_player != null and level_3_player.global_position.distance_to(Vector3(0, 0, 0)) < 0.2,
			str(level_3_player.global_position) if level_3_player != null else "")
	await _discard_loaded_scene(loaded)


# ----------------------------------------------------------------------------
# Auxiliares
# ----------------------------------------------------------------------------

func _on_respawn_finished() -> void:
	_respawn_done = true


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _players_in(root: Node) -> Array[Player]:
	var result: Array[Player] = []
	for node: Node in root.find_children("*", "CharacterBody3D", true, false):
		var player := node as Player
		if player != null and player.is_in_group("player"):
			result.append(player)
	return result


func _cameras_in(root: Node) -> Array[Camera3D]:
	var result: Array[Camera3D] = []
	for node: Node in root.find_children("*", "Camera3D", true, false):
		var camera := node as Camera3D
		if camera != null:
			result.append(camera)
	return result


func _find_name_containing(root: Node, needles: Array[String]) -> String:
	for node: Node in root.find_children("*", "", true, false):
		var node_name: String = String(node.name).to_lower()
		for needle: String in needles:
			if node_name.contains(needle):
				return str(node.get_path())
	return ""


func _ray_down(player: Player, from: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		from, from + Vector3(0.0, -40.0, 0.0), 1)
	return player.get_world_3d().direct_space_state.intersect_ray(query)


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


func _check_float(label: String, actual: float, expected: float,
		tolerance: float = 0.01) -> void:
	_check("%s (%.4f, esperado %.4f)" % [label, actual, expected],
		absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3,
		tolerance: float = 0.01) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected],
		actual.distance_to(expected) <= tolerance, str(actual))


## Con el Nivel 3 creado, la meta cambia de escena. Para que la prueba
## sobreviva, se pone un nodo vacío como escena actual: change_scene_to_file
## libera ese nodo en lugar de la prueba. Devuelve la escena cargada (o null).
func _expect_scene_change(trigger: Callable, expected_path: String) -> Node:
	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder
	trigger.call()
	var loaded: Node = null
	for i: int in 240:
		await get_tree().process_frame
		var current: Node = get_tree().current_scene
		if current != null and current != placeholder and current.scene_file_path == expected_path:
			loaded = current
			break
	for i: int in 5:
		await get_tree().physics_frame
	return loaded


## Libera la escena cargada por la meta y devuelve el control a la prueba.
func _discard_loaded_scene(loaded: Node) -> void:
	if loaded != null and is_instance_valid(loaded):
		loaded.queue_free()
	var placeholder: Node = get_tree().root.get_node_or_null("PlaceholderScene")
	if placeholder != null:
		placeholder.queue_free()
	get_tree().current_scene = self
	await get_tree().process_frame
	await get_tree().process_frame
