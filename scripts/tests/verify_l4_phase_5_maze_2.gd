extends Node3D
## Nivel 4 — Fase 5: verificación del Laberinto 2 «El Jardín Alto».
##
## Comprueba el mapa (andando y saltando muros bajos), la entrada oeste
## abierta, la sección generada con sus dos muros bajos y, con un Player real,
## el recorrido andando, cada atajo saltado y el recorrido corto. Ejecutar en
## headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_5.tscn --quit-after 20000

const SECTION: String = "res://levels/level_4/maze_2.tscn"
const TEST_SCENE: String = "res://levels/level_4/tests/test_maze_2.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"

const START := Vector2i(1, 1)
const GOAL := Vector2i(14, 9)
## Casilla abierta de la entrada oeste y posición del marcador Entry.
const ENTRY_CELL := Vector2i(0, 1)
const ENTRY := Vector3(-3, 0.1, 0)
const EXIT := Vector3(39, 0.1, 24)
## Muros bajos del diseño: celda → posición local del centro a ras de suelo.
const LOW_WALLS: Dictionary = {
	Vector2i(1, 2): Vector3(0, 0, 3),
	Vector2i(8, 7): Vector3(21, 0, 18),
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

	_rows = Level2Data.parse_map(Level4Data.MAZE_2_MAP)
	_test_map_data()
	_test_guide_data()
	await _test_test_scene()
	await _test_section()

	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 4 FASE 5: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos del mapa
# ---------------------------------------------------------------------------

func _test_map_data() -> void:
	_check_int("Mapa: 11 filas", _rows.size(), 11)
	var same_width: bool = true
	for row: String in _rows:
		same_width = same_width and row.length() == 15
	_check("Mapa: 15 columnas en todas las filas (incluida la entrada abierta)", same_width)
	_check("Mapa: S en (1,1)", Level2Data.find_cell(_rows, "S") == START)
	_check("Mapa: E en (14,9)", Level2Data.find_cell(_rows, "E") == GOAL)
	_check("Mapa: la entrada oeste (0,1) está abierta", Level3Data.cell_char(_rows, ENTRY_CELL) == " ")
	var border_open: Array[Vector2i] = []
	for z: int in _rows.size():
		for x: int in _rows[z].length():
			var on_border: bool = x == 0 or z == 0 or x == _rows[z].length() - 1 or z == _rows.size() - 1
			if on_border and _rows[z][x] != "#":
				border_open.append(Vector2i(x, z))
	_check("Mapa: borde exterior completo salvo la entrada y la E (%s)" % [border_open],
		border_open.size() == 2 and border_open.has(ENTRY_CELL) and border_open.has(GOAL))

	var walls: Array[Vector2i] = Level3Data.find_all(_rows, Level4Data.LOW_WALL_SYMBOL)
	_check_int("Mapa: 2 muros bajos", walls.size(), 2)
	for cell: Vector2i in LOW_WALLS:
		_check("Mapa: muro bajo en %s" % cell, walls.has(cell))

	_check_int("Celdas libres (incluye muros bajos)", Level4Data.walkable_cells(_rows, true).size(), 73)
	_check_int("Celdas libres andando", Level4Data.walkable_cells(_rows, false).size(), 71)
	_check_int("Bucles andando", Level4Data.count_loops(_rows, false), 0)
	_check_int("Bucles saltando muros", Level4Data.count_loops(_rows, true), 2)
	# El recuento incluye la casilla de entrada (0,1): en el nivel ensamblado
	# continúa la pasarela, así que no es un callejón real.
	_check_int("Callejones andando (incluida la entrada abierta)", Level4Data.count_dead_ends(_rows, false), 5)
	_check("La entrada (0,1) solo tiene un vecino (la S)", Level4Data.degree(_rows, ENTRY_CELL, false) == 1)
	_check_int("Callejones de verdad (sin la entrada)", Level4Data.count_dead_ends(_rows, false) - 1, 4)
	_check("Desde la entrada se llega a la E andando",
		not Level4Data.find_path(_rows, ENTRY_CELL, GOAL, false).is_empty())

	var walk: Array[Vector2i] = Level4Data.route(_rows, false)
	var jump: Array[Vector2i] = Level4Data.route(_rows, true)
	_check_int("Recorrido andando (pasos)", walk.size() - 1, 37)
	_check_float("Recorrido andando en metros", (walk.size() - 1) * Level4Data.CELL_SIZE, 111.0, 0.01)
	_check_int("Recorrido saltando muros (pasos)", jump.size() - 1, 21)
	_check_float("Recorrido saltando en metros", (jump.size() - 1) * Level4Data.CELL_SIZE, 63.0, 0.01)
	var walk_uses_wall: bool = false
	for cell: Vector2i in walk:
		walk_uses_wall = walk_uses_wall or walls.has(cell)
	_check("El recorrido andando no necesita ningún muro bajo", not walk_uses_wall)
	var jump_walls: int = 0
	for cell: Vector2i in jump:
		if walls.has(cell):
			jump_walls += 1
	_check_int("El recorrido corto salta los 2 muros", jump_walls, 2)

	var crossings: int = 0
	for cell: Vector2i in walk:
		if Level4Data.degree(_rows, cell, false) >= 3:
			crossings += 1
	_check("≥ 3 cruces en el recorrido andando (%d)" % crossings, crossings >= 3)

	# Cada muro ahorra 8 pasos por sí solo y los dos juntos, 16.
	for cell: Vector2i in LOW_WALLS:
		var only: Array[Vector2i] = [cell]
		_check_int("Saltando solo %s el recorrido baja 8 pasos" % cell,
			(walk.size() - 1) - (Level4Data.route_with_walls(_rows, only).size() - 1), 8)
	var both: Array[Vector2i] = [Vector2i(1, 2), Vector2i(8, 7)]
	_check_int("Saltando los dos baja a 21 pasos", Level4Data.route_with_walls(_rows, both).size() - 1, 21)

	for cell: Vector2i in LOW_WALLS:
		var east_west: bool = (
			Level4Data.is_walkable(_rows, cell + Vector2i.LEFT, false)
			and Level4Data.is_walkable(_rows, cell + Vector2i.RIGHT, false)
		)
		var north_south: bool = (
			Level4Data.is_walkable(_rows, cell + Vector2i.UP, false)
			and Level4Data.is_walkable(_rows, cell + Vector2i.DOWN, false)
		)
		_check("Muro %s en un pasillo recto (se cruza en línea)" % cell,
			(east_west and not north_south) or (north_south and not east_west))


## Las guías cubren la S y cada cruce del recorrido andando, con la dirección
## del siguiente paso. Ningún atajo lleva flecha.
func _test_guide_data() -> void:
	var walk: Array[Vector2i] = Level4Data.route(_rows, false)
	var expected: Dictionary = {}
	for i: int in walk.size() - 1:
		var cell: Vector2i = walk[i]
		if cell != START and Level4Data.degree(_rows, cell, false) < 3:
			continue
		expected["%s|1|%s" % [cell, Level3Data.step_direction(cell, walk[i + 1])]] = true
	var actual: Dictionary = {}
	for data: Dictionary in Level4Data.maze_2_guides():
		actual["%s|%d|%s" % [data.cell, data.phase, data.direction]] = true
	_check_int("Guías: número esperado por el recorrido", expected.size(), 4)
	_check_int("Guías: número en los datos", actual.size(), 4)
	for key: String in expected:
		_check("Guía cubierta: %s" % key, actual.has(key))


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
	_check("Test: Player en la entrada abierta sin deriva tras 30 pasos",
		player != null and Vector2(player.global_position.x - ENTRY.x, player.global_position.z - ENTRY.z).length() < 0.01,
		str(player.global_position if player != null else Vector3.INF))
	_check("Test: Player en el suelo",
		player != null and player.is_on_floor() and absf(player.global_position.y) < 0.05)
	_check("Test: sin farol (es de día)", player != null and player.get_node_or_null("Lantern") == null)
	_check("Test: nivel registrado", GameManager.current_level_path == TEST_SCENE)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint)
	_check("Test: KillZone de prueba", scene.get_node_or_null("KillZone") != null)
	var env: Environment = (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
	_check("Test: cielo de mañana", env.background_mode == Environment.BG_SKY and env.sky != null)
	_check_float("Test: niebla muy suave", env.fog_density, 0.003, 0.0001)
	var sun := scene.get_node("Sun") as DirectionalLight3D
	_check("Test: sol cálido con sombras", sun.shadow_enabled and sun.light_color.r > sun.light_color.b)

	scene.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Sección
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var section := (load(SECTION) as PackedScene).instantiate() as Level4Maze
	add_child(section)
	await get_tree().physics_frame
	await get_tree().physics_frame

	_check("Sección carga", section != null)
	_check("Sin KillZone local", section.get_node_or_null("KillZone") == null)
	_check("Mapa aplicado", section.maze_text == Level4Data.MAZE_2_MAP)
	var entry: Node3D = section.get_node("Entry") as Node3D
	_check_vector("Entry en la casilla abierta", entry.position, ENTRY)
	_check_vector("Entry = centro de (0,1)", entry.position - Vector3(0, 0.1, 0), section.cell_to_local(ENTRY_CELL))
	_check("Entry mira a +X", absf(entry.rotation.y + PI / 2.0) < 0.001)
	_check_vector("Exit", (section.get_node("Exit") as Node3D).position, EXIT)
	var generated: Node3D = section.get_node("Maze/Generated") as Node3D
	_check_vector("SpawnPoint en la S", (generated.get_node("SpawnPoint") as Node3D).global_position, Vector3(0, 0.1, 0))
	_check_vector("ExitPoint = Exit", (generated.get_node("ExitPoint") as Node3D).global_position, EXIT)
	_check("Faro sobre la E", generated.get_node_or_null("Beacon") != null)

	_check_geometry(generated)
	_check_low_walls(section)
	_check_features(section)
	_check_floor()

	section.rebuild()
	section.rebuild()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check_int("Idempotente: muros bajos", section.get_low_walls().size(), 2)
	_check_int("Idempotente: guías", section.get_node("Features/Guides/Phase1").get_child_count(), 4)
	_check_int("Idempotente: un solo Features", _count_named(section, "Features"), 1)

	await _check_sweeps(section)

	var player := (load(PLAYER) as PackedScene).instantiate() as Player
	player.position = Vector3(0.0, 0.1, 0.0)
	player.rotation.y = -PI / 2.0
	add_child(player)
	player.set_physics_process(false)
	await get_tree().physics_frame
	await _test_standing_climb(section, player)
	await _test_each_low_wall(section, player)
	var walk_time: float = await _test_full_route(section, player, false)
	var jump_time: float = await _test_full_route(section, player, true)
	_check("Saltando muros se tarda menos que andando (%.1f s frente a %.1f s)" % [jump_time, walk_time],
		jump_time > 0.0 and walk_time > 0.0 and jump_time < walk_time * 0.85)

	_release_all()
	player.queue_free()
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
	_check_float("Seto alto de 2,5 m", wall_box.size.y, 2.5, 0.001)
	var wall_mesh: MeshInstance3D = any_wall.get_node("Mesh") as MeshInstance3D
	_check("Seto alto con mat_hedge", _material_path(wall_mesh.material_override).ends_with("mat_hedge.tres"))
	var floor_body: StaticBody3D = generated.get_node("Floor") as StaticBody3D
	var floor_box: BoxShape3D = (floor_body.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	_check_vector("Suelo 45 × 0,5 × 33", floor_box.size, Vector3(45, 0.5, 33))
	# El ensamblador pone la Entry a 1,5 m del final de la pasarela del
	# Parkour A: el borde oeste del suelo debe quedar justo ahí.
	var floor_west: float = floor_body.global_position.x - floor_box.size.x * 0.5
	_check_float("Borde oeste del suelo = Entry − 1,5", floor_west, ENTRY.x - 1.5, 0.01)
	var floor_mesh: MeshInstance3D = floor_body.get_node("Mesh") as MeshInstance3D
	_check("Suelo de sendero", _material_path(floor_mesh.material_override).ends_with("mat_floor_path.tres"))


func _check_low_walls(section: Level4Maze) -> void:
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
		_check("Muro bajo %s de seto claro" % cell,
			_material_path(mesh.material_override).ends_with("mat_hedge_low.tres"))
		var at: Vector3 = section.to_global(expected)
		var hit: Dictionary = _ray(at + Vector3(0, 3, 0), at + Vector3(0, -1, 0))
		_check_float("Muro bajo %s: cara superior a 0,8 m" % cell,
			hit.position.y if not hit.is_empty() else -1.0, 0.8, 0.01)


func _check_features(section: Level4Maze) -> void:
	_check_int("Sin palancas", section.get_levers().size(), 0)
	_check_int("Sin rastrillos", section.get_gates().size(), 0)
	_check("Sección desbloqueada (no hay palanca)", section.is_unlocked())
	var phase_1: Node3D = section.get_node("Features/Guides/Phase1") as Node3D
	var phase_2: Node3D = section.get_node("Features/Guides/Phase2") as Node3D
	_check_int("Guías de fase 1", phase_1.get_child_count(), 4)
	_check_int("Sin guías de fase 2", phase_2.get_child_count(), 0)
	_check("Guías visibles", phase_1.visible)
	for guide: Node in phase_1.get_children():
		var node := guide as Node3D
		var cell: Vector2i = node.get_meta("cell")
		var direction: String = node.get_meta("direction")
		_check_vector("Guía %s %s en su celda" % [cell, direction], node.position, section.cell_to_local(cell))
		var arrow: Node3D = node.get_node("Arrow") as Node3D
		_check_float("Guía %s %s girada" % [cell, direction], arrow.rotation.y,
			Level2Data.direction_yaw(direction), 0.001)
		var arm: MeshInstance3D = arrow.get_node("ArmA") as MeshInstance3D
		_check("Guía %s %s con flecha cian" % [cell, direction],
			_material_path(arm.material_override).ends_with("mat_arrow.tres"))


func _check_floor() -> void:
	var misses: int = 0
	_check_int("Celdas con suelo comprobadas", Level4Data.walkable_cells(_rows, false).size(), 71)
	for cell: Vector2i in Level4Data.walkable_cells(_rows, false):
		var at: Vector3 = Level2Data.cell_to_local(cell, START)
		var hit: Dictionary = _ray(at + Vector3(0, 0.6, 0), at + Vector3(0, -1.0, 0))
		if hit.is_empty() or absf(hit.position.y) > 0.01:
			misses += 1
	_check_int("Suelo a Y = 0 en todas las celdas libres", misses, 0)


## Cápsula del jugador a ras de suelo: el recorrido andando está libre y el
## corto choca exactamente al entrar en cada muro bajo.
func _check_sweeps(section: Level4Maze) -> void:
	await get_tree().physics_frame
	for jump_walls: bool in [false, true]:
		var path: Array[Vector2i] = Level4Data.route(_rows, jump_walls)
		var blocked_into_wall: int = 0
		var blocked_elsewhere: int = 0
		for i: int in path.size() - 1:
			var blocked: bool = _capsule_blocked(section.cell_to_local(path[i]), section.cell_to_local(path[i + 1]))
			var into_wall: bool = LOW_WALLS.has(path[i + 1])
			var on_wall: bool = LOW_WALLS.has(path[i])
			if blocked and into_wall:
				blocked_into_wall += 1
			elif blocked and not on_wall:
				blocked_elsewhere += 1
		if jump_walls:
			_check_int("Barrido corto: a ras de suelo choca con los 2 muros bajos", blocked_into_wall, 2)
		else:
			_check_int("Barrido andando: ningún tramo bloqueado", blocked_elsewhere + blocked_into_wall, 0)
		_check_int("Barrido %s: ningún choque fuera de los muros bajos" % ("corto" if jump_walls else "andando"),
			blocked_elsewhere, 0)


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

## Pegado al muro bajo W4, sin carrerilla: salta y sube encima.
func _test_standing_climb(section: Level4Maze, player: Player) -> void:
	var face_z: float = section.cell_to_local(Vector2i(1, 2)).z - 1.5
	await _place(player, section.to_global(Vector3(0.0, 0.1, face_z - 0.45)))
	_check("Parado: de pie junto a W4", player.is_on_floor())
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
	_check("Parado: sube a W4 (0,8 m) de un salto", on_top, str(player.global_position))


## Cruza cada muro bajo corriendo y saltando, de la casilla anterior a la
## siguiente: pasa por encima (Y = 0,8) y baja al otro lado.
func _test_each_low_wall(section: Level4Maze, player: Player) -> void:
	for cell: Vector2i in LOW_WALLS:
		var offsets: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT]
		if Level4Data.is_walkable(_rows, cell + Vector2i.UP, false):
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


## Recorre S → E con el bot (andando sin saltar o saltando los muros bajos) y
## devuelve el tiempo de juego, o -1 si se atasca.
func _test_full_route(section: Level4Maze, player: Player, jump_walls: bool) -> float:
	var label: String = "Recorrido saltando" if jump_walls else "Recorrido andando"
	await _place(player, section.to_global(section.cell_to_local(START)) + Vector3(0, 0.1, 0))
	var route: Array[Vector2i] = Level4Data.route(_rows, jump_walls)
	var corners: Array[Vector2i] = []
	for i: int in range(1, route.size() - 1):
		if route[i] - route[i - 1] != route[i + 1] - route[i]:
			corners.append(route[i])
	corners.append(route[route.size() - 1])

	var started: int = Engine.get_physics_frames()
	var top_y: Array[float] = [-INF]
	var ok: bool = true
	for corner: Vector2i in corners:
		if not await _move_straight(section, player, corner, jump_walls, 12.0, top_y):
			print("  %s: atascado yendo a %s (%s)" % [label, corner, player.global_position])
			ok = false
			break
	var seconds: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	var exit: Vector3 = (section.get_node("Exit") as Node3D).global_position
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
func _move_straight(section: Level4Maze, player: Player, cell: Vector2i, jump_walls: bool,
		max_seconds: float, top_y: Array[float]) -> bool:
	var target: Vector3 = section.to_global(section.cell_to_local(cell))
	var delta: Vector3 = target - player.global_position
	delta.y = 0.0
	var dir: Vector3 = Vector3(signf(delta.x), 0, 0) if absf(delta.x) > absf(delta.z) else Vector3(0, 0, signf(delta.z))
	_press_world(player, dir)
	Input.action_press("run")
	var ok: bool = false
	var jump_held: bool = false
	# Una pulsación cuenta como «recién pulsada» en el paso siguiente: si se
	# soltara y se volviera a pulsar en ese mismo paso, se aplazaría otra vez y
	# el jugador nunca saltaría. Tras pulsar se espera antes de repetir.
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


func _cell_at(section: Level4Maze, world: Vector3) -> Vector2i:
	var local: Vector3 = section.to_local(world)
	return START + Vector2i(roundi(local.x / Level4Data.CELL_SIZE), roundi(local.z / Level4Data.CELL_SIZE))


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
