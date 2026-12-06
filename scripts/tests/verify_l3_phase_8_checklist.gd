extends Node3D
## Nivel 3 — Fase 8: checklist final.
##
## Comprueba los criterios de aceptación de docs/level_3/diseno.md §9 sobre el
## nivel ensamblado, con un Player real donde se puede, y la cadena de niveles
## (Nivel 1 → Nivel 2 → Nivel 3 → Nivel 4).
##
## Ejecutar en headless (con --fixed-fps 60 va más rápido que el tiempo real):
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l3_phase_8.tscn --quit-after 40000

const LEVEL_1_PATH: String = "res://levels/level_1.tscn"
const LEVEL_2_PATH: String = "res://levels/level_2.tscn"
const LEVEL_3_PATH: String = "res://levels/level_3.tscn"
const LEVEL_4_PATH: String = "res://levels/level_4.tscn"
const PARKOUR_A: Vector3 = Vector3(52.5, 0, 30)
const PARKOUR_B: Vector3 = Vector3(132.5, 0, 48)
const TAKEOFF_MARGIN: float = 0.35
const DECELERATION: float = 28.0

var _failures: int = 0
var _checks: int = 0
var _respawns: int = 0
var _player_physics: Dictionary = {}


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_read_player_physics()
	_test_jump_rules()
	_test_crumbling_rules()
	_test_maze_rules()

	var level := (load(LEVEL_3_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 40:
		await get_tree().physics_frame
	var player := level.get_node("Player") as Player
	GameManager.respawn_started.connect(func() -> void: _respawns += 1)

	_test_level_hygiene(level)
	_test_checkpoints_on_fixed(level)
	await _test_levers_and_gates(level, player)
	await _test_walking_crossings(level, player)
	await _test_parkour_a_fall(level, player)
	await _test_parkour_b_respawns(level, player)
	await _test_restore_all_on_respawn(level, player)
	await _test_level_3_goal(level, player)

	_release_all()
	level.queue_free()
	await get_tree().process_frame
	await _test_level_chain()

	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 3 FASE 8: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Criterio 1 — Saltos ≤ 49 % del alcance en llano y subidas ≤ 0,6 m
# ---------------------------------------------------------------------------

func _read_player_physics() -> void:
	var probe := (load("res://prefabs/player/player.tscn") as PackedScene).instantiate() as Player
	_player_physics = {
		"jump": probe.jump_velocity,
		"gravity": probe.gravity,
		"run": probe.run_speed,
		"walk": probe.walk_speed,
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
		"Parkour A": Level3Data.parkour_a_jumps(),
		"Parkour B": Level3Data.parkour_b_jumps(),
	}
	var count: int = 0
	var worst: float = 0.0
	for table_name: String in tables:
		for jump: Dictionary in tables[table_name]:
			var gap: float = float(jump.gap)
			var rise: float = float(jump.rise)
			count += 1
			worst = maxf(worst, gap / flat_reach)
			var t: float = _air_time_to(rise)
			_check("C1 %s %s: %.1f m = %.1f %% del alcance en llano, subida %.1f m" % [
				table_name, String(jump.name), gap, gap / flat_reach * 100.0, rise],
				gap / flat_reach <= 0.49 and rise <= 0.6 and gap < float(_player_physics.run) * t)
	_check_int("C1: saltos obligatorios revisados", count, 16)
	_check("C1: peor salto 48,9 % del alcance", absf(worst - 0.4889) < 0.001, "%.4f" % worst)
	for table: Array in [Level3Data.parkour_b_moving_platforms()]:
		for moving: Dictionary in table:
			_check("C1: %s se detiene ≥ tiempo de salto (%.2f s)" % [String(moving.name), air_time],
				float(moving.pause_time) >= air_time)


# ---------------------------------------------------------------------------
# Criterios 2 y 3 — reglas de frágiles
# ---------------------------------------------------------------------------

func _test_crumbling_rules() -> void:
	var courses: Dictionary = {
		"Parkour A": ["Pad", "C1", "C2", "P2", "C3", "C4", "P3", "Pasarela"],
		"Parkour B": ["PlataformaCP2", "M5", "C5", "J1", "Isla", "M6", "J2", "C6", "C7", "META"],
	}
	for course_name: String in courses:
		var course: Array = courses[course_name]
		var consecutive: int = 0
		var max_consecutive: int = 0
		for i: int in course.size():
			var piece: String = course[i]
			if piece.begins_with("C") and piece != "CP2":
				consecutive += 1
				max_consecutive = maxi(max_consecutive, consecutive)
				if i + 1 < course.size():
					var next: String = course[i + 1]
					_check("C2 %s: %s no precede a una móvil (le sigue %s)" % [course_name, piece, next],
						not next.begins_with("M") or next == "META")
			else:
				consecutive = 0
		_check("C2 %s: como máximo 2 frágiles seguidas" % course_name, max_consecutive <= 2)


## Criterio 3 (cálculo): tras aterrizar quedan como mucho 2,5 m por recorrer.
func _crossing_time(size_x: float) -> float:
	return (size_x - 0.5) / float(_player_physics.walk)


# ---------------------------------------------------------------------------
# Criterio 5 (datos) — palanca imprescindible
# ---------------------------------------------------------------------------

func _test_maze_rules() -> void:
	var mazes: Dictionary = {"Laberinto 1": Level3Data.MAZE_1_MAP, "Laberinto 2": Level3Data.MAZE_2_MAP}
	for maze_name: String in mazes:
		var rows: PackedStringArray = Level2Data.parse_map(mazes[maze_name])
		var start: Vector2i = Level2Data.find_cell(rows, "S")
		var goal: Vector2i = Level2Data.find_cell(rows, "E")
		var lever: Vector2i = Level2Data.find_cell(rows, "L")
		var gate: Vector2i = Level2Data.find_cell(rows, "D")
		_check("C5 %s: sin la palanca la E es inalcanzable" % maze_name,
			Level3Data.find_path(rows, start, goal, false).is_empty())
		_check("C5 %s: la palanca se alcanza con el rastrillo cerrado" % maze_name,
			not Level3Data.find_path(rows, start, lever, false).is_empty())
		var open_path: Array[Vector2i] = Level3Data.find_path(rows, start, goal, true)
		_check("C5 %s: con el rastrillo abierto hay camino y pasa por él" % maze_name,
			not open_path.is_empty() and open_path.has(gate))
		_check("C5 %s: palanca fuera del camino principal" % maze_name, not open_path.has(lever))
		_check_int("C5 %s: 0 bucles" % maze_name, Level2Data.count_loops(rows), 0)
		var route: Array[Vector2i] = Level3Data.route(rows)
		var crossings: int = 0
		for cell: Vector2i in route:
			if Level3Data.degree(rows, cell) >= 3:
				crossings += 1
		_check("C5 %s: ≥ 3 cruces en el recorrido (%d)" % [maze_name, crossings], crossings >= 3)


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
	_check("Nivel: el proyecto sigue arrancando en el Nivel 1",
		ProjectSettings.get_setting("application/run/main_scene") == LEVEL_1_PATH)


## Criterio 2 (nivel): bajo cada checkpoint hay una plataforma fija.
func _test_checkpoints_on_fixed(level: Node3D) -> void:
	var space := get_world_3d().direct_space_state
	for path: String in ["ParkourA/Generated/CP1", "ParkourB/Generated/CP2", "ParkourB/Generated/CP3"]:
		var checkpoint := level.get_node(path) as Node3D
		var at: Vector3 = checkpoint.global_position
		var hit: Dictionary = space.intersect_ray(
			PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.5, 0), at + Vector3(0, -1, 0), 1))
		var collider: Object = hit.get("collider")
		_check("C2: %s sobre una plataforma fija" % path.get_file(),
			collider is LevelPlatform and not (collider is CrumblingPlatform),
			str(collider))


