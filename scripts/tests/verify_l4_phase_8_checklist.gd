extends Node3D
## Nivel 4 — Fase 8: checklist final.
##
## Comprueba los criterios de aceptación de docs/level_4/diseno.md §9 sobre el
## nivel ensamblado, con un Player real donde se puede, y la cadena de niveles
## (Nivel 1 → Nivel 2 → Nivel 3 → Nivel 4 → Nivel 5).
##
## Ejecutar en headless (con --fixed-fps 60 va más rápido que el tiempo real):
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_8.tscn --quit-after 40000

const LEVEL_1_PATH: String = "res://levels/level_1.tscn"
const LEVEL_2_PATH: String = "res://levels/level_2.tscn"
const LEVEL_3_PATH: String = "res://levels/level_3.tscn"
const LEVEL_4_PATH: String = "res://levels/level_4.tscn"
const LEVEL_5_PATH: String = "res://levels/level_5.tscn"
const PARKOUR_A: Vector3 = Vector3(52.5, 0, 30)
const PARKOUR_B: Vector3 = Vector3(136, 4.5, 54)
const START := Vector2i(1, 1)
const MAZE_1_LOW_WALLS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(5, 8), Vector2i(14, 11)]
const MAZE_2_LOW_WALLS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(8, 7)]
## Vértice medido de un lanzamiento de 13 m/s (3,84 m teóricos).
const PAD_APEX: float = 3.73
const DECELERATION: float = 28.0
const JUMP_LOOKAHEAD: float = 1.1

