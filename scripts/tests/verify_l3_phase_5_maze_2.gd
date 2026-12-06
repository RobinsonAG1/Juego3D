extends Node3D
## Nivel 3 — Fase 5: verificación del Laberinto 2 «Las Vetas Profundas».
##
## Ejecutar en headless:
##   godot --headless --path . res://levels/_verify_l3_phase_5.tscn --quit-after 3600

const SECTION: String = "res://levels/level_3/maze_2.tscn"
const TEST_SCENE: String = "res://levels/level_3/tests/test_maze_2.tscn"
const TEST_PATH: String = "res://levels/level_3/tests/test_maze_2.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"

const START := Vector2i(1, 1)
const GOAL := Vector2i(12, 7)
const LEVER_CELL := Vector2i(1, 5)
const GATE_CELL := Vector2i(6, 7)
## Casilla abierta del borde oeste (el espacio inicial de la segunda línea).
const ENTRY_CELL := Vector2i(0, 1)
const ENTRY := Vector3(-3, 0.1, 0)
const EXIT := Vector3(33, 0.1, 18)

var _failures: int = 0
var _checks: int = 0
var _rows: PackedStringArray


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_rows = Level2Data.parse_map(Level3Data.MAZE_2_MAP)
	_test_map_data()
	_test_guide_data()
	await _test_test_scene()
	await _test_section()

	# Deja que el servidor de audio suelte los sonidos de la palanca y el
	# rastrillo antes de salir (si no, a veces avisa de recursos en uso).
	await get_tree().create_timer(0.3).timeout

	print("RESULTADO NIVEL 3 FASE 5: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos del mapa
# ---------------------------------------------------------------------------

func _test_map_data() -> void:
	_check_int("Mapa: 9 filas", _rows.size(), 9)
	var same_width: bool = true
	for row: String in _rows:
		same_width = same_width and row.length() == 13
	_check("Mapa: 13 columnas en todas las filas (incluida la entrada abierta)", same_width)
	_check("Mapa: la entrada oeste (0,1) está abierta", Level3Data.cell_char(_rows, ENTRY_CELL) == " ")
	_check_int("Mapa: celdas libres", Level2Data.free_cells(_rows).size(), 49)
	_check_int("Mapa: bucles", Level2Data.count_loops(_rows), 0)

	_check("Mapa: S en (1,1)", Level2Data.find_cell(_rows, "S") == START)
	_check("Mapa: E en (12,7)", Level2Data.find_cell(_rows, "E") == GOAL)
	var levers: Array[Vector2i] = Level3Data.find_all(_rows, "L")
	var gates: Array[Vector2i] = Level3Data.find_all(_rows, "D")
	_check("Mapa: una palanca en (1,5)", levers.size() == 1 and levers[0] == LEVER_CELL)
	_check("Mapa: un rastrillo en (6,7)", gates.size() == 1 and gates[0] == GATE_CELL)

	var open_path: Array[Vector2i] = Level3Data.find_path(_rows, START, GOAL, true)
	_check_int("Camino S→E con rastrillo abierto (pasos)", open_path.size() - 1, 21)
	_check("Camino abierto pasa por el rastrillo", open_path.has(GATE_CELL))
	_check(
		"Sin palanca la E es inalcanzable",
		Level3Data.find_path(_rows, START, GOAL, false).is_empty()
	)
	_check(
		"La palanca es alcanzable con el rastrillo cerrado",
		not Level3Data.find_path(_rows, START, LEVER_CELL, false).is_empty()
	)

	var route: Array[Vector2i] = Level3Data.route(_rows)
	_check_int("Recorrido real S→L→E (pasos)", route.size() - 1, 29)
	_check_float("Recorrido real en metros", (route.size() - 1) * Level3Data.CELL_SIZE, 87.0, 0.01)
	_check(
		"Desde la entrada abierta se llega a la palanca",
		not Level3Data.find_path(_rows, ENTRY_CELL, LEVER_CELL, false).is_empty()
	)

	var off_path: int = 999
	for cell: Vector2i in open_path:
		var p: Array[Vector2i] = Level3Data.find_path(_rows, LEVER_CELL, cell, true)
		if not p.is_empty():
			off_path = mini(off_path, p.size() - 1)
	_check_int("Palanca fuera del camino principal (casillas)", off_path, 4)

	var dead_ends: int = 0
	for cell: Vector2i in Level2Data.free_cells(_rows):
		if cell != START and cell != GOAL and cell != ENTRY_CELL and Level3Data.degree(_rows, cell) == 1:
			dead_ends += 1
	_check_int("Callejones (incluye el de la palanca)", dead_ends, 6)
	_check_float("Rastrillo girado 90° (pasillo este-oeste)", Level3Data.gate_yaw(_rows, GATE_CELL), PI / 2.0, 0.0001)


## Las guías deben cubrir la S y cada cruce del recorrido real, con la fase y
## la dirección del siguiente paso.
func _test_guide_data() -> void:
	var route: Array[Vector2i] = Level3Data.route(_rows)
	var lever_index: int = route.find(LEVER_CELL)
	var expected: Dictionary = {}
	for i: int in route.size() - 1:
		var cell: Vector2i = route[i]
		if cell != START and Level3Data.degree(_rows, cell) < 3:
			continue
		var phase: int = 1 if i < lever_index else 2
		var key: String = "%s|%d|%s" % [cell, phase, Level3Data.step_direction(cell, route[i + 1])]
		expected[key] = true

	var actual: Dictionary = {}
	for data: Dictionary in Level3Data.maze_2_guides():
		actual["%s|%d|%s" % [data.cell, data.phase, data.direction]] = true

	_check_int("Guías: número esperado por el recorrido", expected.size(), 5)
	_check_int("Guías: número en los datos", actual.size(), 5)
	for key: String in expected:
		_check("Guía cubierta: %s" % key, actual.has(key))


# ---------------------------------------------------------------------------
# Escena de prueba aislada
# ---------------------------------------------------------------------------

func _test_test_scene() -> void:
	var scene: Node3D = (load(TEST_SCENE) as PackedScene).instantiate() as Node3D
	add_child(scene)
	# 30 pasos de física: el jugador no debe derivar ni hundirse.
	for i: int in 30:
		await get_tree().physics_frame

	var player: Player = scene.get_node_or_null("Player") as Player
	_check("Test: Player", player != null)
	_check(
		"Test: Player en la entrada abierta sin deriva tras 30 pasos",
		player != null
			and Vector2(player.global_position.x - ENTRY.x, player.global_position.z - ENTRY.z).length() < 0.01
	)
	_check("Test: Player en el suelo", player != null and player.is_on_floor() and absf(player.global_position.y) < 0.05)
	_check("Test: farol", player != null and player.get_node_or_null("Lantern") is OmniLight3D)
	_check("Test: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint)
	_check("Test: KillZone de prueba", scene.get_node_or_null("KillZone") != null)
	var env: WorldEnvironment = scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check(
		"Test: entorno de cueva con niebla",
		env != null and env.environment.fog_enabled and env.environment.fog_density >= 0.015
	)

	scene.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Sección
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var section: Level3Maze = (load(SECTION) as PackedScene).instantiate() as Level3Maze
	add_child(section)
	await get_tree().physics_frame
	await get_tree().physics_frame

	_check("Sección carga", section != null)
	_check("Sin KillZone local", section.get_node_or_null("KillZone") == null)
	_check("Mapa aplicado", section.maze_text == Level3Data.MAZE_2_MAP)
	var generator: MazeGenerator = section.get_node("Maze") as MazeGenerator
	_check("Generador con el mapa", generator.maze_text == Level3Data.MAZE_2_MAP)

	var entry: Node3D = section.get_node("Entry") as Node3D
	_check_vector("Entry en la casilla abierta", entry.position, ENTRY)
	_check_vector("Entry = centro de (0,1)", entry.position - Vector3(0, 0.1, 0), section.cell_to_local(ENTRY_CELL))
	_check_vector("Exit", (section.get_node("Exit") as Node3D).position, EXIT)
	var generated: Node3D = section.get_node("Maze/Generated") as Node3D
	_check_vector("SpawnPoint en la S", (generated.get_node("SpawnPoint") as Node3D).global_position, Vector3(0, 0.1, 0))
	_check_vector("ExitPoint = Exit", (generated.get_node("ExitPoint") as Node3D).global_position, EXIT)
	_check("Faro sobre la E", generated.get_node_or_null("Beacon") != null)

	_check_geometry(generated)
	_check_features(section)
	_check_floor_and_walls()

	# Idempotencia antes de tocar la palanca.
	section.rebuild()
	section.rebuild()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check_int("Idempotente: palancas", section.get_levers().size(), 1)
	_check_int("Idempotente: rastrillos", section.get_gates().size(), 1)
	_check_int(
		"Idempotente: guías",
		section.get_node("Features/Guides/Phase1").get_child_count()
			+ section.get_node("Features/Guides/Phase2").get_child_count(),
		5
	)
	_check_int("Idempotente: un solo Features", _count_named(section, "Features"), 1)

	await _check_route_sweep(section, false)
	await _check_lever_with_player(section)
	await _check_route_sweep(section, true)

	section.queue_free()
	await get_tree().process_frame


func _check_geometry(generated: Node3D) -> void:
	var walls: Node3D = generated.get_node("Walls") as Node3D
	var expected_blocks: int = 0
	for row: String in _rows:
		var inside: bool = false
		for x: int in row.length():
			var is_wall: bool = row[x] == "#"
			if is_wall and not inside:
				expected_blocks += 1
			inside = is_wall
	_check_int("Bloques de muro (tramos de '#')", walls.get_child_count(), expected_blocks)

	var any_wall: StaticBody3D = walls.get_child(0) as StaticBody3D
	var wall_box: BoxShape3D = (any_wall.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	_check_float("Muro de 2,5 m", wall_box.size.y, 2.5, 0.001)
	_check_int("Muro en capa 1", any_wall.collision_layer, 1)
	var wall_mesh: MeshInstance3D = any_wall.get_node("Mesh") as MeshInstance3D
	_check("Muro de roca oscura", _material_path(wall_mesh.material_override).ends_with("mat_rock_dark.tres"))

	var floor_body: StaticBody3D = generated.get_node("Floor") as StaticBody3D
	var floor_box: BoxShape3D = (floor_body.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	_check_vector("Suelo 39 × 0,5 × 27", floor_box.size, Vector3(39, 0.5, 27))
	# El ensamblador pone la Entry a 1,5 m del final de la pasarela del
	# Parkour A: el borde oeste del suelo debe quedar justo ahí.
	var floor_collision: Node3D = floor_body.get_node("Collision") as Node3D
	var floor_west: float = floor_collision.global_position.x - floor_box.size.x * 0.5
	_check_float("Borde oeste del suelo = Entry − 1,5", floor_west, ENTRY.x - 1.5, 0.01)


func _check_features(section: Level3Maze) -> void:
	var levers: Array[Lever] = section.get_levers()
	var gates: Array[Gate] = section.get_gates()
	_check_int("Una palanca", levers.size(), 1)
	_check_int("Un rastrillo", gates.size(), 1)
	if levers.is_empty() or gates.is_empty():
		return
	var lever: Lever = levers[0]
	var gate: Gate = gates[0]
	_check_vector("Palanca en (0, 0, 12)", lever.position, Vector3(0, 0, 12))
	_check_vector("Rastrillo en (15, 0, 18)", gate.position, Vector3(15, 0, 18))
	_check_float("Rastrillo girado 90°", gate.rotation.y, PI / 2.0, 0.001)
	_check("Palanca enlazada al rastrillo", lever.get_gates().has(gate))
	_check("Palanca sin activar", not lever.is_activated())
	_check("Rastrillo cerrado", not gate.is_open())
	_check("Sección bloqueada", not section.is_unlocked())

	var phase_1: Node3D = section.get_node("Features/Guides/Phase1") as Node3D
	var phase_2: Node3D = section.get_node("Features/Guides/Phase2") as Node3D
	_check_int("Guías de fase 1", phase_1.get_child_count(), 2)
	_check_int("Guías de fase 2", phase_2.get_child_count(), 3)
	_check("Fase 1 visible al empezar", phase_1.visible)
	_check("Fase 2 oculta al empezar", not phase_2.visible)

	for guide_parent: Node3D in [phase_1, phase_2]:
		var is_phase_2: bool = guide_parent == phase_2
		for guide: Node in guide_parent.get_children():
			var node := guide as Node3D
			var cell: Vector2i = node.get_meta("cell")
			var direction: String = node.get_meta("direction")
			_check_vector("Guía %s %s en su celda" % [cell, direction], node.position, section.cell_to_local(cell))
			var arrow: Node3D = node.get_node("Arrow") as Node3D
			_check_float(
				"Guía %s %s girada" % [cell, direction],
				arrow.rotation.y,
				Level2Data.direction_yaw(direction),
				0.001
			)
			var arm: MeshInstance3D = arrow.get_node("ArmA") as MeshInstance3D
			var expected_material: String = "mat_goal.tres" if is_phase_2 else "mat_crystal.tres"
			_check("Guía %s %s material %s" % [cell, direction, expected_material], _material_path(arm.material_override).ends_with(expected_material))
			var light: OmniLight3D = node.get_node("Light") as OmniLight3D
			_check("Guía %s %s con luz" % [cell, direction], light != null and light.light_energy > 0.0)


func _check_floor_and_walls() -> void:
	var misses: int = 0
	for cell: Vector2i in Level2Data.free_cells(_rows):
		var at: Vector3 = Level2Data.cell_to_local(cell, START)
		var hit: Dictionary = _ray(at + Vector3(0, 0.6, 0), at + Vector3(0, -1.0, 0))
		if cell == LEVER_CELL:
			continue
		if hit.is_empty() or absf(hit.position.y) > 0.01:
			misses += 1
	_check_int("Suelo a Y = 0 en todas las celdas libres", misses, 0)

	var wall_cell := Vector2i(2, 1)
	var wall_at: Vector3 = Level2Data.cell_to_local(wall_cell, START)
	var wall_hit: Dictionary = _ray(wall_at + Vector3(0, 5, 0), wall_at + Vector3(0, 0.5, 0))
	_check_float("Muro (2,1) a 2,5 m", wall_hit.position.y if not wall_hit.is_empty() else -1.0, 2.5, 0.01)


## Recorre el camino S→E con una cápsula del tamaño del jugador.
## Cerrado: solo el tramo del rastrillo choca. Abierto: ninguno.
func _check_route_sweep(section: Level3Maze, gate_open: bool) -> void:
	await get_tree().physics_frame
	var path: Array[Vector2i] = Level3Data.find_path(_rows, START, GOAL, true)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var blocked_into_gate: bool = false
	var blocked_elsewhere: int = 0
	for i: int in path.size() - 1:
		var from: Vector3 = section.cell_to_local(path[i]) + Vector3(0, 1.0, 0)
		var to: Vector3 = section.cell_to_local(path[i + 1]) + Vector3(0, 1.0, 0)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.transform = Transform3D(Basis.IDENTITY, from)
		query.motion = to - from
		query.collision_mask = 1
		var motion: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(query)
		var blocked: bool = motion.size() == 2 and motion[0] < 1.0
		var touches_gate: bool = path[i] == GATE_CELL or path[i + 1] == GATE_CELL
		if blocked and path[i + 1] == GATE_CELL:
			blocked_into_gate = true
		elif blocked and not (touches_gate and not gate_open):
			blocked_elsewhere += 1
	if gate_open:
		_check("Barrido abierto: entra al rastrillo", not blocked_into_gate)
		_check_int("Barrido abierto: tramos bloqueados", blocked_elsewhere, 0)
	else:
		_check("Barrido cerrado: el rastrillo corta el paso", blocked_into_gate)
		_check_int("Barrido cerrado: resto del camino libre", blocked_elsewhere, 0)


func _check_lever_with_player(section: Level3Maze) -> void:
	var events: Array[int] = [0]
	section.unlocked.connect(func() -> void: events[0] += 1)
	var player: Player = (load(PLAYER) as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = section.cell_to_local(LEVER_CELL) + Vector3(0.0, 0.1, 0.0)
	await get_tree().physics_frame

	var lever: Lever = section.get_levers()[0]
	var gate: Gate = section.get_gates()[0]
	var activated: bool = await _wait_until(func() -> bool: return lever.is_activated(), 1.0)
	_check("Palanca: el jugador la activa al llegar", activated)
	_check("Sección desbloqueada", section.is_unlocked())
	_check_int("Señal unlocked una vez", events[0], 1)
	_check("Fase 1 oculta tras la palanca", not (section.get_node("Features/Guides/Phase1") as Node3D).visible)
	_check("Fase 2 visible tras la palanca", (section.get_node("Features/Guides/Phase2") as Node3D).visible)
	_check("Rastrillo abriéndose", gate.is_open())

	await get_tree().create_timer(1.3, true, true).timeout
	_check("Rastrillo pasable", gate.is_passable())
	var gate_at: Vector3 = gate.global_position
	_check(
		"El rayo atraviesa el hueco del rastrillo",
		_ray(gate_at + Vector3(-2.8, 1.0, 0), gate_at + Vector3(2.8, 1.0, 0)).is_empty()
	)

	GameManager.respawn_finished.emit()
	await get_tree().physics_frame
	_check("Tras un respawn sigue desbloqueada", section.is_unlocked() and gate.is_passable())

	player.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _count_named(node: Node, child_name: String) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		if String(child.name).begins_with(child_name):
			count += 1
	return count


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _wait_until(condition: Callable, timeout: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _material_path(material: Material) -> String:
	return material.resource_path if material != null else ""


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % [label, "OK" if condition else "FALLO"])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f, esperado %.3f)" % [label, actual, expected], absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3) -> void:
	_check("%s (%s)" % [label, actual], actual.distance_to(expected) <= 0.01)
