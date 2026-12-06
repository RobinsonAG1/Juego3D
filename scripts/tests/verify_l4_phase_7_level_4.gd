extends Node3D
## Nivel 4 — Fase 7: verificación del nivel ensamblado (level_4.tscn).
##
## Comprueba el ensamblado (posiciones, uniones, entorno único, Player sin
## farol, KillZone global, checkpoints) y juega el nivel completo con un Player
## real dirigido por acciones de entrada: Laberinto 1 andando, Parkour A (T1 y
## E1), Laberinto 2 saltando los muros bajos, Parkour B (T2, M7, E2, T3) y meta,
## que carga el Nivel 5.
##
## Ejecutar en headless (con --fixed-fps 60 va más rápido que el tiempo real):
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_7.tscn --quit-after 40000

const LEVEL_PATH: String = "res://levels/level_4.tscn"
const LEVEL_5_PATH: String = "res://levels/level_5.tscn"
const SECTIONS: Array[String] = ["Maze1", "ParkourA", "Maze2", "ParkourB"]
const SECTION_ORIGINS: Dictionary = {
	"Maze1": Vector3(0, 0, 0),
	"ParkourA": Vector3(52.5, 0, 30),
	"Maze2": Vector3(95.5, 4.5, 30),
	"ParkourB": Vector3(136, 4.5, 54),
}
const START := Vector2i(1, 1)
const MAZE_1_LOW_WALLS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(5, 8), Vector2i(14, 11)]
const MAZE_2_LOW_WALLS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(8, 7)]
const TAKEOFF_MARGIN: float = 0.35
const DECELERATION: float = 28.0
const JUMP_LOOKAHEAD: float = 1.1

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
	_test_joins()
	await _test_playthrough(level)

	_release_all()
	level.queue_free()
	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 4 FASE 7: %d comprobaciones, %d fallos" % [_checks, _failures])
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
	_check_vector("Exit del Laberinto 2 en el mundo", (level.get_node("Maze2/Exit") as Node3D).global_position,
		Vector3(134.5, 4.6, 54))

	_check_int("Un único WorldEnvironment", level.find_children("*", "WorldEnvironment", true, false).size(), 1)
	_check_int("Una única luz direccional", level.find_children("*", "DirectionalLight3D", true, false).size(), 1)
	var env := level.get_node("WorldEnvironment") as WorldEnvironment
	_check("Cielo de mañana con niebla 0,003",
		env.environment.background_mode == Environment.BG_SKY and env.environment.sky != null
		and env.environment.fog_enabled and is_equal_approx(env.environment.fog_density, 0.003))
	var sun := level.get_node("Sun") as DirectionalLight3D
	_check("Sol cálido con sombras", sun.shadow_enabled and sun.light_color.r > sun.light_color.b)
	_check_int("Un único Player", level.find_children("*", "Player", true, false).size(), 1)
	_check_int("Una única cámara", level.find_children("*", "Camera3D", true, false).size(), 1)

	var expected_points: Dictionary = {
		"ParkourA/Generated/CP1": Vector3(83, 4.5, 30),
		"ParkourB/Generated/CP2": Vector3(138, 4.5, 54),
		"ParkourB/Generated/CP3": Vector3(166.5, 8, 54),
		"ParkourB/Generated/Meta": Vector3(190, 13.5, 54),
	}
	for path: String in expected_points:
		var node := level.get_node_or_null(path) as Node3D
		_check("%s presente" % path.get_file(), node != null)
		if node != null:
			_check_vector("%s en el mundo" % path.get_file(), node.global_position, expected_points[path] as Vector3)
	var goal := level.get_node("ParkourB/Generated/Meta") as Level2Goal
	_check("Meta: lleva al Nivel 5 con «Nivel 5 próximamente»",
		goal.next_level == LEVEL_5_PATH and goal.message == "Nivel 5 próximamente")
	_check("El Nivel 5 ya existe (la meta lo carga)", ResourceLoader.exists(LEVEL_5_PATH))
	_check_float("Altura total ganada: la meta está 13,5 m sobre el spawn", goal.global_position.y, 13.5)

	_check_int("Trampolines en el nivel (T1, T2, T3)", level.find_children("*", "JumpPad", true, false).size(), 3)
	_check_int("Móviles en el nivel (E1, M7, E2)", level.find_children("*", "MovingPlatform", true, false).size(), 3)
	var elevators: int = 0
	for section_name: String in ["ParkourA", "ParkourB"]:
		elevators += (level.get_node(section_name) as Level4Section).get_elevators().size()
	_check_int("Elevadores (E1, E2)", elevators, 2)
	_check_int("Muros bajos en el nivel (3 + 2)",
		(level.get_node("Maze1") as Level4Maze).get_low_walls().size()
		+ (level.get_node("Maze2") as Level4Maze).get_low_walls().size(), 5)
	_check_int("Sin frágiles", level.find_children("*", "CrumblingPlatform", true, false).size(), 0)

	var kill_zones := level.find_children("*", "KillZone", true, false)
	_check_int("KillZones: global, seguridad A y local B", kill_zones.size(), 3)
	var global_zone := level.get_node("KillZone") as KillZone
	_check_float("KillZone global a Y = -30", global_zone.global_position.y, -30.0)
	_check("KillZone global cubre todos los marcadores con margen",
		global_zone.global_position.x - global_zone.size.x * 0.5 <= -20.0 + 0.01
		and global_zone.global_position.x + global_zone.size.x * 0.5 >= 212.0 - 0.01
		and global_zone.global_position.z - global_zone.size.z * 0.5 <= -20.0 + 0.01
		and global_zone.global_position.z + global_zone.size.z * 0.5 >= 74.0 - 0.01)
	var local_b := level.get_node("ParkourB/KillZone") as KillZone
	_check_float("KillZone del Parkour B a Y = -1,5 en el mundo", local_b.global_position.y, -1.5)
	var pit_floor := level.get_node("ParkourA/Generated/Foso") as Node3D
	_check("La KillZone del Parkour B no alcanza el foso del Parkour A",
		local_b.global_position.x - local_b.size.x * 0.5 > pit_floor.global_position.x + 16.25)


