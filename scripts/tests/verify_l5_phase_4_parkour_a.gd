extends Node3D
## Nivel 5 — Fase 4: verificación del Parkour A «Las Murallas».
##
## Comprueba los datos (huecos, desniveles, trampolín, alcance de la barredora
## y del péndulo), la sección generada con su tabla de peligros, y con un
## Player real: el golpe de cada peligro, la caída desde una frágil, las
## esquinas seguras de P2 y el recorrido completo corriendo (cronometrando la
## barredora y el péndulo) hasta la Exit, con CP2 activado y sin golpes. Por
## último, una caída desde la Pasarela reaparece en CP2.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_4.tscn --quit-after 40000

const SECTION_PATH: String = "res://levels/level_5/parkour_a.tscn"
const TEST_PATH: String = "res://levels/level_5/tests/test_parkour_a.tscn"

const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const ACCELERATION: float = 20.0
const DECELERATION: float = 28.0
const PLAYER_HEIGHT: float = 1.8
const PLAYER_RADIUS: float = 0.4
## Carril del bot: a 0,9 m de la línea central, para rodear el poste de la
## barredora (0,3 + 0,4 = 0,7 m) sin salirse de las piezas de 3 m de ancho.
const LANE: float = 0.9
## El bot salta a esta distancia del borde de despegue.
const TAKEOFF_MARGIN: float = 0.35