## Criterio 5 (nivel): la palanca abre el rastrillo y sigue abierto tras un respawn.
func _test_levers_and_gates(level: Node3D, player: Player) -> void:
	var space := get_world_3d().direct_space_state
	for maze_name: String in ["Maze1", "Maze2"]:
		var maze := level.get_node(maze_name) as Level3Maze
		var gate: Gate = maze.get_gates()[0]
		var lever: Lever = maze.get_levers()[0]
		var gate_at: Vector3 = gate.global_position + Vector3(0, 1, 0)
		var across: Vector3 = gate.global_transform.basis.z.normalized() * 2.8
		var blocked: bool = not space.intersect_ray(
			PhysicsRayQueryParameters3D.create(gate_at - across, gate_at + across, 1)).is_empty()
		_check("C5 %s: el rastrillo cerrado corta el paso" % maze_name, blocked)

		var rows: PackedStringArray = maze.get_rows()
		var lever_cell: Vector2i = Level2Data.find_cell(rows, "L")
		await _place(player, maze.to_global(maze.cell_to_local(lever_cell)) + Vector3(0, 0.1, 0))
		var activated: bool = false
		for i: int in 30:
			await get_tree().physics_frame
			if lever.is_activated():
				activated = true
				break
		_check("C5 %s: el jugador activa la palanca al tocarla" % maze_name, activated)
		await _wait_seconds(1.4)
		var open: bool = space.intersect_ray(
			PhysicsRayQueryParameters3D.create(gate_at - across, gate_at + across, 1)).is_empty()
		_check("C5 %s: el rastrillo se abre" % maze_name, gate.is_passable() and open)

	GameManager.request_respawn()
	await _wait_respawn()
	for maze_name: String in ["Maze1", "Maze2"]:
		var maze := level.get_node(maze_name) as Level3Maze
		_check("C5 %s: tras un respawn el rastrillo sigue abierto" % maze_name,
			maze.is_unlocked() and maze.get_gates()[0].is_passable())
	_respawns = 0