func _test_start(level: Node3D) -> void:
	var player := level.get_node("Player") as Player
	for i: int in 30:
		await get_tree().physics_frame
	_check("Inicio: Player en el SpawnPoint sin deriva tras 30 pasos",
		player.global_position.distance_to(Vector3(0, 0, 0)) < 0.05, str(player.global_position))
	_check("Inicio: en el suelo", player.is_on_floor())
	_check("Inicio: sin farol (es de día)", player.get_node_or_null("Lantern") == null)
	_check("Inicio: nivel registrado", GameManager.current_level_path == LEVEL_PATH)
	_check("Inicio: checkpoint inicial en el spawn",
		GameManager.has_checkpoint and GameManager.checkpoint_transform.origin.distance_to(Vector3(0, 0.1, 0)) < 0.05)


## Las uniones entre secciones no tienen huecos ni escalones: hay suelo a la
## misma altura a ambos lados de cada borde y la cápsula cruza sin chocar.
func _test_joins() -> void:
	var joins: Array = [
		["Laberinto 1 → Parkour A", Vector3(52.5, 0, 30)],
		["Parkour A → Laberinto 2", Vector3(91, 4.5, 30)],
		["Laberinto 2 → Parkour B", Vector3(136, 4.5, 54)],
	]
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	for join: Array in joins:
		var edge: Vector3 = join[1]
		for dx: float in [-0.2, 0.2]:
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
				edge + Vector3(dx, 1.0, 0), edge + Vector3(dx, -1.0, 0), 1))
			_check("Unión %s: suelo a Y = %.1f en X %+.1f" % [String(join[0]), edge.y, dx],
				not hit.is_empty() and absf((hit.position as Vector3).y - edge.y) < 0.01,
				str(hit.get("position", "")))
		var shape_query := PhysicsShapeQueryParameters3D.new()
		shape_query.shape = capsule
		shape_query.collision_mask = 1
		shape_query.transform = Transform3D(Basis.IDENTITY, edge + Vector3(-1.5, 1.0, 0))
		shape_query.motion = Vector3(3.5, 0, 0)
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

	# Laberinto 1 andando, sin saltar muros bajos.
	var maze_1 := level.get_node("Maze1") as Level4Maze
	var ok: bool = await _walk_maze(player, maze_1, false, MAZE_1_LOW_WALLS, "Laberinto 1")
	_check("Laberinto 1: llega a la E andando", ok, str(player.global_position))
	if not ok:
		return
	_print_time("Laberinto 1", start_frame)

	# Parkour A: A1, T1 a P2, A3 a P3, E1 y pasarela.
	var a: Vector3 = SECTION_ORIGINS["ParkourA"]
	var pa := level.get_node("ParkourA/Generated") as Node3D
	var launch: Dictionary = await _run_with_pad(player, pa.get_node("T1") as JumpPad,
		[a.x + 4.0 - TAKEOFF_MARGIN], pa.get_node("P2") as Node3D)
	_check("Parkour A: A1 y T1 lo dejan sobre P2", bool(launch.ok), str(launch))
	ok = await _run_jumps(player, [a.x + 16.5 - TAKEOFF_MARGIN], _on_piece.bind(player, pa.get_node("P3")), 3.0)
	_check("Parkour A: A3 a P3", ok, str(player.global_position))
	var ride: Dictionary = await _ride_elevator(player, pa.get_node("E1") as MovingPlatform,
		a.x + 21.7, a.x + 22.1, a.x + 24.0, a.x + 26.0, a.x + 26.6, a.x + 28.5, 3.0, 1.5)
	_check("Parkour A: toma E1 abajo y lo deja arriba sobre P4",
		bool(ride.boarded) and bool(ride.lifted) and bool(ride.left_top), str(ride))
	var cp1 := pa.get_node("CP1") as Node3D
	ok = await _walk_until(player, Vector3.RIGHT, func() -> bool: return player.global_position.x >= cp1.global_position.x, 3.0)
	_check("Parkour A: CP1 activado", ok
		and GameManager.checkpoint_transform.origin.distance_to(cp1.global_position) < 0.6)
	_print_time("Parkour A", start_frame)

	# Laberinto 2: entra por la casilla abierta y lo recorre saltando los muros.
	var maze_2 := level.get_node("Maze2") as Level4Maze
	var s2: Vector3 = maze_2.to_global(maze_2.cell_to_local(START))
	ok = await _walk_until(player, Vector3.RIGHT,
		func() -> bool: return player.global_position.x >= s2.x - _stop_distance(player), 6.0)
	_check("Laberinto 2: de la pasarela a la S por la casilla abierta",
		ok and Vector2(player.global_position.x - s2.x, player.global_position.z - s2.z).length() < 0.6
		and absf(player.global_position.y - 4.5) < 0.05, str(player.global_position))
	ok = await _walk_maze(player, maze_2, true, MAZE_2_LOW_WALLS, "Laberinto 2")
	_check("Laberinto 2: llega a la E saltando W4 y W5", ok, str(player.global_position))
	if not ok:
		return
	_print_time("Laberinto 2", start_frame)

	# Parkour B.
	var b: Vector3 = SECTION_ORIGINS["ParkourB"]
	var pb := level.get_node("ParkourB/Generated") as Node3D
	var m7 := pb.get_node("M7") as MovingPlatform
	launch = await _run_with_pad(player, pb.get_node("T2") as JumpPad, [b.x + 4.0 - TAKEOFF_MARGIN],
		pb.get_node("J2") as Node3D)
	_check("Parkour B: CP2 activado al pasar",
		GameManager.checkpoint_transform.origin.distance_to((pb.get_node("CP2") as Node3D).global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	_check("Parkour B: B1 y T2 lo dejan sobre J2", bool(launch.ok), str(launch))
	await _walk_to_x(player, b.x + 16.3)
	ok = await _wait_arrival(m7, Vector3.ZERO, 8.0)
	ok = ok and await _run_jumps(player, [b.x + 17.0 - TAKEOFF_MARGIN], _on_piece.bind(player, m7), 3.0)
	_check("Parkour B: B3 a M7 en su pausa cercana", ok, str(player.global_position))
	ok = await _wait_arrival(m7, Vector3(4, 0, 0), 8.0)
	ok = ok and await _run_jumps(player, [b.x + 26.0 - TAKEOFF_MARGIN], _on_piece.bind(player, pb.get_node("Isla")), 3.0)
	_check("Parkour B: B4 de M7 a la Isla", ok, str(player.global_position))
	var cp3 := pb.get_node("CP3") as Node3D
	await _walk_to_x(player, b.x + 30.6)
	_check("Parkour B: CP3 activado", GameManager.checkpoint_transform.origin.distance_to(cp3.global_position) < 0.6)
	ride = await _ride_elevator(player, pb.get_node("E2") as MovingPlatform,
		b.x + 32.2, b.x + 32.6, b.x + 34.5, b.x + 36.5, b.x + 37.1, b.x + 39.0, b.y + 3.5, 2.0)
	_check("Parkour B: toma E2 abajo y lo deja arriba sobre J3",
		bool(ride.boarded) and bool(ride.lifted) and bool(ride.left_top), str(ride))
	launch = await _run_with_pad(player, pb.get_node("T3") as JumpPad, [], pb.get_node("J4") as Node3D)
	_check("Parkour B: T3 lo deja sobre J4", bool(launch.ok), str(launch))
	var meta := pb.get_node("META") as Node3D
	_begin_scene_watch()
	ok = await _run_jumps(player, [b.x + 50.0 - TAKEOFF_MARGIN],
		func() -> bool: return _on_piece(player, meta) and player.global_position.x >= b.x + 53.4, 4.0)
	_check("Parkour B: B8 a la META", ok, str(player.global_position))
	var seconds: float = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second

	var loaded: Node = await _await_scene(LEVEL_5_PATH)
	_check("Meta: carga el Nivel 5", loaded != null)
	_check("Meta: el GameManager registra el Nivel 5", GameManager.current_level_path == LEVEL_5_PATH,
		GameManager.current_level_path)
	_check("Meta: el jugador está a 13,5 m sobre el spawn",
		absf(player.global_position.y - 13.5) < 0.05, str(player.global_position))
	_check_int("Partida completa sin respawns", _respawns, 0)
	print("  Tiempo del bot (laberinto 1 andando, laberinto 2 con atajos): %.1f s" % seconds)
	_check("Partida completa en menos de 6 min de juego (%.1f s)" % seconds, seconds < 360.0)
	await _discard_loaded_scene(loaded)


func _print_time(label: String, start_frame: int) -> void:
	print("  %s terminado a los %.1f s" % [label,
		float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second])


# ---------------------------------------------------------------------------
# Laberintos
# ---------------------------------------------------------------------------

## Sigue el recorrido S → E por tramos rectos, corriendo y frenando antes de
## cada esquina. Con jump_walls salta los muros bajos del atajo.
func _walk_maze(player: Player, maze: Level4Maze, jump_walls: bool, low_walls: Array[Vector2i],
		label: String) -> bool:
	var rows: PackedStringArray = Level2Data.parse_map(maze.maze_text)
	var route: Array[Vector2i] = Level4Data.route(rows, jump_walls)
	if route.is_empty():
		_check("%s: hay recorrido" % label, false)
		return false
	var corners: Array[Vector2i] = []
	for i: int in range(1, route.size() - 1):
		if route[i] - route[i - 1] != route[i + 1] - route[i]:
			corners.append(route[i])
	corners.append(route[route.size() - 1])

	var start: Vector3 = maze.to_global(maze.cell_to_local(route[0]))
	if Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length() > 0.8:
		_check("%s: el jugador empieza en la S" % label, false, str(player.global_position))
		return false
	var top_y: Array[float] = [-INF]
	for corner: Vector2i in corners:
		if not await _move_straight(maze, player, corner, jump_walls, low_walls, top_y):
			print("  %s: atascado yendo a %s (%s)" % [label, corner, player.global_position])
			return false
	var floor_y: float = maze.global_position.y
	if jump_walls:
		_check("%s: pasa por encima de los muros bajos (cima %.2f m)" % [label, top_y[0] - floor_y],
			absf(top_y[0] - floor_y - 0.8) < 0.05)
	else:
		_check("%s: nunca se sube a un muro bajo" % label, top_y[0] - floor_y < 0.2)
	print("  %s: %d tramos rectos, %d pasos" % [label, corners.size(), route.size() - 1])
	return true


## Igual que en la Fase 3: avanza en línea recta hasta el centro de una
## casilla, corriendo y frenando encima; con jump_walls salta cuando un muro
## bajo queda a JUMP_LOOKAHEAD por delante.
func _move_straight(maze: Level4Maze, player: Player, cell: Vector2i, jump_walls: bool,
		low_walls: Array[Vector2i], top_y: Array[float]) -> bool:
	var target: Vector3 = maze.to_global(maze.cell_to_local(cell))
	var floor_y: float = maze.global_position.y
	var delta: Vector3 = target - player.global_position
	delta.y = 0.0
	var dir: Vector3 = Vector3(signf(delta.x), 0, 0) if absf(delta.x) > absf(delta.z) else Vector3(0, 0, signf(delta.z))
	_press_world(player, dir)
	Input.action_press("run")
	var ok: bool = false
	var jump_held: bool = false
	var jump_wait: int = 0
	for frame: int in int(12.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		jump_wait = maxi(jump_wait - 1, 0)
		if player.is_on_floor():
			top_y[0] = maxf(top_y[0], player.global_position.y)
		if jump_walls and jump_wait == 0 and player.is_on_floor() and player.global_position.y < floor_y + 0.4:
			var ahead: Vector2i = _cell_at(maze, player.global_position + dir * JUMP_LOOKAHEAD)
			if low_walls.has(ahead):
				Input.action_press("jump")
				jump_held = true
				jump_wait = 15
		var remaining: float = (target - player.global_position).dot(dir)
		if player.is_on_floor() and remaining <= _stop_distance(player) + 0.05:
			ok = true
			break
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame
		if player.is_on_floor():
			top_y[0] = maxf(top_y[0], player.global_position.y)
	for attempt: int in 2:
		var back: Vector3 = target - player.global_position
		back.y = 0.0
		if not ok or back.length() < 0.3:
			break
		_press_world(player, back.normalized())
		for frame: int in int(2.0 * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			var rest: float = (target - player.global_position).dot(back.normalized())
			if rest <= _stop_distance(player) + 0.02:
				break
		_release_all()
		for i: int in 20:
			await get_tree().physics_frame
	var off: Vector3 = target - player.global_position
	return ok and Vector2(off.x, off.z).length() < 0.8


func _cell_at(maze: Level4Maze, world: Vector3) -> Vector2i:
	var local: Vector3 = maze.to_local(world)
	return START + Vector2i(roundi(local.x / Level4Data.CELL_SIZE), roundi(local.z / Level4Data.CELL_SIZE))


# ---------------------------------------------------------------------------
# Bot de parkour (mismas reglas que en las Fases 4 y 6)
# ---------------------------------------------------------------------------

## Corre hacia +X, salta en cada despegue y deja que el trampolín lo lance.
## Termina de pie sobre "landing".
func _run_with_pad(player: Player, pad: JumpPad, takeoffs: Array, landing: Node3D) -> Dictionary:
	var before: int = pad.get_launch_count()
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var ok: bool = false
	for frame: int in int(8.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		if next < takeoffs.size() and player.is_on_floor() and pos.x >= float(takeoffs[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
		if pad.get_launch_count() > before and player.is_on_floor() and _on_piece(player, landing):
			ok = true
			break
		if pos.y < pad.global_position.y - 1.0:
			break
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame
	return {
		"ok": ok and _on_piece(player, landing) and player.is_on_floor(),
		"launches": pad.get_launch_count() - before,
		"end": player.global_position,
	}


func _run_jumps(player: Player, takeoffs: Array, done: Callable, max_seconds: float) -> bool:
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var ok: bool = false
	var start_y: float = player.global_position.y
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
		if player.global_position.y < start_y - 1.5:
			break
	_release_all()
	for i: int in 25:
		await get_tree().physics_frame
	return ok and done.call()


## Elevador: espera en la fija al inicio de la pausa de abajo, salta andando,
## se acerca al borde lejano mientras sube y salta en la pausa de arriba.
func _ride_elevator(player: Player, elevator: MovingPlatform, stand_x: float, jump_x: float,
		board_min_x: float, ride_x: float, leave_x: float, next_min_x: float,
		low_top: float, rise: float) -> Dictionary:
	var result: Dictionary = {"boarded": false, "lifted": false, "left_top": false}
	await _walk_to_x(player, stand_x)
	var waited: bool = false
	for frame: int in int((elevator.get_cycle_duration() + 1.0) * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if _cycle_time(elevator) < 0.05:
			waited = true
			break
	if not waited:
		return result

	_press_world(player, Vector3.RIGHT)
	var jump_held: bool = false
	var jumped: bool = false
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		if not jumped and player.is_on_floor() and pos.x >= jump_x:
			Input.action_press("jump")
			jump_held = true
			jumped = true
		if jumped and player.is_on_floor() and pos.x > board_min_x and pos.y > low_top - 0.1:
			result.boarded = true
			break
	_release_all()
	if not result.boarded:
		return result
	for i: int in 20:
		await get_tree().physics_frame
	await _walk_to_x(player, ride_x)

	for frame: int in int(elevator.get_cycle_duration() * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if _offset(elevator).y >= rise - 0.001 and player.is_on_floor():
			break
	result.lifted = player.is_on_floor() and absf(player.global_position.y - (low_top + rise)) < 0.05

	_press_world(player, Vector3.RIGHT)
	jumped = false
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		if not jumped and player.is_on_floor() and pos.x >= leave_x:
			Input.action_press("jump")
			jump_held = true
			jumped = true
		if jumped and player.is_on_floor() and pos.x > next_min_x and pos.y > low_top + rise - 0.1:
			result.left_top = true
			break
	_release_all()
	for i: int in 20:
		await get_tree().physics_frame
	result["end"] = player.global_position
	return result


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


func _walk_to_x(player: Player, target_x: float) -> void:
	if absf(target_x - player.global_position.x) < 0.1:
		return
	var dir: float = signf(target_x - player.global_position.x)
	_press_world(player, Vector3(dir, 0, 0))
	for frame: int in int(4.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var remaining: float = (target_x - player.global_position.x) * dir
		var speed: float = absf(player.velocity.x)
		if player.is_on_floor() and remaining <= speed * speed / (2.0 * DECELERATION) + 0.02:
			break
	_release_all()
	for i: int in 20:
		await get_tree().physics_frame


func _wait_arrival(platform: MovingPlatform, end_offset: Vector3, max_seconds: float) -> bool:
	var previous: Vector3 = _offset(platform)
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var offset: Vector3 = _offset(platform)
		if offset.distance_to(end_offset) < 0.001 and previous.distance_to(offset) > 0.0001:
			return true
		previous = offset
	return false


func _offset(platform: MovingPlatform) -> Vector3:
	return platform.position - (platform.get("_base_position") as Vector3)


func _cycle_time(platform: MovingPlatform) -> float:
	var cycle: float = platform.get_cycle_duration()
	return fposmod(float(platform.get("_elapsed")) + platform.phase * cycle, cycle)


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
	print("%s: %s%s" % [label, "OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	_check("%s (%.4f, esperado %.4f)" % [label, actual, expected], absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3, tolerance: float = 0.01) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected], actual.distance_to(expected) <= tolerance, str(actual))


# ---------------------------------------------------------------------------
# Cambio de escena de la meta
# ---------------------------------------------------------------------------

## Desde la Fase 7 del Nivel 5 la meta carga level_5.tscn. Para que la prueba
## sobreviva, un nodo vacío hace de escena actual: change_scene_to_file libera
## ese nodo en lugar de la prueba.
func _begin_scene_watch() -> void:
	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder


## Espera a que la escena actual pase a ser "expected_path" y la devuelve
## (o null si no llega en 4 s de juego; cuenta pasos de física, que en
## headless a velocidad real no van más rápido que el reloj). El nodo vacío
## puede estar ya liberado.
func _await_scene(expected_path: String) -> Node:
	var loaded: Node = null
	for i: int in 4 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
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
