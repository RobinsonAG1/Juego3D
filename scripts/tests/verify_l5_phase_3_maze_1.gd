extends Node3D
## Nivel 5 — Fase 3: verificación del Laberinto 1 «La Cripta Sellada».
##
## Comprueba el mapa (rastrillo cerrado o abierto, andando o saltando muros
## bajos), las guías por fases, la escena de prueba con el ambiente del
## eclipse, la sección generada (obsidiana con remate dorado, palanca,
## rastrillo y dos muros bajos) y, con un Player real, cada muro bajo, el
## rastrillo cerrado, la palanca y los recorridos completos S → palanca → E
## andando y saltando muros. Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_3.tscn --quit-after 30000

const SECTION: String = "res://levels/level_5/maze_1.tscn"
const TEST_SCENE: String = "res://levels/level_5/tests/test_maze_1.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"

const START := Vector2i(1, 1)
const GOAL := Vector2i(20, 11)
const LEVER_CELL := Vector2i(5, 9)
const GATE_CELL := Vector2i(11, 10)
## Muros bajos del diseño: celda → posición local del centro a ras de suelo.
const LOW_WALLS: Dictionary = {
	Vector2i(8, 9): Vector3(21, 0, 24),
	Vector2i(1, 6): Vector3(0, 0, 15),
}
const DECELERATION: float = 28.0
## El bot salta cuando el muro bajo queda a esta distancia por delante del
## centro del jugador (la cápsula mide 0,4 m de radio).
const JUMP_LOOKAHEAD: float = 1.1

var _failures: int = 0
var _checks: int = 0
var _rows: PackedStringArray


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_rows = Level2Data.parse_map(Level5Data.MAZE_1_MAP)
	_test_map_data()
	_test_guide_data()
	await _test_test_scene()
	await _test_section()
	await _test_routes()

	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 5 FASE 3: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos del mapa
# ---------------------------------------------------------------------------