## Criterio 3: cada frágil se cruza andando antes de caer; y se comprueba con
## el jugador andando (sin correr) por el Parkour A y por C6 → C7 → META.
func _test_walking_crossings(level: Node3D, player: Player) -> void:
	for node: Node in level.find_children("*", "CrumblingPlatform", true, false):
		var platform := node as CrumblingPlatform
		var t: float = _crossing_time(platform.size.x)
		_check("C3: %s se cruza andando en %.3f s < %.2f s" % [platform.name, t, platform.collapse_delay],
			t < platform.collapse_delay)

	await _reset_crumbling(level)
	await _place(player, PARKOUR_A + Vector3(1.0, 0.1, 0))
	var takeoffs: Array = []
	for edge: float in [4.0, 8.5, 13.0, 19.0, 24.0, 29.0]:
		takeoffs.append(PARKOUR_A.x + edge - 0.25)
	var pasarela := level.get_node("ParkourA/Generated/Pasarela") as Node3D
	var ok: bool = await _run_jumps(player, takeoffs,
		func() -> bool: return _on_piece(player, pasarela) and player.global_position.x >= PARKOUR_A.x + 37.0,
		10.0, false)
	_check("C3: andando, cruza C1-C4 del Parkour A sin caer", ok, str(player.global_position))

	await _reset_crumbling(level)
	var j2 := level.get_node("ParkourB/Generated/J2") as Node3D
	var meta := level.get_node("ParkourB/Generated/META") as Node3D
	# La meta se desarma mientras tanto: llegar a ella cargaría el Nivel 4.
	# C7 la vuelve a armar y comprueba el cambio de nivel.
	var goal := level.get_node("ParkourB/Generated/Meta") as Level2Goal
	goal.set("_triggered", true)
	await _place(player, j2.global_position + Vector3(-1.5, 0.35, 0))
	ok = await _run_jumps(player,
		[PARKOUR_B.x + 41.0 - 0.25, PARKOUR_B.x + 46.0 - 0.25, PARKOUR_B.x + 51.0 - 0.25],
		func() -> bool: return _on_piece(player, meta) and player.global_position.x >= PARKOUR_B.x + 53.8,
		6.0, false)
	_check("C3: andando, cruza C6 y C7 del Parkour B hasta META", ok, str(player.global_position))
	_check_int("C3: sin respawns andando", _respawns, 0)


