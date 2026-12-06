extends Node3D
## Nivel 5 — Fase 6: verificación del Parkour B «La Escalera del Eclipse».
##
## Comprueba los datos (huecos, desniveles, lanzadera, elevador, frágiles,
## trampolín y alcance de la barredora y los péndulos), la sección generada y,
## con un Player real: el golpe de cada peligro, la esquina segura de J2, las
## ventanas para cruzar, el cruce en mal momento y el recorrido completo
## corriendo de CP4 a la meta final (M8, barredora, E3, CP5, tres frágiles, T2,
## CP6 y los dos péndulos) sin golpes ni respawns. Después, los golpes de los
## péndulos y las caídas reaparecen en CP6, CP5 y CP4.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_6.tscn --quit-after 60000

const SECTION_PATH: String = "res://levels/level_5/parkour_b.tscn"
const TEST_PATH: String = "res://levels/level_5/tests/test_parkour_b.tscn"
const LEVEL_1_PATH: String = "res://levels/level_1.tscn"
const FINAL_MESSAGE: String = "¡Has completado los 5 niveles!"

const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const ACCELERATION: float = 20.0
const DECELERATION: float = 28.0
const PLAYER_HEIGHT: float = 1.8
const PLAYER_RADIUS: float = 0.4
const PAD_VELOCITY: float = 13.0
## Carril del bot: a 0,9 m de la línea central, para rodear el poste de la
## barredora (0,3 + 0,4 = 0,7 m) sin salirse de las piezas de 3 m de ancho.
const LANE: float = 0.9
## El bot salta a esta distancia del borde de despegue.
const TAKEOFF_MARGIN: float = 0.35
## Radio y altura del cilindro de activación de los checkpoints.
const CHECKPOINT_RADIUS: float = 1.1
const CHECKPOINT_TRIGGER_HEIGHT: float = 3.0

## Piezas por las que se pasa, en orden.
const COURSE: Array[String] = ["PlataformaCP4", "M8", "J1", "J2", "Rellano", "E3", "Isla",
	"C3", "C4", "C5", "J3", "Puerta", "CUMBRE"]
