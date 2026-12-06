extends Node3D
## Nivel 5 — Fase 7: verificación del nivel ensamblado (level_5.tscn).
##
## Comprueba el ensamblado (posiciones, uniones, entorno único, Player sin
## farol, KillZones, checkpoints CP1–CP6 y meta final) y juega el nivel
## completo con un Player real dirigido por acciones de entrada:
## - Laberinto 1 andando, con la palanca y sin saltar muros bajos.
## - Parkour A cronometrando la barredora y el péndulo.
## - Laberinto 2 andando, cronometrando los dos pinchos.
## - Parkour B (M8, barredora, E3, frágiles, T2 y los dos péndulos).
## - La meta final: mensaje y vuelta al Nivel 1.
## Por último, la meta del Nivel 4 carga el Nivel 5.
##
## Ejecutar en headless (con --fixed-fps 60 va más rápido que el tiempo real):
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_7.tscn --quit-after 60000

const LEVEL_PATH: String = "res://levels/level_5.tscn"
const LEVEL_1_PATH: String = "res://levels/level_1.tscn"
const LEVEL_4_PATH: String = "res://levels/level_4.tscn"
const FINAL_MESSAGE: String = "¡Has completado los 5 niveles!"
const SECTIONS: Array[String] = ["Maze1", "ParkourA", "Maze2", "ParkourB"]
## El Laberinto 2 tiene la Entry en el centro de su casilla de entrada (-3),
## no en el borde (-4,5) como ponía el diseño: Maze2 y ParkourB quedan 1,5 m
## antes que en la tabla del diseño §7.
const SECTION_ORIGINS: Dictionary = {
	"Maze1": Vector3(0, 0, 0),
	"ParkourA": Vector3(58.5, 0, 30),
	"Maze2": Vector3(113.5, 3.5, 30),
	"ParkourB": Vector3(154, 3.5, 54),
}
const START := Vector2i(1, 1)
const MAZE_2_ENTRY_CELL := Vector2i(0, 1)

