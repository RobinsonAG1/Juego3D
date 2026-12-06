extends Node3D
## Nivel 3 — Fase 4: verificación del Parkour A «El Puente de Cuarzo».
##
## Comprueba datos, geometría generada, plataformas frágiles, foso y rampa, y
## recorre la sección con un Player real dirigido por acciones de entrada
## (corriendo y andando). También cae al foso y vuelve a subir por la rampa.
##
## Ejecutar en headless:
##   godot --headless --path . res://levels/_verify_l3_phase_4.tscn --quit-after 7200

const SECTION_PATH: String = "res://levels/level_3/parkour_a.tscn"
const TEST_PATH: String = "res://levels/level_3/tests/test_parkour_a.tscn"

const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const PLAYER_HEIGHT: float = 1.8
const PLAYER_RADIUS: float = 0.4

## Orden del recorrido y si cada pieza es frágil.
const COURSE: Array[String] = ["Pad", "C1", "C2", "P2", "C3", "C4", "P3", "Pasarela"]
const CRUMBLING_NAMES: Array[String] = ["C1", "C2", "C3", "C4"]
const WALL_NAMES: Array[String] = ["ParedNorte", "ParedSur", "ParedEste", "ParedOeste"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_playthrough()

	_release_all()
	print("RESULTADO NIVEL 3 FASE 4: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level3Data.parkour_a_platforms()
	var crumbling: Array[Dictionary] = Level3Data.parkour_a_crumbling()
	var checkpoints: Array[Dictionary] = Level3Data.parkour_a_checkpoints()
	var jumps: Array[Dictionary] = Level3Data.parkour_a_jumps()
	var ramps: Array[Dictionary] = Level3Data.parkour_a_ramps()

	_check_int("Datos: plataformas y estructuras", platforms.size(), 10)
	_check_int("Datos: frágiles", crumbling.size(), 4)
	_check_int("Datos: checkpoints", checkpoints.size(), 1)
	_check_int("Datos: saltos", jumps.size(), 7)
	_check_int("Datos: rampas", ramps.size(), 1)

	var expected: Dictionary = {
		"Pad": [Vector3(2, -0.25, 0), Vector3(4, 0.5, 4)],
		"C1": [Vector3(7, -0.25, 0), Vector3(3, 0.5, 3)],
		"C2": [Vector3(11.5, -0.25, 0), Vector3(3, 0.5, 3)],
		"P2": [Vector3(17, -0.25, 0), Vector3(4, 0.5, 4)],
		"C3": [Vector3(22.5, -0.25, 0), Vector3(3, 0.5, 3)],
		"C4": [Vector3(27.5, -0.25, 0), Vector3(3, 0.5, 3)],
		"P3": [Vector3(33, -0.25, 0), Vector3(4, 0.5, 4)],
		"Pasarela": [Vector3(38, -0.25, 0), Vector3(6, 0.5, 3)],
	}
	for piece: String in COURSE:
		var table: Array[Dictionary] = crumbling if CRUMBLING_NAMES.has(piece) else platforms
		var entry: Dictionary = _entry(table, piece)
		_check("Datos: %s existe" % piece, not entry.is_empty())
		if entry.is_empty():
			continue
		var values: Array = expected[piece]
		_check_vector("Datos: %s posición" % piece, _vec(entry, "position"), values[0] as Vector3)
		_check_vector("Datos: %s tamaño" % piece, _vec(entry, "size"), values[1] as Vector3)
		_check_float("Datos: %s superficie Y=0" % piece, _top(entry), 0.0)
		if not CRUMBLING_NAMES.has(piece):
			_check("Datos: %s es fija" % piece, String(entry.get("kind", "")) == "platform")

	# Huecos derivados de la geometría frente a la tabla de saltos.
	var gaps: Array[float] = []
	for i: int in COURSE.size() - 1:
		var a: Dictionary = _course_entry(COURSE[i])
		var b: Dictionary = _course_entry(COURSE[i + 1])
		gaps.append(_left(b) - _right(a))
	for i: int in mini(gaps.size(), jumps.size()):
		_check_float("Datos: %s hueco = geometría" % String(jumps[i].get("name", "")),
			float(jumps[i].get("gap", -1.0)), gaps[i])
		_check_float("Datos: %s sin desnivel" % String(jumps[i].get("name", "")),
			float(jumps[i].get("rise", -1.0)), 0.0)
	_check_float("Datos: la pasarela termina en X = 41", _right(_course_entry("Pasarela")), 41.0)

	var air_time: float = 2.0 * JUMP_VELOCITY / GRAVITY
	var run_reach: float = RUN_SPEED * air_time
	var walk_reach: float = WALK_SPEED * air_time
	var worst_gap: float = 0.0
	for gap: float in gaps:
		worst_gap = maxf(worst_gap, gap)
	_check_float("Datos: peor hueco", worst_gap, 2.0)
	_check("Datos: peor salto ≤ 49 % del alcance corriendo",
		worst_gap / run_reach <= 0.49, "%.3f" % (worst_gap / run_reach))
	_check("Datos: todos los saltos posibles andando (≤ 75 %)",
		worst_gap / walk_reach <= 0.75, "%.3f" % (worst_gap / walk_reach))

	# Reglas de las frágiles.
	var run_of_crumbling: int = 0
	var max_run: int = 0
	for piece: String in COURSE:
		if CRUMBLING_NAMES.has(piece):
			run_of_crumbling += 1
			max_run = maxi(max_run, run_of_crumbling)
		else:
			run_of_crumbling = 0
	_check_int("Reglas: como máximo 2 frágiles seguidas", max_run, 2)
	for i: int in COURSE.size() - 1:
		if CRUMBLING_NAMES.has(COURSE[i]):
			_check("Reglas: salto desde %s ≤ 2,0 m" % COURSE[i], gaps[i] <= 2.0)
	_check("Reglas: ninguna frágil precede a una móvil",
		Level3Data.parkour_a_platforms().all(
			func(e: Dictionary) -> bool: return String(e.get("kind", "")) != "moving"))

	var cp1: Dictionary = _entry(checkpoints, "CP1")
	_check_vector("Datos: CP1 posición", _vec(cp1, "position"), Vector3(33, 0, 0))
	var cp_on_crumbling: bool = false
	for piece: String in CRUMBLING_NAMES:
		cp_on_crumbling = cp_on_crumbling or _covers(_entry(crumbling, piece), _vec(cp1, "position"))
	_check("Reglas: CP1 sobre P3 (fija)", _covers(_course_entry("P3"), _vec(cp1, "position")))
	_check("Reglas: CP1 no está sobre una frágil", not cp_on_crumbling)

	for piece: String in CRUMBLING_NAMES:
		var entry: Dictionary = _entry(crumbling, piece)
		var walk_time: float = (_vec(entry, "size").x - 0.5) / WALK_SPEED
		_check("Reglas: %s se cruza andando antes de caer (%.3f s < 0,7 s)" % [piece, walk_time],
			walk_time < 0.7)

	# Foso y rampa.
	var foso: Dictionary = _entry(platforms, "Foso")
	_check_vector("Datos: Foso posición", _vec(foso, "position"), Vector3(17.5, -2.75, 0))
	_check_vector("Datos: Foso tamaño", _vec(foso, "size"), Vector3(35, 0.5, 12))
	_check_float("Datos: suelo del foso Y = -2,5", _top(foso), Level3Data.PIT_TOP_Y)
	var jump_height: float = JUMP_VELOCITY * JUMP_VELOCITY / (2.0 * GRAVITY)
	_check("Datos: del foso no se sale saltando",
		absf(Level3Data.PIT_TOP_Y) > jump_height + 0.5,
		"%.2f frente a %.2f" % [absf(Level3Data.PIT_TOP_Y), jump_height])
	var clearance: float = (Level3Data.PARKOUR_TOP_Y - Level3Data.PARKOUR_PLATFORM_HEIGHT) \
		- Level3Data.PIT_TOP_Y
	_check("Datos: el jugador cabe bajo las plataformas (%.2f m > 1,8 m)" % clearance,
		clearance > PLAYER_HEIGHT)
	for wall_name: String in WALL_NAMES:
		var wall: Dictionary = _entry(platforms, wall_name)
		_check("Datos: %s existe" % wall_name, not wall.is_empty())
		_check("Datos: %s tipo muro" % wall_name, String(wall.get("kind", "")) == "wall")
		_check_float("Datos: %s cara superior Y=0" % wall_name, _top(wall), 0.0)
		_check_float("Datos: %s base en el foso" % wall_name,
			_vec(wall, "position").y - _vec(wall, "size").y * 0.5, Level3Data.PIT_TOP_Y)

	var repisa: Dictionary = _entry(platforms, "Repisa")
	_check_vector("Datos: Repisa posición", _vec(repisa, "position"), Vector3(2, -0.25, 3.5))
	_check_vector("Datos: Repisa tamaño", _vec(repisa, "size"), Vector3(4, 0.5, 3))
	var ramp: Dictionary = _entry(ramps, "RampaFoso")
	var low: Vector3 = _vec(ramp, "position")
	var run: float = float(ramp.get("run", 0.0))
	var rise: float = float(ramp.get("rise", 0.0))
	var width: float = float(ramp.get("width", 0.0))
	_check_vector("Datos: rampa borde bajo", low, Vector3(9.5, -2.5, 3.5))
	_check_float("Datos: rampa yaw", float(ramp.get("yaw_degrees", 0.0)), 180.0)
	_check("Datos: rampa pendiente ≤ 25°", rad_to_deg(atan2(rise, run)) <= 25.0,
		"%.2f°" % rad_to_deg(atan2(rise, run)))
	_check_float("Datos: rampa borde alto X = borde este de la repisa", low.x - run, _right(repisa))
	_check_float("Datos: rampa borde alto Y = 0", low.y + rise, 0.0)
	_check_float("Datos: rampa centrada en la repisa", low.z, _vec(repisa, "position").z)
	_check("Datos: rampa dentro del foso",
		low.z + width * 0.5 < 6.0 and low.x - run >= 0.0)
	var c1: Dictionary = _entry(crumbling, "C1")
	_check("Datos: la rampa no queda bajo C1",
		low.z - width * 0.5 > _vec(c1, "position").z + _vec(c1, "size").z * 0.5)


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

	_check_int("Sección: tabla de plataformas", section.platform_table.size(), 10)
	_check_int("Sección: tabla de frágiles", section.crumbling_table.size(), 4)
	_check_int("Sección: sin móviles", section.moving_platform_table.size(), 0)
	_check_int("Sección: sin rieles", section.rail_table.size(), 0)
	_check_int("Sección: sin meta", section.goal_table.size(), 0)
	_check("Sección: saltos válidos", section.validate_jumps())

	var entry := section.get_node_or_null("Entry") as Node3D
	var exit_marker := section.get_node_or_null("Exit") as Node3D
	_check("Sección: Entry en (0, 0,1, 0)",
		entry != null and entry.position.distance_to(Vector3(0, 0.1, 0)) < 0.01)
	_check("Sección: Exit en (41, 0,1, 0)",
		exit_marker != null and exit_marker.position.distance_to(Vector3(41, 0.1, 0)) < 0.01)
	var safety := section.get_node_or_null("SafetyKillZone") as KillZone
	_check("Sección: KillZone de seguridad a Y = -15",
		safety != null and is_equal_approx(safety.position.y, -15.0))
	if safety != null:
		_check("Sección: KillZone cubre el recorrido",
			safety.position.x - safety.size.x * 0.5 <= -2.0
			and safety.position.x + safety.size.x * 0.5 >= 43.0)
	var env := section.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check("Sección: entorno de cueva con niebla",
		env != null and env.environment.fog_enabled
		and env.environment.background_mode == Environment.BG_COLOR)
	_check_int("Sección: luces de cristal",
		section.get_node("Cristales").get_child_count(), 3)

	var generated := section.get_node_or_null("Generated") as Node3D
	_check("Sección: Generated", generated != null)
	if generated == null:
		return

	for piece: String in ["Pad", "P2", "P3", "Pasarela", "Repisa"]:
		var node := generated.get_node_or_null(piece) as LevelPlatform
		_check("Generado: %s fija" % piece, node != null)
		if node == null:
			continue
		_check_vector("Generado: %s posición" % piece, node.position,
			_vec(_entry(Level3Data.parkour_a_platforms(), piece), "position"))
		_check("Generado: %s borde naranja" % piece,
			node.edge_material != null
			and node.edge_material.resource_path.ends_with("mat_edge_orange.tres"))
		_check("Generado: %s roca oscura" % piece,
			node.surface_material != null
			and node.surface_material.resource_path.ends_with("mat_rock_dark.tres"))
	for piece: String in ["Foso"] + WALL_NAMES:
		var node := generated.get_node_or_null(piece) as LevelPlatform
		_check("Generado: %s sin borde" % piece, node != null and node.edge_material == null)

	var crumbling_nodes: Array[CrumblingPlatform] = []
	for piece: String in CRUMBLING_NAMES:
		var node := generated.get_node_or_null(piece) as CrumblingPlatform
		_check("Generado: %s frágil" % piece, node != null)
		if node == null:
			continue
		crumbling_nodes.append(node)
		_check_vector("Generado: %s posición" % piece, node.position,
			_vec(_entry(Level3Data.parkour_a_crumbling(), piece), "position"))
		_check_vector("Generado: %s tamaño" % piece, node.size, Level3Data.CRUMBLING_SIZE)
		_check("Generado: %s borde cian" % piece,
			node.edge_material != null
			and node.edge_material.resource_path.ends_with("mat_edge_cyan.tres"))
		_check("Generado: %s cuarzo" % piece,
			node.surface_material != null
			and node.surface_material.resource_path.ends_with("mat_quartz.tres"))
		_check_float("Generado: %s retardo" % piece, node.collapse_delay, 0.7)
		_check_float("Generado: %s reaparición" % piece, node.respawn_time, 3.0)
		_check("Generado: %s en el grupo" % piece,
			node.is_in_group(CrumblingPlatform.GROUP_NAME))
		_check("Generado: %s sólida" % piece, node.is_solid())
		_check_int("Generado: %s capa" % piece, node.collision_layer, 1)

	var cp := generated.get_node_or_null("CP1") as Level2Checkpoint
	_check("Generado: CP1", cp != null and cp.position.distance_to(Vector3(33, 0, 0)) < 0.01)
	var ramp := generated.get_node_or_null("RampaFoso") as LevelRamp
	_check("Generado: rampa", ramp != null)
	if ramp != null:
		_check_float("Generado: rampa giro", absf(ramp.rotation.y), PI, 0.001)

	# Física: suelo del foso bajo cada hueco y techo libre bajo las plataformas.
	var space := get_world_3d().direct_space_state
	for i: int in COURSE.size() - 2:
		var a: Dictionary = _course_entry(COURSE[i])
		var b: Dictionary = _course_entry(COURSE[i + 1])
		var mid: float = (_right(a) + _left(b)) * 0.5
		var hit: Dictionary = _ray(space, Vector3(mid, 1.0, 0), Vector3(mid, -5.0, 0))
		_check("Física: bajo el hueco %s-%s está el foso a Y = -2,5" % [COURSE[i], COURSE[i + 1]],
			not hit.is_empty() and absf((hit.position as Vector3).y + 2.5) < 0.01,
			str(hit.get("position", "")))
	var capsule := CapsuleShape3D.new()
	capsule.radius = PLAYER_RADIUS
	capsule.height = PLAYER_HEIGHT
	var under_free: bool = true
	for piece: String in COURSE.slice(0, 7):
		var center: Vector3 = _vec(_course_entry(piece), "position")
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.collision_mask = 1
		query.transform = Transform3D(Basis.IDENTITY,
			Vector3(center.x, Level3Data.PIT_TOP_Y + PLAYER_HEIGHT * 0.5 + 0.02, 0.0))
		if not space.intersect_shape(query, 4).is_empty():
			under_free = false
			print("  cápsula bloqueada bajo %s" % piece)
	_check("Física: el jugador cabe en el foso bajo todas las plataformas", under_free)
	var ramp_hit: Dictionary = _ray(space, Vector3(6.75, 1.0, 3.5), Vector3(6.75, -5.0, 3.5))
	_check("Física: la rampa a mitad de recorrido está a Y = -1,25",
		not ramp_hit.is_empty() and absf((ramp_hit.position as Vector3).y + 1.25) < 0.05,
		str(ramp_hit.get("position", "")))

	# Ciclo de una frágil y reinicio al reaparecer.
	if not crumbling_nodes.is_empty():
		var c1: CrumblingPlatform = crumbling_nodes[0]
		c1.trigger()
		await _wait_seconds(0.8)
		_check("Frágil: C1 cae a los 0,7 s", not c1.is_solid())
		var through: Dictionary = _ray(space, Vector3(7, 1.0, 0), Vector3(7, -5.0, 0))
		_check("Frágil: tras caer, el rayo llega al foso",
			not through.is_empty() and (through.position as Vector3).y < -2.4)
		GameManager.respawn_finished.emit()
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check("Frágil: se restaura con respawn_finished",
			c1.is_solid() and c1.get_state() == CrumblingPlatform.State.IDLE)

	section.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Recorrido con un Player real
# ---------------------------------------------------------------------------

func _test_playthrough() -> void:
	var scene := (load(TEST_PATH) as PackedScene).instantiate() as Node3D
	add_child(scene)
	await get_tree().process_frame
	for i: int in 3:
		await get_tree().physics_frame

	var player := scene.get_node_or_null("Player") as Player
	var section := scene.get_node_or_null("ParkourA") as Level3Section
	_check("Prueba: Player y sección", player != null and section != null)
	if player == null or section == null:
		return
	_check("Prueba: farol", player.get_node_or_null("Lantern") is OmniLight3D)
	_check("Prueba: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Prueba: checkpoint inicial en el Pad",
		GameManager.has_checkpoint
		and GameManager.checkpoint_transform.origin.distance_to(Vector3(2, 0.1, 0)) < 0.05)
	for i: int in 30:
		await get_tree().physics_frame
	_check("Prueba: sin deriva tras 30 pasos",
		player.global_position.distance_to(Vector3(2, 0, 0)) < 0.15, str(player.global_position))
	_check("Prueba: en el suelo", player.is_on_floor())

	var generated: Node3D = section.get_node("Generated") as Node3D
	var crumbling: Array[CrumblingPlatform] = []
	for piece: String in CRUMBLING_NAMES:
		crumbling.append(generated.get_node(piece) as CrumblingPlatform)
	var cp := generated.get_node("CP1") as Level2Checkpoint

	# 1) Corriendo.
	var started: Array[int] = [0]
	var collapsed: Array[int] = [0]
	for platform: CrumblingPlatform in crumbling:
		platform.crumble_started.connect(func() -> void: started[0] += 1)
		platform.collapsed.connect(func() -> void: collapsed[0] += 1)
	var result: Dictionary = await _drive_course(player, true)
	_check("Corriendo: llega a la pasarela", result.reached, str(result))
	_check("Corriendo: nunca cae al foso", result.min_y > -0.3, "%.2f" % result.min_y)
	_check_int("Corriendo: pisa las 4 frágiles", started[0], 4)
	_check("Corriendo: CP1 activado", bool(cp.get("_fx_played")))
	_check("Corriendo: checkpoint en CP1",
		GameManager.checkpoint_transform.origin.distance_to(cp.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	_check("Corriendo: se mantiene en la línea central", absf(result.max_abs_z) < 0.5,
		"%.2f" % result.max_abs_z)
	await _wait_seconds(0.8)
	_check_int("Corriendo: las 4 frágiles caen tras pasar", collapsed[0], 4)
	await _wait_seconds(3.0)
	_check("Corriendo: las frágiles vuelven solas a los 3 s",
		crumbling.all(func(p: CrumblingPlatform) -> bool: return p.is_solid()))

	# 2) Andando (sin correr): el margen de las frágiles debe bastar.
	for platform: CrumblingPlatform in crumbling:
		platform.reset()
	result = await _drive_course(player, false)
	_check("Andando: llega a la pasarela", result.reached, str(result))
	_check("Andando: nunca cae al foso", result.min_y > -0.3, "%.2f" % result.min_y)

	# 3) Caer al foso desde C1 y volver por la rampa.
	for platform: CrumblingPlatform in crumbling:
		platform.reset()
	await get_tree().physics_frame
	var respawns: Array[int] = [0]
	var on_respawn := func() -> void: respawns[0] += 1
	GameManager.respawn_started.connect(on_respawn)
	await _place(player, Vector3(7.0, 0.1, 0.0))
	await _wait_seconds(1.5)
	_check("Foso: C1 cae bajo el jugador", not crumbling[0].is_solid())
	_check("Foso: el jugador está en el suelo del foso",
		absf(player.global_position.y - Level3Data.PIT_TOP_Y) < 0.1 and player.is_on_floor(),
		str(player.global_position))
	var before: Vector3 = player.global_position
	await _wait_seconds(3.0)
	_check("Foso: C1 se restaura con el jugador debajo", crumbling[0].is_solid())
	_check("Foso: restaurarla no mueve al jugador",
		player.global_position.distance_to(before) < 0.05, str(player.global_position))
	_check_int("Foso: sin respawn", respawns[0], 0)

	var reached_ramp: bool = await _walk_until(player, ["move_forward"],
		func() -> bool: return player.global_position.x >= 10.4, 3.0)
	_check("Foso: camina hacia el este bajo C2", reached_ramp, str(player.global_position))
	var reached_lane: bool = await _walk_until(player, ["move_right"],
		func() -> bool: return player.global_position.z >= 3.5, 3.0)
	_check("Foso: se coloca frente a la rampa", reached_lane, str(player.global_position))
	var climbed: bool = await _walk_until(player, ["move_back"],
		func() -> bool: return player.global_position.x <= 2.5, 5.0)
	_check("Foso: sube la rampa hasta la repisa", climbed, str(player.global_position))
	_check("Foso: queda sobre la repisa a Y = 0",
		absf(player.global_position.y) < 0.1 and player.is_on_floor(),
		str(player.global_position))
	var back_on_pad: bool = await _walk_until(player, ["move_left"],
		func() -> bool: return player.global_position.z <= 0.5, 3.0)
	_check("Foso: vuelve al Pad", back_on_pad and absf(player.global_position.y) < 0.1,
		str(player.global_position))
	_check_int("Foso: sin respawn en todo el recorrido", respawns[0], 0)
	GameManager.respawn_started.disconnect(on_respawn)

	scene.queue_free()
	await get_tree().process_frame


## Recorre el parkour de oeste a este. Salta al llegar al borde de cada pieza.
func _drive_course(player: Player, running: bool) -> Dictionary:
	await _place(player, Vector3(1.0, 0.1, 0.0))
	var takeoffs: Array[float] = []
	for i: int in COURSE.size() - 2:
		takeoffs.append(_right(_course_entry(COURSE[i])))
	var margin: float = 0.35 if running else 0.25

	Input.action_press("move_forward")
	if running:
		Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var min_y: float = INF
	var max_abs_z: float = 0.0
	var reached: bool = false
	for frame: int in 900:
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		min_y = minf(min_y, pos.y)
		max_abs_z = maxf(max_abs_z, absf(pos.z))
		if next < takeoffs.size() and pos.x >= takeoffs[next] - margin and player.is_on_floor():
			Input.action_press("jump")
			jump_held = true
			next += 1
		if pos.x >= 39.0 and player.is_on_floor():
			reached = true
			break
		if pos.y < -1.5:
			break
	_release_all()
	for i: int in 20:
		await get_tree().physics_frame
	return {
		"reached": reached,
		"min_y": min_y,
		"max_abs_z": max_abs_z,
		"jumps": next,
		"end": player.global_position,
	}


func _walk_until(player: Player, actions: Array[String], done: Callable,
		max_seconds: float) -> bool:
	for action: String in actions:
		Input.action_press(action)
	var ok: bool = false
	var frames: int = int(max_seconds * Engine.physics_ticks_per_second)
	for frame: int in frames:
		await get_tree().physics_frame
		if done.call():
			ok = true
			break
	_release_all()
	for i: int in 15:
		await get_tree().physics_frame
	return ok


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
	var frames: int = int(ceil(seconds * Engine.physics_ticks_per_second))
	for i: int in frames:
		await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _course_entry(piece: String) -> Dictionary:
	if CRUMBLING_NAMES.has(piece):
		return _entry(Level3Data.parkour_a_crumbling(), piece)
	return _entry(Level3Data.parkour_a_platforms(), piece)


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


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return space.intersect_ray(query)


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