const FIXED: Array[String] = ["PlataformaCP4", "J1", "J2", "Rellano", "Isla", "J3", "Puerta", "CUMBRE"]
const MOVING: Array[String] = ["M8", "E3"]
const CRUMBLING: Array[String] = ["C3", "C4", "C5"]

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_with_player()

	_release_all()
	print("RESULTADO NIVEL 5 FASE 6: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level5Data.parkour_b_platforms()
	var movers: Array[Dictionary] = Level5Data.parkour_b_moving_platforms()
	var crumbling: Array[Dictionary] = Level5Data.parkour_b_crumbling()
	var pads: Array[Dictionary] = Level5Data.parkour_b_jump_pads()
	var checkpoints: Array[Dictionary] = Level5Data.parkour_b_checkpoints()
	var hazards: Array[Dictionary] = Level5Data.parkour_b_hazards()
	var jumps: Array[Dictionary] = Level5Data.parkour_b_jumps()
	var goals: Array[Dictionary] = Level5Data.parkour_b_goals()

	_check_int("Datos: plataformas fijas", platforms.size(), 8)
	_check_int("Datos: móviles", movers.size(), 2)
	_check_int("Datos: frágiles", crumbling.size(), 3)
	_check_int("Datos: trampolines", pads.size(), 1)
	_check_int("Datos: checkpoints", checkpoints.size(), 3)
	_check_int("Datos: peligros", hazards.size(), 3)
	_check_int("Datos: saltos", jumps.size(), 12)
	_check_int("Datos: metas", goals.size(), 1)

	# Tabla del diseño §6: centro X, tamaño X × Z y superficie (móviles: al
	# empezar).
	var expected: Dictionary = {
		"PlataformaCP4": [2.0, Vector2(4, 4), 0.0],
		"M8": [7.5, Vector2(3, 3), 0.0],
		"J1": [17.0, Vector2(4, 4), 0.5],
		"J2": [24.0, Vector2(6, 6), 0.5],
		"Rellano": [30.5, Vector2(3, 3), 0.5],
		"E3": [35.0, Vector2(3, 3), 0.5],
		"Isla": [40.5, Vector2(5, 5), 3.0],
		"C3": [46.5, Vector2(3, 3), 3.0],
		"C4": [51.5, Vector2(3, 3), 3.0],
		"C5": [57.0, Vector2(3, 3), 3.0],
		"J3": [62.5, Vector2(4, 4), 3.0],
		"Puerta": [72.5, Vector2(14, 4), 6.0],
		"CUMBRE": [84.5, Vector2(6, 6), 6.0],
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
		if piece != "Puerta":
			_check_float("Datos: %s grosor 0,5" % piece, size.y, 0.5)
	var gate: Dictionary = _course_entry("Puerta")
	_check_float("Datos: la Puerta es maciza desde Y = 0 (6 m de muro)", _bottom(gate), 0.0)
	_check("Datos: la CUMBRE lleva borde dorado",
		_material_path(_course_entry("CUMBRE").get("edge_material") as Material).ends_with("mat_goal.tres"))
	for piece: String in CRUMBLING:
		var entry: Dictionary = _entry(crumbling, piece)
		_check("Datos: %s con los tiempos de su escena (sin sobrescribir)" % piece,
			not entry.has("collapse_delay") and not entry.has("respawn_time"))
	_check("Datos: el carril del bot cabe en las piezas de 3 m (%.1f + %.1f ≤ 1,5)" % [LANE, PLAYER_RADIUS],
		LANE + PLAYER_RADIUS <= 1.5 - 0.1)

	# Lanzadera M8 y elevador E3.
	var jump_time: float = 2.0 * JUMP_VELOCITY / GRAVITY
	var m8: Dictionary = _entry(movers, "M8")
	_check_vector("Datos: M8 recorrido", _vec(m8, "travel"), Vector3(4, 0, 0))
	_check_float("Datos: M8 velocidad", float(m8.get("speed", 0.0)), 2.0)
	_check_float("Datos: M8 pausa", float(m8.get("pause_time", 0.0)), 0.75)
	_check("Datos: M8 no es elevador", not bool(m8.get("elevator", false)))
	_check("Datos: la pausa de M8 supera el tiempo de salto (0,75 s > %.2f s)" % jump_time,
		float(m8.get("pause_time", 0.0)) > jump_time)
	_check_float("Datos: M8 deriva 1,36 m durante un salto", float(m8.get("speed", 0.0)) * jump_time, 1.36, 0.01)
	_check_float("Datos: M8 tarda 2,75 s entre extremos",
		_vec(m8, "travel").length() / float(m8.get("speed", 1.0)) + float(m8.get("pause_time", 0.0)), 2.75)
	var e3: Dictionary = _entry(movers, "E3")
	_check_vector("Datos: E3 recorrido", _vec(e3, "travel"), Vector3(0, 2.5, 0))
	_check_float("Datos: E3 velocidad", float(e3.get("speed", 0.0)), 1.25)
	_check_float("Datos: E3 pausa", float(e3.get("pause_time", 0.0)), 1.2)
	_check("Datos: E3 es elevador", bool(e3.get("elevator", false)))
	_check_float("Datos: E3 ciclo 6,4 s",
		2.0 * (_vec(e3, "travel").length() / float(e3.get("speed", 1.0)) + float(e3.get("pause_time", 0.0))), 6.4)
	_check_float("Datos: E3 abajo a la altura del Rellano", _top(e3), _top(_course_entry("Rellano")))
	_check_float("Datos: E3 arriba a la altura de la Isla", _top(e3) + _vec(e3, "travel").y, _top(_course_entry("Isla")))

	# Trampolín T2.
	var t2: Dictionary = _entry(pads, "T2")
	var t2_pos: Vector3 = _vec(t2, "position")
	var t2_size: Vector3 = _vec(t2, "size")
	var j3: Dictionary = _course_entry("J3")
	_check_vector("Datos: T2 posición (X = 63,5)", t2_pos, Vector3(63.5, 3.0, 0))
	_check_vector("Datos: T2 tamaño", t2_size, Vector3(2, 0.1, 2))
	_check_float("Datos: T2 a ras de J3", t2_pos.y, _top(j3))
	_check_float("Datos: borde lejano de T2 = borde de J3", t2_pos.x + t2_size.x * 0.5, _right(j3))
	_check_float("Datos: T2 velocidad de lanzamiento", float(t2.get("launch_velocity", 0.0)), PAD_VELOCITY)

	# Huecos y desniveles derivados de la geometría frente a la tabla.
	var m8_far_right: float = _right(m8) + _vec(m8, "travel").x
	var e3_top_up: float = _top(e3) + _vec(e3, "travel").y
	var from: Array = [
		[_right(_course_entry("PlataformaCP4")), _top(_course_entry("PlataformaCP4"))],
		[m8_far_right, _top(m8)],
		[_right(_course_entry("J1")), _top(_course_entry("J1"))],
		[_right(_course_entry("J2")), _top(_course_entry("J2"))],
		[_right(_course_entry("Rellano")), _top(_course_entry("Rellano"))],
		[_right(e3), e3_top_up],
		[_right(_course_entry("Isla")), _top(_course_entry("Isla"))],
		[_right(_course_entry("C3")), _top(_course_entry("C3"))],
		[_right(_course_entry("C4")), _top(_course_entry("C4"))],
		[_right(_course_entry("C5")), _top(_course_entry("C5"))],
		[t2_pos.x + t2_size.x * 0.5, t2_pos.y],
		[_right(gate), _top(gate)],
	]
	var landings: Array[String] = ["M8", "J1", "J2", "Rellano", "E3", "Isla", "C3", "C4", "C5", "J3", "Puerta", "CUMBRE"]
	var run_reach: float = RUN_SPEED * 2.0 * JUMP_VELOCITY / GRAVITY
	var hardest: float = 0.0
	var max_rise: float = 0.0
	for i: int in jumps.size():
		var jump: Dictionary = jumps[i]
		var label: String = String(jump.get("name", ""))
		var landing: Dictionary = _course_entry(landings[i])
		var gap: float = _left(landing) - float((from[i] as Array)[0])
		var rise: float = _top(landing) - float((from[i] as Array)[1])
		_check_float("Datos: %s hueco = geometría" % label, float(jump.get("gap", -1.0)), gap)
		_check_float("Datos: %s desnivel = geometría" % label, float(jump.get("rise", -1.0)), rise)
		if not jump.has("launch_velocity"):
			hardest = maxf(hardest, gap / run_reach)
			max_rise = maxf(max_rise, rise)
	_check_float("Datos: B9 (C4 → C5) es el 61,1 % del alcance corriendo", 100.0 * 2.5 / run_reach, 61.1, 0.05)
	_check("Datos: ningún salto sin trampolín supera el 61,1 %% (máximo %.1f %%)" % (100.0 * hardest),
		hardest <= 0.6112)
	_check("Datos: ningún salto sin trampolín sube más de 0,6 m (máximo %.1f m)" % max_rise, max_rise <= 0.6)
	var b2_reach: float = RUN_SPEED * (JUMP_VELOCITY + sqrt(JUMP_VELOCITY * JUMP_VELOCITY - 2.0 * GRAVITY * 0.5)) / GRAVITY
	_check_float("Datos: B2 es el 54,9 % del alcance con subida de 0,5 m", 100.0 * 2.0 / b2_reach, 54.9, 0.05)
	_check_float("Datos: B5 y B6 son el 36,7 % del alcance", 100.0 * 1.5 / run_reach, 36.7, 0.05)
	_check("Datos: B9 andando no es fiable (%.0f %% del alcance andando)" % (100.0 * 2.5 / (WALK_SPEED * 2.0 * JUMP_VELOCITY / GRAVITY)),
		2.5 / (WALK_SPEED * 2.0 * JUMP_VELOCITY / GRAVITY) > 0.85)

	# B11 con trampolín: alcance a +3 m (diseño: 5,20 corriendo, 3,47 andando).
	var v: float = PAD_VELOCITY
	var apex: float = v * v / (2.0 * GRAVITY)
	var t_land: float = (v + sqrt(v * v - 2.0 * GRAVITY * 3.0)) / GRAVITY
	_check("Datos: el trampolín supera la Puerta (cima %.2f m > 3 m)" % apex, apex > 3.5)
	_check_float("Datos: B11 alcance corriendo", RUN_SPEED * t_land, 5.20, 0.01)
	_check_float("Datos: B11 alcance andando", WALK_SPEED * t_land, 3.47, 0.01)
	_check("Datos: andando desde el borde cercano de T2 llega a la Puerta",
		t2_pos.x - t2_size.x * 0.5 + WALK_SPEED * t_land > _left(gate) + PLAYER_RADIUS)
	# Para no chocar con la cara de la Puerta, los pies deben ir a +3 m al
	# llegar a ella: el lanzamiento corriendo tiene que empezar antes de X = 63,2.
	var t_clear: float = (v - sqrt(v * v - 2.0 * GRAVITY * 3.0)) / GRAVITY
	var latest_launch: float = _left(gate) - PLAYER_RADIUS - RUN_SPEED * t_clear
	var longest_b10: float = _right(_course_entry("C5")) + run_reach
	_check("Datos: el aterrizaje más largo de B10 (X = %.2f) deja lanzar antes de X = %.2f"
		% [longest_b10, latest_launch], longest_b10 < latest_launch)

	# Peligros.
	var sweeper: Dictionary = _entry(hazards, "Barredora")
	var pendulum1: Dictionary = _entry(hazards, "Pendulo1")
	var pendulum2: Dictionary = _entry(hazards, "Pendulo2")
	var j2: Dictionary = _course_entry("J2")
	_check("Datos: barredora", String(sweeper.get("kind", "")) == "sweeper")
	_check_vector("Datos: barredora en el centro de J2, a ras de su cara", _vec(sweeper, "position"),
		Vector3(_vec(j2, "position").x, _top(j2), 0.0))
	var sweeper_reach: float = 3.2 + PLAYER_RADIUS
	_check("Datos: el brazo (3,2 m) alcanza los bordes de J2 (3,0 m)", 3.2 > _vec(j2, "size").x * 0.5)
	var corner: float = (_vec(j2, "size").x * 0.5 - PLAYER_RADIUS) * sqrt(2.0)
	_check("Datos: solo las esquinas de J2 quedan fuera (%.2f m > %.2f m)" % [corner, sweeper_reach],
		corner > sweeper_reach)
	_check("Datos: el poste no corta el carril del bot", LANE > 0.3 + PLAYER_RADIUS)
	_check("Datos: el brazo no alcanza J1 ni el Rellano (se espera al elevador lejos de él)",
		_right(_course_entry("J1")) + PLAYER_RADIUS < 24.0 - 3.2
		and _left(_course_entry("Rellano")) - PLAYER_RADIUS > 24.0 + 3.2)
	var strip: float = 0.15 + PLAYER_RADIUS
	for pendulum: Dictionary in [pendulum1, pendulum2]:
		_check("Datos: %s es un péndulo que oscila a lo ancho" % pendulum.get("name", ""),
			String(pendulum.get("kind", "")) == "pendulum" and is_zero_approx(float(pendulum.get("yaw_degrees", 0.0))))
	_check_vector("Datos: Pendulo1 en X = 72 sobre la Puerta", _vec(pendulum1, "position"), Vector3(72, 6, 0))
	_check_vector("Datos: Pendulo2 en X = 76 sobre la Puerta", _vec(pendulum2, "position"), Vector3(76, 6, 0))
	_check_float("Datos: Pendulo1 sin desfase", float(pendulum1.get("time_offset", 0.0)), 0.0)
	_check_float("Datos: Pendulo2 desfasado 0,6 s (0,25 del periodo de 2,4 s)",
		float(pendulum2.get("time_offset", 0.0)) / 2.4, 0.25)
	_check("Datos: entre las dos franjas hay sitio para pararse (%.1f m)" % (76.0 - 72.0 - 2.0 * strip),
		76.0 - 72.0 - 2.0 * strip > 2.0 * PLAYER_RADIUS + 1.0)
	var worst_landing: float = t2_pos.x + t2_size.x * 0.5 + RUN_SPEED * t_land
	_check("Datos: el peor aterrizaje del trampolín (X = %.2f) queda antes de la franja del Pendulo1 (%.2f)"
		% [worst_landing, 72.0 - strip], worst_landing < 72.0 - strip)
	_check("Datos: la franja del Pendulo2 acaba antes del borde de la Puerta (salto B12)",
		76.0 + strip < _right(gate) - TAKEOFF_MARGIN)

	# Checkpoints, meta y Exit.
	var cp4: Dictionary = _entry(checkpoints, "CP4")
	var cp5: Dictionary = _entry(checkpoints, "CP5")
	var cp6: Dictionary = _entry(checkpoints, "CP6")
	_check_vector("Datos: CP4 posición", _vec(cp4, "position"), Vector3(2, 0, 0))
	_check("Datos: CP4 sobre PlataformaCP4", _covers(_course_entry("PlataformaCP4"), _vec(cp4, "position")))
	_check_vector("Datos: CP5 posición", _vec(cp5, "position"), Vector3(40.5, 3, 0))
	_check("Datos: CP5 sobre la Isla (tras el elevador, antes de las frágiles)",
		_covers(_course_entry("Isla"), _vec(cp5, "position")))
	_check_vector("Datos: CP6 posición", _vec(cp6, "position"), Vector3(67, 6, 0))
	_check("Datos: CP6 sobre la Puerta, antes del Pendulo1",
		_covers(gate, _vec(cp6, "position")) and _vec(cp6, "position").x + CHECKPOINT_RADIUS < 72.0 - strip)
	_check("Datos: el salto con trampolín no puede pasar por encima de CP6 (cima %.2f m sobre la Puerta < %.1f m)"
		% [apex - 3.0, CHECKPOINT_TRIGGER_HEIGHT], apex - 3.0 < CHECKPOINT_TRIGGER_HEIGHT)
	var goal: Dictionary = goals[0] if goals.size() > 0 else {}
	_check_vector("Datos: meta final en el centro de la CUMBRE", _vec(goal, "position"), Vector3(84.5, 6, 0))
	_check_float("Datos: la Exit está en el borde este de la CUMBRE", _right(_course_entry("CUMBRE")), 87.5)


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
	_check("Sección: clave parkour_b", section.section_key == "parkour_b")
	_check_int("Sección: tabla de plataformas", section.platform_table.size(), 8)
	_check_int("Sección: tabla de móviles", section.moving_platform_table.size(), 2)
	_check_int("Sección: tabla de frágiles", section.crumbling_table.size(), 3)
	_check_int("Sección: tabla de trampolines", section.jump_pad_table.size(), 1)
	_check_int("Sección: tabla de checkpoints", section.checkpoint_table.size(), 3)
	_check_int("Sección: tabla de peligros", section.hazard_table.size(), 3)
	_check_int("Sección: tabla de metas", section.goal_table.size(), 1)
	_check_int("Sección: sin rampas ni rieles", section.ramp_table.size() + section.rail_table.size(), 0)
	_check("Sección: saltos válidos", section.validate_jumps())

	var entry := section.get_node_or_null("Entry") as Node3D
	var exit_marker := section.get_node_or_null("Exit") as Node3D
	_check("Sección: Entry en (0, 0,1, 0)", entry != null and entry.position.distance_to(Vector3(0, 0.1, 0)) < 0.01)
	_check("Sección: Exit en (87,5, 6,1, 0)",
		exit_marker != null and exit_marker.position.distance_to(Vector3(87.5, 6.1, 0)) < 0.01)
	_check("Sección: Entry y Exit miran a +X",
		entry != null and exit_marker != null
		and absf(entry.rotation.y + PI / 2.0) < 0.001 and absf(exit_marker.rotation.y + PI / 2.0) < 0.001)
	var zone := section.get_node_or_null("KillZone") as KillZone
	_check("Sección: KillZone local", zone != null)
	if zone != null:
		_check_float("Sección: KillZone a Y = -6", zone.position.y, Level5Data.B_KILL_Y)
		_check("Sección: KillZone cubre todo el recorrido",
			zone.position.x - zone.size.x * 0.5 <= -4.0 and zone.position.x + zone.size.x * 0.5 >= 91.0
			and zone.size.z * 0.5 >= 15.0)
		_check("Sección: KillZone por debajo de todo", zone.position.y + zone.size.y * 0.5 < -1.0)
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
		var edge: String = "mat_goal.tres" if piece == "CUMBRE" else "mat_edge_orange.tres"
		_check("Generado: %s de obsidiana con borde %s" % [piece, "dorado" if piece == "CUMBRE" else "naranja"],
			_material_path(node.surface_material).ends_with("mat_obsidian.tres")
			and _material_path(node.edge_material).ends_with(edge))
		_check_int("Generado: %s capa" % piece, node.collision_layer, 1)

	var movers: Array[MovingPlatform] = section.get_moving_platforms()
	_check_int("Generado: dos móviles", movers.size(), 2)
	for piece: String in MOVING:
		var node := generated.get_node_or_null(piece) as MovingPlatform
		_check("Generado: %s móvil" % piece, node != null and movers.has(node))
		if node == null:
			continue
		var data: Dictionary = _course_entry(piece)
		_check_vector("Generado: %s tamaño" % piece, node.size, _vec(data, "size"))
		_check("Generado: %s de obsidiana con borde violeta" % piece,
			_material_path(node.surface_material).ends_with("mat_obsidian.tres")
			and _material_path(node.edge_material).ends_with("mat_edge_violet.tres"))
	var elevators: Array[MovingPlatform] = section.get_elevators()
	_check("Generado: E3 es el único elevador", elevators.size() == 1 and elevators[0].name == "E3")
	var m8 := generated.get_node_or_null("M8") as MovingPlatform
	var e3 := generated.get_node_or_null("E3") as MovingPlatform
	if m8 != null:
		_check_float("Generado: M8 ciclo (2,75 s entre extremos)", m8.get_cycle_duration(), 5.5)
		_check_vector("Generado: M8 en la pausa lejana a los 3 s", m8.get_offset_at_time(3.0), Vector3(4, 0, 0))
		_check("Generado: M8 sin flecha ni zumbido",
			m8.get_node_or_null("ArrowUp") == null and m8.get_node_or_null("Hum") == null)
	if e3 != null:
		_check_float("Generado: E3 ciclo", e3.get_cycle_duration(), 6.4)
		_check_vector("Generado: E3 arriba a los 3,5 s", e3.get_offset_at_time(3.5), Vector3(0, 2.5, 0))
		_check("Generado: E3 con flecha y zumbido",
			e3.get_node_or_null("ArrowUp") != null and e3.get_node_or_null("Hum") != null)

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

	var pad := generated.get_node_or_null("T2") as JumpPad
	_check("Generado: T2 trampolín", pad != null)
	if pad != null:
		_check_vector("Generado: T2 posición", pad.position, Vector3(63.5, 3, 0))
		_check_float("Generado: T2 velocidad", pad.launch_velocity, PAD_VELOCITY)
	for cp_name: String in ["CP4", "CP5", "CP6"]:
		var cp := generated.get_node_or_null(cp_name) as Level2Checkpoint
		_check("Generado: %s" % cp_name,
			cp != null and cp.position.distance_to(_vec(_entry(Level5Data.parkour_b_checkpoints(), cp_name), "position")) < 0.01)
	var goal := generated.get_node_or_null("Meta") as FinalGoal
	_check("Generado: meta final (FinalGoal) en la CUMBRE",
		goal != null and goal.position.distance_to(Vector3(84.5, 6, 0)) < 0.01)
	if goal != null:
		_check("Generado: la meta vuelve al Nivel 1 con el mensaje final",
			goal.next_level == LEVEL_1_PATH and goal.final_message == FINAL_MESSAGE)

	var hazards: Array[Hazard] = section.get_hazards()
	_check_int("Generado: tres peligros", hazards.size(), 3)
	var sweeper := generated.get_node_or_null("Barredora") as Sweeper
	var pendulum1 := generated.get_node_or_null("Pendulo1") as Pendulum
	var pendulum2 := generated.get_node_or_null("Pendulo2") as Pendulum
	_check("Generado: barredora", sweeper != null and hazards.has(sweeper))
	_check("Generado: dos péndulos", pendulum1 != null and pendulum2 != null
		and hazards.has(pendulum1) and hazards.has(pendulum2))
	if sweeper != null:
		_check_vector("Generado: barredora en el centro de J2", sweeper.position, Vector3(24, 0.5, 0))
		_check("Generado: barredora con los valores de su escena (3,2 m, 75°/s)",
			is_equal_approx(sweeper.arm_length, 3.2) and is_equal_approx(sweeper.angular_speed_degrees, 75.0))
		_check("Generado: barredora en el grupo de peligros", sweeper.is_in_group(Hazard.GROUP_NAME))
	if pendulum1 != null and pendulum2 != null:
		for pendulum: Pendulum in [pendulum1, pendulum2]:
			_check("Generado: %s con los valores de su escena (±60°, 2,4 s, hoja a 0,4 m)" % pendulum.name,
				is_equal_approx(pendulum.amplitude_degrees, 60.0) and is_equal_approx(pendulum.period, 2.4)
				and absf(pendulum.get_lowest_clearance() - 0.4) < 0.001 and is_zero_approx(pendulum.rotation.y))
			_check("Generado: %s en el grupo de peligros con material rojo" % pendulum.name,
				pendulum.is_in_group(Hazard.GROUP_NAME)
				and _material_path(pendulum.hazard_material).ends_with("mat_hazard.tres"))
		_check_vector("Generado: Pendulo1 en X = 72", pendulum1.position, Vector3(72, 6, 0))
		_check_vector("Generado: Pendulo2 en X = 76", pendulum2.position, Vector3(76, 6, 0))
		_check_float("Generado: los relojes de los péndulos van 0,6 s desfasados",
			pendulum2.get_time() - pendulum1.get_time(), 0.6, 0.001)
		_check("Generado: cuando un péndulo pasa por el centro el otro está en un extremo",
			absf(pendulum1.get_angle_at(0.0)) < 0.001
			and absf(absf(pendulum2.get_angle_at(0.6)) - deg_to_rad(60.0)) < 0.001)

	# Física.
	var space := get_world_3d().direct_space_state
	for piece: String in FIXED + CRUMBLING:
		var data: Dictionary = _course_entry(piece)
		var x: float = _vec(data, "position").x
		var hit: Dictionary = _ray(space, Vector3(x + 1.0, 12.0, LANE), Vector3(x + 1.0, -5.0, LANE))
		_check("Física: superficie de %s a Y = %.1f" % [piece, _top(data)],
			not hit.is_empty() and absf((hit.position as Vector3).y - _top(data)) < 0.03,
			str(hit.get("position", "")))
	for x: float in [5.0, 14.0, 20.0, 28.0, 32.75, 37.25, 44.0, 49.0, 54.25, 59.5, 65.0, 80.5]:
		var hit: Dictionary = _ray(space, Vector3(x, 12.0, LANE), Vector3(x, -20.0, LANE))
		_check("Física: bajo el hueco X = %.2f solo hay vacío" % x, hit.is_empty(), str(hit.get("position", "")))
	var face: Dictionary = _ray(space, Vector3(64.0, 0.3, 0), Vector3(67.0, 0.3, 0))
	_check("Física: la Puerta es maciza hasta su pie",
		not face.is_empty() and absf((face.position as Vector3).x - 65.5) < 0.01, str(face.get("position", "")))
	if sweeper != null:
		var post: Dictionary = _ray(space, Vector3(21.5, 1.1, 0), Vector3(24.5, 1.1, 0))
		_check("Física: el poste de la barredora es sólido (r = 0,3)",
			not post.is_empty() and absf((post.position as Vector3).x - 23.7) < 0.02, str(post.get("position", "")))
		var lane_hit: Dictionary = _ray(space, Vector3(21.5, 1.1, LANE - PLAYER_RADIUS), Vector3(26.5, 1.1, LANE - PLAYER_RADIUS))
		_check("Física: el carril del bot no toca el poste", lane_hit.is_empty(), str(lane_hit.get("position", "")))

	# Reconstruir no duplica.
	section.build()
	await get_tree().process_frame
	var again := section.get_node("Generated") as Node3D
	_check_int("Sección: reconstruir no duplica (%d nodos)" % again.get_child_count(), again.get_child_count(),
		8 + 2 + 3 + 1 + 3 + 1 + 3)
	_check_int("Sección: reconstruir conserva los tres peligros", section.get_hazards().size(), 3)
	_check("Sección: reconstruir conserva la obsidiana de las móviles",
		section.get_moving_platforms().size() == 2
		and _material_path(section.get_moving_platforms()[0].surface_material).ends_with("mat_obsidian.tres"))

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
	var section := scene.get_node_or_null("ParkourB") as Level5Section
	_check("Prueba: Player y sección", player != null and section != null)
	if player == null or section == null:
		return
	_check("Prueba: sin farol", player.get_node_or_null("Lantern") == null)
	_check("Prueba: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Prueba: checkpoint inicial en CP4",
		GameManager.has_checkpoint and GameManager.checkpoint_transform.origin.distance_to(Vector3(2, 0.1, 0)) < 0.15)
	for i: int in 30:
		await get_tree().physics_frame
	_check("Prueba: sin deriva tras 30 pasos",
		player.global_position.distance_to(Vector3(2, 0, 0)) < 0.15, str(player.global_position))
	_check("Prueba: en el suelo", player.is_on_floor())

	var generated: Node3D = section.get_node("Generated") as Node3D
	var cp4 := generated.get_node("CP4") as Level2Checkpoint
	var cp5 := generated.get_node("CP5") as Level2Checkpoint
	var cp6 := generated.get_node("CP6") as Level2Checkpoint
	var c3 := generated.get_node("C3") as CrumblingPlatform
	var sweeper := generated.get_node("Barredora") as Sweeper
	var pendulum1 := generated.get_node("Pendulo1") as Pendulum
	var pendulum2 := generated.get_node("Pendulo2") as Pendulum
	var goal := generated.get_node("Meta") as FinalGoal
	# La prueba no debe cambiar de escena: la vuelta al Nivel 1 ya se prueba en
	# la Fase 2. Con una espera enorme la meta muestra el mensaje y se queda.
	goal.return_delay = 1000.0

	# Golpes y ventanas antes del recorrido: todos devuelven a CP4.
	await _test_hazard_hit(player, sweeper, Vector3(26.0, 0.6, 0.0), cp4, "Barredora (parado a 2 m del eje)", 5.5)
	await _test_safe_corner(player, sweeper)
	var pendulums: Array[Pendulum] = [pendulum1, pendulum2]
	_test_timing_windows(sweeper, pendulums)
	await _test_bad_sweeper_timing(player, sweeper, cp4)

	# Recorrido completo corriendo.
	await _wait_vulnerable()
	var respawns: Array[int] = [0]
	var on_respawn := func() -> void: respawns[0] += 1
	GameManager.respawn_started.connect(on_respawn)
	var hits_before: int = _hits([sweeper, pendulum1, pendulum2])
	await _run_course(player, section)
	_check_int("Recorrido: ningún golpe de los peligros", _hits([sweeper, pendulum1, pendulum2]) - hits_before, 0)
	_check_int("Recorrido: ningún respawn", respawns[0], 0)
	GameManager.respawn_started.disconnect(on_respawn)

	# Tras el recorrido el checkpoint es CP6: los péndulos devuelven ahí.
	await _test_hazard_hit(player, pendulum1, Vector3(72.0, 6.1, 0.0), cp6, "Pendulo1 (parado en su franja)", 3.0)
	await _test_hazard_hit(player, pendulum2, Vector3(76.0, 6.1, 0.0), cp6, "Pendulo2 (parado en su franja)", 3.0)
	await _test_bad_pendulum_timing(player, pendulums, cp6)

	# Caídas: desde C3 con CP5 y desde el hueco del elevador con CP4.
	await _wait_vulnerable()
	GameManager.set_checkpoint(cp5.global_transform)
	var finished: bool = await _fall_and_respawn(player, Vector3(46.5, 3.1, LANE))
	_check("C3: se hunde bajo el jugador parado y cae al vacío", finished)
	_check("C3: reaparece en CP5", player.global_position.distance_to(cp5.global_position) < 0.3,
		str(player.global_position))
	await _wait_seconds(0.5)
	_check("C3: restaurada tras el respawn", c3.is_solid())
	await _wait_vulnerable()
	GameManager.set_checkpoint(cp4.global_transform)
	finished = await _fall_and_respawn(player, Vector3(32.75, 0.6, 0.0))
	_check("Hueco del elevador: cae al vacío y reaparece", finished)
	_check("Hueco del elevador: reaparece en CP4", player.global_position.distance_to(cp4.global_position) < 0.3,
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


## En una esquina de J2 (pies a 3,68 m del eje) el brazo nunca llega.
func _test_safe_corner(player: Player, sweeper: Sweeper) -> void:
	await _wait_vulnerable()
	var before: int = sweeper.get_hit_count()
	await _place(player, Vector3(26.6, 0.6, 2.6))
	await _wait_seconds(5.0)
	_check_int("Esquina de J2: una vuelta entera sin golpe", sweeper.get_hit_count() - before, 0)
	_check("Esquina de J2: sigue en la esquina, de pie",
		player.is_on_floor() and player.global_position.distance_to(Vector3(26.6, 0.5, 2.6)) < 0.1,
		str(player.global_position))


## Fracción de cada ciclo en la que se puede salir sin que el peligro toque
## al jugador: ni siempre (obliga a cronometrar) ni nunca. El criterio del
## diseño pide al menos 0,9 s seguros por ciclo.
func _test_timing_windows(sweeper: Sweeper, pendulums: Array[Pendulum]) -> void:
	var samples: int = 480
	var safe_sweeper: int = 0
	for i: int in samples:
		if _sweeper_crossing_safe(sweeper, 16.5, sweeper.get_cycle_duration() * i / samples - sweeper.get_time()):
			safe_sweeper += 1
	var ratio_sweeper: float = float(safe_sweeper) / samples
	_check("Barredora: se puede salir de J1 el %.0f %% de cada vuelta (%.1f s, obliga a cronometrar)"
		% [100.0 * ratio_sweeper, ratio_sweeper * sweeper.get_cycle_duration()],
		ratio_sweeper > 0.2 and ratio_sweeper < 0.9 and ratio_sweeper * sweeper.get_cycle_duration() >= 0.9)
	var period: float = pendulums[0].get_cycle_duration()
	for pendulum: Pendulum in pendulums:
		var safe_one: int = 0
		var single: Array[Pendulum] = [pendulum]
		for i: int in samples:
			var x0: float = pendulum.global_position.x - 2.5
			if _pendulums_crossing_safe(single, x0, period * i / samples):
				safe_one += 1
		var ratio_one: float = float(safe_one) / samples
		_check("%s: se puede cruzar el %.0f %% de cada periodo (%.1f s)" % [pendulum.name, 100.0 * ratio_one, ratio_one * period],
			ratio_one > 0.2 and ratio_one < 0.9 and ratio_one * period >= 0.9)
	var safe_both: int = 0
	for i: int in samples:
		if _pendulums_crossing_safe(pendulums, 69.5, period * i / samples):
			safe_both += 1
	var ratio_both: float = float(safe_both) / samples
	_check("Péndulos: se cruzan los dos de una carrera el %.0f %% de cada periodo (%.1f s)" % [100.0 * ratio_both, ratio_both * period],
		ratio_both > 0.2 and ratio_both < 0.9 and ratio_both * period >= 0.9)


## Saliendo de J1 en mal momento, el brazo golpea al jugador al cruzar J2 y
## reaparece en CP4.
func _test_bad_sweeper_timing(player: Player, sweeper: Sweeper, checkpoint: Node3D) -> void:
	await _wait_vulnerable()
	await _place(player, Vector3(16.5, 0.6, LANE))
	# Busca un instante malo con margen: también lo son 0,15 s antes y después.
	var found: bool = false
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		if not _sweeper_crossing_safe(sweeper, 16.5) and not _sweeper_crossing_safe(sweeper, 16.5, -0.15) \
				and not _sweeper_crossing_safe(sweeper, 16.5, 0.15):
			found = true
			break
		await get_tree().physics_frame
	_check("Mal momento (barredora): encuentra un instante en que el brazo cortará el paso", found)
	var before: int = sweeper.get_hit_count()
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	# Al empezar el respawn el jugador suelta los controles (si no, seguiría
	# corriendo desde el checkpoint).
	var on_started := func() -> void: _release_all()
	GameManager.respawn_started.connect(on_started)
	GameManager.respawn_finished.connect(on_finished)
	await _run_jumps(player, [19.0 - TAKEOFF_MARGIN, 27.0 - TAKEOFF_MARGIN],
		func(p: Vector3) -> bool: return p.x > 29.0 or finished[0], 3.0)
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		if finished[0]:
			break
		await get_tree().physics_frame
	GameManager.respawn_started.disconnect(on_started)
	GameManager.respawn_finished.disconnect(on_finished)
	await _wait_seconds(0.3)
	_check_int("Mal momento (barredora): el brazo le golpea al cruzar J2", sweeper.get_hit_count() - before, 1)
	_check("Mal momento (barredora): reaparece en CP4",
		finished[0] and player.global_position.distance_to(checkpoint.global_position) < 0.3, str(player.global_position))


## Cruzando la Puerta en mal momento, un péndulo le golpea y reaparece en CP6.
func _test_bad_pendulum_timing(player: Player, pendulums: Array[Pendulum], checkpoint: Node3D) -> void:
	await _wait_vulnerable()
	await _place(player, Vector3(69.5, 6.1, LANE))
	var found: bool = false
	for frame: int in int(4.0 * Engine.physics_ticks_per_second):
		if not _pendulums_crossing_safe(pendulums, 69.5) and not _pendulums_crossing_safe(pendulums, 69.5, -0.15) \
				and not _pendulums_crossing_safe(pendulums, 69.5, 0.15):
			found = true
			break
		await get_tree().physics_frame
	_check("Mal momento (péndulos): encuentra un instante en que una hoja cortará el paso", found)
	var before: int = _hits(pendulums)
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	var on_started := func() -> void: _release_all()
	GameManager.respawn_started.connect(on_started)
	GameManager.respawn_finished.connect(on_finished)
	await _run_jumps(player, [], func(p: Vector3) -> bool: return p.x > 78.0 or finished[0], 3.0)
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		if finished[0]:
			break
		await get_tree().physics_frame
	GameManager.respawn_started.disconnect(on_started)
	GameManager.respawn_finished.disconnect(on_finished)
	await _wait_seconds(0.3)
	_check_int("Mal momento (péndulos): una hoja le golpea", _hits(pendulums) - before, 1)
	_check("Mal momento (péndulos): reaparece en CP6",
		finished[0] and player.global_position.distance_to(checkpoint.global_position) < 0.3, str(player.global_position))


## Recorre la sección corriendo por el carril Z = 0,9:
## 1. Espera en CP4 a que M8 llegue a su pausa cercana, salta encima, viaja
##    y salta a J1 en la pausa lejana.
## 2. Espera en J1 a que la barredora deje paso, cruza J2 y para en el Rellano.
## 3. Toma E3 abajo, sube y salta a la Isla arriba; activa CP5.
## 4. Corre por C3, C4 y C5 sin pararse y T2 lo lanza a la Puerta (CP6).
## 5. Espera a los péndulos, cruza los dos de una carrera y salta a la CUMBRE.
func _run_course(player: Player, section: Level5Section) -> void:
	var generated: Node3D = section.get_node("Generated") as Node3D
	var m8 := generated.get_node("M8") as MovingPlatform
	var e3 := generated.get_node("E3") as MovingPlatform
	var sweeper := generated.get_node("Barredora") as Sweeper
	var pendulums: Array[Pendulum] = [generated.get_node("Pendulo1") as Pendulum, generated.get_node("Pendulo2") as Pendulum]
	var pad := generated.get_node("T2") as JumpPad
	var goal := generated.get_node("Meta") as FinalGoal
	var cp5 := generated.get_node("CP5") as Level2Checkpoint
	var cp6 := generated.get_node("CP6") as Level2Checkpoint
	var started: int = Engine.get_physics_frames()

	# 1) M8.
	await _place(player, Vector3(3.3, 0.1, LANE))
	var arrived: bool = await _wait_arrival(m8, Vector3.ZERO, 8.0)
	_check("Recorrido: M8 llega a su pausa cercana", arrived)
	var takeoff_offset: Array[float] = [-1.0]
	var b1: Dictionary = await _run_jumps(player, [4.0 - TAKEOFF_MARGIN], func(_p: Vector3) -> bool: return _on_piece(player, m8),
		3.0, false, func() -> void: takeoff_offset[0] = _offset(m8).x)
	_check("Recorrido B1: despega con M8 en la pausa cercana (desplazamiento %.3f)" % takeoff_offset[0],
		takeoff_offset[0] >= 0.0 and takeoff_offset[0] < 0.001)
	_check("Recorrido B1: aterriza sobre M8", bool(b1.ok), str(b1))
	await _settle()
	arrived = await _wait_arrival(m8, Vector3(4, 0, 0), 8.0)
	_check("Recorrido: viaja sobre M8 hasta su pausa lejana", arrived and _on_piece(player, m8), str(player.global_position))
	var j1 := generated.get_node("J1") as Node3D
	var b2: Dictionary = await _run_jumps(player, [13.0 - TAKEOFF_MARGIN], func(_p: Vector3) -> bool: return _on_piece(player, j1), 3.0)
	_check("Recorrido B2: salta de M8 a J1 (+0,5 m)", bool(b2.ok), str(b2))
	await _settle()

	# 2) Barredora.
	await _walk_to_x(player, 16.5)
	var waited: float = 0.0
	var safe: bool = false
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		if _sweeper_crossing_safe(sweeper, player.global_position.x):
			safe = true
			break
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
	_check("Recorrido: encuentra un hueco de la barredora (espera %.2f s de 4,8)" % waited, safe)
	var rellano := generated.get_node("Rellano") as Node3D
	var b3: Dictionary = await _run_jumps(player, [19.0 - TAKEOFF_MARGIN, 27.0 - TAKEOFF_MARGIN],
		func(_p: Vector3) -> bool: return _on_piece(player, rellano), 4.0)
	_check("Recorrido B3-B4: cruza J2 y llega al Rellano", bool(b3.ok), str(b3))
	await _settle()
	_check("Recorrido: se detiene en el Rellano", player.is_on_floor() and _on_piece(player, rellano), str(player.global_position))

	# 3) E3 y CP5.
	var ride: Dictionary = await _ride_elevator(player, e3, 31.2, 31.6, 33.5, 35.5, 36.1, 38.0, 0.5, 2.5)
	_check("Recorrido B5: toma E3 en la pausa de abajo (desplazamiento %.3f)" % float(ride.board_offset),
		bool(ride.boarded) and float(ride.board_offset) < 0.001, str(ride))
	_check("Recorrido: E3 lo sube a Y = 3", bool(ride.lifted), str(ride))
	_check("Recorrido B6: deja E3 en la pausa de arriba (desplazamiento %.3f)" % float(ride.leave_offset),
		bool(ride.left_top) and float(ride.leave_offset) > 2.499, str(ride))
	await _walk_to_x(player, 40.5)
	_check("Recorrido: CP5 activado", bool(cp5.get("_fx_played"))
		and GameManager.checkpoint_transform.origin.distance_to(cp5.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))

	# 4) Frágiles y T2.
	var launches: int = pad.get_launch_count()
	var upper: Dictionary = await _run_jumps(player, [43.0 - TAKEOFF_MARGIN, 48.0 - TAKEOFF_MARGIN, 53.0 - TAKEOFF_MARGIN,
		58.5 - TAKEOFF_MARGIN], func(p: Vector3) -> bool: return p.y > 5.9, 8.0, true)
	_check("Recorrido B7-B11: cruza C3, C4 y C5 (B9 de 2,5 m) y T2 lo sube a la Puerta", bool(upper.ok), str(upper))
	_check_int("Recorrido: T2 lanza una vez", pad.get_launch_count() - launches, 1)
	_check("Recorrido: aterriza en la Puerta antes de la franja del Pendulo1 (X = %.2f)" % float(upper.landing_x),
		float(upper.landing_x) > 65.5 and float(upper.landing_x) < 71.45)
	_check("Recorrido: nunca cae de las frágiles", float(upper.min_y) > 2.7, "%.2f" % float(upper.min_y))
	await _settle()
	_check("Recorrido: CP6 activado al llegar a la Puerta", bool(cp6.get("_fx_played"))
		and GameManager.checkpoint_transform.origin.distance_to(cp6.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))
	_check("Recorrido: se detiene antes del Pendulo1 (X = %.2f)" % player.global_position.x,
		player.is_on_floor() and player.global_position.x < 71.45 and player.global_position.y > 5.9)

	# 5) Péndulos, B12 y la meta final.
	await _walk_to_x(player, 69.5)
	waited = 0.0
	safe = false
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		if _pendulums_crossing_safe(pendulums, player.global_position.x):
			safe = true
			break
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
	_check("Recorrido: encuentra un hueco de los dos péndulos (espera %.2f s de 2,4)" % waited, safe)
	var completed: Array[bool] = [false]
	var on_completed := func() -> void: completed[0] = true
	goal.completed.connect(on_completed)
	var summit := generated.get_node("CUMBRE") as Node3D
	var b12: Dictionary = await _run_jumps(player, [79.5 - TAKEOFF_MARGIN],
		func(_p: Vector3) -> bool: return _on_piece(player, summit), 4.0)
	_check("Recorrido: cruza los péndulos y salta B12 a la CUMBRE", bool(b12.ok), str(b12))
	await _settle()
	goal.completed.disconnect(on_completed)
	var seconds: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	print("  recorrido corriendo: %.1f s" % seconds)
	_check("Meta final: la toca al llegar a la CUMBRE (%.1f s de recorrido)" % seconds, completed[0])
	var label := GameManager.get("_message_label") as Label
	_check("Meta final: muestra «%s»" % FINAL_MESSAGE,
		label != null and label.text == FINAL_MESSAGE and label.modulate.a > 0.5,
		label.text if label != null else "")
	_check("Meta final: el jugador sigue sobre la CUMBRE", _on_piece(player, summit), str(player.global_position))
	_check("Meta final: no cambia de escena durante la espera", get_tree().current_scene == self)


# ---------------------------------------------------------------------------
# Bot
# ---------------------------------------------------------------------------

## Corre hacia +X saltando al llegar a cada borde de "edges" hasta que
## "landed" se cumple estando en el suelo tras el último salto (o tras un
## lanzamiento de trampolín si "after_pad"). "on_takeoff" se llama al pulsar
## el último salto.
func _run_jumps(player: Player, edges: Array, landed: Callable, max_seconds: float,
		after_pad: bool = false, on_takeoff: Callable = Callable()) -> Dictionary:
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var airborne_since_last: bool = edges.is_empty()
	var launched: bool = false
	var min_y: float = INF
	var start_y: float = player.global_position.y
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
		if next < edges.size() and player.is_on_floor() and pos.x >= float(edges[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
			airborne_since_last = false
			if next == edges.size() and on_takeoff.is_valid():
				on_takeoff.call()
			continue
		var done_jumping: bool = next >= edges.size() and airborne_since_last
		if after_pad:
			done_jumping = launched
		if done_jumping and player.is_on_floor() and landed.call(pos):
			result["ok"] = true
			result["landing_x"] = pos.x
			break
		if pos.y < start_y - 1.5:
			break
	_release_all()
	result["min_y"] = min_y
	result["end"] = player.global_position
	return result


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


## Simula el cruce de J2 desde parado en "x0" sobre J1 (aceleración, B3,
## carrera y B4) y comprueba con el reloj de la barredora, desplazado
## "shift" segundos, que el brazo no toca al jugador. Margen de 0,25 m.
func _sweeper_crossing_safe(sweeper: Sweeper, x0: float, shift: float = 0.0) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var y: float = 0.0
	var vy: float = 0.0
	var on_floor: bool = true
	var takeoffs: Array[float] = [19.0 - TAKEOFF_MARGIN, 27.0 - TAKEOFF_MARGIN]
	var next: int = 0
	var center: Vector3 = sweeper.global_position
	var margin: float = 0.25
	var now: float = sweeper.get_time() + shift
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


## Simula la carrera desde parado en "x0" a través de las franjas de los
## péndulos y comprueba con sus relojes (desplazados "shift" segundos) que
## ninguna hoja está a la altura ni a lo ancho del carril mientras el jugador
## pisa su franja (con margen).
func _pendulums_crossing_safe(pendulums: Array[Pendulum], x0: float, shift: float = 0.0) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var strip: float = 0.15 + PLAYER_RADIUS + 0.2
	var last_x: float = -INF
	for pendulum: Pendulum in pendulums:
		last_x = maxf(last_x, pendulum.global_position.x)
	for step: int in 300:
		var t: float = step * dt
		vx = minf(vx + ACCELERATION * dt, RUN_SPEED)
		x += vx * dt
		for pendulum: Pendulum in pendulums:
			if absf(x - pendulum.global_position.x) < strip:
				var blade: Vector3 = pendulum.get_blade_position_at(pendulum.get_time() + shift + t)
				# La hoja mide 1,2 × 1,2: su semidiagonal es 0,85 m.
				if absf(blade.z - LANE) < 0.85 + PLAYER_RADIUS + 0.2 and blade.y - 0.85 < PLAYER_HEIGHT + 0.2:
					return false
		if x > last_x + strip:
			return true
	return true


func _hits(hazards: Array) -> int:
	var total: int = 0
	for hazard: Variant in hazards:
		total += (hazard as Hazard).get_hit_count()
	return total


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
		return _entry(Level5Data.parkour_b_crumbling(), piece)
	if MOVING.has(piece):
		return _entry(Level5Data.parkour_b_moving_platforms(), piece)
	return _entry(Level5Data.parkour_b_platforms(), piece)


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