## Criterio 6 (A): caer al foso no penaliza y se vuelve por la rampa.
func _test_parkour_a_fall(level: Node3D, player: Player) -> void:
	await _reset_crumbling(level)
	_respawns = 0
	await _place(player, PARKOUR_A + Vector3(7.0, 0.1, 0))
	await _wait_seconds(1.6)
	var local: Callable = func() -> Vector3: return player.global_position - PARKOUR_A
	_check("C6 A: al caer C1, el jugador queda en el foso a Y = -2,5",
		absf(local.call().y - Level3Data.PIT_TOP_Y) < 0.1 and player.is_on_floor(), str(local.call()))
	var ok: bool = await _walk_until(player, Vector3.RIGHT, func() -> bool: return local.call().x >= 10.4, 4.0)
	ok = ok and await _walk_until(player, Vector3.BACK, func() -> bool: return local.call().z >= 3.5, 3.0)
	ok = ok and await _walk_until(player, Vector3.LEFT, func() -> bool: return local.call().x <= 2.5, 5.0)
	_check("C6 A: sube por la rampa hasta la repisa", ok and absf(local.call().y) < 0.1, str(local.call()))
	_check_int("C6 A: sin respawn", _respawns, 0)


## Criterio 6 (B): caer en el Parkour B reaparece en CP2 o CP3.
func _test_parkour_b_respawns(level: Node3D, player: Player) -> void:
	var cases: Array = [
		["CP2", "C5", "ParkourB/Generated/CP2"],
		["CP3", "C6", "ParkourB/Generated/CP3"],
	]
	for case: Array in cases:
		await _reset_crumbling(level)
		await _wait_seconds(1.2)
		var checkpoint := level.get_node(String(case[2])) as Node3D
		GameManager.set_checkpoint(checkpoint.global_transform)
		var platform := level.get_node("ParkourB/Generated/%s" % String(case[1])) as CrumblingPlatform
		var started: float = _now()
		await _place(player, platform.global_position + Vector3(0, 0.35, 0))
		var done: bool = await _wait_respawn(6.0)
		var elapsed: float = _now() - started
		_check("C6 B: caer desde %s reaparece en %s en %.2f s (< 5 s)" % [case[1], case[0], elapsed],
			done and elapsed < 5.0
			and player.global_position.distance_to(checkpoint.global_position) < 0.3,
			str(player.global_position))
		_check("C4: %s ya está restaurada al reaparecer" % String(case[1]),
			platform.is_solid() and platform.get_state() == CrumblingPlatform.State.IDLE)


## Criterio 4: con todas las frágiles caídas, un respawn las restaura todas.
func _test_restore_all_on_respawn(level: Node3D, player: Player) -> void:
	await _wait_seconds(1.2)
	var platforms: Array[Node] = level.find_children("*", "CrumblingPlatform", true, false)
	for node: Node in platforms:
		(node as CrumblingPlatform).trigger()
	await _wait_seconds(0.8)
	var all_down: bool = platforms.all(func(n: Node) -> bool: return not (n as CrumblingPlatform).is_solid())
	_check("C4: las 7 frágiles han caído", all_down)
	GameManager.request_respawn()
	var done: bool = await _wait_respawn()
	_check("C4: tras el respawn las 7 frágiles están restauradas",
		done and platforms.all(func(n: Node) -> bool:
			var p := n as CrumblingPlatform
			return p.is_solid() and p.get_state() == CrumblingPlatform.State.IDLE))


