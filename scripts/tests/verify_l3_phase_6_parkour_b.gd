extends Node3D
## Nivel 3 — Fase 6: verificación del Parkour B «La Grieta Azul».
##
## Comprueba datos, reglas de diseño, geometría generada, vacío real, meta y
## KillZone, y recorre la sección entera con un Player real dirigido por
## acciones de entrada: espera las pausas de M5 y M6, cruza las frágiles,
## activa CP3 y llega a la meta. Después prueba los respawns en CP2 y CP3.
##
## Ejecutar en headless:
##   godot --headless --path . res://levels/_verify_l3_phase_6.tscn --quit-after 12000

const SECTION_PATH: String = "res://levels/level_3/parkour_b.tscn"
const TEST_PATH: String = "res://levels/level_3/tests/test_parkour_b.tscn"
const NEXT_LEVEL: String = "res://levels/level_4.tscn"

const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const TAKEOFF_MARGIN: float = 0.35

## Orden del recorrido. M5 aparece con su extremo cercano y su extremo lejano.
const COURSE: Array[String] = [
	"PlataformaCP2", "M5", "C5", "J1", "Isla", "M6", "J2", "C6", "C7", "META",
]
const CRUMBLING_NAMES: Array[String] = ["C5", "C6", "C7"]
const MOVING_NAMES: Array[String] = ["M5", "M6"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_playthrough()

	_release_all()
	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 3 FASE 6: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos y reglas
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level3Data.parkour_b_platforms()
	var moving: Array[Dictionary] = Level3Data.parkour_b_moving_platforms()
	var crumbling: Array[Dictionary] = Level3Data.parkour_b_crumbling()
	var checkpoints: Array[Dictionary] = Level3Data.parkour_b_checkpoints()
	var jumps: Array[Dictionary] = Level3Data.parkour_b_jumps()
	var goals: Array[Dictionary] = Level3Data.parkour_b_goals()

	_check_int("Datos: fijas", platforms.size(), 5)
	_check_int("Datos: móviles", moving.size(), 2)
	_check_int("Datos: frágiles", crumbling.size(), 3)
	_check_int("Datos: checkpoints", checkpoints.size(), 2)
	_check_int("Datos: saltos", jumps.size(), 9)
	_check_int("Datos: metas", goals.size(), 1)
	_check_int("Datos: rieles", Level3Data.parkour_b_rails().size(), 2)

	var expected: Dictionary = {
		"PlataformaCP2": [2.0, Vector3(4, 0.5, 4), 0.0],
		"M5": [7.5, Vector3(3, 0.5, 3), 0.0],
		"C5": [16.5, Vector3(3, 0.5, 3), 0.0],
		"J1": [21.5, Vector3(3, 0.5, 3), 0.5],
		"Isla": [27.5, Vector3(5, 0.5, 5), 1.0],
		"M6": [33.5, Vector3(3, 0.5, 4), 1.0],
		"J2": [39.0, Vector3(4, 0.5, 4), 1.0],
		"C6": [44.5, Vector3(3, 0.5, 3), 1.0],
		"C7": [49.5, Vector3(3, 0.5, 3), 1.0],
		"META": [55.0, Vector3(4, 0.5, 4), 1.0],
	}
	for piece: String in COURSE:
		var entry: Dictionary = _course_entry(piece)
		_check("Datos: %s existe" % piece, not entry.is_empty())
		if entry.is_empty():
			continue
		var values: Array = expected[piece]
		_check_float("Datos: %s centro X" % piece, _vec(entry, "position").x, float(values[0]))
		_check_float("Datos: %s en la línea central" % piece, _vec(entry, "position").z, 0.0)
		_check_vector("Datos: %s tamaño" % piece, _vec(entry, "size"), values[1] as Vector3)
		_check_float("Datos: %s superficie" % piece, _top(entry), float(values[2]))

	var m5: Dictionary = _entry(moving, "M5")
	var m6: Dictionary = _entry(moving, "M6")
	_check_vector("Datos: M5 travel", _vec(m5, "travel"), Vector3(4, 0, 0))
	_check_float("Datos: M5 velocidad", float(m5.speed), 2.0)
	_check_float("Datos: M5 pausa", float(m5.pause_time), 0.8)
	_check("Datos: M5 no centrada y sin suavizado", not bool(m5.centered) and not bool(m5.smooth))
	_check_vector("Datos: M6 travel", _vec(m6, "travel"), Vector3(0, 0, 4))
	_check_float("Datos: M6 velocidad", float(m6.speed), 1.5)
	_check_float("Datos: M6 pausa", float(m6.pause_time), 0.8)
	_check_float("Datos: M6 phase", float(m6.phase), 0.5)
	_check("Datos: M6 centrada y sin suavizado", bool(m6.centered) and not bool(m6.smooth))

	# Huecos y desniveles desde la geometría (M5 en su extremo cercano para B1
	# y en el lejano para B2).
	var lefts: Array[float] = []
	var rights: Array[float] = []
	for piece: String in COURSE:
		var entry: Dictionary = _course_entry(piece)
		lefts.append(_left(entry))
		rights.append(_right(entry))
	var m5_far_right: float = _right(m5) + _vec(m5, "travel").x
	var gaps: Array[float] = []
	var rises: Array[float] = []
	for i: int in COURSE.size() - 1:
		var from_right: float = m5_far_right if COURSE[i] == "M5" else rights[i]
		gaps.append(lefts[i + 1] - from_right)
		rises.append(_top(_course_entry(COURSE[i + 1])) - _top(_course_entry(COURSE[i])))
	for i: int in mini(gaps.size(), jumps.size()):
		var jump_name: String = String(jumps[i].name)
		_check_float("Datos: %s hueco = geometría" % jump_name, float(jumps[i].gap), gaps[i])
		_check_float("Datos: %s desnivel = geometría" % jump_name, float(jumps[i].rise), rises[i])

	var air_time: float = 2.0 * JUMP_VELOCITY / GRAVITY
	var run_reach: float = RUN_SPEED * air_time
	for i: int in gaps.size():
		var t_land: float = _air_time_to(rises[i])
		var reach: float = RUN_SPEED * t_land
		_check("Reglas: %s ≤ 49 %% del alcance en llano" % String(jumps[i].name),
			gaps[i] / run_reach <= 0.49)
		_check("Reglas: %s ≤ 55 %% del alcance real (%.2f m)" % [String(jumps[i].name), reach],
			gaps[i] / reach <= 0.55)
		_check("Reglas: %s sube ≤ 0,6 m" % String(jumps[i].name), rises[i] <= 0.6)
	_check("Reglas: M5 pausa ≥ tiempo de salto", float(m5.pause_time) >= air_time)
	_check("Reglas: M6 pausa ≥ tiempo de salto", float(m6.pause_time) >= air_time)

	var consecutive: int = 0
	var max_consecutive: int = 0
	for i: int in COURSE.size():
		if CRUMBLING_NAMES.has(COURSE[i]):
			consecutive += 1
			max_consecutive = maxi(max_consecutive, consecutive)
			if i + 1 < COURSE.size():
				_check("Reglas: %s no precede a una móvil" % COURSE[i],
					not MOVING_NAMES.has(COURSE[i + 1]))
				_check("Reglas: salto desde %s ≤ 2,0 m" % COURSE[i], gaps[i] <= 2.0)
		else:
			consecutive = 0
	_check_int("Reglas: como máximo 2 frágiles seguidas", max_consecutive, 2)

	var j2: Dictionary = _entry(platforms, "J2")
	_check("Reglas: el destino de la lateral M6 (J2) mide ≥ 4 × 4",
		_vec(j2, "size").x >= 4.0 and _vec(j2, "size").z >= 4.0)

	var cp2: Dictionary = _entry(checkpoints, "CP2")
	var cp3: Dictionary = _entry(checkpoints, "CP3")
	_check_vector("Datos: CP2", _vec(cp2, "position"), Vector3(2, 0, 0))
	_check_vector("Datos: CP3", _vec(cp3, "position"), Vector3(27.5, 1, 0))
	_check("Reglas: CP2 sobre PlataformaCP2 (fija)", _covers(_entry(platforms, "PlataformaCP2"), _vec(cp2, "position")))
	_check("Reglas: CP3 sobre la isla (fija)", _covers(_entry(platforms, "Isla"), _vec(cp3, "position")))
	for checkpoint: Dictionary in [cp2, cp3]:
		var on_crumbling: bool = false
		for c: Dictionary in crumbling:
			on_crumbling = on_crumbling or _covers(c, _vec(checkpoint, "position"))
		_check("Reglas: %s no está sobre una frágil" % String(checkpoint.name), not on_crumbling)

	var goal: Dictionary = goals[0]
	_check_vector("Datos: meta en el centro de META a Y = 1", _vec(goal, "position"), Vector3(55, 1, 0))
	var meta: Dictionary = _entry(platforms, "META")
	_check("Datos: META con borde dorado",
		meta.get("edge_material") != null
		and (meta.edge_material as Material).resource_path.ends_with("mat_goal.tres"))


# ---------------------------------------------------------------------------
# Sección generada
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var section := (load(SECTION_PATH) as PackedScene).instantiate() as Level3Section
	_check("Sección: carga como Level3Section", section != null)
	if section == null:
		return
	add_child(section)
	await get_tree().process_frame
	await get_tree().physics_frame

	_check("Sección: clave parkour_b", section.section_key == "parkour_b")
	_check_int("Sección: fijas", section.platform_table.size(), 5)
	_check_int("Sección: móviles", section.moving_platform_table.size(), 2)
	_check_int("Sección: frágiles", section.crumbling_table.size(), 3)
	_check_int("Sección: sin rampas", section.ramp_table.size(), 0)
	_check("Sección: saltos válidos", section.validate_jumps())
	_check_vector("Sección: Entry", (section.get_node("Entry") as Node3D).position, Vector3(0, 0.1, 0))
	_check_vector("Sección: Exit", (section.get_node("Exit") as Node3D).position, Vector3(57, 1.1, 0))

	var zone := section.get_node_or_null("KillZone") as KillZone
	_check("Sección: KillZone local", zone != null)
	if zone != null:
		_check_float("Sección: KillZone cara superior a Y = -5",
			zone.position.y + zone.size.y * 0.5, -5.0)
		_check("Sección: KillZone cubre todo el recorrido",
			zone.position.x - zone.size.x * 0.5 <= -3.0
			and zone.position.x + zone.size.x * 0.5 >= 60.0
			and zone.size.z >= 20.0)
		_check_int("Sección: KillZone capa", zone.collision_layer, 4)
		_check_int("Sección: KillZone máscara", zone.collision_mask, 2)
	var env := section.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check("Sección: entorno de cueva con niebla",
		env != null and env.environment.fog_enabled
		and env.environment.background_mode == Environment.BG_COLOR)

	var generated := section.get_node("Generated") as Node3D
	for piece: String in ["PlataformaCP2", "J1", "Isla", "J2", "META"]:
		var node := generated.get_node_or_null(piece) as LevelPlatform
		_check("Generado: %s fija" % piece, node != null)
		if node == null:
			continue
		_check_vector("Generado: %s posición" % piece, node.position,
			_vec(_entry(Level3Data.parkour_b_platforms(), piece), "position"))
		var edge: String = "mat_goal.tres" if piece == "META" else "mat_edge_orange.tres"
		_check("Generado: %s borde %s" % [piece, edge],
			node.edge_material != null and node.edge_material.resource_path.ends_with(edge))
		_check("Generado: %s roca oscura" % piece,
			node.surface_material != null
			and node.surface_material.resource_path.ends_with("mat_rock_dark.tres"))
	for piece: String in MOVING_NAMES:
		var node := generated.get_node_or_null(piece) as MovingPlatform
		_check("Generado: %s móvil" % piece, node != null)
		if node == null:
			continue
		var data: Dictionary = _entry(Level3Data.parkour_b_moving_platforms(), piece)
		_check_vector("Generado: %s base" % piece, node.get("_base_position") as Vector3,
			_vec(data, "position"))
		_check_vector("Generado: %s travel" % piece, node.travel, _vec(data, "travel"))
		_check_float("Generado: %s pausa" % piece, node.pause_time, float(data.pause_time))
		_check("Generado: %s borde violeta" % piece,
			node.edge_material != null
			and node.edge_material.resource_path.ends_with("mat_edge_violet.tres"))
	for piece: String in CRUMBLING_NAMES:
		var node := generated.get_node_or_null(piece) as CrumblingPlatform
		_check("Generado: %s frágil" % piece, node != null)
		if node == null:
			continue
		_check_vector("Generado: %s posición" % piece, node.position,
			_vec(_entry(Level3Data.parkour_b_crumbling(), piece), "position"))
		_check("Generado: %s borde cian" % piece,
			node.edge_material != null
			and node.edge_material.resource_path.ends_with("mat_edge_cyan.tres"))
		_check("Generado: %s se restaura al reaparecer" % piece, node.reset_on_respawn)
	for name: String in ["CP2", "CP3"]:
		_check("Generado: %s" % name, generated.get_node_or_null(name) is Level2Checkpoint)
	for name: String in ["RailM5", "RailM6"]:
		_check("Generado: %s" % name, generated.get_node_or_null(name) != null)

	var goal := generated.get_node_or_null("Meta") as Level2Goal
	_check("Generado: meta", goal != null)
	if goal != null:
		_check_vector("Generado: meta posición", goal.position, Vector3(55, 1, 0))
		_check("Generado: meta lleva al Nivel 4", goal.next_level == NEXT_LEVEL)
		_check("Generado: mensaje «Nivel 4 próximamente»",
			goal.message == "Nivel 4 próximamente")
		_check("Generado: meta con sonido", goal.finish_sound != null)
	_check("El Nivel 4 ya existe (la meta lo carga)", ResourceLoader.exists(NEXT_LEVEL))

	# Vacío real: bajo cada hueco no hay nada en la capa 1 hasta Y = -20.
	var space := get_world_3d().direct_space_state
	var void_hits: int = 0
	var void_points: Array[float] = [5.0, 14.0, 19.0, 24.0, 31.0, 36.0, 42.0, 47.0, 52.0]
	for x: float in void_points:
		var query := PhysicsRayQueryParameters3D.create(Vector3(x, 3, 0), Vector3(x, -20, 0), 1)
		if not space.intersect_ray(query).is_empty():
			void_hits += 1
			print("  hay algo bajo X = %.1f" % x)
	_check_int("Vacío: ningún suelo bajo los 9 huecos", void_hits, 0)

	section.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Recorrido con un Player real
# ---------------------------------------------------------------------------

func _test_playthrough() -> void:
	var scene := (load(TEST_PATH) as PackedScene).instantiate() as Node3D
	add_child(scene)
	await get_tree().process_frame
	for i: int in 30:
		await get_tree().physics_frame

	var player := scene.get_node_or_null("Player") as Player
	var section := scene.get_node_or_null("ParkourB") as Level3Section
	_check("Prueba: Player y sección", player != null and section != null)
	if player == null or section == null:
		return
	var generated := section.get_node("Generated") as Node3D
	var m5 := generated.get_node("M5") as MovingPlatform
	var m6 := generated.get_node("M6") as MovingPlatform
	var cp2 := generated.get_node("CP2") as Level2Checkpoint
	var cp3 := generated.get_node("CP3") as Level2Checkpoint
	var crumbling: Array[CrumblingPlatform] = []
	for piece: String in CRUMBLING_NAMES:
		crumbling.append(generated.get_node(piece) as CrumblingPlatform)

	_check("Prueba: farol", player.get_node_or_null("Lantern") is OmniLight3D)
	_check("Prueba: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Prueba: Player sobre CP2 sin deriva",
		player.global_position.distance_to(Vector3(2, 0, 0)) < 0.15 and player.is_on_floor(),
		str(player.global_position))
	_check("Prueba: CP2 activado al empezar",
		GameManager.checkpoint_transform.origin.distance_to(cp2.global_position) < 0.6)

	var respawns: Array[int] = [0]
	var on_respawn := func() -> void: respawns[0] += 1
	GameManager.respawn_started.connect(on_respawn)
	var collapsed: Array[int] = [0]
	for platform: CrumblingPlatform in crumbling:
		platform.collapsed.connect(func() -> void: collapsed[0] += 1)

	# B1: esperar en el borde de CP2 a que M5 llegue a su extremo cercano.
	await _place(player, Vector3(3.5, 0.1, 0.0))
	var arrived: bool = await _wait_arrival(m5, Vector3.ZERO, 8.0)
	_check("Bot: M5 llega a su pausa cercana", arrived)
	var ok: bool = await _run_jumps(player, [4.0 - TAKEOFF_MARGIN], _on_piece.bind(player, m5), 3.0)
	_check("Bot B1: salta de CP2 a M5 en pausa", ok, str(player.global_position))

	# M5 lleva al jugador al extremo lejano; allí salta a C5 y sigue hasta la isla.
	arrived = await _wait_arrival(m5, Vector3(4, 0, 0), 8.0)
	_check("Bot: viaja sobre M5 hasta su pausa lejana",
		arrived and _on_piece(player, m5), str(player.global_position))
	var isla := generated.get_node("Isla") as Node3D
	ok = await _run_jumps(player,
		[13.0 - TAKEOFF_MARGIN, 18.0 - TAKEOFF_MARGIN, 23.0 - TAKEOFF_MARGIN],
		_on_piece.bind(player, isla), 4.0)
	_check("Bot B2-B4: M5 → C5 → J1 → isla (subidas de 0,5 m)", ok, str(player.global_position))

	# Pasa por CP3 y se coloca frente a la pausa sur de M6 (Z = +2).
	ok = await _walk_until(player, Vector3.RIGHT, func() -> bool: return player.global_position.x >= 27.5, 2.0)
	_check("Bot: cruza CP3", ok)
	_check("CP3 activado",
		GameManager.checkpoint_transform.origin.distance_to(cp3.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	ok = await _walk_until(player, Vector3.BACK, func() -> bool: return player.global_position.z >= 1.5, 2.0)
	ok = ok and await _walk_until(player, Vector3.RIGHT, func() -> bool: return player.global_position.x >= 29.2, 2.0)
	_check("Bot: se coloca en el borde de la isla frente a M6",
		ok and _on_piece(player, isla), str(player.global_position))

	arrived = await _wait_arrival(m6, Vector3(0, 0, 2), 9.0)
	_check("Bot: M6 llega a su pausa sur", arrived)
	ok = await _run_jumps(player, [30.0 - TAKEOFF_MARGIN], _on_piece.bind(player, m6), 3.0)
	_check("Bot B5: salta de la isla a M6 en pausa", ok, str(player.global_position))

	# Sobre M6 se aparta 1 m de su borde sur y espera la siguiente pausa sur.
	ok = await _walk_until(player, Vector3.FORWARD,
		func() -> bool: return player.global_position.z <= m6.global_position.z - 1.0, 1.5)
	_check("Bot: se recoloca sobre M6", ok and _on_piece(player, m6), str(player.global_position))
	arrived = await _wait_arrival(m6, Vector3(0, 0, 2), 9.0)
	_check("Bot: sigue sobre M6 en la pausa sur",
		arrived and _on_piece(player, m6), str(player.global_position))
	var j2 := generated.get_node("J2") as Node3D
	ok = await _run_jumps(player, [35.0 - TAKEOFF_MARGIN], _on_piece.bind(player, j2), 3.0)
	_check("Bot B6: salta de M6 a J2 en pausa", ok, str(player.global_position))
	ok = await _walk_until(player, Vector3.FORWARD, func() -> bool: return player.global_position.z <= 0.1, 2.0)
	_check("Bot: vuelve a la línea central en J2", ok and _on_piece(player, j2), str(player.global_position))

	# B7-B9: J2 → C6 → C7 → META y meta, que carga el Nivel 4.
	var meta := generated.get_node("META") as Node3D
	_begin_scene_watch()
	ok = await _run_jumps(player,
		[41.0 - TAKEOFF_MARGIN, 46.0 - TAKEOFF_MARGIN, 51.0 - TAKEOFF_MARGIN],
		func() -> bool: return _on_piece(player, meta) and player.global_position.x >= 54.6, 4.0)
	_check("Bot B7-B9: J2 → C6 → C7 → META", ok, str(player.global_position))
	var loaded: Node = await _await_scene(NEXT_LEVEL)
	_check("Meta: carga el Nivel 4", loaded != null)
	_check("Meta: el GameManager registra el Nivel 4",
		GameManager.current_level_path == NEXT_LEVEL, GameManager.current_level_path)
	_check("Meta: el jugador sigue sobre META", _on_piece(player, meta), str(player.global_position))
	await _discard_loaded_scene(loaded)
	# Vuelve a esta prueba: el Nivel 4 registró su propio nivel y checkpoint.
	GameManager.register_level(TEST_PATH)
	GameManager.set_checkpoint(cp3.global_transform)
	_check_int("Recorrido: las 3 frágiles caen tras pasar", collapsed[0], 3)
	_check_int("Recorrido: sin respawns", respawns[0], 0)
	GameManager.respawn_started.disconnect(on_respawn)

	# Respawn en CP3: caer desde C6.
	await _test_respawn(player, crumbling[1], cp3, "CP3", Vector3(44.5, 1.1, 0.0))
	# Respawn en CP2: con CP2 como checkpoint, caer desde C5.
	GameManager.set_checkpoint(cp2.global_transform)
	await _test_respawn(player, crumbling[0], cp2, "CP2", Vector3(16.5, 0.1, 0.0))

	scene.queue_free()
	await get_tree().process_frame


## Coloca al jugador sobre una frágil, espera a que caiga al vacío y comprueba
## que reaparece en el checkpoint con la frágil restaurada.
func _test_respawn(player: Player, platform: CrumblingPlatform, checkpoint: Node3D,
		label: String, at: Vector3) -> void:
	await _wait_seconds(3.5)
	for node: Node in get_tree().get_nodes_in_group(CrumblingPlatform.GROUP_NAME):
		(node as CrumblingPlatform).reset()
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	var started: int = Time.get_ticks_msec()
	await _place(player, at)
	var collapsed_seen: bool = false
	var lowest: float = INF
	for frame: int in 600:
		await get_tree().physics_frame
		collapsed_seen = collapsed_seen or not platform.is_solid()
		lowest = minf(lowest, player.global_position.y)
		if finished[0]:
			break
	GameManager.respawn_finished.disconnect(on_finished)
	var elapsed: float = (Time.get_ticks_msec() - started) / 1000.0
	_check("Respawn %s: la frágil cae bajo el jugador" % label, collapsed_seen)
	_check("Respawn %s: el jugador cae al vacío" % label, lowest < -3.0, "%.2f" % lowest)
	_check("Respawn %s: completado en menos de 5 s (%.2f s)" % [label, elapsed],
		finished[0] and elapsed < 5.0)
	_check("Respawn %s: aparece en el checkpoint" % label,
		player.global_position.distance_to(checkpoint.global_position) < 0.3,
		str(player.global_position))
	_check("Respawn %s: la frágil ya está restaurada" % label,
		platform.is_solid() and platform.get_state() == CrumblingPlatform.State.IDLE)
	await _wait_seconds(0.3)
	_check("Respawn %s: el jugador queda de pie" % label, player.is_on_floor())


# ---------------------------------------------------------------------------
# Bot
# ---------------------------------------------------------------------------

## Corre hacia +X y salta en cada X de despegue. Termina cuando done es cierto
## y el jugador está en el suelo; falla si cae por debajo de la ruta.
func _run_jumps(player: Player, takeoffs: Array, done: Callable, max_seconds: float) -> bool:
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var ok: bool = false
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var x: float = player.global_position.x
		if next < takeoffs.size() and player.is_on_floor() and x >= float(takeoffs[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
		if next == takeoffs.size() and player.is_on_floor() and done.call():
			ok = true
			break
		if player.global_position.y < -1.5:
			break
	_release_all()
	for i: int in 25:
		await get_tree().physics_frame
	return ok and player.global_position.y > -0.5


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


## Espera a que la móvil llegue a un extremo (el paso en que empieza la pausa).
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


## true si el centro del jugador está sobre la huella de la pieza y a su altura.
func _on_piece(player: Player, piece: Node3D) -> bool:
	var size: Vector3 = piece.get("size") as Vector3
	var center: Vector3 = piece.global_position
	var pos: Vector3 = player.global_position
	return (
		absf(pos.x - center.x) <= size.x * 0.5
		and absf(pos.z - center.z) <= size.z * 0.5
		and absf(pos.y - (center.y + size.y * 0.5)) < 0.15
	)


## Pulsa la acción de movimiento que mejor apunta a la dirección del mundo.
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


func _wait_seconds(seconds: float) -> void:
	for i: int in int(ceil(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

## Tiempo de vuelo hasta aterrizar 'rise' metros más arriba.
func _air_time_to(rise: float) -> float:
	var disc: float = JUMP_VELOCITY * JUMP_VELOCITY - 2.0 * GRAVITY * rise
	return (JUMP_VELOCITY + sqrt(maxf(disc, 0.0))) / GRAVITY


func _course_entry(piece: String) -> Dictionary:
	if CRUMBLING_NAMES.has(piece):
		return _entry(Level3Data.parkour_b_crumbling(), piece)
	if MOVING_NAMES.has(piece):
		return _entry(Level3Data.parkour_b_moving_platforms(), piece)
	return _entry(Level3Data.parkour_b_platforms(), piece)


func _entry(table: Array[Dictionary], name: String) -> Dictionary:
	for entry: Dictionary in table:
		if String(entry.get("name", "")) == name:
			return entry
	return {}


func _vec(data: Dictionary, key: String) -> Vector3:
	return data.get(key, Vector3.ZERO) as Vector3


func _left(entry: Dictionary) -> float:
	return _vec(entry, "position").x - _vec(entry, "size").x * 0.5


func _right(entry: Dictionary) -> float:
	return _vec(entry, "position").x + _vec(entry, "size").x * 0.5


func _top(entry: Dictionary) -> float:
	return _vec(entry, "position").y + _vec(entry, "size").y * 0.5


func _covers(entry: Dictionary, point: Vector3) -> bool:
	if entry.is_empty():
		return false
	var center: Vector3 = _vec(entry, "position")
	var half: Vector3 = _vec(entry, "size") * 0.5
	return absf(point.x - center.x) <= half.x and absf(point.z - center.z) <= half.z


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