const RUN_SPEED: float = 6.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const ACCELERATION: float = 20.0
const DECELERATION: float = 28.0
const PLAYER_HEIGHT: float = 1.8
const PLAYER_RADIUS: float = 0.4
## Carril de los parkours: a 0,9 m de la línea central (rodea los postes de
## las barredoras).
const LANE: float = 0.9
const TAKEOFF_MARGIN: float = 0.35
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
	await _test_level_4_link()

	print("RESULTADO NIVEL 5 FASE 7: %d comprobaciones, %d fallos" % [_checks, _failures])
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
	_check_vector("Exit del Parkour A en el mundo", (level.get_node("ParkourA/Exit") as Node3D).global_position,
		Vector3(109, 3.6, 30))
	_check_vector("Exit del Laberinto 2 en el mundo", (level.get_node("Maze2/Exit") as Node3D).global_position,
		Vector3(152.5, 3.6, 54))

	_check_int("Un único WorldEnvironment", level.find_children("*", "WorldEnvironment", true, false).size(), 1)
	_check_int("Una única luz direccional", level.find_children("*", "DirectionalLight3D", true, false).size(), 1)
	var env := level.get_node("WorldEnvironment") as WorldEnvironment
	_check("Cielo del eclipse con niebla violeta 0,008 y luz ambiental 0,25",
		env.environment.background_mode == Environment.BG_SKY and env.environment.sky != null
		and env.environment.fog_enabled and is_equal_approx(env.environment.fog_density, 0.008)
		and is_equal_approx(env.environment.ambient_light_energy, 0.25)
		and env.environment.fog_light_color.b > env.environment.fog_light_color.g)
	var sun := level.get_node("Sun") as DirectionalLight3D
	_check("Sol frío y tenue con sombras",
		sun.shadow_enabled and sun.light_color.b > sun.light_color.r and is_equal_approx(sun.light_energy, 0.35))
	_check_int("Un único Player", level.find_children("*", "Player", true, false).size(), 1)
	_check_int("Una única cámara", level.find_children("*", "Camera3D", true, false).size(), 1)

	var expected_points: Dictionary = {
		"ParkourA/Generated/CP1": Vector3(60.5, 0, 30),
		"ParkourA/Generated/CP2": Vector3(101.5, 3.5, 30),
		"Maze2/Features/Checkpoints/CP3": Vector3(110.5, 3.5, 30),
		"ParkourB/Generated/CP4": Vector3(156, 3.5, 54),
		"ParkourB/Generated/CP5": Vector3(194.5, 6.5, 54),
		"ParkourB/Generated/CP6": Vector3(221, 9.5, 54),
		"ParkourB/Generated/Meta": Vector3(238.5, 9.5, 54),
	}
	for path: String in expected_points:
		var node := level.get_node_or_null(path) as Node3D
		_check("%s presente" % path.get_file(), node != null)
		if node != null:
			_check_vector("%s en el mundo" % path.get_file(), node.global_position, expected_points[path] as Vector3)
	_check_int("Seis checkpoints en el nivel (CP1–CP6)",
		level.find_children("CP*", "", true, false).filter(func(n: Node) -> bool: return n is Checkpoint).size(), 6)
	var goal := level.get_node("ParkourB/Generated/Meta") as FinalGoal
	_check("Meta final: vuelve al Nivel 1 con «%s»" % FINAL_MESSAGE,
		goal != null and goal.next_level == LEVEL_1_PATH and goal.final_message == FINAL_MESSAGE)
	_check_float("Altura total ganada: la meta está 9,5 m sobre el spawn", goal.global_position.y, 9.5)

	_check_int("Trampolines en el nivel (T1, T2)", level.find_children("*", "JumpPad", true, false).size(), 2)
	_check_int("Móviles en el nivel (M8, E3)", level.find_children("*", "MovingPlatform", true, false).size(), 2)
	_check_int("Elevadores (E3)", (level.get_node("ParkourB") as Level5Section).get_elevators().size(), 1)
	_check_int("Frágiles en el nivel (C1–C5)", level.find_children("*", "CrumblingPlatform", true, false).size(), 5)
	var maze_1 := level.get_node("Maze1") as Level5Maze
	var maze_2 := level.get_node("Maze2") as Level5Maze
	_check_int("Muros bajos en el nivel (2 + 1)", maze_1.get_low_walls().size() + maze_2.get_low_walls().size(), 3)
	_check("Una palanca y un rastrillo, en el Laberinto 1",
		maze_1.get_levers().size() == 1 and maze_1.get_gates().size() == 1
		and maze_2.get_levers().is_empty() and maze_2.get_gates().is_empty())
	var hazards: Array[Node] = get_tree().get_nodes_in_group(Hazard.GROUP_NAME)
	var kinds: Dictionary = {"Sweeper": 0, "Pendulum": 0, "SpikeTrap": 0}
	for hazard: Node in hazards:
		if hazard is Sweeper:
			kinds["Sweeper"] += 1
		elif hazard is Pendulum:
			kinds["Pendulum"] += 1
		elif hazard is SpikeTrap:
			kinds["SpikeTrap"] += 1
	_check("Peligros: 2 barredoras, 3 péndulos y 2 trampas de pinchos (%s)" % kinds,
		hazards.size() == 7 and kinds["Sweeper"] == 2 and kinds["Pendulum"] == 3 and kinds["SpikeTrap"] == 2)

	var kill_zones := level.find_children("*", "KillZone", true, false)
	_check_int("KillZones: global y las locales de los dos parkours", kill_zones.size(), 3)
	var global_zone := level.get_node("KillZone") as KillZone
	_check_float("KillZone global a Y = -30", global_zone.global_position.y, -30.0)
	_check("KillZone global cubre todos los marcadores con margen",
		global_zone.global_position.x - global_zone.size.x * 0.5 <= -20.0 + 0.01
		and global_zone.global_position.x + global_zone.size.x * 0.5 >= 261.5 - 0.01
		and global_zone.global_position.z - global_zone.size.z * 0.5 <= -20.0 + 0.01
		and global_zone.global_position.z + global_zone.size.z * 0.5 >= 74.0 - 0.01)
	var local_a := level.get_node("ParkourA/KillZone") as KillZone
	var local_b := level.get_node("ParkourB/KillZone") as KillZone
	_check_float("KillZone del Parkour A a Y = -6 en el mundo", local_a.global_position.y, -6.0)
	_check_float("KillZone del Parkour B a Y = -2,5 en el mundo", local_b.global_position.y, -2.5)
	_check("Las KillZones locales quedan por debajo de los suelos de los laberintos",
		local_a.global_position.y + local_a.size.y * 0.5 < -0.5
		and local_b.global_position.y + local_b.size.y * 0.5 < 3.5 - 0.5)