func _test_map_data() -> void:
	_check_int("Mapa: 13 filas", _rows.size(), 13)
	var same_width: bool = true
	for row: String in _rows:
		same_width = same_width and row.length() == 21
	_check("Mapa: 21 columnas en todas las filas", same_width)
	_check("Mapa: S en (1,1)", Level2Data.find_cell(_rows, "S") == START)
	_check("Mapa: E en (20,11)", Level2Data.find_cell(_rows, "E") == GOAL)
	_check("Mapa: palanca en (5,9)", Level2Data.find_cell(_rows, Level5Data.LEVER_SYMBOL) == LEVER_CELL)
	var gates: Array[Vector2i] = Level3Data.find_all(_rows, Level5Data.GATE_SYMBOL)
	_check("Mapa: un rastrillo en (11,10)", gates.size() == 1 and gates[0] == GATE_CELL)
	var walls: Array[Vector2i] = Level3Data.find_all(_rows, Level5Data.LOW_WALL_SYMBOL)
	_check_int("Mapa: 2 muros bajos", walls.size(), 2)
	for cell: Vector2i in LOW_WALLS:
		_check("Mapa: muro bajo en %s" % cell, walls.has(cell))

	_check_int("Celdas libres (rastrillo y muros bajos incluidos)",
		Level5Data.walkable_cells(_rows, true, true).size(), 122)
	_check_int("Bucles andando", Level5Data.count_loops(_rows, true, false), 0)
	_check_int("Bucles saltando muros", Level5Data.count_loops(_rows, true, true), 2)
	_check_int("Callejones", Level5Data.count_dead_ends(_rows), 5)

	var main: Array[Vector2i] = Level5Data.main_path(_rows)
	_check_int("Camino S→E con el rastrillo abierto (pasos)", main.size() - 1, 49)
	_check("El camino principal cruza el rastrillo", main.has(GATE_CELL))
	_check("Sin la palanca la E es inalcanzable andando",
		Level5Data.find_path(_rows, START, GOAL, false, false).is_empty())
	_check("Sin la palanca la E es inalcanzable aun saltando muros",
		Level5Data.find_path(_rows, START, GOAL, false, true).is_empty())
	_check_int("La palanca está a 22 casillas del camino principal", Level5Data.lever_off_path(_rows), 22)

	var walk: Array[Vector2i] = Level5Data.route(_rows, false)
	var jump: Array[Vector2i] = Level5Data.route(_rows, true)
	_check_int("Recorrido real andando (pasos)", walk.size() - 1, 93)
	_check_float("Recorrido real andando en metros", (walk.size() - 1) * Level5Data.CELL_SIZE, 279.0, 0.01)
	_check_int("Recorrido real saltando muros (pasos)", jump.size() - 1, 45)
	_check_float("Recorrido real saltando en metros", (jump.size() - 1) * Level5Data.CELL_SIZE, 135.0, 0.01)
	_check("Ambos recorridos pasan por la palanca", walk.has(LEVER_CELL) and jump.has(LEVER_CELL))
	var walk_uses_wall: bool = false
	for cell: Vector2i in walk:
		walk_uses_wall = walk_uses_wall or walls.has(cell)
	_check("El recorrido andando no necesita ningún muro bajo", not walk_uses_wall)
	var jumped: int = 0
	for cell: Vector2i in jump:
		if walls.has(cell):
			jumped += 1
	_check_int("El recorrido corto salta los 2 muros", jumped, 2)

	var only_w1: Array[Vector2i] = [Vector2i(8, 9)]
	var only_w2: Array[Vector2i] = [Vector2i(1, 6)]
	var steps_w1: int = Level5Data.route_with_walls(_rows, only_w1).size() - 1
	var steps_w2: int = Level5Data.route_with_walls(_rows, only_w2).size() - 1
	_check_int("Saltando solo W1 el recorrido baja 36 pasos (a %d)" % steps_w1, walk.size() - 1 - steps_w1, 36)
	_check_int("Tras W1, saltar también W2 ahorra 12 pasos más", steps_w1 - (jump.size() - 1), 12)
	_check("Saltando solo W2 también acorta (%d pasos)" % steps_w2, steps_w2 < walk.size() - 1)

	for cell: Vector2i in LOW_WALLS:
		var east_west: bool = (
			Level5Data.is_walkable(_rows, cell + Vector2i.LEFT, true, false)
			and Level5Data.is_walkable(_rows, cell + Vector2i.RIGHT, true, false)
		)
		var north_south: bool = (
			Level5Data.is_walkable(_rows, cell + Vector2i.UP, true, false)
			and Level5Data.is_walkable(_rows, cell + Vector2i.DOWN, true, false)
		)
		_check("Muro %s en un pasillo recto (se cruza en línea)" % cell,
			(east_west and not north_south) or (north_south and not east_west))


## Hay flecha en la S y en cada cruce del recorrido andando, de la fase del
## tramo (antes o después de la palanca) y con la dirección del siguiente
## paso. La única flecha extra es (1,7) ESTE, junto a W2.
func _test_guide_data() -> void:
	var walk: Array[Vector2i] = Level5Data.route(_rows, false)
	var lever_index: int = walk.find(LEVER_CELL)
	var expected: Dictionary = {}
	for i: int in walk.size() - 1:
		var cell: Vector2i = walk[i]
		if cell != START and Level5Data.degree(_rows, cell, true, false) < 3:
			continue
		var phase: int = 1 if i < lever_index else 2
		expected["%s|%d|%s" % [cell, phase, Level3Data.step_direction(cell, walk[i + 1])]] = true
	var actual: Dictionary = {}
	for data: Dictionary in Level5Data.maze_1_guides():
		actual["%s|%d|%s" % [data.cell, data.phase, data.direction]] = true

	_check_int("Guías: cruces del recorrido (y la S)", expected.size(), 7)
	_check_int("Guías: número en los datos", actual.size(), 8)
	for key: String in expected:
		_check("Guía cubierta: %s" % key, actual.has(key))
	var extra_key: String = "%s|1|EAST" % Vector2i(1, 7)
	_check("Guía extra (1,7) ESTE: no es un cruce andando",
		not expected.has(extra_key) and Level5Data.degree(_rows, Vector2i(1, 7), true, false) == 2)
	_check("Guía extra (1,7) ESTE: sigue el recorrido hacia la palanca",
		actual.has(extra_key) and walk[walk.find(Vector2i(1, 7)) + 1] == Vector2i(2, 7))
	_check("Guía extra (1,7) ESTE: junto al muro bajo W2",
		Level3Data.cell_char(_rows, Vector2i(1, 6)) == Level5Data.LOW_WALL_SYMBOL)
	var others: int = 0
	for key: String in actual:
		if not expected.has(key) and key != extra_key:
			others += 1
	_check_int("Guías: ninguna fuera de los cruces salvo (1,7)", others, 0)


