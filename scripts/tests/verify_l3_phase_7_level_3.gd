extends Node3D
## Nivel 3 — Fase 7: verificación del nivel ensamblado (level_3.tscn).
##
## Comprueba el ensamblado (posiciones, uniones, entorno único, Player con
## farol, KillZone global, checkpoints) y juega el nivel completo con un Player
## real dirigido por acciones de entrada: Laberinto 1 (S → palanca → E),
## Parkour A, Laberinto 2, Parkour B y meta, que carga el Nivel 4.
##
## Ejecutar en headless (con --fixed-fps 60 va más rápido que el tiempo real):
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l3_phase_7.tscn --quit-after 40000

const LEVEL_PATH: String = "res://levels/level_3.tscn"
const LEVEL_4_PATH: String = "res://levels/level_4.tscn"
const SECTIONS: Array[String] = ["Maze1", "ParkourA", "Maze2", "ParkourB"]
const SECTION_ORIGINS: Dictionary = {
	"Maze1": Vector3(0, 0, 0),
	"ParkourA": Vector3(52.5, 0, 30),
	"Maze2": Vector3(98, 0, 30),
	"ParkourB": Vector3(132.5, 0, 48),
}
const TAKEOFF_MARGIN: float = 0.35
const DECELERATION: float = 28.0