func _test_start(level: Node3D) -> void:
	var player := level.get_node("Player") as Player
	for i: int in 30:
		await get_tree().physics_frame
	_check("Inicio: Player en el SpawnPoint sin deriva tras 30 pasos",
		player.global_position.distance_to(Vector3(0, 0, 0)) < 0.05, str(player.global_position))
	_check("Inicio: en el suelo", player.is_on_floor())
	_check("Inicio: sin farol", player.get_node_or_null("Lantern") == null)
	_check("Inicio: nivel registrado", GameManager.current_level_path == LEVEL_PATH)
	_check("Inicio: checkpoint inicial en el spawn",
		GameManager.has_checkpoint and GameManager.checkpoint_transform.origin.distance_to(Vector3(0, 0.1, 0)) < 0.05)
	var maze_1 := level.get_node("Maze1") as Level5Maze
	_check("Inicio: el rastrillo empieza cerrado", not maze_1.is_unlocked() and not maze_1.get_gates()[0].is_passable())


## Las uniones entre secciones no tienen huecos ni escalones: hay suelo a la
## misma altura a ambos lados de cada borde y la cápsula cruza sin chocar.
func _test_joins() -> void:
	var joins: Array = [
		["Laberinto 1 → Parkour A", Vector3(58.5, 0, 30)],
		["Parkour A → Laberinto 2", Vector3(109, 3.5, 30)],
		["Laberinto 2 → Parkour B", Vector3(154, 3.5, 54)],
	]
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = PLAYER_RADIUS
	capsule.height = PLAYER_HEIGHT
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
	var on_respawn := func() -> void: _respawns += 1
	GameManager.respawn_started.connect(on_respawn)
	var hazards: Array[Node] = get_tree().get_nodes_in_group(Hazard.GROUP_NAME)
	var hits_before: int = _hits(hazards)

	if not await _play_maze_1(level, player, start_frame):
		return
	if not await _play_parkour_a(level, player, start_frame):
		return
	if not await _play_maze_2(level, player, start_frame):
		return
	await _play_parkour_b(level, player, start_frame)
	_check_int("Partida completa: ningún golpe de los peligros", _hits(hazards) - hits_before, 0)
	_check_int("Partida completa: ningún respawn", _respawns, 0)
	GameManager.respawn_started.disconnect(on_respawn)


## Laberinto 1 andando, sin saltar los muros bajos: la palanca abre el
## rastrillo por el camino.
func _play_maze_1(level: Node3D, player: Player, start_frame: int) -> bool:
	var maze := level.get_node("Maze1") as Level5Maze
	var route: Array[Vector2i] = Level5Data.route(maze.get_rows(), false)
	var lever_time: Array[float] = [-1.0]
	var no_traps: Array[SpikeTrap] = []
	var crossed: Array[int] = [0]
	var ok: bool = await _walk_maze(player, maze, route, false, no_traps, lever_time, start_frame, "Laberinto 1", crossed)
	_check("Laberinto 1: la palanca abre el rastrillo por el camino (a los %.1f s)" % lever_time[0],
		lever_time[0] > 0.0 and maze.get_gates()[0].is_passable())
	var exit_marker := maze.get_node("Exit") as Node3D
	_check("Laberinto 1: llega a la E andando (%d pasos)" % (route.size() - 1),
		ok and _flat_distance(player.global_position, exit_marker.global_position) < 0.8, str(player.global_position))
	_print_time("Laberinto 1", start_frame)
	return ok