# ---------------------------------------------------------------------------
# Escena de prueba aislada
# ---------------------------------------------------------------------------

func _test_test_scene() -> void:
	var scene: Node3D = (load(TEST_SCENE) as PackedScene).instantiate() as Node3D
	add_child(scene)
	for i: int in 30:
		await get_tree().physics_frame

	var player: Player = scene.get_node_or_null("Player") as Player
	_check("Test: Player", player != null)
	_check("Test: Player en la S sin deriva tras 30 pasos",
		player != null and Vector2(player.global_position.x, player.global_position.z).length() < 0.01)
	_check("Test: Player en el suelo",
		player != null and player.is_on_floor() and absf(player.global_position.y) < 0.05)
	_check("Test: sin farol", player != null and player.get_node_or_null("Lantern") == null)
	_check("Test: nivel registrado", GameManager.current_level_path == TEST_SCENE)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint)
	_check("Test: KillZone de prueba", scene.get_node_or_null("KillZone") != null)

	var env: Environment = (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
	_check("Test: cielo del eclipse", env.background_mode == Environment.BG_SKY and env.sky != null)
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	_check("Test: cielo violeta muy oscuro",
		sky != null and sky.sky_top_color.get_luminance() < 0.05 and sky.sky_top_color.b > sky.sky_top_color.g)
	_check("Test: luz ambiental violeta",
		env.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR
		and env.ambient_light_color.b > env.ambient_light_color.g)
	_check_float("Test: energía ambiental 0,25", env.ambient_light_energy, 0.25, 0.001)
	_check("Test: niebla violeta", env.fog_enabled and env.fog_light_color.b > env.fog_light_color.g)
	_check_float("Test: densidad de niebla 0,008", env.fog_density, 0.008, 0.0001)
	var sun := scene.get_node("Sun") as DirectionalLight3D
	_check_float("Test: sol tenue", sun.light_energy, 0.35, 0.001)
	_check("Test: sol blanco frío con sombras", sun.shadow_enabled and sun.light_color.b >= sun.light_color.r)

	scene.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Sección
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var section := (load(SECTION) as PackedScene).instantiate() as Level5Maze
	add_child(section)
	await get_tree().physics_frame
	await get_tree().physics_frame

	_check("Sección carga", section != null)
	_check("Sin KillZone local", section.get_node_or_null("KillZone") == null)
	_check("Mapa aplicado", section.maze_text == Level5Data.MAZE_1_MAP)
	_check_vector("Entry", (section.get_node("Entry") as Node3D).position, Vector3(0, 0.1, 0))
	_check_vector("Exit", (section.get_node("Exit") as Node3D).position, Vector3(57, 0.1, 30))
	var generated: Node3D = section.get_node("Maze/Generated") as Node3D
	_check_vector("SpawnPoint = Entry", (generated.get_node("SpawnPoint") as Node3D).global_position, Vector3(0, 0.1, 0))
	_check_vector("ExitPoint = Exit", (generated.get_node("ExitPoint") as Node3D).global_position, Vector3(57, 0.1, 30))
	_check("Faro sobre la E", generated.get_node_or_null("Beacon") != null)

	_check_geometry(generated)
	_check_low_walls(section)
	_check_trim(section)
	_check_features(section)
	_check_floor()

	section.rebuild()
	section.rebuild()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check_int("Idempotente: muros bajos", section.get_low_walls().size(), 2)
	_check_int("Idempotente: remates", section.get_trims().size(), _wall_runs() + 2)
	_check_int("Idempotente: una palanca y un rastrillo", section.get_levers().size() + section.get_gates().size(), 2)
	_check_int("Idempotente: guías de fase 1", section.get_node("Features/Guides/Phase1").get_child_count(), 5)
	_check_int("Idempotente: un solo Features", _count_named(section, "Features"), 1)
	_check("Idempotente: vuelve a quedar bloqueada", not section.is_unlocked())

	await _check_sweeps(section, false)

	var player := (load(PLAYER) as PackedScene).instantiate() as Player
	player.position = Vector3(0.0, 0.1, 0.0)
	player.rotation.y = -PI / 2.0
	add_child(player)
	player.set_physics_process(false)
	await get_tree().physics_frame
	await _test_standing_climb(section, player)
	await _test_each_low_wall(section, player)
	await _test_closed_gate(section, player)
	await _test_lever(section, player)
	await _check_sweeps(section, true)

	_release_all()
	player.queue_free()
	section.queue_free()
	await get_tree().process_frame


func _wall_runs() -> int:
	var runs: int = 0
	for row: String in _rows:
		var inside: bool = false
		for x: int in row.length():
			var is_wall: bool = row[x] == "#"
			if is_wall and not inside:
				runs += 1
			inside = is_wall
	return runs


func _check_geometry(generated: Node3D) -> void:
	var walls: Node3D = generated.get_node("Walls") as Node3D
	_check_int("Bloques de muro (tramos de '#')", walls.get_child_count(), _wall_runs())
	var any_wall: StaticBody3D = walls.get_child(0) as StaticBody3D
	var wall_box: BoxShape3D = (any_wall.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	_check_float("Muro alto de 2,5 m", wall_box.size.y, 2.5, 0.001)
	var wall_mesh: MeshInstance3D = any_wall.get_node("Mesh") as MeshInstance3D
	_check("Muro de obsidiana", _material_path(wall_mesh.material_override).ends_with("mat_obsidian.tres"))
	var floor_body: StaticBody3D = generated.get_node("Floor") as StaticBody3D
	var floor_box: BoxShape3D = (floor_body.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	_check_vector("Suelo 63 × 0,5 × 39", floor_box.size, Vector3(63, 0.5, 39))
	var floor_mesh: MeshInstance3D = floor_body.get_node("Mesh") as MeshInstance3D
	_check("Suelo oscuro", _material_path(floor_mesh.material_override).ends_with("mat_floor_dark.tres"))


func _check_low_walls(section: Level5Maze) -> void:
	var low_walls: Array[StaticBody3D] = section.get_low_walls()
	_check_int("Muros bajos generados", low_walls.size(), 2)
	for body: StaticBody3D in low_walls:
		var cell: Vector2i = body.get_meta("cell")
		var expected: Vector3 = LOW_WALLS.get(cell, Vector3.INF)
		_check_vector("Muro bajo %s en su casilla" % cell, body.position, expected + Vector3(0, 0.4, 0))
		var box := (body.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
		_check_vector("Muro bajo %s de 3 × 0,8 × 3" % cell, box.size, Vector3(3, 0.8, 3))
		_check("Muro bajo %s en la capa 1" % cell, body.collision_layer == 1)
		var mesh := body.get_node("Mesh") as MeshInstance3D
		_check("Muro bajo %s de obsidiana" % cell,
			_material_path(mesh.material_override).ends_with("mat_obsidian.tres"))
		var at: Vector3 = section.to_global(expected)
		var hit: Dictionary = _ray(at + Vector3(0, 3, 0), at + Vector3(0, -1, 0))
		_check_float("Muro bajo %s: cara superior a 0,8 m (el remate no colisiona)" % cell,
			hit.position.y if not hit.is_empty() else -1.0, 0.8, 0.01)


## Remate dorado: una losa por tramo de muro y otra por muro bajo, encima de
## cada uno, sin colisión ni sombra.
func _check_trim(section: Level5Maze) -> void:
	var trims: Array[MeshInstance3D] = section.get_trims()
	_check_int("Remates: uno por tramo de muro y por muro bajo", trims.size(), _wall_runs() + 2)
	var gold: int = 0
	var high: int = 0
	var low: int = 0
	var shadowless: int = 0
	for trim: MeshInstance3D in trims:
		if _material_path(trim.material_override).ends_with("mat_gold_trim.tres"):
			gold += 1
		if trim.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadowless += 1
		var mesh := trim.mesh as BoxMesh
		if String(trim.name).begins_with("LowTrim"):
			if absf(trim.position.y - (0.8 + 0.06)) < 0.001 and is_equal_approx(mesh.size.y, 0.12):
				low += 1
		elif absf(trim.position.y - (2.5 + 0.06)) < 0.001 and is_equal_approx(mesh.size.y, 0.12):
			high += 1
	_check_int("Remates dorados", gold, trims.size())
	_check_int("Remates sin sombra", shadowless, trims.size())
	_check_int("Remates altos sobre los muros (2,5 → 2,62 m)", high, _wall_runs())
	_check_int("Remates bajos sobre los muros bajos (0,8 → 0,92 m)", low, 2)
	_check("Remate: sin cuerpos de colisión", section.get_node("Features/Trim").find_children("*", "CollisionObject3D").is_empty())

	# El primer tramo de la fila 0 cubre el muro exterior entero (21 casillas).
	var first := section.get_node_or_null("Features/Trim/Trim_0_0") as MeshInstance3D
	_check("Remate de la fila norte", first != null)
	if first != null:
		_check_float("Remate norte: 63 m + 2 × 0,05 de vuelo", (first.mesh as BoxMesh).size.x, 63.1, 0.001)
		_check_vector("Remate norte centrado sobre su muro", first.position, Vector3(27, 2.56, -3))
	var top: Dictionary = _ray(Vector3(27, 5, -3), Vector3(27, -1, -3))
	_check_float("El rayo choca con la cara del muro a 2,5 m", top.position.y if not top.is_empty() else -1.0, 2.5, 0.01)
	var trim_mat := load("res://assets/materials/mat_gold_trim.tres") as StandardMaterial3D
	_check("mat_gold_trim: dorado metálico con brillo suave",
		trim_mat != null and trim_mat.albedo_color.r > trim_mat.albedo_color.b and trim_mat.metallic >= 0.5
		and trim_mat.emission_enabled and trim_mat.emission_energy_multiplier < 1.0)


func _check_features(section: Level5Maze) -> void:
	var levers: Array[Lever] = section.get_levers()
	var gates: Array[Gate] = section.get_gates()
	_check_int("Una palanca", levers.size(), 1)
	_check_int("Un rastrillo", gates.size(), 1)
	if levers.is_empty() or gates.is_empty():
		return
	var lever: Lever = levers[0]
	var gate: Gate = gates[0]
	_check_vector("Palanca en (12, 0, 24)", lever.position, Vector3(12, 0, 24))
	_check_float("Palanca mirando al este, su único lado abierto", lever.rotation.y,
		Level2Data.direction_yaw("EAST"), 0.001)
	_check_vector("Rastrillo en (30, 0, 27)", gate.position, Vector3(30, 0, 27))
	_check_float("Rastrillo cruzado en el pasillo norte-sur", gate.rotation.y, 0.0, 0.001)
	_check("Palanca enlazada al rastrillo", lever.get_gates().has(gate))
	_check("Palanca sin activar", not lever.is_activated())
	_check("Rastrillo cerrado", not gate.is_open())
	_check("Sección bloqueada", not section.is_unlocked())

	var phase_1: Node3D = section.get_node("Features/Guides/Phase1") as Node3D
	var phase_2: Node3D = section.get_node("Features/Guides/Phase2") as Node3D
	_check_int("Guías de fase 1", phase_1.get_child_count(), 5)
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
			_check_float("Guía %s %s girada" % [cell, direction], arrow.rotation.y,
				Level2Data.direction_yaw(direction), 0.001)
			var arm: MeshInstance3D = arrow.get_node("ArmA") as MeshInstance3D
			var expected_material: String = "mat_goal.tres" if is_phase_2 else "mat_crystal.tres"
			_check("Guía %s %s de %s" % [cell, direction, expected_material],
				_material_path(arm.material_override).ends_with(expected_material))
			var light: OmniLight3D = node.get_node("Light") as OmniLight3D
			_check("Guía %s %s con luz" % [cell, direction], light != null and light.light_energy > 0.0)


func _check_floor() -> void:
	var misses: int = 0
	for cell: Vector2i in Level5Data.walkable_cells(_rows, true, false):
		var at: Vector3 = Level2Data.cell_to_local(cell, START)
		var hit: Dictionary = _ray(at + Vector3(0, 0.6, 0), at + Vector3(0, -1.0, 0))
		if hit.is_empty() or absf(hit.position.y) > 0.01:
			misses += 1
	_check_int("Suelo a Y = 0 en todas las celdas libres", misses, 0)


## Cápsula del jugador a ras de suelo.
## - Rastrillo cerrado: el camino principal solo choca al entrar en el
##   rastrillo; abierto, no choca nunca.
## - Recorrido saltando: solo choca al entrar en los 2 muros bajos.
func _check_sweeps(section: Level5Maze, gate_open: bool) -> void:
	await get_tree().physics_frame
	var main: Array[Vector2i] = Level5Data.main_path(_rows)
	var into_gate: bool = false
	var elsewhere: int = 0
	for i: int in main.size() - 1:
		var blocked: bool = _capsule_blocked(section.cell_to_local(main[i]), section.cell_to_local(main[i + 1]))
		if blocked and main[i + 1] == GATE_CELL:
			into_gate = true
		elif blocked and not (main[i] == GATE_CELL and not gate_open):
			elsewhere += 1
	var label: String = "abierto" if gate_open else "cerrado"
	if gate_open:
		_check("Barrido con el rastrillo abierto: lo atraviesa", not into_gate)
	else:
		_check("Barrido con el rastrillo cerrado: le corta el paso", into_gate)
	_check_int("Barrido con el rastrillo %s: resto del camino libre" % label, elsewhere, 0)

	if gate_open:
		var path: Array[Vector2i] = Level5Data.route(_rows, true)
		var into_wall: int = 0
		var other: int = 0
		for i: int in path.size() - 1:
			var blocked: bool = _capsule_blocked(section.cell_to_local(path[i]), section.cell_to_local(path[i + 1]))
			if blocked and LOW_WALLS.has(path[i + 1]):
				into_wall += 1
			elif blocked and not LOW_WALLS.has(path[i]):
				other += 1
		_check_int("Barrido del recorrido corto: a ras de suelo choca con los 2 muros bajos", into_wall, 2)
		_check_int("Barrido del recorrido corto: ningún otro choque", other, 0)


func _capsule_blocked(from_local: Vector3, to_local: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var from: Vector3 = from_local + Vector3(0, 1.0, 0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, from)
	query.motion = to_local - from_local
	query.collision_mask = 1
	var motion: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(query)
	return motion.size() == 2 and motion[0] < 1.0


# ---------------------------------------------------------------------------
# Con un Player real
# ---------------------------------------------------------------------------

## Pegado al muro bajo W2, sin carrerilla: salta y sube encima.
func _test_standing_climb(section: Level5Maze, player: Player) -> void:
	var face_z: float = section.cell_to_local(Vector2i(1, 6)).z - 1.5
	await _place(player, section.to_global(Vector3(0.0, 0.1, face_z - 0.45)))
	_check("Parado: de pie junto a W2", player.is_on_floor())
	_press_world(player, Vector3.BACK)
	Input.action_press("jump")
	await get_tree().physics_frame
	Input.action_release("jump")
	var on_top: bool = false
	for frame: int in int(1.5 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if player.is_on_floor() and absf(player.global_position.y - 0.8) < 0.05:
			on_top = true
			break
	_release_all()
	_check("Parado: sube a W2 (0,8 m) de un salto", on_top, str(player.global_position))


## Cruza cada muro bajo corriendo y saltando, de la casilla anterior a la
## siguiente: pasa por encima (Y = 0,8) y baja al otro lado.
func _test_each_low_wall(section: Level5Maze, player: Player) -> void:
	for cell: Vector2i in LOW_WALLS:
		var offsets: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT]
		if Level5Data.is_walkable(_rows, cell + Vector2i.UP, true, false):
			offsets = [Vector2i.UP, Vector2i.DOWN]
		for side: int in 2:
			var from: Vector2i = cell + offsets[side]
			var to: Vector2i = cell + offsets[1 - side]
			await _place(player, section.to_global(section.cell_to_local(from)) + Vector3(0, 0.1, 0))
			var top_y: Array[float] = [-INF]
			var ok: bool = await _move_straight(section, player, to, true, 6.0, top_y)
			var at: Vector3 = section.to_global(section.cell_to_local(to))
			_check("Atajo %s de %s a %s: pasa por encima y baja al otro lado" % [cell, from, to],
				ok and absf(top_y[0] - 0.8) < 0.05 and absf(player.global_position.y) < 0.05
				and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 0.8,
				"cima %.2f, final %s" % [top_y[0], player.global_position])


## Con el rastrillo cerrado, corriendo y saltando hacia él desde el sur, no
## pasa: se queda al sur de las barras.
func _test_closed_gate(section: Level5Maze, player: Player) -> void:
	var gate: Gate = section.get_gates()[0]
	await _place(player, section.to_global(section.cell_to_local(GATE_CELL + Vector2i.DOWN)) + Vector3(0, 0.1, 0))
	_press_world(player, Vector3.FORWARD)
	Input.action_press("run")
	var min_z: float = INF
	for frame: int in int(2.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if frame % 30 == 0:
			Input.action_press("jump")
		elif frame % 30 == 1:
			Input.action_release("jump")
		min_z = minf(min_z, player.global_position.z)
	_release_all()
	_check("Rastrillo cerrado: corriendo y saltando no pasa (Z mínima %.2f, barras en %.2f)" % [min_z, gate.global_position.z],
		min_z > gate.global_position.z + 0.15 + 0.35)
	_check("Rastrillo cerrado: la palanca sigue sin activar", not section.is_unlocked())


## El jugador llega a la palanca: se activa, cambian las guías y el rastrillo
## se abre; el desbloqueo sobrevive a un respawn.
func _test_lever(section: Level5Maze, player: Player) -> void:
	var events: Array[int] = [0]
	section.unlocked.connect(func() -> void: events[0] += 1)
	var lever: Lever = section.get_levers()[0]
	var gate: Gate = section.get_gates()[0]

	await _place(player, section.to_global(section.cell_to_local(LEVER_CELL + Vector2i.RIGHT)) + Vector3(0, 0.1, 0))
	_check("Palanca: a una casilla aún no se activa", not lever.is_activated())
	var top_y: Array[float] = [-INF]
	await _move_straight(section, player, LEVER_CELL, false, 4.0, top_y)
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
	_check("El rayo atraviesa el hueco del rastrillo a lo largo del pasillo",
		_ray(gate_at + Vector3(0, 1.0, -2.8), gate_at + Vector3(0, 1.0, 2.8)).is_empty())

	GameManager.respawn_finished.emit()
	await get_tree().physics_frame
	_check("Tras un respawn sigue desbloqueada", section.is_unlocked() and gate.is_passable())
	_check_int("Sin más señales unlocked", events[0], 1)


## Recorridos completos S → palanca → E en una sección nueva (rastrillo
## cerrado), andando sin saltar y saltando los muros bajos.
func _test_routes() -> void:
	var times: Array[float] = []
	for jump_walls: bool in [false, true]:
		var section := (load(SECTION) as PackedScene).instantiate() as Level5Maze
		add_child(section)
		var player := (load(PLAYER) as PackedScene).instantiate() as Player
		player.position = Vector3(0.0, 0.1, 0.0)
		player.rotation.y = -PI / 2.0
		add_child(player)
		player.set_physics_process(false)
		await get_tree().physics_frame
		await get_tree().physics_frame
		times.append(await _test_full_route(section, player, jump_walls))
		_release_all()
		player.queue_free()
		section.queue_free()
		await get_tree().process_frame
		await get_tree().physics_frame
	_check("Saltando muros se tarda menos de dos tercios que andando (%.1f s frente a %.1f s)" % [times[1], times[0]],
		times[0] > 0.0 and times[1] > 0.0 and times[1] < times[0] * 0.67)


## Recorre la ruta con el bot y devuelve el tiempo de juego, o -1 si se atasca.
func _test_full_route(section: Level5Maze, player: Player, jump_walls: bool) -> float:
	var label: String = "Recorrido saltando" if jump_walls else "Recorrido andando"
	await _place(player, section.to_global(section.cell_to_local(START)) + Vector3(0, 0.1, 0))
	_check("%s: empieza con el rastrillo cerrado" % label, not section.is_unlocked())
	var route: Array[Vector2i] = Level5Data.route(_rows, jump_walls)
	var corners: Array[Vector2i] = []
	for i: int in range(1, route.size() - 1):
		if route[i] - route[i - 1] != route[i + 1] - route[i]:
			corners.append(route[i])
	corners.append(route[route.size() - 1])

	var started: int = Engine.get_physics_frames()
	var lever_time: float = -1.0
	var top_y: Array[float] = [-INF]
	var ok: bool = true
	for corner: Vector2i in corners:
		if not await _move_straight(section, player, corner, jump_walls, 12.0, top_y):
			print("  %s: atascado yendo a %s (%s)" % [label, corner, player.global_position])
			ok = false
			break
		if lever_time < 0.0 and section.is_unlocked():
			lever_time = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	var seconds: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	var exit: Vector3 = (section.get_node("Exit") as Node3D).global_position
	_check("%s: activa la palanca por el camino (a los %.1f s)" % [label, lever_time], lever_time > 0.0)
	_check("%s: llega a la E (%d tramos, %.1f s)" % [label, corners.size(), seconds],
		ok and Vector2(player.global_position.x - exit.x, player.global_position.z - exit.z).length() < 0.8,
		str(player.global_position))
	if jump_walls:
		_check("%s: pasa por encima de los muros (cima %.2f m)" % [label, top_y[0]], absf(top_y[0] - 0.8) < 0.05)
	else:
		_check("%s: nunca se sube a un muro bajo (cima %.2f m)" % [label, top_y[0]], top_y[0] < 0.2)
	return seconds if ok else -1.0


## Avanza en línea recta (eje X o Z) hasta el centro de una casilla, corriendo
## y soltando a tiempo para frenar encima. Con jump_walls salta cuando un muro
## bajo queda a JUMP_LOOKAHEAD por delante. Guarda en top_y la Y máxima a la
## que el jugador ha estado de pie (0,8 = encima de un muro bajo).
func _move_straight(section: Level5Maze, player: Player, cell: Vector2i, jump_walls: bool,
		max_seconds: float, top_y: Array[float]) -> bool:
	var target: Vector3 = section.to_global(section.cell_to_local(cell))
	var delta: Vector3 = target - player.global_position
	delta.y = 0.0
	var dir: Vector3 = Vector3(signf(delta.x), 0, 0) if absf(delta.x) > absf(delta.z) else Vector3(0, 0, signf(delta.z))
	_press_world(player, dir)
	Input.action_press("run")
	var ok: bool = false
	var jump_held: bool = false
	# Una pulsación cuenta como «recién pulsada» en el paso siguiente: tras
	# pulsar se espera antes de repetir para no aplazar el salto.
	var jump_wait: int = 0
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		jump_wait = maxi(jump_wait - 1, 0)
		if player.is_on_floor():
			top_y[0] = maxf(top_y[0], player.global_position.y)
		if jump_walls and jump_wait == 0 and player.is_on_floor() and player.global_position.y < 0.4:
			var ahead: Vector2i = _cell_at(section, player.global_position + dir * JUMP_LOOKAHEAD)
			if LOW_WALLS.has(ahead):
				Input.action_press("jump")
				jump_held = true
				jump_wait = 15
		# Solo se frena en el suelo: en el aire se conserva el impulso.
		var remaining: float = (target - player.global_position).dot(dir)
		var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
		if player.is_on_floor() and remaining <= speed * speed / (2.0 * DECELERATION) + 0.05:
			ok = true
			break
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame
		if player.is_on_floor():
			top_y[0] = maxf(top_y[0], player.global_position.y)
	# Si al bajar de un muro se ha pasado, vuelve andando al centro.
	for attempt: int in 2:
		var back: Vector3 = target - player.global_position
		back.y = 0.0
		if not ok or back.length() < 0.3:
			break
		_press_world(player, back.normalized())
		for frame: int in int(2.0 * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			var rest: float = (target - player.global_position).dot(back.normalized())
			var v: float = Vector2(player.velocity.x, player.velocity.z).length()
			if rest <= v * v / (2.0 * DECELERATION) + 0.02:
				break
		_release_all()
		for i: int in 20:
			await get_tree().physics_frame
	var off: Vector3 = target - player.global_position
	return ok and Vector2(off.x, off.z).length() < 0.8


func _cell_at(section: Level5Maze, world: Vector3) -> Vector2i:
	var local: Vector3 = section.to_local(world)
	return START + Vector2i(roundi(local.x / Level5Data.CELL_SIZE), roundi(local.z / Level5Data.CELL_SIZE))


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

func _count_named(node: Node, child_name: String) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		if String(child.name).begins_with(child_name):
			count += 1
	return count


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _wait_until(condition: Callable, timeout: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _material_path(material: Material) -> String:
	return material.resource_path if material != null else ""


func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s%s" % [label, "OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f, esperado %.3f)" % [label, actual, expected], absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3) -> void:
	_check("%s (%s)" % [label, actual], actual.distance_to(expected) <= 0.01)