var _failures: int = 0
var _checks: int = 0
var _respawns: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	var level := (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 3:
		await get_tree().physics_frame

	_test_assembly(level)
	await _test_start(level)
	_test_joins(level)
	await _test_playthrough(level)

	_release_all()
	level.queue_free()
	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 3 FASE 7: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Ensamblado
# ---------------------------------------------------------------------------

func _test_assembly(level: Node3D) -> void:
	for section_name: String in SECTIONS:
		var section := level.get_node_or_null(section_name) as Node3D
		_check("Sección %s presente" % section_name, section != null)
		if section != null:
			_check_vector("Sección %s en su origen" % section_name, section.global_position,
				SECTION_ORIGINS[section_name] as Vector3)
	for i: int in range(1, SECTIONS.size()):
		var previous_exit := level.get_node("%s/Exit" % SECTIONS[i - 1]) as Node3D
		var entry := level.get_node("%s/Entry" % SECTIONS[i]) as Node3D
		_check_vector("Entry de %s = Exit de %s + (1,5, 0, 0)" % [SECTIONS[i], SECTIONS[i - 1]],
			entry.global_position, previous_exit.global_position + Vector3(1.5, 0, 0))
	_check("Ensamblador idempotente", (level.get_node("Assembler") as LevelAssembler).assemble())
	_check_vector("Tras repetir el ensamblado, ParkourB no se mueve",
		(level.get_node("ParkourB") as Node3D).global_position, SECTION_ORIGINS["ParkourB"] as Vector3)

	var environments := level.find_children("*", "WorldEnvironment", true, false)
	_check_int("Un único WorldEnvironment", environments.size(), 1)
	_check_int("Una única luz direccional", level.find_children("*", "DirectionalLight3D", true, false).size(), 1)
	var env := level.get_node("WorldEnvironment") as WorldEnvironment
	_check("Entorno de cueva con niebla 0,02",
		env.environment.background_mode == Environment.BG_COLOR
		and env.environment.fog_enabled
		and is_equal_approx(env.environment.fog_density, 0.02))
	_check_int("Un único Player", level.find_children("*", "Player", true, false).size(), 1)
	_check_int("Una única cámara", level.find_children("*", "Camera3D", true, false).size(), 1)

	var expected_points: Dictionary = {
		"ParkourA/Generated/CP1": Vector3(85.5, 0, 30),
		"ParkourB/Generated/CP2": Vector3(134.5, 0, 48),
		"ParkourB/Generated/CP3": Vector3(160, 1, 48),
		"ParkourB/Generated/Meta": Vector3(187.5, 1, 48),
	}
	for path: String in expected_points:
		var node := level.get_node_or_null(path) as Node3D
		_check("%s presente" % path.get_file(), node != null)
		if node != null:
			_check_vector("%s en el mundo" % path.get_file(), node.global_position,
				expected_points[path] as Vector3)
	var goal := level.get_node("ParkourB/Generated/Meta") as Level2Goal
	_check("Meta: lleva al Nivel 4 con «Nivel 4 próximamente»",
		goal.next_level == "res://levels/level_4.tscn" and goal.message == "Nivel 4 próximamente")

	_check_int("Frágiles en el nivel (4 + 3)",
		level.find_children("*", "CrumblingPlatform", true, false).size(), 7)
	_check_int("Móviles en el nivel", level.find_children("*", "MovingPlatform", true, false).size(), 2)
	for maze_name: String in ["Maze1", "Maze2"]:
		var maze := level.get_node(maze_name) as Level3Maze
		_check("%s: palanca sin activar y rastrillo cerrado" % maze_name,
			maze.get_levers().size() == 1 and not maze.get_levers()[0].is_activated()
			and maze.get_gates().size() == 1 and not maze.get_gates()[0].is_open())

	var kill_zones := level.find_children("*", "KillZone", true, false)
	_check_int("KillZones: global, seguridad A y local B", kill_zones.size(), 3)
	var global_zone := level.get_node("KillZone") as KillZone
	_check_float("KillZone global a Y = -30", global_zone.global_position.y, -30.0)
	_check("KillZone global cubre todos los marcadores con margen",
		global_zone.global_position.x - global_zone.size.x * 0.5 <= -20.0 + 0.01
		and global_zone.global_position.x + global_zone.size.x * 0.5 >= 189.5 - 0.01
		and global_zone.global_position.z - global_zone.size.z * 0.5 <= -20.0 + 0.01
		and global_zone.global_position.z + global_zone.size.z * 0.5 >= 68.0 - 0.01)


func _test_start(level: Node3D) -> void:
	var player := level.get_node("Player") as Player
	for i: int in 30:
		await get_tree().physics_frame
	_check("Inicio: Player en el SpawnPoint sin deriva tras 30 pasos",
		player.global_position.distance_to(Vector3(0, 0, 0)) < 0.05, str(player.global_position))
	_check("Inicio: en el suelo", player.is_on_floor())
	_check("Inicio: con farol", player.get_node_or_null("Lantern") is OmniLight3D)
	_check("Inicio: nivel registrado", GameManager.current_level_path == LEVEL_PATH)
	_check("Inicio: checkpoint inicial en el spawn",
		GameManager.has_checkpoint and GameManager.checkpoint_transform.origin.distance_to(Vector3(0, 0.1, 0)) < 0.05)


## Las uniones entre secciones no tienen huecos ni escalones: hay suelo a Y = 0
## a ambos lados de cada borde y la cápsula del jugador cruza sin chocar.
func _test_joins(level: Node3D) -> void:
	var joins: Array = [
		["Laberinto 1 → Parkour A", Vector3(52.5, 0, 30), Vector3(51, 1.0, 30), Vector3(54.5, 1.0, 30)],
		["Parkour A → Laberinto 2", Vector3(93.5, 0, 30), Vector3(91, 1.0, 30), Vector3(98, 1.0, 30)],
		["Laberinto 2 → Parkour B", Vector3(132.5, 0, 48), Vector3(131, 1.0, 48), Vector3(134.5, 1.0, 48)],
	]
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	for join: Array in joins:
		var edge: Vector3 = join[1]
		for dx: float in [-0.2, 0.2]:
			var query := PhysicsRayQueryParameters3D.create(
				edge + Vector3(dx, 1.0, 0), edge + Vector3(dx, -1.0, 0), 1)
			var hit: Dictionary = space.intersect_ray(query)
			_check("Unión %s: suelo a Y = 0 en X %+.1f" % [String(join[0]), dx],
				not hit.is_empty() and absf((hit.position as Vector3).y) < 0.01)
		var shape_query := PhysicsShapeQueryParameters3D.new()
		shape_query.shape = capsule
		shape_query.collision_mask = 1
		shape_query.transform = Transform3D(Basis.IDENTITY, join[2] as Vector3)
		shape_query.motion = (join[3] as Vector3) - (join[2] as Vector3)
		var motion: PackedFloat32Array = space.cast_motion(shape_query)
		_check("Unión %s: la cápsula cruza sin chocar" % String(join[0]),
			motion.size() == 2 and motion[0] >= 1.0)


# ---------------------------------------------------------------------------
# Partida completa
# ---------------------------------------------------------------------------

func _test_playthrough(level: Node3D) -> void:
	var player := level.get_node("Player") as Player
	var start_frame: int = Engine.get_physics_frames()
	GameManager.respawn_started.connect(func() -> void: _respawns += 1)

	# Laberinto 1.
	var maze_1 := level.get_node("Maze1") as Level3Maze
	var ok: bool = await _walk_maze(player, maze_1, "Laberinto 1")
	_check("Laberinto 1: palanca activada por el jugador", maze_1.get_levers()[0].is_activated())
	_check("Laberinto 1: rastrillo abierto", maze_1.get_gates()[0].is_open())
	_check("Laberinto 1: llega a la E", ok, str(player.global_position))
	if not ok:
		return

	# Parkour A: sale de la E, corre y salta el puente de cuarzo.
	var a: Vector3 = SECTION_ORIGINS["ParkourA"]
	var pasarela := level.get_node("ParkourA/Generated/Pasarela") as Node3D
	var takeoffs_a: Array = []
	for edge: float in [4.0, 8.5, 13.0, 19.0, 24.0, 29.0]:
		takeoffs_a.append(a.x + edge - TAKEOFF_MARGIN)
	ok = await _run_jumps(player, takeoffs_a,
		func() -> bool: return _on_piece(player, pasarela) and player.global_position.x >= a.x + 37.0, 8.0)
	_check("Parkour A: cruza las 4 frágiles hasta la pasarela", ok, str(player.global_position))
	var cp1 := level.get_node("ParkourA/Generated/CP1") as Node3D
	_check("Parkour A: CP1 activado",
		GameManager.checkpoint_transform.origin.distance_to(cp1.global_position) < 0.6)
	if not ok:
		return

	# Entra en el Laberinto 2 hasta la S.
	var maze_2 := level.get_node("Maze2") as Level3Maze
	var s2: Vector3 = maze_2.to_global(maze_2.cell_to_local(Vector2i(1, 1)))
	ok = await _walk_until(player, Vector3.RIGHT,
		func() -> bool: return player.global_position.x >= s2.x - _stop_distance(player), 6.0)
	_check("Laberinto 2: entra por la casilla abierta hasta la S", ok
		and player.global_position.distance_to(s2) < 0.6, str(player.global_position))
	ok = await _walk_maze(player, maze_2, "Laberinto 2")
	_check("Laberinto 2: palanca activada por el jugador", maze_2.get_levers()[0].is_activated())
	_check("Laberinto 2: llega a la E", ok, str(player.global_position))
	if not ok:
		return

	_begin_scene_watch()
	ok = await _play_parkour_b(level, player)
	_check("Parkour B: llega a la meta", ok, str(player.global_position))
	var seconds: float = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second

	var loaded: Node = await _await_scene(LEVEL_4_PATH)
	_check("Meta: carga el Nivel 4", loaded != null)
	_check("Meta: el GameManager registra el Nivel 4", GameManager.current_level_path == LEVEL_4_PATH)
	if loaded != null:
		var player_4 := loaded.get_node_or_null("Player") as Player
		_check("Meta: el Nivel 4 arranca con su Player en la S",
			player_4 != null and player_4.global_position.distance_to(Vector3.ZERO) < 0.2,
			str(player_4.global_position) if player_4 != null else "")
	await _discard_loaded_scene(loaded)
	_check_int("Partida completa sin respawns", _respawns, 0)
	print("  Tiempo del bot (recorrido óptimo): %.1f s" % seconds)
	_check("Partida completa en menos de 6 min de juego", seconds < 360.0, "%.1f s" % seconds)


## Sigue el recorrido S → palanca → E por tramos rectos, frenando antes de
## cada esquina. Corre en los pasillos.
func _walk_maze(player: Player, maze: Level3Maze, label: String) -> bool:
	var rows: PackedStringArray = maze.get_rows()
	var route: Array[Vector2i] = Level3Data.route(rows)
	if route.is_empty():
		_check("%s: hay recorrido" % label, false)
		return false
	var corners: Array[Vector2i] = [route[0]]
	for i: int in range(1, route.size() - 1):
		var before: Vector2i = route[i] - route[i - 1]
		var after: Vector2i = route[i + 1] - route[i]
		if before != after:
			corners.append(route[i])
	corners.append(route[route.size() - 1])

	var start: Vector3 = maze.to_global(maze.cell_to_local(route[0]))
	if Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length() > 0.8:
		_check("%s: el jugador empieza en la S" % label, false)
		return false

	for i: int in range(1, corners.size()):
		var target: Vector3 = maze.to_global(maze.cell_to_local(corners[i]))
		var ok: bool = await _move_straight(player, target, 12.0)
		if not ok:
			print("  %s: atascado yendo a %s (%s)" % [label, corners[i], player.global_position])
			return false
	print("  %s: %d tramos rectos, %d pasos" % [label, corners.size() - 1, route.size() - 1])
	return true


## Avanza en línea recta (eje X o Z) hasta el punto, corriendo y soltando a
## tiempo para frenar encima. El rastrillo se espera si aún se está abriendo.
func _move_straight(player: Player, target: Vector3, max_seconds: float) -> bool:
	var delta: Vector3 = target - player.global_position
	delta.y = 0.0
	var dir: Vector3 = Vector3(signf(delta.x), 0, 0) if absf(delta.x) > absf(delta.z) else Vector3(0, 0, signf(delta.z))
	_press_world(player, dir)
	Input.action_press("run")
	var ok: bool = false
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var remaining: float = (target - player.global_position).dot(dir)
		if remaining <= _stop_distance(player) + 0.05:
			ok = true
			break
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame
	var off: Vector3 = target - player.global_position
	return ok and Vector2(off.x, off.z).length() < 0.8


func _play_parkour_b(level: Node3D, player: Player) -> bool:
	var o: Vector3 = SECTION_ORIGINS["ParkourB"]
	var generated := level.get_node("ParkourB/Generated") as Node3D
	var m5 := generated.get_node("M5") as MovingPlatform
	var m6 := generated.get_node("M6") as MovingPlatform
	var isla := generated.get_node("Isla") as Node3D
	var j2 := generated.get_node("J2") as Node3D
	var meta := generated.get_node("META") as Node3D
	var cp2 := generated.get_node("CP2") as Node3D
	var cp3 := generated.get_node("CP3") as Node3D

	var ok: bool = await _walk_until(player, Vector3.RIGHT,
		func() -> bool: return player.global_position.x >= o.x + 3.2, 4.0)
	_check("Parkour B: llega a CP2", ok and _on_piece(player, generated.get_node("PlataformaCP2") as Node3D),
		str(player.global_position))
	_check("Parkour B: CP2 activado",
		GameManager.checkpoint_transform.origin.distance_to(cp2.global_position) < 0.6)

	if not await _wait_arrival(m5, Vector3.ZERO, 8.0):
		return false
	if not await _run_jumps(player, [o.x + 4.0 - TAKEOFF_MARGIN], _on_piece.bind(player, m5), 3.0):
		print("  B1 falló")
		return false
	if not await _wait_arrival(m5, Vector3(4, 0, 0), 8.0):
		return false
	if not await _run_jumps(player,
			[o.x + 13.0 - TAKEOFF_MARGIN, o.x + 18.0 - TAKEOFF_MARGIN, o.x + 23.0 - TAKEOFF_MARGIN],
			_on_piece.bind(player, isla), 4.0):
		print("  B2-B4 falló")
		return false
	await _walk_until(player, Vector3.RIGHT, func() -> bool: return player.global_position.x >= o.x + 27.5, 2.0)
	_check("Parkour B: CP3 activado",
		GameManager.checkpoint_transform.origin.distance_to(cp3.global_position) < 0.6)
	await _walk_until(player, Vector3.BACK, func() -> bool: return player.global_position.z >= o.z + 1.5, 2.0)
	await _walk_until(player, Vector3.RIGHT, func() -> bool: return player.global_position.x >= o.x + 29.2, 2.0)
	if not await _wait_arrival(m6, Vector3(0, 0, 2), 9.0):
		return false
	if not await _run_jumps(player, [o.x + 30.0 - TAKEOFF_MARGIN], _on_piece.bind(player, m6), 3.0):
		print("  B5 falló")
		return false
	await _walk_until(player, Vector3.FORWARD,
		func() -> bool: return player.global_position.z <= m6.global_position.z - 1.0, 1.5)
	if not await _wait_arrival(m6, Vector3(0, 0, 2), 9.0):
		return false
	if not await _run_jumps(player, [o.x + 35.0 - TAKEOFF_MARGIN], _on_piece.bind(player, j2), 3.0):
		print("  B6 falló")
		return false
	await _walk_until(player, Vector3.FORWARD, func() -> bool: return player.global_position.z <= o.z + 0.1, 2.0)
	return await _run_jumps(player,
		[o.x + 41.0 - TAKEOFF_MARGIN, o.x + 46.0 - TAKEOFF_MARGIN, o.x + 51.0 - TAKEOFF_MARGIN],
		func() -> bool: return _on_piece(player, meta) and player.global_position.x >= o.x + 54.6, 4.0)


# ---------------------------------------------------------------------------
# Bot (mismas reglas que en las Fases 4 y 6)
# ---------------------------------------------------------------------------

func _run_jumps(player: Player, takeoffs: Array, done: Callable, max_seconds: float) -> bool:
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var ok: bool = false
	var floor_y: float = player.global_position.y
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		if next < takeoffs.size() and player.is_on_floor() and player.global_position.x >= float(takeoffs[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
		if next == takeoffs.size() and player.is_on_floor() and done.call():
			ok = true
			break
		if player.global_position.y < floor_y - 1.5:
			break
	_release_all()
	for i: int in 25:
		await get_tree().physics_frame
	return ok and player.global_position.y > floor_y - 0.5


func _walk_until(player: Player, world_dir: Vector3, done: Callable, max_seconds: float) -> bool:
	_press_world(player, world_dir)
	var ok: bool = false
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if done.call():
			ok = true
			break
	_release_all()
	for i: int in 15:
		await get_tree().physics_frame
	return ok


func _wait_arrival(platform: MovingPlatform, end_offset: Vector3, max_seconds: float) -> bool:
	var base: Vector3 = platform.get("_base_position") as Vector3
	var previous: Vector3 = platform.position - base
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var offset: Vector3 = platform.position - base
		if offset.distance_to(end_offset) < 0.001 and previous.distance_to(offset) > 0.0001:
			return true
		previous = offset
	return false


func _on_piece(player: Player, piece: Node3D) -> bool:
	var size: Vector3 = piece.get("size") as Vector3
	var center: Vector3 = piece.global_position
	var pos: Vector3 = player.global_position
	return (
		absf(pos.x - center.x) <= size.x * 0.5
		and absf(pos.z - center.z) <= size.z * 0.5
		and absf(pos.y - (center.y + size.y * 0.5)) < 0.15
	)


func _stop_distance(player: Player) -> float:
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	return speed * speed / (2.0 * DECELERATION)


func _press_world(player: Player, world_dir: Vector3) -> void:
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
		var dot: float = dir.normalized().dot(world_dir)
		if dot > best_dot:
			best_dot = dot
			best_action = action
	Input.action_press(best_action)


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


func _wait_seconds(seconds: float) -> void:
	for i: int in int(ceil(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s%s" % [
		label,
		"OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail,
	])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	_check("%s (%.4f, esperado %.4f)" % [label, actual, expected],
		absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3,
		tolerance: float = 0.01) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected],
		actual.distance_to(expected) <= tolerance, str(actual))


# ---------------------------------------------------------------------------
# Cambio de escena de la meta
# ---------------------------------------------------------------------------

## Desde la Fase 7 del Nivel 4 la meta carga level_4.tscn. Para que la prueba
## sobreviva, un nodo vacío hace de escena actual: change_scene_to_file libera
## ese nodo en lugar de la prueba.
func _begin_scene_watch() -> void:
	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder


## Espera a que la escena actual pase a ser "expected_path" y la devuelve
## (o null si no llega en 4 s). El nodo vacío puede estar ya liberado.
func _await_scene(expected_path: String) -> Node:
	var loaded: Node = null
	for i: int in 240:
		await get_tree().process_frame
		var current: Node = get_tree().current_scene
		if current != null and current.scene_file_path == expected_path:
			loaded = current
			break
	for i: int in 40:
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