var _failures: int = 0
var _checks: int = 0
var _respawns: int = 0
var _player_physics: Dictionary = {}


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_read_player_physics()
	_test_jump_rules()
	_test_pad_rules()
	_test_mover_rules()
	_test_maze_rules()

	var level := (load(LEVEL_4_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 40:
		await get_tree().physics_frame
	var player := level.get_node("Player") as Player
	GameManager.respawn_started.connect(func() -> void: _respawns += 1)

	_test_level_hygiene(level)
	_test_checkpoints_on_fixed(level)
	await _test_jump_pads(level, player)
	await _test_jump_after_launch(level, player)
	await _test_elevators(level, player)
	await _test_mazes(level, player)
	await _test_parkour_a_falls(level, player)
	await _test_parkour_b_respawns(level, player)
	await _test_level_4_goal(level, player)

	_release_all()
	level.queue_free()
	await get_tree().process_frame
	await _test_level_chain()

	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 4 FASE 8: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Criterio 1 — Saltos normales ≤ 49 % del alcance en llano y subidas ≤ 0,6 m
# ---------------------------------------------------------------------------

func _read_player_physics() -> void:
	var probe := (load("res://prefabs/player/player.tscn") as PackedScene).instantiate() as Player
	_player_physics = {
		"jump": probe.jump_velocity,
		"gravity": probe.gravity,
		"run": probe.run_speed,
		"walk": probe.walk_speed,
		"lock": probe.launch_lock_time,
	}
	probe.free()
	_check_float("Física: salto 7,5 m/s", _player_physics.jump, 7.5)
	_check_float("Física: gravedad 22", _player_physics.gravity, 22.0)
	_check_float("Física: correr 6 m/s", _player_physics.run, 6.0)
	_check_float("Física: andar 4 m/s", _player_physics.walk, 4.0)


func _test_jump_rules() -> void:
	var air_time: float = 2.0 * float(_player_physics.jump) / float(_player_physics.gravity)
	var flat_reach: float = float(_player_physics.run) * air_time
	var tables: Dictionary = {
		"Parkour A": Level4Data.parkour_a_jumps(),
		"Parkour B": Level4Data.parkour_b_jumps(),
	}
	var normal: int = 0
	var pads: int = 0
	var worst: float = 0.0
	for table_name: String in tables:
		for jump: Dictionary in tables[table_name]:
			if jump.has("launch_velocity"):
				pads += 1
				continue
			var gap: float = float(jump.gap)
			var rise: float = float(jump.rise)
			normal += 1
			worst = maxf(worst, gap / flat_reach)
			var t: float = _air_time_to(rise, float(_player_physics.jump))
			_check("C1 %s %s: %.1f m = %.1f %% del alcance en llano, subida %.1f m" % [
				table_name, String(jump.name), gap, gap / flat_reach * 100.0, rise],
				gap / flat_reach <= 0.49 and rise <= 0.6 and gap < float(_player_physics.run) * t)
	_check_int("C1: saltos normales revisados (A1, A3-A6, B1, B3-B6, B8)", normal, 11)
	_check_int("C1: saltos con trampolín aparte (A2, B2, B7)", pads, 3)
	_check("C1: peor salto 48,9 % del alcance", absf(worst - 0.4889) < 0.001, "%.4f" % worst)


# ---------------------------------------------------------------------------
# Criterio 2 (datos) — trampolines
# ---------------------------------------------------------------------------

func _test_pad_rules() -> void:
	var pads: Array[Dictionary] = []
	pads.append_array(Level4Data.parkour_a_jump_pads())
	pads.append_array(Level4Data.parkour_b_jump_pads())
	_check_int("C2: trampolines en los datos", pads.size(), 3)
	var gravity: float = float(_player_physics.gravity)
	for pad: Dictionary in pads:
		var v: float = float(pad.launch_velocity)
		var apex: float = v * v / (2.0 * gravity)
		var t: float = _air_time_to(3.0, v)
		_check("C2 %s: vértice teórico %.2f m > 3 m de subida" % [String(pad.name), apex], apex > 3.0)
		_check("C2 %s: a +3 m llega a %.2f m corriendo y %.2f m andando (hueco 1 m, fondo 6 m)" % [
			String(pad.name), float(_player_physics.run) * t, float(_player_physics.walk) * t],
			float(_player_physics.walk) * t > 1.0 + 0.4 and float(_player_physics.run) * t < 1.0 + 6.0 - 0.4)
	_check("C3: el Player bloquea el salto %.2f s tras un lanzamiento" % float(_player_physics.lock),
		float(_player_physics.lock) > 0.0)


# ---------------------------------------------------------------------------
# Criterio 4 (datos) — pausas de las móviles y paradas de los elevadores
# ---------------------------------------------------------------------------

func _test_mover_rules() -> void:
	var air_time: float = 2.0 * float(_player_physics.jump) / float(_player_physics.gravity)
	var movers: Array[Dictionary] = []
	movers.append_array(Level4Data.parkour_a_moving_platforms())
	movers.append_array(Level4Data.parkour_b_moving_platforms())
	_check_int("C4: móviles en los datos (E1, M7, E2)", movers.size(), 3)
	for moving: Dictionary in movers:
		_check("C4: %s se detiene %.1f s ≥ tiempo de salto (%.2f s)" % [
			String(moving.name), float(moving.pause_time), air_time],
			float(moving.pause_time) >= air_time)
	# Cada elevador para abajo a ras de la fija donde se espera y arriba a ras
	# de la siguiente: no hay que esperar sobre él.
	var stops: Dictionary = {
		"E1": [Level4Data.TERRACE_TOP_Y, Level4Data.UPPER_TOP_Y],
		"E2": [Level4Data.B_ISLAND_TOP_Y, Level4Data.B_UPPER_TOP_Y],
	}
	for moving: Dictionary in movers:
		if not bool(moving.get("elevator", false)):
			continue
		var low: float = (moving.position as Vector3).y + float((moving.size as Vector3).y) * 0.5
		var high: float = low + (moving.travel as Vector3).y
		var expected: Array = stops[String(moving.name)]
		_check("C4 %s: para a ras de la fija de abajo (%.1f) y de la de arriba (%.1f)" % [
			String(moving.name), float(expected[0]), float(expected[1])],
			absf(low - float(expected[0])) < 0.001 and absf(high - float(expected[1])) < 0.001)


# ---------------------------------------------------------------------------
# Criterio 5 (datos) — laberintos
# ---------------------------------------------------------------------------

func _test_maze_rules() -> void:
	var mazes: Dictionary = {
		"Laberinto 1": [Level4Data.MAZE_1_MAP, 117.0, 81.0],
		"Laberinto 2": [Level4Data.MAZE_2_MAP, 111.0, 63.0],
	}
	for maze_name: String in mazes:
		var rows: PackedStringArray = Level2Data.parse_map(String(mazes[maze_name][0]))
		var walking: Array[Vector2i] = Level4Data.route(rows, false)
		var jumping: Array[Vector2i] = Level4Data.route(rows, true)
		var walk_m: float = float(walking.size() - 1) * Level4Data.CELL_SIZE
		var jump_m: float = float(jumping.size() - 1) * Level4Data.CELL_SIZE
		_check("C5 %s: se resuelve sin saltar muros bajos" % maze_name, not walking.is_empty())
		var crosses_wall: bool = walking.any(func(c: Vector2i) -> bool:
			return rows[c.y][c.x] == Level4Data.LOW_WALL_SYMBOL)
		_check("C5 %s: el recorrido andando no pisa ningún muro bajo" % maze_name, not crosses_wall)
		_check_float("C5 %s: recorrido andando (m)" % maze_name, walk_m, float(mazes[maze_name][1]))
		_check_float("C5 %s: recorrido saltando muros (m)" % maze_name, jump_m, float(mazes[maze_name][2]))


# ---------------------------------------------------------------------------
# Nivel ensamblado
# ---------------------------------------------------------------------------

func _test_level_hygiene(level: Node3D) -> void:
	_check_int("Nivel: un único Player", level.find_children("*", "Player", true, false).size(), 1)
	_check_int("Nivel: una única cámara", level.find_children("*", "Camera3D", true, false).size(), 1)
	var suspicious: Array[String] = []
	for node: Node in level.find_children("*", "", true, false):
		var lower: String = String(node.name).to_lower()
		if lower.contains("debug") or lower.contains("verify") or lower.contains("test"):
			suspicious.append(String(node.name))
	_check("Nivel: sin nodos de depuración o prueba", suspicious.is_empty(), str(suspicious))
	_check_int("Nivel: sin frágiles", level.find_children("*", "CrumblingPlatform", true, false).size(), 0)
	_check("Nivel: el proyecto sigue arrancando en el Nivel 1",
		ProjectSettings.get_setting("application/run/main_scene") == LEVEL_1_PATH)


## Criterio 4 (nivel): los checkpoints están sobre plataformas fijas.
func _test_checkpoints_on_fixed(level: Node3D) -> void:
	for path: String in ["ParkourA/Generated/CP1", "ParkourB/Generated/CP2", "ParkourB/Generated/CP3"]:
		var checkpoint := level.get_node(path) as Node3D
		var collider: Object = _ground_below(checkpoint.global_position)
		_check("C4: %s sobre una plataforma fija" % path.get_file(),
			collider is LevelPlatform, str(collider))


# ---------------------------------------------------------------------------
# Criterio 2 — trampolines en el nivel
# ---------------------------------------------------------------------------

func _test_jump_pads(level: Node3D, player: Player) -> void:
	var cases: Array = [
		["T1", "ParkourA/Generated/T1", "ParkourA/Generated/P1", "ParkourA/Generated/P2"],
		["T2", "ParkourB/Generated/T2", "ParkourB/Generated/J1", "ParkourB/Generated/J2"],
		["T3", "ParkourB/Generated/T3", "ParkourB/Generated/J3", "ParkourB/Generated/J4"],
	]
	_respawns = 0
	for case: Array in cases:
		var pad := level.get_node(String(case[1])) as JumpPad
		var source := level.get_node(String(case[2])) as Node3D
		var landing := level.get_node(String(case[3])) as Node3D
		var source_size: Vector3 = source.get("size") as Vector3
		var start: Vector3 = Vector3(source.global_position.x - source_size.x * 0.5 + 0.5,
			pad.global_position.y + 0.1, pad.global_position.z)
		for running: bool in [true, false]:
			await _place(player, start)
			var result: Dictionary = await _run_with_pad(player, pad, landing, running)
			var inside: float = player.global_position.x - (landing.global_position.x
				- (landing.get("size") as Vector3).x * 0.5)
			_check("C2 %s %s: un lanzamiento y queda sobre %s (%.2f m dentro, vértice %.2f m)" % [
				String(case[0]), "corriendo" if running else "andando", landing.name, inside,
				float(result.apex) - pad.global_position.y],
				bool(result.ok) and int(result.launches) == 1, str(result))

		# Un lanzamiento dura 2 × 13 / 22 = 1,18 s: en 3,5 s caben 3.
		var before: int = pad.get_launch_count()
		await _place(player, pad.global_position + Vector3(0, 0.1, 0))
		var min_y: float = INF
		var max_drift: float = 0.0
		for frame: int in int(3.3 * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			min_y = minf(min_y, player.global_position.y)
			max_drift = maxf(max_drift, Vector2(player.global_position.x - pad.global_position.x,
				player.global_position.z - pad.global_position.z).length())
		var launches: int = pad.get_launch_count() - before
		_check("C2 %s parado: vuelve a caer en el trampolín y se relanza (%d lanzamientos en 3,5 s, deriva %.2f m)" % [
			String(case[0]), launches, max_drift],
			launches >= 3 and max_drift < 0.2 and min_y > pad.global_position.y - 0.1)
	_check_int("C2: sin respawns con los trampolines", _respawns, 0)


# ---------------------------------------------------------------------------
# Criterio 3 — un salto pulsado tras el lanzamiento no recorta la altura
# ---------------------------------------------------------------------------

func _test_jump_after_launch(level: Node3D, player: Player) -> void:
	for path: String in ["ParkourA/Generated/T1", "ParkourB/Generated/T2", "ParkourB/Generated/T3"]:
		var pad := level.get_node(path) as JumpPad
		# Parado sobre el trampolín, pulsa salto en cada paso alterno durante
		# 20 pasos desde el lanzamiento (incluido el primero, aún "en el suelo").
		_release_all()
		player.set_physics_process(false)
		await get_tree().physics_frame
		player.global_position = pad.global_position + Vector3(0, 0.1, 0)
		player.velocity = Vector3.ZERO
		var launched: Array[bool] = [false]
		var on_launch := func(_body: Node3D) -> void: launched[0] = true
		pad.launched.connect(on_launch)
		player.set_physics_process(true)
		var apex: float = -INF
		var pressed_frames: int = 0
		for frame: int in int(4.0 * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			if launched[0]:
				if pressed_frames < 20:
					if pressed_frames % 2 == 0:
						Input.action_press("jump")
					else:
						Input.action_release("jump")
					pressed_frames += 1
				apex = maxf(apex, player.global_position.y)
				if pressed_frames >= 20 and player.velocity.y < 0.0:
					break
		pad.launched.disconnect(on_launch)
		_release_all()
		var height: float = apex - pad.global_position.y
		_check("C3 %s: pulsando salto tras el lanzamiento el vértice es %.2f m (sin recorte)" % [
			pad.name, height], launched[0] and absf(height - PAD_APEX) < 0.12, "%.2f" % height)
		for i: int in 60:
			await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Criterio 4 — elevadores y lanzadera
# ---------------------------------------------------------------------------

func _test_elevators(level: Node3D, player: Player) -> void:
	_respawns = 0
	var a: Vector3 = PARKOUR_A
	var b: Vector3 = PARKOUR_B
	var e1 := level.get_node("ParkourA/Generated/E1") as MovingPlatform
	var e2 := level.get_node("ParkourB/Generated/E2") as MovingPlatform
	var cases: Array = [
		["E1", e1, a + Vector3(20.5, 3.1, 0), [a.x + 21.7, a.x + 22.1, a.x + 24.0, a.x + 26.0,
			a.x + 26.6, a.x + 28.5, a.y + 3.0, 1.5]],
		["E2", e2, b + Vector3(30.5, 3.6, 0), [b.x + 32.2, b.x + 32.6, b.x + 34.5, b.x + 36.5,
			b.x + 37.1, b.x + 39.0, b.y + 3.5, 2.0]],
	]
	for case: Array in cases:
		var elevator: MovingPlatform = case[1]
		var args: Array = case[3]
		await _place(player, case[2])
		var ride: Dictionary = await _ride_elevator(player, elevator, float(args[0]), float(args[1]),
			float(args[2]), float(args[3]), float(args[4]), float(args[5]), float(args[6]), float(args[7]))
		var half_cycle: float = elevator.get_cycle_duration() * 0.5
		_check("C4 %s: se espera sobre una fija (%s)" % [case[0], ride.get("wait_on", "")],
			bool(ride.waited_on_fixed), str(ride))
		_check("C4 %s: se toma en la pausa de abajo (despega con desplazamiento %.3f, aterriza con %.3f)" % [
			case[0], float(ride.board_offset), float(ride.land_offset)],
			bool(ride.boarded) and float(ride.board_offset) < 0.001 and float(ride.land_offset) < 0.001,
			str(ride))
		_check("C4 %s: se deja en la pausa de arriba (desplazamiento %.3f) y llega a la fija" % [
			case[0], float(ride.leave_offset)],
			bool(ride.lifted) and bool(ride.left_top) and float(ride.leave_offset) > float(args[7]) - 0.001,
			str(ride))
		_check("C4 %s: %.2f s encima, sin esperar un ciclo (≤ %.1f s)" % [
			case[0], float(ride.time_on), half_cycle],
			float(ride.time_on) > 0.0 and float(ride.time_on) <= half_cycle, str(ride))

	# M7: se espera en J2 (fija), se sube en la pausa cercana, se viaja y se
	# baja a la Isla en la pausa lejana.
	var pb := level.get_node("ParkourB/Generated") as Node3D
	var m7 := pb.get_node("M7") as MovingPlatform
	await _place(player, b + Vector3(15.5, 3.1, 0))
	await _walk_to_x(player, b.x + 16.3)
	var wait_on: Object = _ground_below(player.global_position)
	var arrived: bool = await _wait_arrival(m7, Vector3.ZERO, 8.0)
	_check("C4 M7: se espera sobre J2, una fija", arrived and wait_on is LevelPlatform, str(wait_on))
	var ok: bool = await _run_jumps(player, [b.x + 17.0 - 0.35], _on_piece.bind(player, m7), 3.0)
	var boarded_frame: int = Engine.get_physics_frames()
	ok = ok and await _wait_arrival(m7, Vector3(4, 0, 0), 8.0)
	var takeoff_frame: Array[int] = [0]
	ok = ok and await _run_jumps(player, [b.x + 26.0 - 0.35], _on_piece.bind(player, pb.get_node("Isla")), 3.0,
		func() -> void: takeoff_frame[0] = Engine.get_physics_frames())
	var time_on_m7: float = float(takeoff_frame[0] - boarded_frame) / Engine.physics_ticks_per_second
	var limit: float = m7.get_travel_duration() + m7.pause_time
	_check("C4 M7: de J2 a la Isla con %.2f s encima (≤ recorrido + pausa, %.1f s)" % [time_on_m7, limit],
		ok and time_on_m7 > 0.0 and time_on_m7 <= limit, str(player.global_position))
	_check_int("C4: sin respawns en elevadores y lanzadera", _respawns, 0)


# ---------------------------------------------------------------------------
# Criterio 5 — laberintos con un Player real
# ---------------------------------------------------------------------------

func _test_mazes(level: Node3D, player: Player) -> void:
	_respawns = 0
	var cases: Array = [
		["Laberinto 1", "Maze1", false, MAZE_1_LOW_WALLS],
		["Laberinto 1", "Maze1", true, MAZE_1_LOW_WALLS],
		["Laberinto 2", "Maze2", false, MAZE_2_LOW_WALLS],
		["Laberinto 2", "Maze2", true, MAZE_2_LOW_WALLS],
	]
	for case: Array in cases:
		var maze := level.get_node(String(case[1])) as Level4Maze
		var jump_walls: bool = case[2]
		var label: String = "%s %s" % [case[0], "saltando muros" if jump_walls else "andando"]
		await _place(player, maze.to_global(maze.cell_to_local(START)) + Vector3(0, 0.1, 0))
		var started: int = Engine.get_physics_frames()
		var ok: bool = await _walk_maze(player, maze, jump_walls, case[3], label)
		var seconds: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
		var exit_point := maze.get_node("Exit") as Node3D
		_check("C5 %s: llega a la E (%.1f s)" % [label, seconds],
			ok and Vector2(player.global_position.x - exit_point.global_position.x,
				player.global_position.z - exit_point.global_position.z).length() < 2.0,
			str(player.global_position))
	_check_int("C5: sin respawns en los laberintos", _respawns, 0)


# ---------------------------------------------------------------------------
# Criterio 6 — caídas
# ---------------------------------------------------------------------------

## Parkour A: caer al foso no penaliza y se vuelve por la rampa a la repisa.
func _test_parkour_a_falls(level: Node3D, player: Player) -> void:
	var cases: Array = [["A3 (entre P2 y P3)", 17.5], ["A4 (entre P3 y E1)", 23.25]]
	for case: Array in cases:
		_respawns = 0
		var checkpoint_before: Vector3 = GameManager.checkpoint_transform.origin
		await _place(player, PARKOUR_A + Vector3(float(case[1]), 3.6, 0))
		await _wait_seconds(1.6)
		var local: Callable = func() -> Vector3: return player.global_position - PARKOUR_A
		_check("C6 A: cayendo en %s queda en el foso a Y = -2,5" % String(case[0]),
			absf(local.call().y - Level4Data.PIT_TOP_Y) < 0.1 and player.is_on_floor(), str(local.call()))
		var ok: bool = await _walk_until(player, Vector3.BACK, func() -> bool: return local.call().z >= 3.5, 3.0)
		ok = ok and await _walk_until(player, Vector3.LEFT, func() -> bool: return local.call().x <= 2.5, 8.0)
		_check("C6 A: desde %s sube por la rampa hasta la repisa" % String(case[0]),
			ok and absf(local.call().y) < 0.1 and player.is_on_floor(), str(local.call()))
		_check_int("C6 A: sin respawn al caer en %s" % String(case[0]), _respawns, 0)
		_check("C6 A: el checkpoint no cambia",
			GameManager.checkpoint_transform.origin.distance_to(checkpoint_before) < 0.01)


## Parkour B: caer reaparece en CP2 o CP3.
func _test_parkour_b_respawns(level: Node3D, player: Player) -> void:
	var b: Vector3 = PARKOUR_B
	var cases: Array = [
		["CP2", "B1 (entre CP2 y J1)", b + Vector3(2, 0.1, 0), b + Vector3(5, 0.1, 0)],
		["CP3", "B5 (entre la Isla y E2)", b + Vector3(30.5, 3.6, 0), b + Vector3(33.75, 3.6, 0)],
		["CP3", "B8 (entre J4 y META, la caída más alta)", b + Vector3(30.5, 3.6, 0), b + Vector3(51, 8.6, 0)],
	]
	for case: Array in cases:
		var checkpoint := level.get_node("ParkourB/Generated/%s" % String(case[0])) as Node3D
		await _place(player, case[2])
		await _wait_seconds(0.3)
		# Los checkpoints se activan una sola vez: CP3 ya se tocó con E2. Se
		# guarda a mano para reproducir el orden de una partida (CP2 → CP3).
		_check("C6 B: %s activo" % String(case[0]), bool(checkpoint.get("_active")))
		GameManager.set_checkpoint(checkpoint.global_transform)
		_respawns = 0
		var started: float = _now()
		await _place(player, case[3])
		var done: bool = await _wait_respawn(6.0)
		var elapsed: float = _now() - started
		for i: int in 20:
			await get_tree().physics_frame
		_check("C6 B: caer en %s reaparece en %s en %.2f s, de pie" % [case[1], case[0], elapsed],
			done and elapsed < 5.0 and _respawns == 1 and player.is_on_floor()
			and player.global_position.distance_to(checkpoint.global_position) < 0.3,
			str(player.global_position))


# ---------------------------------------------------------------------------
# Meta del Nivel 4 y criterio 7 — cadena de niveles
# ---------------------------------------------------------------------------

func _test_level_4_goal(level: Node3D, player: Player) -> void:
	var goal := level.get_node("ParkourB/Generated/Meta") as Level2Goal
	_check("Meta del Nivel 4: apunta al Nivel 5, que ya existe",
		goal.next_level == LEVEL_5_PATH and ResourceLoader.exists(LEVEL_5_PATH))
	# Desde la Fase 7 del Nivel 5 la meta carga level_5.tscn.
	_begin_scene_watch()
	await _place(player, goal.global_position + Vector3(0, 0.1, 0))
	var loaded: Node = await _await_scene(LEVEL_5_PATH)
	_check("Meta del Nivel 4: carga el Nivel 5", loaded != null)
	if loaded != null:
		var player_5 := loaded.get_node("Player") as Player
		_check("Meta del Nivel 4: el Nivel 5 arranca con el Player en la S, en el suelo",
			player_5.global_position.distance_to(Vector3.ZERO) < 0.1 and player_5.is_on_floor(),
			str(player_5.global_position))
		_check("Meta del Nivel 4: el GameManager registra el Nivel 5 con su checkpoint inicial",
			GameManager.current_level_path == LEVEL_5_PATH and GameManager.has_checkpoint
			and GameManager.checkpoint_transform.origin.distance_to(Vector3(0, 0.1, 0)) < 0.05)
	_check("Meta del Nivel 4: el jugador queda sobre la META a 13,5 m",
		player.is_on_floor() and absf(player.global_position.y - 13.5) < 0.05, str(player.global_position))
	await _discard_loaded_scene(loaded)


func _test_level_chain() -> void:
	var level_1 := (load(LEVEL_1_PATH) as PackedScene).instantiate() as Node3D
	var goals_1: Array[Node] = level_1.find_children("*", "", true, false).filter(
		func(n: Node) -> bool: return n.get("next_level") != null)
	_check("Cadena: la meta del Nivel 1 lleva al Nivel 2",
		not goals_1.is_empty() and String(goals_1[0].get("next_level")) == LEVEL_2_PATH)
	level_1.free()

	var level_2 := (load(LEVEL_2_PATH) as PackedScene).instantiate() as Node3D
	add_child(level_2)
	for i: int in 10:
		await get_tree().physics_frame
	var goal_2 := level_2.get_node("ParkourB/Generated/Meta") as Level2Goal
	_check("Cadena: la meta del Nivel 2 lleva al Nivel 3", goal_2.next_level == LEVEL_3_PATH)
	level_2.queue_free()
	await get_tree().process_frame

	var level_3 := (load(LEVEL_3_PATH) as PackedScene).instantiate() as Node3D
	add_child(level_3)
	for i: int in 40:
		await get_tree().physics_frame
	var goal_3 := level_3.get_node("ParkourB/Generated/Meta") as Level2Goal
	var player_3 := level_3.get_node("Player") as Player
	_check("C7: la meta del Nivel 3 apunta al Nivel 4", goal_3.next_level == LEVEL_4_PATH)
	_begin_scene_watch()
	await _place(player_3, goal_3.global_position + Vector3(0, 0.1, 0))
	var loaded: Node = await _await_scene(LEVEL_4_PATH)
	_check("C7: la meta del Nivel 3 carga el Nivel 4", loaded != null)
	if loaded != null:
		var player_4 := loaded.get_node("Player") as Player
		_check("C7: el Nivel 4 arranca con el Player en la S, en el suelo y sin farol",
			player_4.global_position.distance_to(Vector3.ZERO) < 0.1 and player_4.is_on_floor()
			and player_4.get_node_or_null("Lantern") == null, str(player_4.global_position))
		_check("C7: el GameManager registra el Nivel 4 con su checkpoint inicial",
			GameManager.current_level_path == LEVEL_4_PATH and GameManager.has_checkpoint
			and GameManager.checkpoint_transform.origin.distance_to(Vector3(0, 0.1, 0)) < 0.05)
	if is_instance_valid(level_3):
		level_3.queue_free()
	await _discard_loaded_scene(loaded)


# ---------------------------------------------------------------------------
# Laberintos (mismo bot que en la Fase 7)
# ---------------------------------------------------------------------------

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
		_check("C5 %s: pasa por encima de los muros bajos (cima %.2f m), %d pasos" % [
			label, top_y[0] - floor_y, route.size() - 1], absf(top_y[0] - floor_y - 0.8) < 0.05)
	else:
		_check("C5 %s: nunca se sube a un muro bajo, %d pasos" % [label, route.size() - 1],
			top_y[0] - floor_y < 0.2)
	return true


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
# Bot de parkour
# ---------------------------------------------------------------------------

## Va hacia +X (corriendo o andando) y deja que el trampolín lo lance.
## Termina de pie sobre "landing" o al caer.
func _run_with_pad(player: Player, pad: JumpPad, landing: Node3D, running: bool) -> Dictionary:
	var before: int = pad.get_launch_count()
	_press_world(player, Vector3.RIGHT)
	if running:
		Input.action_press("run")
	var ok: bool = false
	var apex: float = -INF
	for frame: int in int(8.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var pos: Vector3 = player.global_position
		if pad.get_launch_count() > before:
			apex = maxf(apex, pos.y)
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
		"apex": apex,
		"end": player.global_position,
	}


func _run_jumps(player: Player, takeoffs: Array, done: Callable, max_seconds: float,
		on_takeoff: Callable = Callable()) -> bool:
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
			if on_takeoff.is_valid():
				on_takeoff.call()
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
## Mide dónde se espera, el desplazamiento al subir y bajar y el tiempo encima.
func _ride_elevator(player: Player, elevator: MovingPlatform, stand_x: float, jump_x: float,
		board_min_x: float, ride_x: float, leave_x: float, next_min_x: float,
		low_top: float, rise: float) -> Dictionary:
	var result: Dictionary = {
		"waited_on_fixed": false, "boarded": false, "board_offset": -1.0, "land_offset": -1.0,
		"lifted": false, "left_top": false, "leave_offset": -1.0, "time_on": -1.0,
	}
	await _walk_to_x(player, stand_x)
	var wait_on: Object = _ground_below(player.global_position)
	result.wait_on = str(wait_on)
	result.waited_on_fixed = wait_on is LevelPlatform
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
			result.board_offset = _offset(elevator).y
			Input.action_press("jump")
			jump_held = true
			jumped = true
		if jumped and player.is_on_floor() and pos.x > board_min_x and pos.y > low_top - 0.1:
			result.boarded = true
			result.land_offset = _offset(elevator).y
			break
	_release_all()
	if not result.boarded:
		return result
	var boarded_frame: int = Engine.get_physics_frames()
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
			result.leave_offset = _offset(elevator).y
			result.time_on = float(Engine.get_physics_frames() - boarded_frame) / Engine.physics_ticks_per_second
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


## Lo primero que hay bajo "at" en la capa 1 (null si nada).
func _ground_below(at: Vector3) -> Object:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.5, 0), at + Vector3(0, -1, 0), 1))
	return hit.get("collider")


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


func _wait_respawn(max_seconds: float = 5.0) -> bool:
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if finished[0]:
			break
	GameManager.respawn_finished.disconnect(on_finished)
	await get_tree().physics_frame
	return finished[0]


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


func _wait_seconds(seconds: float) -> void:
	for i: int in int(ceil(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


func _now() -> float:
	return float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second


## Tiempo hasta volver a pasar por "rise" bajando con velocidad inicial "v".
func _air_time_to(rise: float, v: float) -> float:
	var gravity: float = float(_player_physics.gravity)
	return (v + sqrt(maxf(v * v - 2.0 * gravity * rise, 0.0))) / gravity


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


# ---------------------------------------------------------------------------
# Cambio de escena de las metas de los Niveles 3 y 4
# ---------------------------------------------------------------------------

## Un nodo vacío hace de escena actual: change_scene_to_file libera ese nodo
## en lugar de la prueba.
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
