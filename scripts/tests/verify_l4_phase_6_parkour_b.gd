extends Node3D
## Nivel 4 — Fase 6: verificación del Parkour B «La Escalera del Viento».
##
## Comprueba datos, geometría generada, trampolines T2 y T3, lanzadera M7,
## elevador E2, CP2, CP3, KillZone y meta, y recorre la sección con un Player
## real dirigido por acciones de entrada: CP2 → T2 → J2 → M7 → Isla (CP3) →
## E2 → J3 → T3 → J4 → META. Después prueba los trampolines andando y los
## respawns en CP2 y CP3.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_6.tscn --quit-after 30000

const SECTION_PATH: String = "res://levels/level_4/parkour_b.tscn"
const TEST_PATH: String = "res://levels/level_4/tests/test_parkour_b.tscn"
const NEXT_LEVEL: String = "res://levels/level_5.tscn"

const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const DECELERATION: float = 28.0
const PLAYER_RADIUS: float = 0.4
const TAKEOFF_MARGIN: float = 0.35

const FIXED: Array[String] = ["PlataformaCP2", "J1", "J2", "Isla", "J3", "J4", "META"]
const MOVING: Array[String] = ["M7", "E2"]
const PADS: Array[String] = ["T2", "T3"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_playthrough()

	_release_all()
	print("RESULTADO NIVEL 4 FASE 6: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level4Data.parkour_b_platforms()
	var movers: Array[Dictionary] = Level4Data.parkour_b_moving_platforms()
	var pads: Array[Dictionary] = Level4Data.parkour_b_jump_pads()
	var checkpoints: Array[Dictionary] = Level4Data.parkour_b_checkpoints()
	var jumps: Array[Dictionary] = Level4Data.parkour_b_jumps()
	var goals: Array[Dictionary] = Level4Data.parkour_b_goals()

	_check_int("Datos: fijas", platforms.size(), 7)
	_check_int("Datos: móviles", movers.size(), 2)
	_check_int("Datos: trampolines", pads.size(), 2)
	_check_int("Datos: checkpoints", checkpoints.size(), 2)
	_check_int("Datos: saltos", jumps.size(), 8)
	_check_int("Datos: metas", goals.size(), 1)

	# Tabla del diseño §6: centro X, tamaño X × Z y superficie.
	var expected: Dictionary = {
		"PlataformaCP2": [2.0, Vector2(4, 4), 0.0],
		"J1": [8.0, Vector2(4, 4), 0.0],
		"J2": [14.0, Vector2(6, 4), 3.0],
		"M7": [20.5, Vector2(3, 3), 3.0],
		"Isla": [30.5, Vector2(5, 5), 3.5],
		"E2": [36.0, Vector2(3, 3), 3.5],
		"J3": [41.0, Vector2(4, 4), 5.5],
		"J4": [47.0, Vector2(6, 4), 8.5],
		"META": [54.0, Vector2(4, 4), 9.0],
	}
	for piece: String in expected:
		var entry: Dictionary = _course_entry(piece)
		_check("Datos: %s existe" % piece, not entry.is_empty())
		if entry.is_empty():
			continue
		var values: Array = expected[piece]
		var size: Vector3 = _vec(entry, "size")
		_check_float("Datos: %s centro X" % piece, _vec(entry, "position").x, float(values[0]))
		_check("Datos: %s tamaño %s" % [piece, values[1]],
			Vector2(size.x, size.z).is_equal_approx(values[1] as Vector2), str(size))
		_check_float("Datos: %s superficie" % piece, _top(entry), float(values[2]))
		_check_float("Datos: %s grosor 0,5" % piece, size.y, 0.5)
		_check_float("Datos: %s en la línea central" % piece, _vec(entry, "position").z, 0.0)
	_check("Datos: META con borde dorado",
		_material_path(_entry(platforms, "META").get("edge_material") as Material).ends_with("mat_goal.tres"))

	# Trampolines a ras de su plataforma, con el borde lejano en el borde.
	for pair: Array in [["T2", "J1", 9.0], ["T3", "J3", 42.0]]:
		var pad: Dictionary = _entry(pads, String(pair[0]))
		var base: Dictionary = _course_entry(String(pair[1]))
		var pos: Vector3 = _vec(pad, "position")
		_check_float("Datos: %s en X" % pair[0], pos.x, float(pair[2]))
		_check_vector("Datos: %s tamaño" % pair[0], _vec(pad, "size"), Vector3(2, 0.1, 2))
		_check_float("Datos: %s a ras de %s" % [pair[0], pair[1]], pos.y, _top(base))
		_check_float("Datos: borde lejano de %s = borde de %s" % [pair[0], pair[1]],
			pos.x + 1.0, _right(base))
		_check_float("Datos: %s velocidad" % pair[0], float(pad.get("launch_velocity", 0.0)),
			Level4Data.JUMP_PAD_VELOCITY)

	# Móviles.
	var m7: Dictionary = _entry(movers, "M7")
	_check_vector("Datos: M7 recorrido", _vec(m7, "travel"), Vector3(4, 0, 0))
	_check_float("Datos: M7 velocidad", float(m7.get("speed", 0.0)), 2.0)
	_check_float("Datos: M7 pausa", float(m7.get("pause_time", 0.0)), 0.8)
	_check("Datos: M7 no es elevador", not bool(m7.get("elevator", false)))
	_check("Datos: la pausa de M7 supera el tiempo de salto (0,8 s > 0,68 s)",
		float(m7.get("pause_time", 0.0)) > 2.0 * JUMP_VELOCITY / GRAVITY)
	_check_float("Datos: M7 deriva 1,36 m durante un salto",
		float(m7.get("speed", 0.0)) * 2.0 * JUMP_VELOCITY / GRAVITY, 1.36, 0.01)
	var e2: Dictionary = _entry(movers, "E2")
	_check_vector("Datos: E2 recorrido", _vec(e2, "travel"), Vector3(0, 2, 0))
	_check_float("Datos: E2 velocidad", float(e2.get("speed", 0.0)), 1.0)
	_check_float("Datos: E2 pausa", float(e2.get("pause_time", 0.0)), 1.5)
	_check("Datos: E2 es elevador", bool(e2.get("elevator", false)))
	_check_float("Datos: E2 ciclo 7 s", 2.0 * (2.0 / float(e2.get("speed", 1.0)) + float(e2.get("pause_time", 0.0))), 7.0)
	_check_float("Datos: E2 abajo a la altura de la Isla", _top(e2), _top(_course_entry("Isla")))
	_check_float("Datos: E2 arriba a la altura de J3", _top(e2) + _vec(e2, "travel").y, _top(_course_entry("J3")))

	# Huecos y desniveles derivados de la geometría frente a la tabla de saltos.
	var m7_far_right: float = _right(m7) + _vec(m7, "travel").x
	var takeoff_edges: Array[float] = [
		_right(_course_entry("PlataformaCP2")), 10.0, _right(_course_entry("J2")), m7_far_right,
		_right(_course_entry("Isla")), _right(e2), 43.0, _right(_course_entry("J4")),
	]
	var takeoff_tops: Array[float] = [0.0, 0.0, 3.0, 3.0, 3.5, 5.5, 5.5, 8.5]
	var landings: Array[String] = ["J1", "J2", "M7", "Isla", "E2", "J3", "J4", "META"]
	var air_time: float = 2.0 * JUMP_VELOCITY / GRAVITY
	var run_reach: float = RUN_SPEED * air_time
	for i: int in mini(jumps.size(), landings.size()):
		var jump: Dictionary = jumps[i]
		var label: String = String(jump.get("name", ""))
		var landing: Dictionary = _course_entry(landings[i])
		var gap: float = _left(landing) - takeoff_edges[i]
		var rise: float = _top(landing) - takeoff_tops[i]
		_check_float("Datos: %s hueco = geometría" % label, float(jump.get("gap", -1.0)), gap)
		_check_float("Datos: %s desnivel = geometría" % label, float(jump.get("rise", -1.0)), rise)
		if jump.has("launch_velocity"):
			continue
		var t_land: float = (JUMP_VELOCITY + sqrt(JUMP_VELOCITY * JUMP_VELOCITY - 2.0 * GRAVITY * rise)) / GRAVITY
		var ratio: float = gap / (RUN_SPEED * t_land)
		if rise <= 0.0:
			_check("Datos: %s ≤ 49 %% del alcance (%.1f %%)" % [label, 100.0 * ratio], ratio <= 0.49)
		else:
			_check("Datos: %s sube ≤ 0,6 m y ≤ 55 %% del alcance con subida (%.1f %%)" % [label, 100.0 * ratio],
				rise <= 0.6 and ratio <= 0.55)
	_check_float("Datos: alcance en llano", run_reach, 4.09, 0.01)

	# Trampolines: alcance a +3 m y llegadas de 6 m de fondo.
	var v: float = Level4Data.JUMP_PAD_VELOCITY
	var t_pad: float = (v + sqrt(v * v - 2.0 * GRAVITY * 3.0)) / GRAVITY
	for pair: Array in [["T2", "J2"], ["T3", "J4"]]:
		var landing: Dictionary = _course_entry(String(pair[1]))
		var near_edge: float = _vec(_entry(pads, String(pair[0])), "position").x - 1.0
		_check_float("Datos: %s llegada de 6 m de fondo" % pair[1], _vec(landing, "size").x, 6.0)
		_check("Datos: andando desde el borde cercano de %s se llega a %s (%.2f > %.2f)"
			% [pair[0], pair[1], near_edge + WALK_SPEED * t_pad, _left(landing) + PLAYER_RADIUS],
			near_edge + WALK_SPEED * t_pad > _left(landing) + PLAYER_RADIUS)
		_check("Datos: corriendo desde el borde lejano de %s no se pasa de %s (%.2f < %.2f)"
			% [pair[0], pair[1], near_edge + 2.0 + RUN_SPEED * t_pad, _right(landing)],
			near_edge + 2.0 + RUN_SPEED * t_pad < _right(landing))

	# Checkpoints y meta.
	_check_vector("Datos: CP2", _vec(_entry(checkpoints, "CP2"), "position"), Vector3(2, 0, 0))
	_check_vector("Datos: CP3", _vec(_entry(checkpoints, "CP3"), "position"), Vector3(30.5, 3.5, 0))
	_check("Datos: CP2 sobre su plataforma fija",
		_covers(_course_entry("PlataformaCP2"), _vec(_entry(checkpoints, "CP2"), "position")))
	_check("Datos: CP3 sobre la Isla (fija), donde se espera a E2",
		_covers(_course_entry("Isla"), _vec(_entry(checkpoints, "CP3"), "position")))
	_check_vector("Datos: meta", _vec(_entry(goals, "Meta"), "position"), Vector3(54, 9, 0))
	_check("Datos: meta sobre la META", _covers(_course_entry("META"), _vec(_entry(goals, "Meta"), "position")))


# ---------------------------------------------------------------------------
# Sección generada
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var section := (load(SECTION_PATH) as PackedScene).instantiate() as Level4Section
	_check("Sección: carga como Level4Section", section != null)
	if section == null:
		return
	add_child(section)
	await get_tree().process_frame
	await get_tree().physics_frame

	_check("Sección: clave parkour_b", section.section_key == "parkour_b")
	_check_int("Sección: fijas", section.platform_table.size(), 7)
	_check_int("Sección: móviles", section.moving_platform_table.size(), 2)
	_check_int("Sección: trampolines", section.jump_pad_table.size(), 2)
	_check_int("Sección: metas", section.goal_table.size(), 1)
	_check_int("Sección: sin rampas", section.ramp_table.size(), 0)
	_check_int("Sección: sin frágiles", section.crumbling_table.size(), 0)
	_check("Sección: saltos válidos", section.validate_jumps())
	_check_vector("Sección: Entry", (section.get_node("Entry") as Node3D).position, Vector3(0, 0.1, 0))
	_check_vector("Sección: Exit tras la META", (section.get_node("Exit") as Node3D).position, Vector3(56, 9.1, 0))

	var zone := section.get_node_or_null("KillZone") as KillZone
	_check("Sección: KillZone local", zone != null)
	if zone != null:
		_check_float("Sección: KillZone a Y = -6", zone.position.y, -6.0)
		_check("Sección: KillZone cubre todo el recorrido",
			zone.position.x - zone.size.x * 0.5 <= -4.0
			and zone.position.x + zone.size.x * 0.5 >= 60.0
			and zone.size.z >= 20.0)
		_check_int("Sección: KillZone capa", zone.collision_layer, 4)
		_check_int("Sección: KillZone máscara", zone.collision_mask, 2)
	var env := section.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check("Sección: cielo de jardín con niebla 0,003",
		env != null and env.environment.background_mode == Environment.BG_SKY
		and is_equal_approx(env.environment.fog_density, 0.003))
	var sun := section.get_node_or_null("Sun") as DirectionalLight3D
	_check("Sección: sol con sombras", sun != null and sun.shadow_enabled)

	var generated := section.get_node("Generated") as Node3D
	for piece: String in FIXED:
		var node := generated.get_node_or_null(piece) as LevelPlatform
		_check("Generado: %s fija" % piece, node != null)
		if node == null:
			continue
		var data: Dictionary = _entry(Level4Data.parkour_b_platforms(), piece)
		_check_vector("Generado: %s posición" % piece, node.position, _vec(data, "position"))
		var edge: String = "mat_goal.tres" if piece == "META" else "mat_edge_orange.tres"
		_check("Generado: %s borde %s" % [piece, edge], _material_path(node.edge_material).ends_with(edge))
		_check("Generado: %s piedra blanca" % piece,
			_material_path(node.surface_material).ends_with("mat_stone_white.tres"))
	for piece: String in MOVING:
		var node := generated.get_node_or_null(piece) as MovingPlatform
		_check("Generado: %s móvil" % piece, node != null)
		if node == null:
			continue
		var data: Dictionary = _entry(Level4Data.parkour_b_moving_platforms(), piece)
		_check_vector("Generado: %s base" % piece, node.get("_base_position") as Vector3, _vec(data, "position"))
		_check_vector("Generado: %s recorrido" % piece, node.travel, _vec(data, "travel"))
		_check_float("Generado: %s pausa" % piece, node.pause_time, float(data.pause_time))
		_check("Generado: %s borde violeta" % piece, _material_path(node.edge_material).ends_with("mat_edge_violet.tres"))
	var elevators: Array[MovingPlatform] = section.get_elevators()
	_check("Generado: E2 es el único elevador",
		elevators.size() == 1 and elevators[0].name == "E2")
	var e2 := generated.get_node_or_null("E2") as MovingPlatform
	if e2 != null:
		_check_float("Generado: E2 ciclo", e2.get_cycle_duration(), 7.0)
		_check_vector("Generado: E2 arriba de 3,5 a 5 s", e2.get_offset_at_time(4.0), Vector3(0, 2, 0))
		_check("Generado: E2 con flecha y zumbido",
			e2.get_node_or_null("ArrowUp") != null and e2.get_node_or_null("Hum") is AudioStreamPlayer3D)
	var m7 := generated.get_node_or_null("M7") as MovingPlatform
	if m7 != null:
		_check("Generado: M7 sin flecha ni zumbido",
			m7.get_node_or_null("ArrowUp") == null and m7.get_node_or_null("Hum") == null)
		_check_float("Generado: M7 ciclo (2,8 s entre extremos)", m7.get_cycle_duration(), 5.6)
	for piece: String in PADS:
		var pad := generated.get_node_or_null(piece) as JumpPad
		_check("Generado: %s trampolín" % piece, pad != null)
		if pad != null:
			_check_vector("Generado: %s posición" % piece, pad.position,
				_vec(_entry(Level4Data.parkour_b_jump_pads(), piece), "position"))
			_check_float("Generado: %s velocidad" % piece, pad.launch_velocity, 13.0)
			_check("Generado: %s borde lima" % piece, _material_path(pad.edge_material).ends_with("mat_edge_lime.tres"))
	for name: String in ["CP2", "CP3"]:
		_check("Generado: %s" % name, generated.get_node_or_null(name) is Level2Checkpoint)

	var goal := generated.get_node_or_null("Meta") as Level2Goal
	_check("Generado: meta", goal != null)
	if goal != null:
		_check_vector("Generado: meta posición", goal.position, Vector3(54, 9, 0))
		_check("Generado: meta lleva al Nivel 5", goal.next_level == NEXT_LEVEL)
		_check("Generado: mensaje «Nivel 5 próximamente»", goal.message == "Nivel 5 próximamente")
		_check("Generado: meta con sonido", goal.finish_sound != null)
	_check("El Nivel 5 ya existe (la meta lo carga)", ResourceLoader.exists(NEXT_LEVEL))

	# Física: superficies y vacío real bajo los huecos.
	var space := get_world_3d().direct_space_state
	for piece: String in FIXED:
		var entry: Dictionary = _course_entry(piece)
		var x: float = _vec(entry, "position").x
		var hit: Dictionary = _ray(space, Vector3(x - 0.5, 15.0, 0), Vector3(x - 0.5, -20.0, 0))
		_check("Física: superficie de %s a Y = %.1f" % [piece, _top(entry)],
			not hit.is_empty() and absf((hit.position as Vector3).y - _top(entry)) < 0.03,
			str(hit.get("position", "")))
	var void_hits: int = 0
	for x: float in [5.0, 10.5, 17.5, 27.0, 33.75, 38.25, 43.5, 51.0]:
		if not _ray(space, Vector3(x, 15.0, 0), Vector3(x, -20.0, 0)).is_empty():
			void_hits += 1
			print("  hay algo bajo X = %.2f" % x)
	_check_int("Vacío: ningún suelo bajo los 8 huecos", void_hits, 0)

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
	var section := scene.get_node_or_null("ParkourB") as Level4Section
	_check("Prueba: Player y sección", player != null and section != null)
	if player == null or section == null:
		return
	var generated := section.get_node("Generated") as Node3D
	var t2 := generated.get_node("T2") as JumpPad
	var t3 := generated.get_node("T3") as JumpPad
	var m7 := generated.get_node("M7") as MovingPlatform
	var e2 := generated.get_node("E2") as MovingPlatform
	var cp2 := generated.get_node("CP2") as Level2Checkpoint
	var cp3 := generated.get_node("CP3") as Level2Checkpoint

	_check("Prueba: sin farol (es de día)", player.get_node_or_null("Lantern") == null)
	_check("Prueba: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Prueba: Player sobre CP2 sin deriva",
		player.global_position.distance_to(Vector3(2, 0, 0)) < 0.15 and player.is_on_floor(),
		str(player.global_position))
	_check("Prueba: CP2 activado al empezar",
		GameManager.checkpoint_transform.origin.distance_to(cp2.global_position) < 0.6)

	var respawns: Array[int] = [0]
	var on_respawn := func() -> void: respawns[0] += 1
	GameManager.respawn_started.connect(on_respawn)
	var started: int = Engine.get_physics_frames()

	# B1 + B2: corre, salta a J1 y T2 lo lanza a J2. Pulsa salto justo tras el
	# lanzamiento: no debe recortar la subida.
	var j2 := generated.get_node("J2") as Node3D
	await _place(player, Vector3(1.0, 0.1, 0.0))
	var launch: Dictionary = await _run_with_pad(player, t2, [4.0 - TAKEOFF_MARGIN], j2, true)
	_check("Bot B1-B2: CP2 → J1 → T2 → J2", bool(launch.ok), str(launch))
	_check("Bot B2: T2 lanza una vez", int(launch.launches) == 1, str(launch.launches))
	_check("Bot B2: saltar tras el lanzamiento no recorta la altura (cima %.2f m)" % float(launch.apex),
		float(launch.apex) > 3.6)

	# B3: espera en el borde de J2 a que M7 vuelva y salta a su pausa cercana.
	await _walk_to_x(player, 16.3)
	_check("Bot: espera en el borde de J2", _on_piece(player, j2), str(player.global_position))
	var arrived: bool = await _wait_arrival(m7, Vector3.ZERO, 8.0)
	_check("Bot: M7 llega a su pausa cercana", arrived)
	var takeoff_offset: Array[float] = [-1.0]
	var ok: bool = await _run_jumps(player, [17.0 - TAKEOFF_MARGIN], _on_piece.bind(player, m7), 3.0,
		func() -> void: takeoff_offset[0] = _offset(m7).x)
	_check("Bot B3: despega con M7 en la pausa cercana (desplazamiento %.3f)" % takeoff_offset[0],
		takeoff_offset[0] >= 0.0 and takeoff_offset[0] < 0.001)
	# La carrerilla y el vuelo (~0,9 s) superan la pausa de 0,8 s: aterriza con
	# M7 ya alejándose despacio, sin problema.
	_check("Bot B3: aterriza sobre M7 y sigue encima", ok, str(player.global_position))

	# B4: viaja sobre M7 y salta a la Isla (+0,5 m) en la pausa lejana.
	arrived = await _wait_arrival(m7, Vector3(4, 0, 0), 8.0)
	_check("Bot: viaja sobre M7 hasta su pausa lejana", arrived and _on_piece(player, m7),
		str(player.global_position))
	var isla := generated.get_node("Isla") as Node3D
	ok = await _run_jumps(player, [26.0 - TAKEOFF_MARGIN], _on_piece.bind(player, isla), 3.0)
	_check("Bot B4: salta de M7 a la Isla (+0,5 m)", ok, str(player.global_position))

	# CP3 y E2 (se espera en la Isla, nunca sobre una móvil).
	await _walk_to_x(player, 30.6)
	_check("CP3 activado", GameManager.checkpoint_transform.origin.distance_to(cp3.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	var ride: Dictionary = await _ride_elevator(player, e2, 32.2, 32.6, 34.5, 36.5, 37.1, 39.0, 3.5, 2.0)
	_check("Bot B5: toma E2 en la pausa de abajo (desplazamiento %.3f)" % float(ride.board_offset),
		bool(ride.boarded) and float(ride.board_offset) < 0.001, str(ride))
	_check("Bot: E2 lo sube a Y = 5,5", bool(ride.lifted), str(ride))
	_check("Bot B6: deja E2 en la pausa de arriba (desplazamiento %.3f)" % float(ride.leave_offset),
		bool(ride.left_top) and float(ride.leave_offset) > 1.999, str(ride))

	# B7 + B8: corre sobre J3, T3 lo lanza a J4 y salta a la META.
	var j4 := generated.get_node("J4") as Node3D
	launch = await _run_with_pad(player, t3, [], j4, false)
	_check("Bot B7: J3 → T3 → J4", bool(launch.ok), str(launch))
	# La meta carga el Nivel 5.
	var meta := generated.get_node("META") as Node3D
	_begin_scene_watch()
	ok = await _run_jumps(player, [50.0 - TAKEOFF_MARGIN],
		func() -> bool: return _on_piece(player, meta) and player.global_position.x >= 53.4, 4.0)
	_check("Bot B8: J4 → META (+0,5 m)", ok, str(player.global_position))
	print("  recorrido corriendo: %.1f s" % (float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second))
	var loaded: Node = await _await_scene(NEXT_LEVEL)
	_check("Meta: carga el Nivel 5", loaded != null)
	_check("Meta: el GameManager registra el Nivel 5",
		GameManager.current_level_path == NEXT_LEVEL, GameManager.current_level_path)
	_check("Meta: el jugador sigue sobre META", _on_piece(player, meta), str(player.global_position))
	await _discard_loaded_scene(loaded)
	# Vuelve a esta prueba: el Nivel 5 registró su propio nivel y checkpoint.
	GameManager.register_level(TEST_PATH)
	GameManager.set_checkpoint(cp3.global_transform)
	_check_int("Recorrido: sin respawns", respawns[0], 0)
	GameManager.respawn_started.disconnect(on_respawn)

	# Trampolines andando: los dos dejan al jugador sobre su llegada.
	await _place(player, Vector3(6.6, 0.1, 0.0))
	launch = await _run_with_pad(player, t2, [], j2, false, false)
	_check("Andando: T2 deja sobre J2 (X = %.2f)" % float(launch.landing_x), bool(launch.ok), str(launch))
	await _place(player, Vector3(39.6, 5.6, 0.0))
	launch = await _run_with_pad(player, t3, [], j4, false, false)
	_check("Andando: T3 deja sobre J4 (X = %.2f)" % float(launch.landing_x), bool(launch.ok), str(launch))

	# Parado sobre T3: rebota sobre J3 sin caer al vacío.
	var before: int = t3.get_launch_count()
	await _place(player, Vector3(42.0, 5.6, 0.0))
	var min_y: float = INF
	for frame: int in int(2.5 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		min_y = minf(min_y, player.global_position.y)
	_check("Parado en T3: se relanza y no cae (%d lanzamientos, mínimo Y %.2f)" % [t3.get_launch_count() - before, min_y],
		t3.get_launch_count() - before >= 2 and min_y > 5.3)

	# Respawns: caer entre la Isla y E2 vuelve a CP3; con CP2, caer en B1 vuelve a CP2.
	await _test_respawn(player, cp3, "CP3", Vector3(33.75, 3.6, 0.0))
	GameManager.set_checkpoint(cp2.global_transform)
	await _test_respawn(player, cp2, "CP2", Vector3(5.0, 0.1, 0.0))

	scene.queue_free()
	await get_tree().process_frame


## Cae al vacío desde "at" y comprueba que reaparece en el checkpoint.
func _test_respawn(player: Player, checkpoint: Node3D, label: String, at: Vector3) -> void:
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	var started: int = Engine.get_physics_frames()
	await _place(player, at)
	var lowest: float = INF
	for frame: int in 600:
		await get_tree().physics_frame
		lowest = minf(lowest, player.global_position.y)
		if finished[0]:
			break
	GameManager.respawn_finished.disconnect(on_finished)
	var elapsed: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	_check("Respawn %s: cae al vacío hasta la KillZone" % label, lowest < -4.0, "%.2f" % lowest)
	_check("Respawn %s: completado en menos de 5 s (%.2f s)" % [label, elapsed], finished[0] and elapsed < 5.0)
	_check("Respawn %s: aparece en el checkpoint" % label,
		player.global_position.distance_to(checkpoint.global_position) < 0.3, str(player.global_position))
	await _wait_seconds(0.3)
	_check("Respawn %s: queda de pie" % label, player.is_on_floor())


# ---------------------------------------------------------------------------
# Bot
# ---------------------------------------------------------------------------

## Avanza hacia +X (corriendo o andando), salta en cada despegue de
## "takeoffs" y deja que el trampolín lo lance. Termina de pie sobre
## "landing" a la altura de su cara superior.
func _run_with_pad(player: Player, pad: JumpPad, takeoffs: Array, landing: Node3D,
		jump_after_launch: bool, running: bool = true) -> Dictionary:
	var before: int = pad.get_launch_count()
	_press_world(player, Vector3.RIGHT)
	if running:
		Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var launched: bool = false
	var apex: float = -INF
	var landing_x: float = -1.0
	var ok: bool = false
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		if next < takeoffs.size() and player.is_on_floor() and pos.x >= float(takeoffs[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
		if not launched and pad.get_launch_count() > before:
			launched = true
			if jump_after_launch:
				Input.action_press("jump")
				jump_held = true
		if launched:
			apex = maxf(apex, pos.y - pad.global_position.y)
		if launched and player.is_on_floor() and _on_piece(player, landing):
			landing_x = pos.x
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
		"landing_x": landing_x,
		"end": player.global_position,
	}


## Corre hacia +X y salta en cada X de despegue. Termina cuando done es cierto
## y el jugador está en el suelo. "on_takeoff" se llama al pulsar el último salto.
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
		var x: float = player.global_position.x
		if next < takeoffs.size() and player.is_on_floor() and x >= float(takeoffs[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
			if next == takeoffs.size() and on_takeoff.is_valid():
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


## Elevador: espera en la plataforma fija al inicio de la pausa de abajo,
## salta andando, se acerca al borde lejano mientras sube y salta en la pausa
## de arriba. Devuelve lo que ha pasado en cada paso.
func _ride_elevator(player: Player, elevator: MovingPlatform, stand_x: float, jump_x: float,
		board_min_x: float, ride_x: float, leave_x: float, next_min_x: float,
		low_top: float, rise: float) -> Dictionary:
	var result: Dictionary = {
		"boarded": false, "board_offset": -1.0, "lifted": false,
		"left_top": false, "leave_offset": -1.0,
	}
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
			result.board_offset = _offset(elevator).y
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
			result.leave_offset = _offset(elevator).y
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


## Anda en X hasta "target_x", soltando a tiempo para frenar encima.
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


## Espera a que la móvil llegue a un extremo (el paso en que empieza la pausa).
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

func _course_entry(piece: String) -> Dictionary:
	if MOVING.has(piece):
		return _entry(Level4Data.parkour_b_moving_platforms(), piece)
	return _entry(Level4Data.parkour_b_platforms(), piece)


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


func _material_path(material: Material) -> String:
	return material.resource_path if material != null else ""


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s%s" % [label, "OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	_check("%s (%.3f, esperado %.3f)" % [label, actual, expected], absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3, tolerance: float = 0.01) -> void:
	_check("%s (%s)" % [label, actual], actual.distance_to(expected) <= tolerance)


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