## Parkour A como en la Fase 4: A1, espera a la barredora, frágiles, T1 al
## Bastión, espera al péndulo, CP2 y la Pasarela.
func _play_parkour_a(level: Node3D, player: Player, start_frame: int) -> bool:
	var section := level.get_node("ParkourA") as Level5Section
	var a: Vector3 = section.global_position
	var pa := section.get_node("Generated") as Node3D
	var sweeper := pa.get_node("Barredora") as Sweeper
	var pendulum := pa.get_node("Pendulo") as Pendulum
	var cp1 := pa.get_node("CP1") as Node3D
	var cp2 := pa.get_node("CP2") as Node3D

	await _walk_to(player, 0, a.x + 2.0)
	_check("Parkour A: CP1 activado al salir del laberinto",
		GameManager.checkpoint_transform.origin.distance_to(cp1.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	await _walk_to(player, 2, a.z + LANE)
	var a1: Dictionary = await _run_jumps(player, [a.x + 4.0 - TAKEOFF_MARGIN],
		func(p: Vector3) -> bool: return p.x > a.x + 6.5, 3.0)
	_check("Parkour A: A1 a P1", bool(a1.ok), str(a1))
	await _settle()
	await _walk_to(player, 0, a.x + 7.0)
	var waited: float = await _wait_safe(func() -> bool:
		return _sweeper_safe(sweeper, section, player.global_position.x - a.x, [9.5 - TAKEOFF_MARGIN, 17.5 - TAKEOFF_MARGIN]), 6.0)
	_check("Parkour A: espera a la barredora (%.2f s)" % waited, waited >= 0.0)
	var lower: Dictionary = await _run_jumps(player,
		[a.x + 9.5 - TAKEOFF_MARGIN, a.x + 17.5 - TAKEOFF_MARGIN, a.x + 22.5 - TAKEOFF_MARGIN, a.x + 27.5 - TAKEOFF_MARGIN],
		func(p: Vector3) -> bool: return p.y > a.y + 3.4, 8.0, true)
	_check("Parkour A: P2, C1, C2, P3 y T1 lo suben al Bastión", bool(lower.ok), str(lower))
	await _settle()
	await _walk_to(player, 0, a.x + 38.0)
	var pendulums: Array[Pendulum] = [pendulum]
	waited = await _wait_safe(func() -> bool:
		return _pendulums_safe(pendulums, section, player.global_position.x - a.x), 3.0)
	_check("Parkour A: espera al péndulo (%.2f s)" % waited, waited >= 0.0)
	var crossed: Dictionary = await _run_jumps(player, [], func(p: Vector3) -> bool: return p.x > a.x + 47.0, 4.0)
	_check("Parkour A: cruza el péndulo y llega a la Pasarela", bool(crossed.ok), str(crossed))
	await _settle()
	_check("Parkour A: CP2 activado",
		GameManager.checkpoint_transform.origin.distance_to(cp2.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	_print_time("Parkour A", start_frame)
	return bool(a1.ok) and bool(lower.ok) and bool(crossed.ok)


## Laberinto 2 andando: CP3 en la entrada y los dos pinchos cronometrados.
func _play_maze_2(level: Node3D, player: Player, start_frame: int) -> bool:
	var maze := level.get_node("Maze2") as Level5Maze
	var cp3 := maze.get_checkpoints()[0] as Node3D
	await _walk_to(player, 2, maze.global_position.z)
	var entry: Vector3 = maze.to_global(maze.cell_to_local(MAZE_2_ENTRY_CELL))
	await _walk_to(player, 0, entry.x)
	_check("Laberinto 2: entra a la casilla abierta a ras de la Pasarela",
		_flat_distance(player.global_position, entry) < 0.6 and absf(player.global_position.y - 3.5) < 0.05,
		str(player.global_position))
	_check("Laberinto 2: CP3 activado en la entrada",
		GameManager.checkpoint_transform.origin.distance_to(cp3.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	var route: Array[Vector2i] = [MAZE_2_ENTRY_CELL]
	route.append_array(Level5Data.route(maze.get_rows(), false))
	var traps: Array[SpikeTrap] = maze.get_spike_traps()
	var crossed: Array[int] = [0]
	var lever_time: Array[float] = [-1.0]
	var ok: bool = await _walk_maze(player, maze, route, false, traps, lever_time, start_frame, "Laberinto 2", crossed)
	_check_int("Laberinto 2: cruza los dos pinchos cronometrándolos", crossed[0], 2)
	var exit_marker := maze.get_node("Exit") as Node3D
	_check("Laberinto 2: llega a la E andando (%d pasos)" % (route.size() - 1),
		ok and _flat_distance(player.global_position, exit_marker.global_position) < 0.8, str(player.global_position))
	_print_time("Laberinto 2", start_frame)
	return ok


## Parkour B como en la Fase 6 y la meta final, que vuelve al Nivel 1.
func _play_parkour_b(level: Node3D, player: Player, start_frame: int) -> void:
	var section := level.get_node("ParkourB") as Level5Section
	var b: Vector3 = section.global_position
	var pb := section.get_node("Generated") as Node3D
	var m8 := pb.get_node("M8") as MovingPlatform
	var e3 := pb.get_node("E3") as MovingPlatform
	var sweeper := pb.get_node("Barredora") as Sweeper
	var pendulums: Array[Pendulum] = [pb.get_node("Pendulo1") as Pendulum, pb.get_node("Pendulo2") as Pendulum]
	var goal := pb.get_node("Meta") as FinalGoal

	await _walk_to(player, 0, b.x + 2.0)
	_check("Parkour B: CP4 activado al salir del laberinto",
		GameManager.checkpoint_transform.origin.distance_to((pb.get_node("CP4") as Node3D).global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	await _walk_to(player, 2, b.z + LANE)
	await _walk_to(player, 0, b.x + 3.3)
	var ok: bool = await _wait_arrival(m8, Vector3.ZERO, 8.0)
	var jump: Dictionary = await _run_jumps(player, [b.x + 4.0 - TAKEOFF_MARGIN],
		func(_p: Vector3) -> bool: return _on_piece(player, m8), 3.0)
	_check("Parkour B: B1 a M8 en su pausa cercana", ok and bool(jump.ok), str(jump))
	await _settle()
	ok = await _wait_arrival(m8, Vector3(4, 0, 0), 8.0)
	var j1 := pb.get_node("J1") as Node3D
	jump = await _run_jumps(player, [b.x + 13.0 - TAKEOFF_MARGIN], func(_p: Vector3) -> bool: return _on_piece(player, j1), 3.0)
	_check("Parkour B: viaja sobre M8 y salta B2 a J1", ok and bool(jump.ok), str(jump))
	await _settle()
	await _walk_to(player, 0, b.x + 16.5)
	var waited: float = await _wait_safe(func() -> bool:
		return _sweeper_safe(sweeper, section, player.global_position.x - b.x, [19.0 - TAKEOFF_MARGIN, 27.0 - TAKEOFF_MARGIN]), 6.0)
	_check("Parkour B: espera a la barredora (%.2f s)" % waited, waited >= 0.0)
	var rellano := pb.get_node("Rellano") as Node3D
	jump = await _run_jumps(player, [b.x + 19.0 - TAKEOFF_MARGIN, b.x + 27.0 - TAKEOFF_MARGIN],
		func(_p: Vector3) -> bool: return _on_piece(player, rellano), 4.0)
	_check("Parkour B: cruza J2 y para en el Rellano", bool(jump.ok), str(jump))
	await _settle()
	var ride: Dictionary = await _ride_elevator(player, e3, b.x + 31.2, b.x + 31.6, b.x + 33.5, b.x + 35.5,
		b.x + 36.1, b.x + 38.0, b.y + 0.5, 2.5)
	_check("Parkour B: toma E3 abajo y lo deja arriba sobre la Isla",
		bool(ride.boarded) and bool(ride.lifted) and bool(ride.left_top), str(ride))
	var cp5 := pb.get_node("CP5") as Node3D
	await _walk_to(player, 0, cp5.global_position.x)
	_check("Parkour B: CP5 activado", GameManager.checkpoint_transform.origin.distance_to(cp5.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	jump = await _run_jumps(player, [b.x + 43.0 - TAKEOFF_MARGIN, b.x + 48.0 - TAKEOFF_MARGIN, b.x + 53.0 - TAKEOFF_MARGIN,
		b.x + 58.5 - TAKEOFF_MARGIN], func(p: Vector3) -> bool: return p.y > b.y + 5.9, 8.0, true)
	_check("Parkour B: C3, C4, C5 y T2 lo suben a la Puerta", bool(jump.ok), str(jump))
	await _settle()
	var cp6 := pb.get_node("CP6") as Node3D
	_check("Parkour B: CP6 activado", GameManager.checkpoint_transform.origin.distance_to(cp6.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	await _walk_to(player, 0, b.x + 69.5)
	waited = await _wait_safe(func() -> bool:
		return _pendulums_safe(pendulums, section, player.global_position.x - b.x), 3.0)
	_check("Parkour B: espera a los dos péndulos (%.2f s)" % waited, waited >= 0.0)

	# Meta final: la vuelta al Nivel 1 cambia de escena; un nodo vacío hace de
	# escena actual para que la prueba sobreviva.
	var completed: Array[bool] = [false]
	goal.completed.connect(func() -> void: completed[0] = true)
	_begin_scene_watch()
	var summit := pb.get_node("CUMBRE") as Node3D
	jump = await _run_jumps(player, [b.x + 79.5 - TAKEOFF_MARGIN], func(_p: Vector3) -> bool: return _on_piece(player, summit), 4.0)
	_check("Parkour B: cruza los péndulos y salta B12 a la CUMBRE", bool(jump.ok), str(jump))
	var seconds: float = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second
	_print_time("Parkour B", start_frame)
	_check("Meta final: la toca al llegar", completed[0])
	var label := GameManager.get("_message_label") as Label
	_check("Meta final: muestra «%s»" % FINAL_MESSAGE,
		label != null and label.text == FINAL_MESSAGE and label.modulate.a > 0.5, label.text if label != null else "")
	_check("Meta final: el jugador está a 9,5 m sobre el spawn",
		absf(player.global_position.y - 9.5) < 0.05, str(player.global_position))
	print("  Tiempo del bot (todo andando por los laberintos): %.1f s" % seconds)
	_check("Partida completa en menos de 8 min de juego (%.1f s)" % seconds, seconds < 480.0)

	var loaded: Node = await _await_scene(LEVEL_1_PATH, 10.0)
	_check("Meta final: vuelve al Nivel 1", loaded != null)
	_check("Meta final: el GameManager registra el Nivel 1", GameManager.current_level_path == LEVEL_1_PATH,
		GameManager.current_level_path)
	_check("Meta final: el mensaje sigue en pantalla al cargar el Nivel 1",
		label != null and label.text == FINAL_MESSAGE and label.modulate.a > 0.5)
	await _discard_loaded_scene(loaded)


func _print_time(label: String, start_frame: int) -> void:
	print("  %s terminado a los %.1f s" % [label,
		float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second])


# ---------------------------------------------------------------------------
# Meta del Nivel 4
# ---------------------------------------------------------------------------

## La meta del Nivel 4 ya carga el Nivel 5, que arranca con el Player en la S.
func _test_level_4_link() -> void:
	var level_4 := (load(LEVEL_4_PATH) as PackedScene).instantiate() as Node3D
	add_child(level_4)
	for i: int in 40:
		await get_tree().physics_frame
	var goal_4 := level_4.get_node("ParkourB/Generated/Meta") as Level2Goal
	_check("Nivel 4: su meta apunta al Nivel 5, que ya existe",
		goal_4.next_level == LEVEL_PATH and ResourceLoader.exists(LEVEL_PATH))
	_begin_scene_watch()
	await _place(level_4.get_node("Player") as Player, goal_4.global_position + Vector3(0, 0.1, 0))
	var loaded: Node = await _await_scene(LEVEL_PATH, 4.0)
	_check("Nivel 4: su meta carga el Nivel 5", loaded != null)
	if loaded != null:
		var player_5 := loaded.get_node("Player") as Player
		_check("Nivel 5: arranca con el Player en la S, en el suelo y sin farol",
			player_5.global_position.distance_to(Vector3.ZERO) < 0.1 and player_5.is_on_floor()
			and player_5.get_node_or_null("Lantern") == null, str(player_5.global_position))
		_check("Nivel 5: el GameManager lo registra con su checkpoint inicial",
			GameManager.current_level_path == LEVEL_PATH and GameManager.has_checkpoint
			and GameManager.checkpoint_transform.origin.distance_to(Vector3(0, 0.1, 0)) < 0.05)
	await _discard_loaded_scene(loaded)
	level_4.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Laberintos
# ---------------------------------------------------------------------------

## Sigue el recorrido por tramos rectos, corriendo y frenando en cada esquina.
## Antes de un pincho se para en la casilla anterior y espera a poder cruzar.
## Anota cuándo se desbloquea la palanca y cuántos pinchos cruza.
func _walk_maze(player: Player, maze: Level5Maze, route: Array[Vector2i], jump_walls: bool,
		traps: Array[SpikeTrap], lever_time: Array[float], start_frame: int, label: String,
		crossed: Array[int]) -> bool:
	if route.is_empty():
		_check("%s: hay recorrido" % label, false)
		return false
	var spikes: Dictionary = {}
	for trap: SpikeTrap in traps:
		spikes[trap.get_meta("cell") as Vector2i] = trap
	var stops: Array[Vector2i] = []
	for i: int in range(1, route.size() - 1):
		if spikes.has(route[i + 1]) or route[i] - route[i - 1] != route[i + 1] - route[i]:
			stops.append(route[i])
	stops.append(route[route.size() - 1])

	var low_walls: Array[Vector2i] = []
	for wall: StaticBody3D in maze.get_low_walls():
		low_walls.append(wall.get_meta("cell") as Vector2i)
	var floor_y: float = maze.global_position.y
	var top_y: Array[float] = [-INF]
	for stop: Vector2i in stops:
		if not await _move_straight(maze, player, stop, jump_walls, low_walls, top_y):
			print("  %s: atascado yendo a %s (%s)" % [label, stop, player.global_position])
			return false
		if lever_time[0] < 0.0 and maze.is_unlocked():
			lever_time[0] = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second
		var index: int = route.find(stop)
		if index >= 0 and index + 1 < route.size() and spikes.has(route[index + 1]):
			var trap: SpikeTrap = spikes[route[index + 1]]
			var waited: float = await _wait_safe(func() -> bool: return _spike_safe(trap), 4.0)
			if waited < 0.0:
				return false
			crossed[0] += 1
	if not jump_walls:
		_check("%s: nunca se sube a un muro bajo" % label, top_y[0] - floor_y < 0.2)
	print("  %s: %d tramos rectos, %d pasos" % [label, stops.size(), route.size() - 1])
	return true


## Avanza en línea recta hasta el centro de una casilla, corriendo y frenando
## encima; con jump_walls salta cuando un muro bajo queda a JUMP_LOOKAHEAD.
func _move_straight(maze: Level5Maze, player: Player, cell: Vector2i, jump_walls: bool,
		low_walls: Array[Vector2i], top_y: Array[float]) -> bool:
	var target: Vector3 = maze.to_global(maze.cell_to_local(cell))
	var floor_y: float = maze.global_position.y
	var delta: Vector3 = target - player.global_position
	delta.y = 0.0
	if delta.length() < 0.3:
		return true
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
	return ok and _flat_distance(target, player.global_position) < 0.8


func _cell_at(maze: Level5Maze, world: Vector3) -> Vector2i:
	var local: Vector3 = maze.to_local(world)
	return START + Vector2i(roundi(local.x / Level5Data.CELL_SIZE), roundi(local.z / Level5Data.CELL_SIZE))


## Desde parado en la casilla anterior (a 3 m del centro del pincho), los
## pinchos no estarán arriba mientras la cápsula pisa su zona de golpe.
func _spike_safe(trap: SpikeTrap) -> bool:
	var dt: float = 1.0 / 60.0
	var distance: float = 0.0
	var v: float = 0.0
	var now: float = trap.get_time()
	var reach: float = 1.25 + PLAYER_RADIUS + 0.3
	for step: int in 120:
		var t: float = step * dt
		v = minf(v + ACCELERATION * dt, RUN_SPEED)
		distance += v * dt
		if absf(3.0 - distance) < reach and (trap.is_dangerous_at(now + t) or trap.is_dangerous_at(now + t + 0.1)):
			return false
		if distance > 3.0 + reach:
			return true
	return true


# ---------------------------------------------------------------------------
# Bot de parkour (mismas reglas que en las Fases 4 y 6)
# ---------------------------------------------------------------------------

## Espera hasta que "safe" sea cierto. Devuelve los segundos esperados o -1.
func _wait_safe(safe: Callable, max_seconds: float) -> float:
	var waited: float = 0.0
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		if safe.call():
			return waited
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
	return -1.0


## Cruce de la plataforma de una barredora desde parado en "x0" (X local de
## la sección), saltando en "takeoffs" (locales) sobre suelo llano. Margen de
## 0,25 m sobre el contacto real.
func _sweeper_safe(sweeper: Sweeper, section: Node3D, x0: float, takeoffs: Array) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var y: float = 0.0
	var vy: float = 0.0
	var on_floor: bool = true
	var next: int = 0
	var center: Vector3 = section.to_local(sweeper.global_position)
	var margin: float = 0.25
	var now: float = sweeper.get_time()
	for step: int in 240:
		var t: float = step * dt
		if on_floor:
			vx = minf(vx + ACCELERATION * dt, RUN_SPEED)
			if next < takeoffs.size() and x >= float(takeoffs[next]):
				vy = JUMP_VELOCITY
				on_floor = false
				next += 1
		else:
			vy -= GRAVITY * dt
			y += vy * dt
			if y <= 0.0 and vy < 0.0:
				y = 0.0
				on_floor = true
				if next >= takeoffs.size():
					return true
		x += vx * dt
		if y < 0.7 + margin:
			var dx: float = x - center.x
			var dz: float = LANE - center.z
			var angle: float = sweeper.get_angle_at(now + t)
			var along: float = dx * cos(angle) + dz * -sin(angle)
			var across: float = absf(dx * -sin(angle) - dz * cos(angle))
			if along > 0.0 and along < 3.2 + PLAYER_RADIUS + margin and across < 0.125 + PLAYER_RADIUS + margin:
				return false
	return true


## Carrera desde parado en "x0" (X local) a través de las franjas de los
## péndulos: ninguna hoja a la altura ni a lo ancho del carril (con margen).
func _pendulums_safe(pendulums: Array[Pendulum], section: Node3D, x0: float) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var strip: float = 0.15 + PLAYER_RADIUS + 0.2
	var last_x: float = -INF
	for pendulum: Pendulum in pendulums:
		last_x = maxf(last_x, section.to_local(pendulum.global_position).x)
	for step: int in 300:
		var t: float = step * dt
		vx = minf(vx + ACCELERATION * dt, RUN_SPEED)
		x += vx * dt
		for pendulum: Pendulum in pendulums:
			if absf(x - section.to_local(pendulum.global_position).x) < strip:
				var blade: Vector3 = pendulum.get_blade_position_at(pendulum.get_time() + t)
				if absf(blade.z - LANE) < 0.85 + PLAYER_RADIUS + 0.2 and blade.y - 0.85 < PLAYER_HEIGHT + 0.2:
					return false
		if x > last_x + strip:
			return true
	return true


## Corre hacia +X saltando al llegar a cada X de "edges" (mundo) hasta que
## "landed" se cumple en el suelo tras el último salto (o tras el lanzamiento
## de un trampolín si "after_pad").
func _run_jumps(player: Player, edges: Array, landed: Callable, max_seconds: float,
		after_pad: bool = false) -> Dictionary:
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var airborne_since_last: bool = edges.is_empty()
	var launched: bool = false
	var start_y: float = player.global_position.y
	var result: Dictionary = {"ok": false, "landing_x": -1.0, "end": Vector3.ZERO}
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		if not player.is_on_floor():
			airborne_since_last = true
			if after_pad and next >= edges.size() and player.velocity.y > 9.0:
				launched = true
		if next < edges.size() and player.is_on_floor() and pos.x >= float(edges[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
			airborne_since_last = false
			continue
		var done_jumping: bool = launched if after_pad else (next >= edges.size() and airborne_since_last)
		if done_jumping and player.is_on_floor() and landed.call(pos):
			result["ok"] = true
			result["landing_x"] = pos.x
			break
		if pos.y < start_y - 1.5:
			break
	_release_all()
	result["end"] = player.global_position
	return result


## Elevador: espera en la fija al inicio de la pausa de abajo, salta andando,
## se acerca al borde lejano mientras sube y salta en la pausa de arriba.
func _ride_elevator(player: Player, elevator: MovingPlatform, stand_x: float, jump_x: float,
		board_min_x: float, ride_x: float, leave_x: float, next_min_x: float,
		low_top: float, rise: float) -> Dictionary:
	var result: Dictionary = {"boarded": false, "lifted": false, "left_top": false}
	await _walk_to(player, 0, stand_x)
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
	await _walk_to(player, 0, ride_x)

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


## Anda por el eje "axis" (0 = X, 2 = Z) hasta "target", soltando a tiempo
## para frenar encima.
func _walk_to(player: Player, axis: int, target: float) -> void:
	if absf(target - player.global_position[axis]) < 0.1:
		return
	var sign_dir: float = signf(target - player.global_position[axis])
	var world_dir := Vector3.ZERO
	world_dir[axis] = sign_dir
	_press_world(player, world_dir)
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var remaining: float = (target - player.global_position[axis]) * sign_dir
		var speed: float = absf(player.velocity[axis])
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


func _settle() -> void:
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame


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


func _place(player: Player, position: Vector3) -> void:
	_release_all()
	player.set_physics_process(false)
	await get_tree().physics_frame
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	for i: int in 10:
		await get_tree().physics_frame


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


# ---------------------------------------------------------------------------
# Cambio de escena de las metas
# ---------------------------------------------------------------------------

## Un nodo vacío hace de escena actual: change_scene_to_file libera ese nodo
## en lugar de la prueba.
func _begin_scene_watch() -> void:
	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder


## Espera a que la escena actual pase a ser "expected_path" y la devuelve
## (o null si no llega en "max_seconds" de juego). Cuenta pasos de física:
## en headless a velocidad real los fotogramas de proceso van mucho más
## rápido que 60 por segundo. El nodo vacío puede estar ya liberado.
func _await_scene(expected_path: String, max_seconds: float) -> Node:
	var loaded: Node = null
	for i: int in int(max_seconds * Engine.physics_ticks_per_second):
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


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _hits(hazards: Array[Node]) -> int:
	var total: int = 0
	for hazard: Node in hazards:
		total += (hazard as Hazard).get_hit_count()
	return total


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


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
