extends Node3D
## Nivel 4 — Fase 4: verificación del Parkour A «Las Terrazas».
##
## Comprueba datos, geometría generada, trampolín T1, elevador E1, foso y
## rampa, y recorre la sección con un Player real dirigido por acciones de
## entrada (corriendo y andando): T1 lo sube a P2, toma E1 en la pausa de
## abajo, lo deja en la pausa de arriba y activa CP1. Después cae al foso por
## cada hueco y vuelve al Pad por la rampa sin ningún respawn.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_4.tscn --quit-after 30000

const SECTION_PATH: String = "res://levels/level_4/parkour_a.tscn"
const TEST_PATH: String = "res://levels/level_4/tests/test_parkour_a.tscn"

const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const DECELERATION: float = 28.0
const PLAYER_HEIGHT: float = 1.8
const PLAYER_RADIUS: float = 0.4

## Piezas por las que se pasa, en orden. E1 se mide en su posición de abajo.
const COURSE: Array[String] = ["Pad", "P1", "P2", "P3", "E1", "P4", "Pasarela"]
const FIXED: Array[String] = ["Pad", "P1", "P2", "P3", "P4", "Pasarela", "Repisa"]
const PILLARS: Array[String] = ["P2", "P3", "P4"]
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
	print("RESULTADO NIVEL 4 FASE 4: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level4Data.parkour_a_platforms()
	var jumps: Array[Dictionary] = Level4Data.parkour_a_jumps()
	var pads: Array[Dictionary] = Level4Data.parkour_a_jump_pads()
	var movers: Array[Dictionary] = Level4Data.parkour_a_moving_platforms()
	var checkpoints: Array[Dictionary] = Level4Data.parkour_a_checkpoints()
	var ramps: Array[Dictionary] = Level4Data.parkour_a_ramps()

	_check_int("Datos: plataformas, pilares y estructuras", platforms.size(), 12)
	_check_int("Datos: trampolines", pads.size(), 1)
	_check_int("Datos: elevadores", movers.size(), 1)
	_check_int("Datos: checkpoints", checkpoints.size(), 1)
	_check_int("Datos: saltos", jumps.size(), 6)
	_check_int("Datos: rampas", ramps.size(), 1)

	# Tabla del diseño §4: centro X, tamaño X × Z y superficie.
	var expected: Dictionary = {
		"Pad": [2.0, Vector2(4, 4), 0.0],
		"P1": [7.5, Vector2(4, 4), 0.0],
		"P2": [13.5, Vector2(6, 4), 3.0],
		"P3": [20.5, Vector2(4, 4), 3.0],
		"E1": [25.5, Vector2(3, 3), 3.0],
		"P4": [30.5, Vector2(4, 4), 4.5],
		"Pasarela": [35.5, Vector2(6, 3), 4.5],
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
	for piece: String in ["Pad", "P1", "Pasarela"]:
		_check_float("Datos: %s grosor 0,5" % piece, _vec(_course_entry(piece), "size").y, 0.5)
	for piece: String in PILLARS:
		var pillar: Dictionary = _course_entry(piece)
		_check_float("Datos: %s es macizo hasta el foso" % piece, _bottom(pillar), Level4Data.PIT_TOP_Y)
		_check("Datos: %s es fijo" % piece, String(pillar.get("kind", "")) == "platform")

	# Trampolín T1.
	var t1: Dictionary = _entry(pads, "T1")
	var t1_pos: Vector3 = _vec(t1, "position")
	var t1_size: Vector3 = _vec(t1, "size")
	var p1: Dictionary = _course_entry("P1")
	_check_vector("Datos: T1 posición", t1_pos, Vector3(8.5, 0, 0))
	_check_vector("Datos: T1 tamaño", t1_size, Vector3(2, 0.1, 2))
	_check_float("Datos: T1 a ras de P1", t1_pos.y, _top(p1))
	_check_float("Datos: borde lejano de T1 = borde de P1", t1_pos.x + t1_size.x * 0.5, _right(p1))
	_check_float("Datos: T1 velocidad de lanzamiento", float(t1.get("launch_velocity", 0.0)),
		Level4Data.JUMP_PAD_VELOCITY)

	# Elevador E1.
	var e1: Dictionary = _entry(movers, "E1")
	_check_vector("Datos: E1 recorrido", _vec(e1, "travel"), Vector3(0, 1.5, 0))
	_check_float("Datos: E1 velocidad", float(e1.get("speed", 0.0)), 1.0)
	_check_float("Datos: E1 pausa", float(e1.get("pause_time", 0.0)), 1.5)
	_check("Datos: E1 es elevador", bool(e1.get("elevator", false)))
	_check("Datos: E1 sin centrar ni suavizado",
		not bool(e1.get("centered", true)) and not bool(e1.get("smooth", true)))
	var cycle: float = 2.0 * (_vec(e1, "travel").length() / float(e1.get("speed", 1.0))
		+ float(e1.get("pause_time", 0.0)))
	_check_float("Datos: E1 ciclo 6 s", cycle, 6.0)
	_check_float("Datos: E1 arriba a la altura de P4", _top(e1) + _vec(e1, "travel").y,
		_top(_course_entry("P4")))

	# Huecos y desniveles derivados de la geometría frente a la tabla de saltos.
	var takeoff_edges: Array[float] = [
		_right(_course_entry("Pad")),
		t1_pos.x + t1_size.x * 0.5,
		_right(_course_entry("P2")),
		_right(_course_entry("P3")),
		_right(e1),
		_right(_course_entry("P4")),
	]
	var landings: Array[String] = ["P1", "P2", "P3", "E1", "P4", "Pasarela"]
	# E1 se toma abajo (A4) y se deja arriba (A5).
	var takeoff_tops: Array[float] = [
		_top(_course_entry("Pad")),
		t1_pos.y,
		_top(_course_entry("P2")),
		_top(_course_entry("P3")),
		_top(e1) + _vec(e1, "travel").y,
		_top(_course_entry("P4")),
	]
	var air_time: float = 2.0 * JUMP_VELOCITY / GRAVITY
	var run_reach: float = RUN_SPEED * air_time
	var walk_reach: float = WALK_SPEED * air_time
	var worst_ratio: float = 0.0
	for i: int in mini(jumps.size(), landings.size()):
		var jump: Dictionary = jumps[i]
		var label: String = String(jump.get("name", ""))
		var landing: Dictionary = _course_entry(landings[i])
		var gap: float = _left(landing) - takeoff_edges[i]
		var rise: float = _top(landing) - takeoff_tops[i]
		_check_float("Datos: %s hueco = geometría" % label, float(jump.get("gap", -1.0)), gap)
		_check_float("Datos: %s desnivel = geometría" % label, float(jump.get("rise", -1.0)), rise)
		if not jump.has("launch_velocity") and gap > 0.0:
			worst_ratio = maxf(worst_ratio, gap / run_reach)
			_check("Datos: %s posible andando (%.0f %%)" % [label, 100.0 * gap / walk_reach],
				gap / walk_reach <= 0.75)
	_check("Datos: saltos normales ≤ 49 %% del alcance corriendo (%.1f %%)" % (100.0 * worst_ratio),
		worst_ratio <= 0.49)

	# Salto con trampolín: alcance a +3 m (diseño: 5,20 m corriendo, 3,47 andando).
	var a2: Dictionary = jumps[1]
	var v: float = float(a2.get("launch_velocity", 0.0))
	var a2_rise: float = float(a2.get("rise", 0.0))
	var apex: float = v * v / (2.0 * GRAVITY)
	var t_land: float = (v + sqrt(v * v - 2.0 * GRAVITY * a2_rise)) / GRAVITY
	_check("Datos: el trampolín supera P2 (cima %.2f m > 3 m)" % apex, apex > a2_rise + 0.5)
	_check_float("Datos: A2 alcance corriendo", RUN_SPEED * t_land, 5.20, 0.01)
	_check_float("Datos: A2 alcance andando", WALK_SPEED * t_land, 3.47, 0.01)
	_check("Datos: sin trampolín no se sube a P2",
		JUMP_VELOCITY * JUMP_VELOCITY / (2.0 * GRAVITY) < a2_rise)
	# Andando desde el borde cercano de T1 (el peor caso) llega a P2.
	var near_edge: float = t1_pos.x - t1_size.x * 0.5
	_check("Datos: andando desde el borde cercano de T1 llega a P2 (%.2f > %.2f)"
		% [near_edge + WALK_SPEED * t_land, _left(_course_entry("P2")) + PLAYER_RADIUS],
		near_edge + WALK_SPEED * t_land > _left(_course_entry("P2")) + PLAYER_RADIUS)

	# CP1 sobre P4 (fijo).
	var cp1: Dictionary = _entry(checkpoints, "CP1")
	_check_vector("Datos: CP1 posición", _vec(cp1, "position"), Vector3(30.5, 4.5, 0))
	_check("Datos: CP1 sobre P4", _covers(_course_entry("P4"), _vec(cp1, "position")))

	# Foso, paredes, repisa y rampa.
	var foso: Dictionary = _entry(platforms, "Foso")
	_check_float("Datos: suelo del foso", _top(foso), Level4Data.PIT_TOP_Y)
	_check_float("Datos: foso desde X = 0", _left(foso), 0.0)
	_check_float("Datos: foso hasta X = 32,5", _right(foso), 32.5)
	_check_float("Datos: foso de 12 m de ancho", _vec(foso, "size").z, 12.0)
	_check("Datos: foso tipo suelo", String(foso.get("kind", "")) == "floor")
	var jump_height: float = JUMP_VELOCITY * JUMP_VELOCITY / (2.0 * GRAVITY)
	_check("Datos: del foso no se sale saltando (%.2f m > %.2f m)" % [absf(Level4Data.PIT_TOP_Y), jump_height],
		absf(Level4Data.PIT_TOP_Y) > jump_height + 0.5)
	var clearance: float = (Level4Data.PARKOUR_TOP_Y - Level4Data.PARKOUR_PLATFORM_HEIGHT) - Level4Data.PIT_TOP_Y
	_check("Datos: el jugador cabe bajo Pad y P1 (%.2f m > 1,8 m)" % clearance, clearance > PLAYER_HEIGHT)
	for wall_name: String in WALL_NAMES:
		var wall: Dictionary = _entry(platforms, wall_name)
		_check("Datos: %s tipo muro" % wall_name, String(wall.get("kind", "")) == "wall")
		_check_float("Datos: %s cara superior Y = 0" % wall_name, _top(wall), 0.0)
		_check_float("Datos: %s base en el foso" % wall_name, _bottom(wall), Level4Data.PIT_TOP_Y)

	var repisa: Dictionary = _entry(platforms, "Repisa")
	_check_vector("Datos: Repisa posición", _vec(repisa, "position"), Vector3(2, -0.25, 3.5))
	var ramp: Dictionary = _entry(ramps, "RampaFoso")
	var low: Vector3 = _vec(ramp, "position")
	var run: float = float(ramp.get("run", 0.0))
	var rise: float = float(ramp.get("rise", 0.0))
	var width: float = float(ramp.get("width", 0.0))
	_check("Datos: rampa pendiente ≤ 25° (%.1f°)" % rad_to_deg(atan2(rise, run)),
		rad_to_deg(atan2(rise, run)) <= 25.0)
	_check_float("Datos: rampa borde alto X = borde este de la repisa", low.x - run, _right(repisa))
	_check_float("Datos: rampa borde alto Y = 0", low.y + rise, 0.0)
	_check_float("Datos: rampa centrada en la repisa", low.z, _vec(repisa, "position").z)
	var pillar_half_z: float = _vec(_course_entry("P2"), "size").z * 0.5
	_check("Datos: el carril de la rampa no toca los pilares",
		low.z - PLAYER_RADIUS > pillar_half_z and low.z + width * 0.5 < 6.0)
	_check("Datos: la rampa acaba antes de P2",
		low.x + PLAYER_RADIUS * 2.0 <= _left(_course_entry("P2")))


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

	_check_int("Sección: tabla de plataformas", section.platform_table.size(), 12)
	_check_int("Sección: tabla de trampolines", section.jump_pad_table.size(), 1)
	_check_int("Sección: tabla de móviles", section.moving_platform_table.size(), 1)
	_check_int("Sección: sin frágiles", section.crumbling_table.size(), 0)
	_check_int("Sección: sin rieles", section.rail_table.size(), 0)
	_check_int("Sección: sin meta", section.goal_table.size(), 0)
	_check("Sección: saltos válidos", section.validate_jumps())

	var entry := section.get_node_or_null("Entry") as Node3D
	var exit_marker := section.get_node_or_null("Exit") as Node3D
	_check("Sección: Entry en (0, 0,1, 0)",
		entry != null and entry.position.distance_to(Vector3(0, 0.1, 0)) < 0.01)
	_check("Sección: Exit en (38,5, 4,6, 0)",
		exit_marker != null and exit_marker.position.distance_to(Vector3(38.5, 4.6, 0)) < 0.01)
	_check("Sección: Entry y Exit miran a +X",
		entry != null and exit_marker != null
		and absf(entry.rotation.y + PI / 2.0) < 0.001 and absf(exit_marker.rotation.y + PI / 2.0) < 0.001)
	var safety := section.get_node_or_null("SafetyKillZone") as KillZone
	_check("Sección: KillZone de seguridad a Y = -15",
		safety != null and is_equal_approx(safety.position.y, -15.0))
	if safety != null:
		_check("Sección: KillZone cubre el recorrido",
			safety.position.x - safety.size.x * 0.5 <= -4.0
			and safety.position.x + safety.size.x * 0.5 >= 42.0
			and safety.size.z * 0.5 >= 8.0)
	var env := section.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check("Sección: cielo de jardín con niebla 0,003",
		env != null and env.environment.background_mode == Environment.BG_SKY
		and env.environment.fog_enabled and is_equal_approx(env.environment.fog_density, 0.003))
	var sun := section.get_node_or_null("Sun") as DirectionalLight3D
	_check("Sección: sol con sombras", sun != null and sun.shadow_enabled)

	var generated := section.get_node_or_null("Generated") as Node3D
	_check("Sección: Generated", generated != null)
	if generated == null:
		return

	for piece: String in FIXED:
		var node := generated.get_node_or_null(piece) as LevelPlatform
		_check("Generado: %s fija" % piece, node != null)
		if node == null:
			continue
		var data: Dictionary = _entry(Level4Data.parkour_a_platforms(), piece)
		_check_vector("Generado: %s posición" % piece, node.position, _vec(data, "position"))
		_check_vector("Generado: %s tamaño" % piece, node.size, _vec(data, "size"))
		_check("Generado: %s borde naranja" % piece,
			_material_path(node.edge_material).ends_with("mat_edge_orange.tres"))
		_check("Generado: %s piedra blanca" % piece,
			_material_path(node.surface_material).ends_with("mat_stone_white.tres"))
		_check_int("Generado: %s capa" % piece, node.collision_layer, 1)
	for piece: String in ["Foso"] + WALL_NAMES:
		var node := generated.get_node_or_null(piece) as LevelPlatform
		_check("Generado: %s sin borde y con musgo" % piece,
			node != null and node.edge_material == null
			and _material_path(node.surface_material).ends_with("mat_moss.tres"))

	var pad := generated.get_node_or_null("T1") as JumpPad
	_check("Generado: T1 es un trampolín", pad != null)
	if pad != null:
		_check_vector("Generado: T1 posición", pad.position, Vector3(8.5, 0, 0))
		_check_vector("Generado: T1 tamaño", pad.size, Vector3(2, 0.1, 2))
		_check_float("Generado: T1 velocidad", pad.launch_velocity, 13.0)
		_check("Generado: T1 en el grupo", pad.is_in_group(JumpPad.GROUP_NAME))
		_check("Generado: T1 borde lima", _material_path(pad.edge_material).ends_with("mat_edge_lime.tres"))

	var elevators: Array[MovingPlatform] = section.get_elevators()
	_check_int("Generado: un elevador", elevators.size(), 1)
	var e1 := generated.get_node_or_null("E1") as MovingPlatform
	_check("Generado: E1 móvil", e1 != null)
	if e1 != null:
		_check("Generado: E1 en get_elevators", elevators.has(e1))
		_check_vector("Generado: E1 tamaño", e1.size, Vector3(3, 0.5, 3))
		_check_vector("Generado: E1 recorrido", e1.travel, Vector3(0, 1.5, 0))
		_check_float("Generado: E1 ciclo", e1.get_cycle_duration(), 6.0)
		_check_vector("Generado: E1 abajo a los 0 s", e1.get_offset_at_time(0.0), Vector3.ZERO)
		_check_vector("Generado: E1 sigue abajo a los 1,4 s", e1.get_offset_at_time(1.4), Vector3.ZERO)
		_check_vector("Generado: E1 a media subida a los 2,25 s", e1.get_offset_at_time(2.25), Vector3(0, 0.75, 0))
		_check_vector("Generado: E1 arriba de 3 a 4,5 s", e1.get_offset_at_time(3.75), Vector3(0, 1.5, 0))
		_check_vector("Generado: E1 abajo otra vez a los 6 s", e1.get_offset_at_time(6.0), Vector3.ZERO)
		_check("Generado: E1 borde violeta", _material_path(e1.edge_material).ends_with("mat_edge_violet.tres"))
		var arrow := e1.get_node_or_null("ArrowUp") as Node3D
		_check("Generado: E1 lleva flecha hacia arriba", arrow != null)
		if arrow != null:
			_check("Generado: la flecha apunta a +Y",
				arrow.global_transform.basis.x.normalized().distance_to(Vector3.UP) < 0.01,
				str(arrow.global_transform.basis.x))
			_check_float("Generado: la flecha está en la cara oeste", arrow.position.x, -1.53, 0.001)
			var violet: bool = true
			for child: Node in arrow.get_children():
				if child is MeshInstance3D:
					violet = violet and _material_path((child as MeshInstance3D).material_override) \
						.ends_with("mat_edge_violet.tres")
			_check("Generado: la flecha es violeta", violet)
		var hum := e1.get_node_or_null("Hum") as AudioStreamPlayer3D
		_check("Generado: E1 zumba", hum != null and hum.stream != null
			and hum.stream.resource_path.ends_with("elevator_loop.wav"))
		if hum != null:
			_check("Generado: zumbido solo de cerca", hum.max_distance <= 10.0 and hum.volume_db < -10.0)
			_check("Generado: el zumbido está sonando", hum.playing)

	var cp := generated.get_node_or_null("CP1") as Level2Checkpoint
	_check("Generado: CP1", cp != null and cp.position.distance_to(Vector3(30.5, 4.5, 0)) < 0.01)
	var ramp := generated.get_node_or_null("RampaFoso") as LevelRamp
	_check("Generado: rampa", ramp != null and absf(absf(ramp.rotation.y) - PI) < 0.001)

	# Física.
	var space := get_world_3d().direct_space_state
	var tops: Dictionary = {"Pad": 0.0, "P1": 0.0, "P2": 3.0, "P3": 3.0, "P4": 4.5, "Pasarela": 4.5}
	for piece: String in tops:
		var x: float = _vec(_course_entry(piece), "position").x
		var hit: Dictionary = _ray(space, Vector3(x, 8.0, 0), Vector3(x, -5.0, 0))
		_check("Física: superficie de %s a Y = %.1f" % [piece, float(tops[piece])],
			not hit.is_empty() and absf((hit.position as Vector3).y - float(tops[piece])) < 0.03,
			str(hit.get("position", "")))
	var gap_centers: Array[float] = [4.75, 10.0, 17.5, 23.25, 27.75]
	for x: float in gap_centers:
		var hit: Dictionary = _ray(space, Vector3(x, 8.0, 0), Vector3(x, -5.0, 0))
		_check("Física: bajo el hueco X = %.2f está el foso" % x,
			not hit.is_empty() and absf((hit.position as Vector3).y - Level4Data.PIT_TOP_Y) < 0.01,
			str(hit.get("position", "")))
	var capsule := CapsuleShape3D.new()
	capsule.radius = PLAYER_RADIUS
	capsule.height = PLAYER_HEIGHT
	for piece: String in ["Pad", "P1"]:
		var center: Vector3 = _vec(_course_entry(piece), "position")
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.collision_mask = 1
		query.transform = Transform3D(Basis.IDENTITY,
			Vector3(center.x, Level4Data.PIT_TOP_Y + PLAYER_HEIGHT * 0.5 + 0.02, 0.0))
		_check("Física: el jugador cabe en el foso bajo %s" % piece,
			space.intersect_shape(query, 4).is_empty())
	# Los pilares son macizos: un rayo horizontal a ras del foso choca con su cara.
	for piece: String in PILLARS:
		var left: float = _left(_course_entry(piece))
		var hit: Dictionary = _ray(space, Vector3(left - 0.9, Level4Data.PIT_TOP_Y + 0.3, 0),
			Vector3(left + 0.5, Level4Data.PIT_TOP_Y + 0.3, 0))
		_check("Física: %s macizo desde el suelo del foso" % piece,
			not hit.is_empty() and absf((hit.position as Vector3).x - left) < 0.01,
			str(hit.get("position", "")))
	var ramp_hit: Dictionary = _ray(space, Vector3(6.75, 1.0, 3.5), Vector3(6.75, -5.0, 3.5))
	_check("Física: la rampa a mitad de recorrido está a Y = -1,25",
		not ramp_hit.is_empty() and absf((ramp_hit.position as Vector3).y + 1.25) < 0.05,
		str(ramp_hit.get("position", "")))
	if e1 != null:
		var e1_hit: Dictionary = _ray(space, Vector3(25.5, 8.0, 0), Vector3(25.5, -5.0, 0))
		_check("Física: E1 empieza abajo, a la altura de P3",
			not e1_hit.is_empty() and absf((e1_hit.position as Vector3).y - 3.0) < 0.03,
			str(e1_hit.get("position", "")))

	# Reconstruir no duplica.
	section.build()
	await get_tree().process_frame
	var generated_again := section.get_node("Generated") as Node3D
	_check_int("Sección: reconstruir no duplica (%d nodos)" % generated_again.get_child_count(),
		generated_again.get_child_count(), 12 + 1 + 1 + 1 + 1)
	var decorations: int = 0
	for child: Node in generated_again.get_node("E1").get_children():
		if String(child.name).begins_with("ArrowUp") or String(child.name).begins_with("Hum"):
			decorations += 1
	_check_int("Sección: una sola flecha y un zumbido en E1", decorations, 2)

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
	var section := scene.get_node_or_null("ParkourA") as Level4Section
	_check("Prueba: Player y sección", player != null and section != null)
	if player == null or section == null:
		return
	_check("Prueba: sin farol (es de día)", player.get_node_or_null("Lantern") == null)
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
	var pad := generated.get_node("T1") as JumpPad
	var e1 := generated.get_node("E1") as MovingPlatform
	var cp := generated.get_node("CP1") as Level2Checkpoint
	var respawns: Array[int] = [0]
	var on_respawn := func() -> void: respawns[0] += 1
	GameManager.respawn_started.connect(on_respawn)

	# 1) Corriendo (y pulsando salto justo tras el lanzamiento).
	var started: int = Engine.get_physics_frames()
	var lower: Dictionary = await _drive_lower(player, pad, true)
	_check("Corriendo: A1 y T1 lo dejan sobre P2 y llega a P3", lower.on_p3, str(lower))
	_check("Corriendo: T1 lanza una vez", int(lower.launches) == 1, str(lower.launches))
	_check("Corriendo: aterriza sobre P2 (X = %.2f)" % float(lower.p2_landing_x),
		float(lower.p2_landing_x) > 10.5 and float(lower.p2_landing_x) < 16.0)
	_check("Corriendo: saltar tras el lanzamiento no recorta la altura (cima %.2f m)" % float(lower.apex),
		float(lower.apex) > 3.6)
	_check("Corriendo: nunca cae al foso", float(lower.min_y) > -0.3, "%.2f" % float(lower.min_y))
	var upper: Dictionary = await _ride_elevator(player, e1, false)
	_check("Corriendo: toma E1 en la pausa de abajo (desplazamiento %.3f)" % float(upper.board_offset),
		bool(upper.boarded) and float(upper.board_offset) < 0.001, str(upper))
	_check("Corriendo: E1 lo sube a Y = 4,5", bool(upper.lifted), str(upper))
	_check("Corriendo: deja E1 en la pausa de arriba (desplazamiento %.3f)" % float(upper.leave_offset),
		bool(upper.left_top) and float(upper.leave_offset) > 1.499, str(upper))
	_check("Corriendo: llega a la pasarela", bool(upper.reached), str(upper))
	_check("Corriendo: nunca cae", float(upper.min_y) > 2.9, "%.2f" % float(upper.min_y))
	_check("Corriendo: CP1 activado", bool(cp.get("_fx_played")))
	_check("Corriendo: checkpoint en CP1",
		GameManager.checkpoint_transform.origin.distance_to(cp.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	var exit_marker := section.get_node("Exit") as Node3D
	_check("Corriendo: termina junto a la Exit",
		player.global_position.distance_to(exit_marker.global_position) < 1.0,
		str(player.global_position))
	print("  recorrido corriendo: %.1f s" % (float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second))

	# 2) Andando.
	started = Engine.get_physics_frames()
	lower = await _drive_lower(player, pad, false)
	_check("Andando: T1 lo deja sobre P2 y llega a P3", lower.on_p3, str(lower))
	_check("Andando: aterriza sobre P2 (X = %.2f)" % float(lower.p2_landing_x),
		float(lower.p2_landing_x) > 10.5 and float(lower.p2_landing_x) < 16.0)
	_check("Andando: nunca cae al foso", float(lower.min_y) > -0.3, "%.2f" % float(lower.min_y))
	upper = await _ride_elevator(player, e1, false)
	_check("Andando: toma E1 abajo, lo deja arriba y llega a la pasarela",
		bool(upper.boarded) and bool(upper.lifted) and bool(upper.left_top) and bool(upper.reached),
		str(upper))
	print("  recorrido andando: %.1f s" % (float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second))

	# 3) Parado sobre T1: rebota sobre P1 sin caer al foso.
	var count_before: int = pad.get_launch_count()
	await _place(player, Vector3(8.5, 0.1, 0.0))
	var min_y: float = INF
	var max_y: float = -INF
	for frame: int in int(2.5 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		min_y = minf(min_y, player.global_position.y)
		max_y = maxf(max_y, player.global_position.y)
	_check("Parado en T1: se relanza (%d lanzamientos)" % (pad.get_launch_count() - count_before),
		pad.get_launch_count() - count_before >= 2)
	_check("Parado en T1: sube a %.2f m y no cae al foso" % max_y, max_y > 3.5 and min_y > -0.3)
	_check("Parado en T1: sigue sobre P1",
		player.global_position.x > 5.5 and player.global_position.x < 9.5, str(player.global_position))

	# 4) Caídas al foso por cada hueco y vuelta al Pad por la rampa.
	var drops: Array = [
		["A1", 4.75, 0.0], ["A2", 10.0, 0.0], ["A3", 17.5, 3.0], ["A4", 23.25, 3.0], ["A5", 27.75, 4.5],
	]
	for drop: Array in drops:
		await _test_pit(player, String(drop[0]), float(drop[1]), float(drop[2]))
	_check_int("Foso: ningún respawn en toda la prueba", respawns[0], 0)
	GameManager.respawn_started.disconnect(on_respawn)

	scene.queue_free()
	await get_tree().process_frame


## Tramo bajo: del Pad a P3 pasando por P1 y T1. Corre hacia +X, salta A1 al
## borde del Pad, deja que T1 lo lance a P2 y salta A3 al borde de P2.
func _drive_lower(player: Player, pad: JumpPad, running: bool) -> Dictionary:
	await _place(player, Vector3(1.0, 0.1, 0.0))
	var margin: float = 0.35 if running else 0.25
	var launches_before: int = pad.get_launch_count()
	_press_world(player, Vector3.RIGHT)
	if running:
		Input.action_press("run")
	var a1_done: bool = false
	var a3_done: bool = false
	var jump_held: bool = false
	var launched_frame: int = -1
	var apex: float = -INF
	var min_y: float = INF
	var p2_landing_x: float = -1.0
	var on_p3: bool = false
	for frame: int in int(8.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		min_y = minf(min_y, pos.y)
		var launches: int = pad.get_launch_count() - launches_before
		if launches > 0 and launched_frame < 0:
			launched_frame = frame
			if running:
				# Salto pulsado justo tras el lanzamiento: no debe cortar la subida.
				Input.action_press("jump")
				jump_held = true
		if launched_frame >= 0 and p2_landing_x < 0.0:
			apex = maxf(apex, pos.y)
		if not a1_done and player.is_on_floor() and pos.x >= 4.0 - margin:
			Input.action_press("jump")
			jump_held = true
			a1_done = true
		if p2_landing_x < 0.0 and launched_frame >= 0 and player.is_on_floor() and pos.y > 2.9:
			p2_landing_x = pos.x
		if not a3_done and p2_landing_x > 0.0 and player.is_on_floor() and pos.x >= 16.5 - margin:
			Input.action_press("jump")
			jump_held = true
			a3_done = true
		if a3_done and player.is_on_floor() and pos.y > 2.9 and pos.x > 18.6:
			on_p3 = true
			break
		if pos.y < -1.0:
			break
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame
	var end: Vector3 = player.global_position
	on_p3 = on_p3 and player.is_on_floor() and absf(end.y - 3.0) < 0.05 and end.x > 18.5 and end.x < 22.5
	return {
		"on_p3": on_p3,
		"launches": pad.get_launch_count() - launches_before,
		"apex": apex,
		"min_y": min_y,
		"p2_landing_x": p2_landing_x,
		"end": end,
	}


## Tramo alto: desde P3 espera a que E1 empiece la pausa de abajo, salta A4
## andando, se coloca junto al borde este mientras sube, salta A5 en la pausa
## de arriba y anda por P4 (CP1) hasta el final de la pasarela.
func _ride_elevator(player: Player, e1: MovingPlatform, running: bool) -> Dictionary:
	var result: Dictionary = {
		"boarded": false, "board_offset": -1.0, "lifted": false,
		"left_top": false, "leave_offset": -1.0, "reached": false, "min_y": INF,
	}
	await _walk_to_x(player, 21.7)
	# Espera al inicio de la pausa de abajo (como mucho un ciclo).
	var waited: bool = false
	for frame: int in int(7.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if _cycle_time(e1) < 0.05:
			waited = true
			break
	if not waited:
		return result

	# A4: P3 → E1 (abajo).
	_press_world(player, Vector3.RIGHT)
	if running:
		Input.action_press("run")
	var jump_held: bool = false
	var jumped: bool = false
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		result.min_y = minf(float(result.min_y), pos.y)
		if not jumped and player.is_on_floor() and pos.x >= 22.1:
			result.board_offset = (e1.position - _e1_base(e1)).y
			Input.action_press("jump")
			jump_held = true
			jumped = true
		if jumped and player.is_on_floor() and pos.x > 24.0 and pos.y > 2.9:
			result.boarded = true
			break
	_release_all()
	if not result.boarded:
		return result
	for i: int in 20:
		await get_tree().physics_frame
	result.min_y = minf(float(result.min_y), player.global_position.y)
	await _walk_to_x(player, 26.0)

	# Espera arriba.
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		result.min_y = minf(float(result.min_y), player.global_position.y)
		if (e1.position - _e1_base(e1)).y >= 1.499 and player.is_on_floor():
			break
	result.lifted = player.is_on_floor() and absf(player.global_position.y - 4.5) < 0.05 \
		and player.global_position.x > 24.0 and player.global_position.x < 27.0

	# A5: E1 (arriba) → P4 y hasta el final de la pasarela.
	_press_world(player, Vector3.RIGHT)
	if running:
		Input.action_press("run")
	jumped = false
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		result.min_y = minf(float(result.min_y), pos.y)
		if not jumped and player.is_on_floor() and pos.x >= 26.6:
			result.leave_offset = (e1.position - _e1_base(e1)).y
			Input.action_press("jump")
			jump_held = true
			jumped = true
		if jumped and not result.left_top and player.is_on_floor() and pos.x > 28.5 and pos.y > 4.4:
			result.left_top = true
		var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
		if result.left_top and player.is_on_floor() and pos.x >= 38.4 - speed * speed / (2.0 * DECELERATION):
			break
		if pos.y < 2.0:
			break
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame
	var end: Vector3 = player.global_position
	result.reached = bool(result.left_top) and player.is_on_floor() and absf(end.y - 4.5) < 0.05 \
		and end.x > 37.5 and end.x <= 38.5
	result["end"] = end
	return result


## Cae al foso por un hueco y vuelve al Pad por la rampa.
func _test_pit(player: Player, label: String, x: float, top: float) -> void:
	await _place(player, Vector3(x, top + 0.3, 0.0))
	var landed: bool = false
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if player.is_on_floor() and player.global_position.y < Level4Data.PIT_TOP_Y + 0.1:
			landed = true
			break
	for i: int in 10:
		await get_tree().physics_frame
	_check("Foso %s: cae al suelo del foso (Y = -2,5)" % label,
		landed and absf(player.global_position.y - Level4Data.PIT_TOP_Y) < 0.05,
		str(player.global_position))
	if not landed:
		return

	# Bajo Pad/P1 se va al este hasta el pie de la rampa; desde los pilares,
	# primero al carril de la rampa (Z = 3,5).
	if player.global_position.x < 10.5:
		_check("Foso %s: camina bajo P1 hasta el pie de la rampa" % label,
			await _walk_until(player, Vector3.RIGHT, func() -> bool: return player.global_position.x >= 9.95, 4.0),
			str(player.global_position))
	_check("Foso %s: se coloca en el carril de la rampa" % label,
		await _walk_until(player, Vector3.BACK, func() -> bool: return player.global_position.z >= 3.5, 3.0),
		str(player.global_position))
	_check("Foso %s: sube la rampa hasta la repisa" % label,
		await _walk_until(player, Vector3.LEFT, func() -> bool: return player.global_position.x <= 2.5, 12.0)
		and absf(player.global_position.y) < 0.1 and player.is_on_floor(),
		str(player.global_position))
	_check("Foso %s: vuelve al Pad" % label,
		await _walk_until(player, Vector3.FORWARD, func() -> bool: return player.global_position.z <= 0.5, 3.0)
		and absf(player.global_position.y) < 0.1,
		str(player.global_position))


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


func _cycle_time(platform: MovingPlatform) -> float:
	var cycle: float = platform.get_cycle_duration()
	return fposmod(float(platform.get("_elapsed")) + platform.phase * cycle, cycle)


func _e1_base(platform: MovingPlatform) -> Vector3:
	return platform.get("_base_position") as Vector3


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
# Utilidades
# ---------------------------------------------------------------------------

func _course_entry(piece: String) -> Dictionary:
	if piece == "E1":
		return _entry(Level4Data.parkour_a_moving_platforms(), piece)
	return _entry(Level4Data.parkour_a_platforms(), piece)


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