## Criterio 7 (Nivel 3): la meta carga el Nivel 4.
func _test_level_3_goal(level: Node3D, player: Player) -> void:
	_check("C7: el Nivel 4 existe", ResourceLoader.exists(LEVEL_4_PATH))
	await _wait_seconds(1.2)
	var goal := level.get_node("ParkourB/Generated/Meta") as Level2Goal
	_check("C7: la meta del Nivel 3 apunta al Nivel 4", goal.next_level == LEVEL_4_PATH)
	# C3 dejó la meta desarmada: se rearma para comprobar el cambio de nivel.
	goal.set("_triggered", false)
	_begin_scene_watch()
	await _place(player, goal.global_position + Vector3(0, 0.1, 0))
	var loaded: Node = await _await_scene(LEVEL_4_PATH)
	_check("C7: la meta del Nivel 3 carga el Nivel 4", loaded != null)
	if loaded != null:
		var player_4 := loaded.get_node("Player") as Player
		_check("C7: el Nivel 4 arranca con el Player en la S y en el suelo",
			player_4.global_position.distance_to(Vector3.ZERO) < 0.1 and player_4.is_on_floor(),
			str(player_4.global_position))
		_check("C7: el GameManager registra el Nivel 4 con su checkpoint inicial",
			GameManager.current_level_path == LEVEL_4_PATH and GameManager.has_checkpoint)
	await _discard_loaded_scene(loaded)


# ---------------------------------------------------------------------------
# Criterio 7 — cadena de niveles
# ---------------------------------------------------------------------------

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
	var goal := level_2.get_node("ParkourB/Generated/Meta") as Level2Goal
	var player_2 := level_2.get_node("Player") as Player
	_check("C7: la meta del Nivel 2 apunta al Nivel 3", goal.next_level == LEVEL_3_PATH)

	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder
	player_2.global_position = goal.global_position + Vector3(0, 0.1, 0)
	player_2.velocity = Vector3.ZERO
	var loaded: Node = null
	for i: int in 240:
		await get_tree().process_frame
		var current: Node = get_tree().current_scene
		if current != null and current != placeholder and current.scene_file_path == LEVEL_3_PATH:
			loaded = current
			break
	for i: int in 40:
		await get_tree().physics_frame
	_check("C7: la meta del Nivel 2 carga el Nivel 3", loaded != null)
	if loaded != null:
		var player_3 := loaded.get_node("Player") as Player
		_check("C7: el Nivel 3 arranca con el Player en la S, en el suelo y con farol",
			player_3.global_position.distance_to(Vector3.ZERO) < 0.1 and player_3.is_on_floor()
			and player_3.get_node_or_null("Lantern") != null, str(player_3.global_position))
		_check("C7: el GameManager registra el Nivel 3 con su checkpoint inicial",
			GameManager.current_level_path == LEVEL_3_PATH and GameManager.has_checkpoint)
		loaded.queue_free()
	if is_instance_valid(placeholder):
		placeholder.queue_free()
	get_tree().current_scene = self
	level_2.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Bot y utilidades
# ---------------------------------------------------------------------------

func _run_jumps(player: Player, takeoffs: Array, done: Callable, max_seconds: float,
		running: bool = true) -> bool:
	_press_world(player, Vector3.RIGHT)
	if running:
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


func _on_piece(player: Player, piece: Node3D) -> bool:
	var size: Vector3 = piece.get("size") as Vector3
	var center: Vector3 = piece.global_position
	var pos: Vector3 = player.global_position
	return (
		absf(pos.x - center.x) <= size.x * 0.5
		and absf(pos.z - center.z) <= size.z * 0.5
		and absf(pos.y - (center.y + size.y * 0.5)) < 0.15
	)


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


func _reset_crumbling(level: Node3D) -> void:
	for node: Node in level.find_children("*", "CrumblingPlatform", true, false):
		(node as CrumblingPlatform).reset()
	await get_tree().physics_frame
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


func _air_time_to(rise: float) -> float:
	var jump: float = float(_player_physics.jump)
	var gravity: float = float(_player_physics.gravity)
	return (jump + sqrt(maxf(jump * jump - 2.0 * gravity * rise, 0.0))) / gravity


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