## Piezas por las que se pasa, en orden.
const COURSE: Array[String] = ["PlataformaCP1", "P1", "P2", "C1", "C2", "P3", "Bastion", "Pasarela"]
const FIXED: Array[String] = ["PlataformaCP1", "P1", "P2", "P3", "Bastion", "Pasarela"]
const CRUMBLING: Array[String] = ["C1", "C2"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_with_player()

	_release_all()
	print("RESULTADO NIVEL 5 FASE 4: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level5Data.parkour_a_platforms()
	var crumbling: Array[Dictionary] = Level5Data.parkour_a_crumbling()
	var pads: Array[Dictionary] = Level5Data.parkour_a_jump_pads()
	var checkpoints: Array[Dictionary] = Level5Data.parkour_a_checkpoints()
	var hazards: Array[Dictionary] = Level5Data.parkour_a_hazards()
	var jumps: Array[Dictionary] = Level5Data.parkour_a_jumps()

	_check_int("Datos: plataformas fijas", platforms.size(), 6)
	_check_int("Datos: frágiles", crumbling.size(), 2)
	_check_int("Datos: trampolines", pads.size(), 1)
	_check_int("Datos: checkpoints", checkpoints.size(), 2)
	_check_int("Datos: peligros", hazards.size(), 2)
	_check_int("Datos: saltos", jumps.size(), 7)

	# Tabla del diseño §4: centro X, tamaño X × Z y superficie.
	var expected: Dictionary = {
		"PlataformaCP1": [2.0, Vector2(4, 4), 0.0],
		"P1": [8.0, Vector2(3, 3), 0.0],
		"P2": [14.5, Vector2(6, 6), 0.0],
		"C1": [21.0, Vector2(3, 3), 0.0],
		"C2": [26.0, Vector2(3, 3), 0.0],
		"P3": [31.5, Vector2(4, 4), 0.5],
		"Bastion": [39.5, Vector2(10, 4), 3.5],
		"Pasarela": [47.5, Vector2(6, 3), 3.5],
	}
	for piece: String in COURSE:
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
		_check_float("Datos: %s en la línea central" % piece, _vec(entry, "position").z, 0.0)
		if piece != "Bastion":
			_check_float("Datos: %s grosor 0,5" % piece, size.y, 0.5)
	var bastion: Dictionary = _course_entry("Bastion")
	_check_float("Datos: el Bastión es macizo hasta Y = -2,5 (6 m de muralla)", _bottom(bastion), -2.5)
	for piece: String in CRUMBLING:
		var entry: Dictionary = _entry(crumbling, piece)
		_check("Datos: %s con los tiempos de su escena (sin sobrescribir)" % piece,
			not entry.has("collapse_delay") and not entry.has("respawn_time"))
	_check("Datos: el carril del bot cabe en las piezas de 3 m (%.1f + %.1f ≤ 1,5)" % [LANE, PLAYER_RADIUS],
		LANE + PLAYER_RADIUS <= 1.5 - 0.1)

	# Trampolín T1.
	var t1: Dictionary = _entry(pads, "T1")
	var t1_pos: Vector3 = _vec(t1, "position")
	var t1_size: Vector3 = _vec(t1, "size")
	var p3: Dictionary = _course_entry("P3")
	_check_vector("Datos: T1 posición (X = 32,5)", t1_pos, Vector3(32.5, 0.5, 0))
	_check_vector("Datos: T1 tamaño", t1_size, Vector3(2, 0.1, 2))
	_check_float("Datos: T1 a ras de P3", t1_pos.y, _top(p3))
	_check_float("Datos: borde lejano de T1 = borde de P3", t1_pos.x + t1_size.x * 0.5, _right(p3))
	_check_float("Datos: T1 velocidad de lanzamiento", float(t1.get("launch_velocity", 0.0)), 13.0)

	# Huecos y desniveles derivados de la geometría frente a la tabla.
	var takeoffs: Array[String] = ["PlataformaCP1", "P1", "P2", "C1", "C2", "T1", "Bastion"]
	var landings: Array[String] = ["P1", "P2", "C1", "C2", "P3", "Bastion", "Pasarela"]
	var run_reach: float = RUN_SPEED * 2.0 * JUMP_VELOCITY / GRAVITY
	for i: int in jumps.size():
		var jump: Dictionary = jumps[i]
		var label: String = String(jump.get("name", ""))
		var from_edge: float = t1_pos.x + t1_size.x * 0.5 if takeoffs[i] == "T1" else _right(_course_entry(takeoffs[i]))
		var from_top: float = t1_pos.y if takeoffs[i] == "T1" else _top(_course_entry(takeoffs[i]))
		var landing: Dictionary = _course_entry(landings[i])
		_check_float("Datos: %s hueco = geometría" % label, float(jump.get("gap", -1.0)), _left(landing) - from_edge)
		_check_float("Datos: %s desnivel = geometría" % label, float(jump.get("rise", -1.0)), _top(landing) - from_top)
	_check_float("Datos: A1 es el 61,1 % del alcance corriendo", 100.0 * 2.5 / run_reach, 61.1, 0.05)
	var a5_reach: float = RUN_SPEED * (JUMP_VELOCITY + sqrt(JUMP_VELOCITY * JUMP_VELOCITY - 2.0 * GRAVITY * 0.5)) / GRAVITY
	_check_float("Datos: A5 es el 54,9 % del alcance con subida de 0,5 m", 100.0 * 2.0 / a5_reach, 54.9, 0.05)
	_check("Datos: A1 andando no es fiable (%.0f %% del alcance andando)" % (100.0 * 2.5 / (WALK_SPEED * 2.0 * JUMP_VELOCITY / GRAVITY)),
		2.5 / (WALK_SPEED * 2.0 * JUMP_VELOCITY / GRAVITY) > 0.85)

	# A6 con trampolín: alcance a +3 m (diseño: 5,20 corriendo, 3,47 andando).
	var v: float = 13.0
	var apex: float = v * v / (2.0 * GRAVITY)
	var t_land: float = (v + sqrt(v * v - 2.0 * GRAVITY * 3.0)) / GRAVITY
	_check("Datos: el trampolín supera el Bastión (cima %.2f m > 3 m)" % apex, apex > 3.5)
	_check_float("Datos: A6 alcance corriendo", RUN_SPEED * t_land, 5.20, 0.01)
	_check_float("Datos: A6 alcance andando", WALK_SPEED * t_land, 3.47, 0.01)
	_check("Datos: andando desde el borde cercano de T1 llega al Bastión",
		t1_pos.x - t1_size.x * 0.5 + WALK_SPEED * t_land > _left(bastion) + PLAYER_RADIUS)

	# Peligros.
	var sweeper: Dictionary = _entry(hazards, "Barredora")
	var pendulum: Dictionary = _entry(hazards, "Pendulo")
	var p2: Dictionary = _course_entry("P2")
	_check("Datos: barredora", String(sweeper.get("kind", "")) == "sweeper")
	_check_vector("Datos: barredora en el centro de P2, a ras de su cara", _vec(sweeper, "position"),
		Vector3(_vec(p2, "position").x, _top(p2), 0.0))
	var sweeper_reach: float = 3.2 + PLAYER_RADIUS
	_check("Datos: el brazo (3,2 m) alcanza los bordes de P2 (3,0 m)", 3.2 > _vec(p2, "size").x * 0.5)
	var corner: float = (_vec(p2, "size").x * 0.5 - PLAYER_RADIUS) * sqrt(2.0)
	_check("Datos: solo las esquinas de P2 quedan fuera (%.2f m > %.2f m)" % [corner, sweeper_reach],
		corner > sweeper_reach)
	_check("Datos: el poste no corta el carril del bot", LANE > 0.3 + PLAYER_RADIUS)
	_check("Datos: el brazo no alcanza P1 ni C1",
		_right(_course_entry("P1")) + PLAYER_RADIUS < 14.5 - 3.2 and _left(_course_entry("C1")) - PLAYER_RADIUS > 14.5 + 3.2)
	_check("Datos: péndulo", String(pendulum.get("kind", "")) == "pendulum")
	var pendulum_pos: Vector3 = _vec(pendulum, "position")
	_check_vector("Datos: péndulo en X = 40 sobre el Bastión", pendulum_pos, Vector3(40, 3.5, 0))
	_check_float("Datos: péndulo oscila a lo ancho (sin giro)", float(pendulum.get("yaw_degrees", 0.0)), 0.0)
	var strip_start: float = pendulum_pos.x - 0.15 - PLAYER_RADIUS
	var worst_landing: float = t1_pos.x + t1_size.x * 0.5 + RUN_SPEED * t_land
	_check("Datos: el peor aterrizaje del trampolín (X = %.2f) queda antes de la franja del péndulo (%.2f)"
		% [worst_landing, strip_start], worst_landing < strip_start)
	_check_float("Datos: peor aterrizaje en X = 38,7", worst_landing, 38.7, 0.01)
	_check_float("Datos: franja de peligro desde X = 39,45", strip_start, 39.45, 0.001)

	# Checkpoints y Exit.
	var cp1: Dictionary = _entry(checkpoints, "CP1")
	var cp2: Dictionary = _entry(checkpoints, "CP2")
	_check_vector("Datos: CP1 posición", _vec(cp1, "position"), Vector3(2, 0, 0))
	_check("Datos: CP1 sobre PlataformaCP1", _covers(_course_entry("PlataformaCP1"), _vec(cp1, "position")))
	_check_vector("Datos: CP2 posición", _vec(cp2, "position"), Vector3(43, 3.5, 0))
	_check("Datos: CP2 sobre el Bastión, pasado el péndulo",
		_covers(bastion, _vec(cp2, "position")) and _vec(cp2, "position").x - 1.1 > pendulum_pos.x + 0.15 + PLAYER_RADIUS)
	_check_float("Datos: la Exit está en el borde este de la Pasarela", _right(_course_entry("Pasarela")), 50.5)


# ---------------------------------------------------------------------------
# Sección generada
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var section := (load(SECTION_PATH) as PackedScene).instantiate() as Level5Section
	_check("Sección: carga como Level5Section", section != null)
	if section == null:
		return
	add_child(section)
	await get_tree().process_frame
	await get_tree().physics_frame

	_check("Sección: hereda de Level4Section y ParkourSection", section is Level4Section and section is ParkourSection)
	_check_int("Sección: tabla de plataformas", section.platform_table.size(), 6)
	_check_int("Sección: tabla de frágiles", section.crumbling_table.size(), 2)
	_check_int("Sección: tabla de trampolines", section.jump_pad_table.size(), 1)
	_check_int("Sección: tabla de peligros", section.hazard_table.size(), 2)
	_check_int("Sección: sin móviles", section.moving_platform_table.size(), 0)
	_check_int("Sección: sin rampas, rieles ni meta",
		section.ramp_table.size() + section.rail_table.size() + section.goal_table.size(), 0)
	_check("Sección: saltos válidos", section.validate_jumps())

	var entry := section.get_node_or_null("Entry") as Node3D
	var exit_marker := section.get_node_or_null("Exit") as Node3D
	_check("Sección: Entry en (0, 0,1, 0)", entry != null and entry.position.distance_to(Vector3(0, 0.1, 0)) < 0.01)
	_check("Sección: Exit en (50,5, 3,6, 0)",
		exit_marker != null and exit_marker.position.distance_to(Vector3(50.5, 3.6, 0)) < 0.01)
	_check("Sección: Entry y Exit miran a +X",
		entry != null and exit_marker != null
		and absf(entry.rotation.y + PI / 2.0) < 0.001 and absf(exit_marker.rotation.y + PI / 2.0) < 0.001)
	var zone := section.get_node_or_null("KillZone") as KillZone
	_check("Sección: KillZone local", zone != null)
	if zone != null:
		_check_float("Sección: KillZone a Y = -6", zone.position.y, -6.0)
		_check("Sección: KillZone cubre todo el recorrido",
			zone.position.x - zone.size.x * 0.5 <= -4.0 and zone.position.x + zone.size.x * 0.5 >= 54.0
			and zone.size.z * 0.5 >= 15.0)
		_check("Sección: KillZone por debajo del pie del Bastión", zone.position.y + zone.size.y * 0.5 < -2.5)
		_check("Sección: KillZone capa 4 / máscara 2", zone.collision_layer == 4 and zone.collision_mask == 2)
	var env := section.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check("Sección: ambiente del eclipse (niebla violeta 0,008, ambiental 0,25)",
		env != null and env.environment.background_mode == Environment.BG_SKY
		and is_equal_approx(env.environment.fog_density, 0.008)
		and is_equal_approx(env.environment.ambient_light_energy, 0.25)
		and env.environment.fog_light_color.b > env.environment.fog_light_color.g)
	var sun := section.get_node_or_null("Sun") as DirectionalLight3D
	_check("Sección: sol frío y tenue con sombras",
		sun != null and sun.shadow_enabled and is_equal_approx(sun.light_energy, 0.35))

	var generated := section.get_node_or_null("Generated") as Node3D
	_check("Sección: Generated", generated != null)
	if generated == null:
		return

	for piece: String in FIXED:
		var node := generated.get_node_or_null(piece) as LevelPlatform
		_check("Generado: %s fija" % piece, node != null)
		if node == null:
			continue
		var data: Dictionary = _course_entry(piece)
		_check_vector("Generado: %s posición" % piece, node.position, _vec(data, "position"))
		_check_vector("Generado: %s tamaño" % piece, node.size, _vec(data, "size"))
		_check("Generado: %s de obsidiana con borde naranja" % piece,
			_material_path(node.surface_material).ends_with("mat_obsidian.tres")
			and _material_path(node.edge_material).ends_with("mat_edge_orange.tres"))
		_check_int("Generado: %s capa" % piece, node.collision_layer, 1)
	for piece: String in CRUMBLING:
		var node := generated.get_node_or_null(piece) as CrumblingPlatform
		_check("Generado: %s frágil" % piece, node != null)
		if node == null:
			continue
		_check_vector("Generado: %s posición" % piece, node.position, _vec(_course_entry(piece), "position"))
		_check("Generado: %s borde cian, cae a los 0,7 s y vuelve a los 3 s" % piece,
			_material_path(node.edge_material).ends_with("mat_edge_cyan.tres")
			and is_equal_approx(node.collapse_delay, 0.7) and is_equal_approx(node.respawn_time, 3.0)
			and node.reset_on_respawn)
		_check("Generado: %s sólida al empezar" % piece, node.is_solid())

	var pad := generated.get_node_or_null("T1") as JumpPad
	_check("Generado: T1 trampolín", pad != null)
	if pad != null:
		_check_vector("Generado: T1 posición", pad.position, Vector3(32.5, 0.5, 0))
		_check_float("Generado: T1 velocidad", pad.launch_velocity, 13.0)
	for cp_name: String in ["CP1", "CP2"]:
		var cp := generated.get_node_or_null(cp_name) as Level2Checkpoint
		_check("Generado: %s" % cp_name,
			cp != null and cp.position.distance_to(_vec(_entry(Level5Data.parkour_a_checkpoints(), cp_name), "position")) < 0.01)

	var hazards: Array[Hazard] = section.get_hazards()
	_check_int("Generado: dos peligros", hazards.size(), 2)
	var sweeper := generated.get_node_or_null("Barredora") as Sweeper
	var pendulum := generated.get_node_or_null("Pendulo") as Pendulum
	_check("Generado: barredora", sweeper != null and hazards.has(sweeper))
	_check("Generado: péndulo", pendulum != null and hazards.has(pendulum))
	if sweeper != null:
		_check_vector("Generado: barredora en el centro de P2", sweeper.position, Vector3(14.5, 0, 0))
		_check("Generado: barredora con los valores de su escena (3,2 m, 75°/s)",
			is_equal_approx(sweeper.arm_length, 3.2) and is_equal_approx(sweeper.angular_speed_degrees, 75.0))
		_check("Generado: barredora en el grupo de peligros", sweeper.is_in_group(Hazard.GROUP_NAME))
		_check("Generado: barredora con material rojo",
			_material_path(sweeper.hazard_material).ends_with("mat_hazard.tres"))
	if pendulum != null:
		_check_vector("Generado: péndulo sobre el Bastión", pendulum.position, Vector3(40, 3.5, 0))
		_check_float("Generado: péndulo sin giro (oscila en Z)", pendulum.rotation.y, 0.0)
		_check("Generado: péndulo con los valores de su escena (±60°, 2,4 s)",
			is_equal_approx(pendulum.amplitude_degrees, 60.0) and is_equal_approx(pendulum.period, 2.4))
		_check_float("Generado: hoja a 0,4 m del suelo del Bastión", pendulum.get_lowest_clearance(), 0.4)
		_check_float("Generado: a 60° la hoja sale del Bastión (|Z| > 2)",
			absf(pendulum.get_blade_position_at(0.6).z), 3.897, 0.01)
		_check("Generado: el péndulo no golpea la Pasarela ni CP2",
			pendulum.position.x + 0.15 + PLAYER_RADIUS < 43.0 - 1.1)

	# Física.
	var space := get_world_3d().direct_space_state
	for piece: String in COURSE:
		var data: Dictionary = _course_entry(piece)
		var x: float = _vec(data, "position").x
		var hit: Dictionary = _ray(space, Vector3(x + 1.0, 8.0, LANE), Vector3(x + 1.0, -5.0, LANE))
		_check("Física: superficie de %s a Y = %.1f" % [piece, _top(data)],
			not hit.is_empty() and absf((hit.position as Vector3).y - _top(data)) < 0.03,
			str(hit.get("position", "")))
	for x: float in [5.25, 10.5, 18.5, 23.5, 28.5, 34.0]:
		var hit: Dictionary = _ray(space, Vector3(x, 8.0, LANE), Vector3(x, -20.0, LANE))
		_check("Física: bajo el hueco X = %.2f solo hay vacío" % x, hit.is_empty(), str(hit.get("position", "")))
	var face: Dictionary = _ray(space, Vector3(33.6, -2.2, 0), Vector3(36.0, -2.2, 0))
	_check("Física: el Bastión es macizo hasta su pie",
		not face.is_empty() and absf((face.position as Vector3).x - 34.5) < 0.01, str(face.get("position", "")))
	if sweeper != null:
		var post: Dictionary = _ray(space, Vector3(12.0, 0.6, 0), Vector3(15.0, 0.6, 0))
		_check("Física: el poste de la barredora es sólido (r = 0,3)",
			not post.is_empty() and absf((post.position as Vector3).x - 14.2) < 0.02, str(post.get("position", "")))
		var lane_hit: Dictionary = _ray(space, Vector3(12.0, 0.6, LANE - PLAYER_RADIUS), Vector3(17.0, 0.6, LANE - PLAYER_RADIUS))
		_check("Física: el carril del bot no toca el poste", lane_hit.is_empty(), str(lane_hit.get("position", "")))

	# Reconstruir no duplica.
	section.build()
	await get_tree().process_frame
	var again := section.get_node("Generated") as Node3D
	_check_int("Sección: reconstruir no duplica (%d nodos)" % again.get_child_count(), again.get_child_count(), 6 + 2 + 1 + 2 + 2)
	_check_int("Sección: reconstruir conserva los dos peligros", section.get_hazards().size(), 2)

	section.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Con un Player real
# ---------------------------------------------------------------------------

func _test_with_player() -> void:
	var scene := (load(TEST_PATH) as PackedScene).instantiate() as Node3D
	add_child(scene)
	await get_tree().process_frame
	for i: int in 3:
		await get_tree().physics_frame

	var player := scene.get_node_or_null("Player") as Player
	var section := scene.get_node_or_null("ParkourA") as Level5Section
	_check("Prueba: Player y sección", player != null and section != null)
	if player == null or section == null:
		return
	_check("Prueba: sin farol", player.get_node_or_null("Lantern") == null)
	_check("Prueba: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Prueba: checkpoint inicial en CP1",
		GameManager.has_checkpoint and GameManager.checkpoint_transform.origin.distance_to(Vector3(2, 0.1, 0)) < 0.15)
	for i: int in 30:
		await get_tree().physics_frame
	_check("Prueba: sin deriva tras 30 pasos",
		player.global_position.distance_to(Vector3(2, 0, 0)) < 0.15, str(player.global_position))
	_check("Prueba: en el suelo", player.is_on_floor())

	var generated: Node3D = section.get_node("Generated") as Node3D
	var cp1 := generated.get_node("CP1") as Level2Checkpoint
	var cp2 := generated.get_node("CP2") as Level2Checkpoint
	var c1 := generated.get_node("C1") as CrumblingPlatform
	var sweeper := generated.get_node("Barredora") as Sweeper
	var pendulum := generated.get_node("Pendulo") as Pendulum

	# Golpes antes de llegar a CP2: todos devuelven a CP1.
	await _test_hazard_hit(player, sweeper, Vector3(16.5, 0.1, 0.0), cp1, "Barredora (parado a 2 m del eje)", 5.5)
	await _test_hazard_hit(player, pendulum, Vector3(40.0, 3.6, 0.0), cp1, "Péndulo (parado en la franja, antes de CP2)", 3.0)
	await _test_crumbling_fall(player, c1, cp1)
	await _test_safe_corner(player, sweeper)
	_test_timing_windows(sweeper, pendulum)
	await _test_bad_timing(player, sweeper, cp1)

	# Recorrido completo corriendo.
	await _wait_vulnerable()
	var respawns: Array[int] = [0]
	var on_respawn := func() -> void: respawns[0] += 1
	GameManager.respawn_started.connect(on_respawn)
	var hits_before: int = sweeper.get_hit_count() + pendulum.get_hit_count()
	await _run_course(player, section)
	_check_int("Recorrido: ningún golpe de los peligros",
		sweeper.get_hit_count() + pendulum.get_hit_count() - hits_before, 0)
	_check_int("Recorrido: ningún respawn", respawns[0], 0)
	GameManager.respawn_started.disconnect(on_respawn)

	# Caída desde la Pasarela: reaparece en CP2.
	await _wait_vulnerable()
	var finished: bool = await _fall_and_respawn(player, Vector3(48.5, 3.4, 2.5))
	_check("Pasarela: cae al vacío y reaparece", finished)
	_check("Pasarela: reaparece en CP2", player.global_position.distance_to(cp2.global_position) < 0.3,
		str(player.global_position))

	scene.queue_free()
	await get_tree().process_frame


## Parado donde pasa el peligro: le golpea y reaparece en "checkpoint".
func _test_hazard_hit(player: Player, hazard: Hazard, at: Vector3, checkpoint: Node3D, label: String,
		max_seconds: float) -> void:
	await _wait_vulnerable()
	var before: int = hazard.get_hit_count()
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	await _place(player, at)
	for frame: int in int((max_seconds + 1.0) * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if finished[0]:
			break
	GameManager.respawn_finished.disconnect(on_finished)
	_check_int("%s: golpea una vez" % label, hazard.get_hit_count() - before, 1)
	_check("%s: reaparece en %s" % [label, checkpoint.name],
		finished[0] and player.global_position.distance_to(checkpoint.global_position) < 0.3,
		str(player.global_position))
	await _wait_seconds(0.3)
	_check("%s: queda de pie" % label, player.is_on_floor())


## De pie sobre C1: se hunde a los 0,7 s, cae a la KillZone y reaparece en
## CP1 con C1 restaurada.
func _test_crumbling_fall(player: Player, c1: CrumblingPlatform, checkpoint: Node3D) -> void:
	await _wait_vulnerable()
	var finished: bool = await _fall_and_respawn(player, Vector3(21.0, 0.1, LANE))
	_check("C1: se hunde bajo el jugador parado", finished)
	_check("C1: reaparece en CP1", player.global_position.distance_to(checkpoint.global_position) < 0.3,
		str(player.global_position))
	await _wait_seconds(0.5)
	_check("C1: restaurada tras el respawn", c1.is_solid())


## Cae desde "at" (o se queda en una frágil hasta que cede) y espera el
## respawn. Devuelve true si ha caído por debajo de Y = -4 y ha reaparecido.
func _fall_and_respawn(player: Player, at: Vector3) -> bool:
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	await _place(player, at)
	var lowest: float = INF
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		lowest = minf(lowest, player.global_position.y)
		if finished[0]:
			break
	GameManager.respawn_finished.disconnect(on_finished)
	await _wait_seconds(0.3)
	return finished[0] and lowest < -4.0


## En una esquina de P2 (pies a 3,68 m del eje) el brazo nunca llega.
func _test_safe_corner(player: Player, sweeper: Sweeper) -> void:
	await _wait_vulnerable()
	var before: int = sweeper.get_hit_count()
	await _place(player, Vector3(17.1, 0.1, 2.6))
	await _wait_seconds(5.0)
	_check_int("Esquina de P2: una vuelta entera sin golpe", sweeper.get_hit_count() - before, 0)
	_check("Esquina de P2: sigue en la esquina, de pie",
		player.is_on_floor() and player.global_position.distance_to(Vector3(17.1, 0.0, 2.6)) < 0.1,
		str(player.global_position))


## Fracción de cada ciclo en la que se puede salir sin que el peligro toque
## al jugador: ni siempre (obliga a cronometrar) ni nunca.
func _test_timing_windows(sweeper: Sweeper, pendulum: Pendulum) -> void:
	var safe_sweeper: int = 0
	var samples: int = 480
	for i: int in samples:
		if _sweeper_crossing_safe(sweeper, 7.0, sweeper.get_cycle_duration() * i / samples):
			safe_sweeper += 1
	var ratio_sweeper: float = float(safe_sweeper) / samples
	_check("Barredora: se puede salir de P1 el %.0f %% de cada vuelta (obliga a cronometrar)" % (100.0 * ratio_sweeper),
		ratio_sweeper > 0.2 and ratio_sweeper < 0.9)
	var safe_pendulum: int = 0
	for i: int in samples:
		if _pendulum_crossing_safe(pendulum, 38.0, pendulum.get_cycle_duration() * i / samples):
			safe_pendulum += 1
	var ratio_pendulum: float = float(safe_pendulum) / samples
	_check("Péndulo: se puede arrancar el %.0f %% de cada periodo (obliga a cronometrar)" % (100.0 * ratio_pendulum),
		ratio_pendulum > 0.2 and ratio_pendulum < 0.9)


## Saliendo de P1 en mal momento, el brazo golpea al jugador al cruzar P2 y
## reaparece en CP1.
func _test_bad_timing(player: Player, sweeper: Sweeper, checkpoint: Node3D) -> void:
	await _wait_vulnerable()
	await _place(player, Vector3(7.0, 0.1, LANE))
	# Busca un instante malo con margen: también lo son 0,15 s antes y después.
	var found: bool = false
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		var now: float = sweeper.get_time()
		if not _sweeper_crossing_safe(sweeper, 7.0, now) and not _sweeper_crossing_safe(sweeper, 7.0, now - 0.15) 				and not _sweeper_crossing_safe(sweeper, 7.0, now + 0.15):
			found = true
			break
		await get_tree().physics_frame
	_check("Mal momento: encuentra un instante en que el brazo cortará el paso", found)
	var before: int = sweeper.get_hit_count()
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	# Al empezar el respawn el jugador suelta los controles (si no, seguiría
	# corriendo desde CP1).
	var on_started := func() -> void: _release_all()
	GameManager.respawn_started.connect(on_started)
	GameManager.respawn_finished.connect(on_finished)
	await _run_jumps(player, [9.5, 17.5], func(p: Vector3) -> bool: return p.x > 19.5 or finished[0], 3.0)
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		if finished[0]:
			break
		await get_tree().physics_frame
	GameManager.respawn_started.disconnect(on_started)
	GameManager.respawn_finished.disconnect(on_finished)
	await _wait_seconds(0.3)
	_check_int("Mal momento: el brazo le golpea al cruzar P2", sweeper.get_hit_count() - before, 1)
	_check("Mal momento: reaparece en CP1", finished[0] and player.global_position.distance_to(checkpoint.global_position) < 0.3,
		str(player.global_position))


## Recorre la sección corriendo por el carril Z = 0,9:
## 1. A1 hasta P1 y se detiene.
## 2. Espera a que la barredora deje paso, cruza P2 y salta A3, A4 (frágiles)
##    y A5 sin pararse; T1 lo lanza al Bastión.
## 3. Se detiene antes del péndulo, espera a que pase la hoja y cruza.
## 4. Activa CP2 y llega a la Exit.
func _run_course(player: Player, section: Level5Section) -> void:
	var generated: Node3D = section.get_node("Generated") as Node3D
	var sweeper := generated.get_node("Barredora") as Sweeper
	var pendulum := generated.get_node("Pendulo") as Pendulum
	var pad := generated.get_node("T1") as JumpPad
	var cp2 := generated.get_node("CP2") as Level2Checkpoint
	var started: int = Engine.get_physics_frames()

	# 1) A1 hasta P1.
	await _place(player, Vector3(2.0, 0.1, LANE))
	var a1: Dictionary = await _run_jumps(player, [4.0], func(p: Vector3) -> bool: return p.x > 6.5 and p.y > -0.1, 3.0)
	_check("Recorrido: A1 de CP1 a P1 (aterriza en X = %.2f)" % float(a1.landing_x), bool(a1.ok), str(a1))
	await _settle()
	_check("Recorrido: se detiene sobre P1", player.is_on_floor() and player.global_position.x < 9.5 - PLAYER_RADIUS,
		str(player.global_position))
	await _walk_to_x(player, 7.0)

	# 2) Espera a la barredora.
	var waited: float = 0.0
	var safe: bool = false
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		if _sweeper_crossing_safe(sweeper, player.global_position.x):
			safe = true
			break
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
	_check("Recorrido: encuentra un hueco de la barredora (espera %.2f s de 4,8)" % waited, safe)
	var launches: int = pad.get_launch_count()
	var lower: Dictionary = await _run_jumps(player, [9.5, 17.5, 22.5, 27.5],
		func(p: Vector3) -> bool: return p.y > 3.4, 8.0, true)
	_check("Recorrido: cruza P2, C1, C2 y P3 y T1 lo sube al Bastión", bool(lower.ok), str(lower))
	_check_int("Recorrido: T1 lanza una vez", pad.get_launch_count() - launches, 1)
	_check("Recorrido: aterriza en el Bastión antes de la franja del péndulo (X = %.2f)" % float(lower.landing_x),
		float(lower.landing_x) > 34.5 and float(lower.landing_x) < 39.45)
	_check("Recorrido: nunca cae", float(lower.min_y) > -0.3, "%.2f" % float(lower.min_y))
	await _settle()
	_check("Recorrido: se detiene antes del péndulo (X = %.2f)" % player.global_position.x,
		player.is_on_floor() and player.global_position.x < 39.45 and player.global_position.y > 3.4)
	await _walk_to_x(player, 38.0)

	# 3) Espera al péndulo y cruza.
	waited = 0.0
	safe = false
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		if _pendulum_crossing_safe(pendulum, player.global_position.x):
			safe = true
			break
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
	_check("Recorrido: encuentra un hueco del péndulo (espera %.2f s de 2,4)" % waited, safe)
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var crossed: bool = false
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if player.global_position.x > 41.0:
			crossed = true
			break
	_check("Recorrido: cruza la franja del péndulo", crossed and player.global_position.y > 3.4, str(player.global_position))

	# 4) CP2 y Exit.
	var exit_x: float = 50.0
	for frame: int in int(4.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var speed: float = absf(player.velocity.x)
		if exit_x - player.global_position.x <= speed * speed / (2.0 * DECELERATION) + 0.02:
			break
	_release_all()
	await _settle()
	var seconds: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	_check("Recorrido: CP2 activado", bool(cp2.get("_fx_played")))
	_check("Recorrido: checkpoint en CP2",
		GameManager.checkpoint_transform.origin.distance_to(cp2.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	var exit_marker := section.get_node("Exit") as Node3D
	_check("Recorrido: termina junto a la Exit en %.1f s" % seconds,
		player.is_on_floor() and player.global_position.distance_to(exit_marker.global_position) < 1.2,
		str(player.global_position))


## Corre hacia +X saltando al llegar a cada borde de "edges" (menos el
## margen) hasta que "landed" se cumple estando en el suelo tras el último
## salto (o tras un lanzamiento de trampolín si "after_pad").
func _run_jumps(player: Player, edges: Array, landed: Callable, max_seconds: float,
		after_pad: bool = false) -> Dictionary:
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var airborne_since_last: bool = false
	var launched: bool = false
	var min_y: float = INF
	var result: Dictionary = {"ok": false, "landing_x": -1.0, "min_y": INF, "end": Vector3.ZERO}
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		min_y = minf(min_y, pos.y)
		if not player.is_on_floor():
			airborne_since_last = true
			if after_pad and next >= edges.size() and player.velocity.y > 9.0:
				launched = true
		if next < edges.size() and player.is_on_floor() and pos.x >= float(edges[next]) - TAKEOFF_MARGIN:
			Input.action_press("jump")
			jump_held = true
			next += 1
			airborne_since_last = false
			continue
		var done_jumping: bool = next >= edges.size() and airborne_since_last
		if after_pad:
			done_jumping = launched
		if done_jumping and player.is_on_floor() and landed.call(pos):
			result["ok"] = true
			result["landing_x"] = pos.x
			break
		if pos.y < -1.0:
			break
	_release_all()
	result["min_y"] = min_y
	result["end"] = player.global_position
	return result


## Simula el cruce de P2 desde parado en "x0" (aceleración, A2, carrera y A3)
## y comprueba con el reloj de la barredora que el brazo no toca al jugador.
## Margen de 0,25 m sobre el contacto real.
func _sweeper_crossing_safe(sweeper: Sweeper, x0: float, start_time: float = NAN) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var y: float = 0.0
	var vy: float = 0.0
	var on_floor: bool = true
	var takeoffs: Array[float] = [9.5 - TAKEOFF_MARGIN, 17.5 - TAKEOFF_MARGIN]
	var next: int = 0
	var center: Vector3 = sweeper.global_position
	var margin: float = 0.25
	var now: float = sweeper.get_time() if is_nan(start_time) else start_time
	for step: int in 240:
		var t: float = step * dt
		if on_floor:
			vx = minf(vx + ACCELERATION * dt, RUN_SPEED)
			if next < takeoffs.size() and x >= takeoffs[next]:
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


## Simula el cruce del péndulo desde parado en "x0" y comprueba con su reloj
## que la hoja no está a la altura ni a lo ancho del carril mientras el
## jugador pisa la franja (con margen).
func _pendulum_crossing_safe(pendulum: Pendulum, x0: float, start_time: float = NAN) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var now: float = pendulum.get_time() if is_nan(start_time) else start_time
	var strip: float = 0.15 + PLAYER_RADIUS + 0.2
	for step: int in 120:
		var t: float = step * dt
		vx = minf(vx + ACCELERATION * dt, RUN_SPEED)
		x += vx * dt
		if absf(x - pendulum.global_position.x) < strip:
			var blade: Vector3 = pendulum.get_blade_position_at(now + t)
			# La hoja mide 1,2 × 1,2: su semidiagonal es 0,85 m.
			if absf(blade.z - LANE) < 0.85 + PLAYER_RADIUS + 0.2 and blade.y - 0.85 < PLAYER_HEIGHT + 0.2:
				return false
		if x > pendulum.global_position.x + strip:
			return true
	return true


func _settle() -> void:
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame


## Anda en X hasta "target_x", soltando a tiempo para frenar encima.
func _walk_to_x(player: Player, target_x: float) -> void:
	var dir: float = signf(target_x - player.global_position.x)
	if absf(target_x - player.global_position.x) < 0.1:
		return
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


## La invulnerabilidad dura 1 s de juego (60 pasos de física): se espera a
## que acabe. El tope en reloj real es solo una salvaguarda.
func _wait_vulnerable() -> void:
	var deadline: int = Time.get_ticks_msec() + 3000
	while GameManager.is_invulnerable() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	for i: int in int(ceil(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _course_entry(piece: String) -> Dictionary:
	if CRUMBLING.has(piece):
		return _entry(Level5Data.parkour_a_crumbling(), piece)
	return _entry(Level5Data.parkour_a_platforms(), piece)


func _entry(table: Array[Dictionary], entry_name: String) -> Dictionary:
	for entry: Dictionary in table:
		if String(entry.get("name", "")) == entry_name:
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


func _bottom(entry: Dictionary) -> float:
	return _vec(entry, "position").y - _vec(entry, "size").y * 0.5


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
