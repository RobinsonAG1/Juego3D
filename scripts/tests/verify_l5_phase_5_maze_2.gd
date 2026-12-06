extends Node3D
## Nivel 5 — Fase 5: verificación del Laberinto 2 «El Patio de los Pinchos».
##
## Comprueba el mapa (el único camino cruza los dos pinchos; el muro de (8,9)
## cierra el atajo de W3, que solo lleva a un callejón), las guías, la escena
## de prueba, la sección generada (pinchos rápidos y desfasados, CP3 en la
## entrada, muro bajo y remate dorado) y, con un Player real, el muro bajo,
## CP3, el golpe de un pincho, el recorrido completo cronometrando los pinchos
## y el atajo cerrado. Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_5.tscn --quit-after 30000

const SECTION: String = "res://levels/level_5/maze_2.tscn"
const TEST_SCENE: String = "res://levels/level_5/tests/test_maze_2.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"

const START := Vector2i(1, 1)
const GOAL := Vector2i(14, 9)
## Casilla abierta de entrada, en el borde oeste (CP3).
const ENTRY_CELL := Vector2i(0, 1)
const ENTRY := Vector3(-3, 0.1, 0)
const EXIT := Vector3(39, 0.1, 24)
## Muro que cierra el atajo de W3 (ajuste tras la prueba manual).
const SHORTCUT_WALL := Vector2i(8, 9)
const LOW_WALLS: Dictionary = {
	Vector2i(4, 7): Vector3(9, 0, 18),
}
## Pinchos del diseño: celda → [posición local, desfase en segundos].
const SPIKES: Dictionary = {
	Vector2i(5, 5): [Vector3(12, 0, 12), 0.0],
	Vector2i(11, 3): [Vector3(30, 0, 6), 1.0],
}
const ACCELERATION: float = 20.0
const RUN_SPEED: float = 6.0
const DECELERATION: float = 28.0
const PLAYER_RADIUS: float = 0.4
## El bot salta cuando el muro bajo queda a esta distancia por delante.
const JUMP_LOOKAHEAD: float = 1.1

var _failures: int = 0
var _checks: int = 0
var _rows: PackedStringArray


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_rows = Level2Data.parse_map(Level5Data.MAZE_2_MAP)
	_test_map_data()
	_test_guide_data()
	await _test_test_scene()
	await _test_section()
	await _test_with_player()

	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 5 FASE 5: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos del mapa
# ---------------------------------------------------------------------------

func _test_map_data() -> void:
	_check_int("Mapa: 11 filas", _rows.size(), 11)
	var same_width: bool = true
	for row: String in _rows:
		same_width = same_width and row.length() == 15
	_check("Mapa: 15 columnas en todas las filas (también la de la entrada)", same_width)
	_check("Mapa: S en (1,1)", Level2Data.find_cell(_rows, "S") == START)
	_check("Mapa: E en (14,9)", Level2Data.find_cell(_rows, "E") == GOAL)
	_check("Mapa: entrada oeste abierta en (0,1)", Level3Data.cell_char(_rows, ENTRY_CELL) == " ")
	_check("Mapa: sin palanca ni rastrillo",
		Level3Data.find_all(_rows, "L").is_empty() and Level3Data.find_all(_rows, "D").is_empty())
	var spikes: Array[Vector2i] = Level3Data.find_all(_rows, Level5Data.SPIKE_SYMBOL)
	_check_int("Mapa: 2 trampas de pinchos", spikes.size(), 2)
	for cell: Vector2i in SPIKES:
		_check("Mapa: pinchos en %s" % cell, spikes.has(cell))
	var walls: Array[Vector2i] = Level3Data.find_all(_rows, Level5Data.LOW_WALL_SYMBOL)
	_check("Mapa: un muro bajo W3 en (4,7)", walls.size() == 1 and walls[0] == Vector2i(4, 7))

	_check_int("Celdas libres (pinchos y muro bajo incluidos)",
		Level5Data.walkable_cells(_rows, true, true).size(), 71)
	_check_int("Bucles andando", Level5Data.count_loops(_rows, true, false), 0)
	_check_int("Bucles saltando muros (el atajo está cerrado)", Level5Data.count_loops(_rows, true, true), 0)
	_check_int("Callejones (la entrada abierta no cuenta)", Level5Data.count_dead_ends(_rows), 6)

	var walk: Array[Vector2i] = Level5Data.route(_rows, false)
	var jump: Array[Vector2i] = Level5Data.route(_rows, true)
	_check_int("Recorrido andando (pasos)", walk.size() - 1, 33)
	_check_float("Recorrido andando en metros", (walk.size() - 1) * Level5Data.CELL_SIZE, 99.0, 0.01)
	_check("El recorrido cruza los dos pinchos", walk.has(Vector2i(5, 5)) and walk.has(Vector2i(11, 3)))
	_check("Saltando W3 no hay atajo: el recorrido más corto es el mismo", jump == walk)
	_check("El recorrido no necesita W3", not walk.has(Vector2i(4, 7)))
	_check("Muro en %s: cierra el atajo" % SHORTCUT_WALL, Level3Data.cell_char(_rows, SHORTCUT_WALL) == "#")
	_check("Pasado W3 solo hay un callejón: desde (5,7) no se llega a la E sin volver a saltarlo",
		Level5Data.find_path(_rows, Vector2i(5, 7), GOAL, true, false).is_empty())

	# Con los pinchos como muro no hay camino, ni andando ni saltando W3.
	var blocked := PackedStringArray()
	for row: String in _rows:
		blocked.append(row.replace(Level5Data.SPIKE_SYMBOL, "#"))
	_check("Sin pisar pinchos la E es inalcanzable andando", Level5Data.route(blocked, false).is_empty())
	_check("Sin pisar pinchos la E es inalcanzable aun saltando W3", Level5Data.route(blocked, true).is_empty())

	for cell: Vector2i in SPIKES:
		_check("Pinchos %s en un pasillo recto este-oeste" % cell,
			Level5Data.is_walkable(_rows, cell + Vector2i.LEFT, true, false)
			and Level5Data.is_walkable(_rows, cell + Vector2i.RIGHT, true, false)
			and not Level5Data.is_walkable(_rows, cell + Vector2i.UP, true, false)
			and not Level5Data.is_walkable(_rows, cell + Vector2i.DOWN, true, false))
	_check("W3 en un pasillo recto este-oeste",
		Level5Data.is_walkable(_rows, Vector2i(3, 7), true, false)
		and Level5Data.is_walkable(_rows, Vector2i(5, 7), true, false)
		and not Level5Data.is_walkable(_rows, Vector2i(4, 6), true, false)
		and not Level5Data.is_walkable(_rows, Vector2i(4, 8), true, false))

	var offsets: Dictionary = Level5Data.maze_2_spike_offsets()
	for cell: Vector2i in SPIKES:
		_check_float("Desfase de los pinchos %s" % cell, float(offsets.get(cell, -1.0)), float(SPIKES[cell][1]), 0.001)
	var checkpoints: Array[Dictionary] = Level5Data.maze_2_checkpoints()
	_check("CP3 en la casilla de entrada",
		checkpoints.size() == 1 and checkpoints[0].name == "CP3" and checkpoints[0].cell == ENTRY_CELL)


## La S y cada cruce del recorrido andando, con la dirección del siguiente
## paso. El atajo de W3 no lleva flecha.
func _test_guide_data() -> void:
	var walk: Array[Vector2i] = Level5Data.route(_rows, false)
	var expected: Dictionary = {}
	for i: int in walk.size() - 1:
		var cell: Vector2i = walk[i]
		if cell != START and Level5Data.degree(_rows, cell, true, false) < 3:
			continue
		expected["%s|1|%s" % [cell, Level3Data.step_direction(cell, walk[i + 1])]] = true
	var actual: Dictionary = {}
	for data: Dictionary in Level5Data.maze_2_guides():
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
	_check("Test: Player en la Entry (CP3) sin deriva tras 30 pasos",
		player != null and Vector2(player.global_position.x - ENTRY.x, player.global_position.z - ENTRY.z).length() < 0.01)
	_check("Test: Player en el suelo", player != null and player.is_on_floor() and absf(player.global_position.y) < 0.05)
	_check("Test: sin farol", player != null and player.get_node_or_null("Lantern") == null)
	_check("Test: nivel registrado", GameManager.current_level_path == TEST_SCENE)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint)
	_check("Test: KillZone de prueba", scene.get_node_or_null("KillZone") != null)
	var env: Environment = (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
	_check("Test: ambiente del eclipse",
		env.background_mode == Environment.BG_SKY and is_equal_approx(env.fog_density, 0.008)
		and is_equal_approx(env.ambient_light_energy, 0.25) and env.fog_light_color.b > env.fog_light_color.g)
	var sun := scene.get_node("Sun") as DirectionalLight3D
	_check("Test: sol frío y tenue con sombras", sun.shadow_enabled and is_equal_approx(sun.light_energy, 0.35))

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
	_check_int("Sección: Laberinto 2", section.maze_index, 1)
	_check("Sin KillZone local", section.get_node_or_null("KillZone") == null)
	_check("Mapa aplicado", section.maze_text == Level5Data.MAZE_2_MAP)
	_check_vector("Entry en la casilla de entrada", (section.get_node("Entry") as Node3D).position, ENTRY)
	_check_vector("Exit", (section.get_node("Exit") as Node3D).position, EXIT)
	var generated: Node3D = section.get_node("Maze/Generated") as Node3D
	_check_vector("SpawnPoint en la S", (generated.get_node("SpawnPoint") as Node3D).global_position, Vector3(0, 0.1, 0))
	_check_vector("ExitPoint = Exit", (generated.get_node("ExitPoint") as Node3D).global_position, EXIT)
	_check("Faro sobre la E", generated.get_node_or_null("Beacon") != null)

	_check_geometry(generated)
	_check_low_wall(section)
	_check_spikes(section)
	_check_checkpoint(section)
	_check_features(section)
	_check_floor()

	section.rebuild()
	section.rebuild()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check_int("Idempotente: muros bajos", section.get_low_walls().size(), 1)
	_check_int("Idempotente: pinchos", section.get_spike_traps().size(), 2)
	_check_int("Idempotente: checkpoints", section.get_checkpoints().size(), 1)
	_check_int("Idempotente: remates", section.get_trims().size(), _wall_runs() + 1)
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
	await _test_cp3(section, player)

	_release_all()
	player.queue_free()
	section.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame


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
	_check("Muro de obsidiana",
		_material_path((any_wall.get_node("Mesh") as MeshInstance3D).material_override).ends_with("mat_obsidian.tres"))
	var floor_body: StaticBody3D = generated.get_node("Floor") as StaticBody3D
	var floor_box: BoxShape3D = (floor_body.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	_check_vector("Suelo 45 × 0,5 × 33", floor_box.size, Vector3(45, 0.5, 33))
	_check("Suelo oscuro",
		_material_path((floor_body.get_node("Mesh") as MeshInstance3D).material_override).ends_with("mat_floor_dark.tres"))
	var hit: Dictionary = _ray(ENTRY + Vector3(-1.4, 1.0, 0), ENTRY + Vector3(-1.4, -1.0, 0))
	_check("La casilla de entrada tiene suelo hasta el borde oeste",
		not hit.is_empty() and absf(hit.position.y) < 0.01)
	var west: Dictionary = _ray(ENTRY + Vector3(1.0, 1.0, 0), ENTRY + Vector3(-3.0, 1.0, 0))
	_check("El borde oeste de la entrada está abierto (sin muro)", west.is_empty())


func _check_low_wall(section: Level5Maze) -> void:
	var low_walls: Array[StaticBody3D] = section.get_low_walls()
	_check_int("Muro bajo generado", low_walls.size(), 1)
	_check_int("Remates generados", section.get_trims().size(), _wall_runs() + 1)
	for body: StaticBody3D in low_walls:
		var cell: Vector2i = body.get_meta("cell")
		var expected: Vector3 = LOW_WALLS.get(cell, Vector3.INF)
		_check_vector("W3 en su casilla", body.position, expected + Vector3(0, 0.4, 0))
		var box := (body.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
		_check_vector("W3 de 3 × 0,8 × 3", box.size, Vector3(3, 0.8, 3))
		_check("W3 de obsidiana",
			_material_path((body.get_node("Mesh") as MeshInstance3D).material_override).ends_with("mat_obsidian.tres"))
		var at: Vector3 = section.to_global(expected)
		var hit: Dictionary = _ray(at + Vector3(0, 3, 0), at + Vector3(0, -1, 0))
		_check_float("W3: cara superior a 0,8 m", hit.position.y if not hit.is_empty() else -1.0, 0.8, 0.01)
	var low_trim := section.get_node_or_null("Features/Trim/LowTrim_4_7") as MeshInstance3D
	_check("W3 con remate dorado", low_trim != null and absf(low_trim.position.y - 0.86) < 0.001)


func _check_spikes(section: Level5Maze) -> void:
	var traps: Array[SpikeTrap] = section.get_spike_traps()
	_check_int("Trampas de pinchos generadas", traps.size(), 2)
	for trap: SpikeTrap in traps:
		var cell: Vector2i = trap.get_meta("cell")
		var data: Array = SPIKES.get(cell, [Vector3.INF, -1.0])
		_check_vector("Pinchos %s en su casilla, a ras de suelo" % cell, trap.position, data[0] as Vector3)
		_check_float("Pinchos %s desfase" % cell, trap.time_offset, float(data[1]), 0.001)
		_check("Pinchos %s con el ritmo del Nivel 5 (1,0 abajo + 0,3 de aviso + 0,7 arriba = 2,0 s)" % cell,
			is_equal_approx(trap.down_time, 1.0) and is_equal_approx(trap.warning_time, 0.3)
			and is_equal_approx(trap.up_time, 0.7) and is_equal_approx(trap.get_cycle_duration(), 2.0))
		_check("Pinchos %s en el grupo de peligros" % cell, trap.is_in_group(Hazard.GROUP_NAME))
		var at: Vector3 = section.to_global(data[0] as Vector3)
		var hit: Dictionary = _ray(at + Vector3(0, 2, 0), at + Vector3(0, -1, 0))
		_check("Pinchos %s sin colisión sólida: se pisa el suelo" % cell,
			not hit.is_empty() and absf(hit.position.y) < 0.01)
	if traps.size() == 2:
		var x1: SpikeTrap = _trap_at(traps, Vector2i(5, 5))
		var x2: SpikeTrap = _trap_at(traps, Vector2i(11, 3))
		_check_float("Relojes: X2 va 1,0 s (medio ciclo) por delante de X1", x2.get_time() - x1.get_time(), 1.0, 0.001)
		var both_up: int = 0
		for i: int in 300:
			var elapsed: float = i * 0.01
			if x1.is_dangerous_at(elapsed + x1.time_offset) and x2.is_dangerous_at(elapsed + x2.time_offset):
				both_up += 1
		_check_int("Los dos pinchos nunca están arriba a la vez (centésimas del ciclo)", both_up, 0)


func _trap_at(traps: Array[SpikeTrap], cell: Vector2i) -> SpikeTrap:
	for trap: SpikeTrap in traps:
		if trap.get_meta("cell") == cell:
			return trap
	return null


func _check_checkpoint(section: Level5Maze) -> void:
	var checkpoints: Array[Checkpoint] = section.get_checkpoints()
	_check_int("Un checkpoint en el laberinto", checkpoints.size(), 1)
	if checkpoints.is_empty():
		return
	var cp3: Checkpoint = checkpoints[0]
	_check("CP3: es el checkpoint del Nivel 2 en adelante", cp3 is Level2Checkpoint and cp3.name == "CP3")
	_check_vector("CP3 en la casilla de entrada", cp3.position, Vector3(-3, 0, 0))


func _check_features(section: Level5Maze) -> void:
	_check_int("Sin palancas", section.get_levers().size(), 0)
	_check_int("Sin rastrillos", section.get_gates().size(), 0)
	_check("Sección desbloqueada (no hay palanca)", section.is_unlocked())
	var phase_1: Node3D = section.get_node("Features/Guides/Phase1") as Node3D
	_check_int("Guías de fase 1", phase_1.get_child_count(), 4)
	_check_int("Sin guías de fase 2", (section.get_node("Features/Guides/Phase2") as Node3D).get_child_count(), 0)
	_check("Guías visibles", phase_1.visible)
	for guide: Node in phase_1.get_children():
		var node := guide as Node3D
		var cell: Vector2i = node.get_meta("cell")
		var direction: String = node.get_meta("direction")
		_check_vector("Guía %s %s en su celda" % [cell, direction], node.position, section.cell_to_local(cell))
		var arrow: Node3D = node.get_node("Arrow") as Node3D
		_check_float("Guía %s %s girada" % [cell, direction], arrow.rotation.y, Level2Data.direction_yaw(direction), 0.001)
		_check("Guía %s %s de cristal" % [cell, direction],
			_material_path((arrow.get_node("ArmA") as MeshInstance3D).material_override).ends_with("mat_crystal.tres"))


func _check_floor() -> void:
	var misses: int = 0
	for cell: Vector2i in Level5Data.walkable_cells(_rows, true, false):
		var at: Vector3 = Level2Data.cell_to_local(cell, START)
		var hit: Dictionary = _ray(at + Vector3(0, 0.6, 0), at + Vector3(0, -1.0, 0))
		if hit.is_empty() or absf(hit.position.y) > 0.01:
			misses += 1
	_check_int("Suelo a Y = 0 en todas las celdas libres (pinchos incluidos)", misses, 0)


## Cápsula a ras de suelo: el recorrido está libre (los pinchos no son
## sólidos) y el muro de (8,9) corta el paso tras W3.
func _check_sweeps(section: Level5Maze) -> void:
	await get_tree().physics_frame
	_check("Barrido: de (7,9) a (8,9) choca con el muro que cierra el atajo",
		_capsule_blocked(section.cell_to_local(SHORTCUT_WALL + Vector2i.LEFT), section.cell_to_local(SHORTCUT_WALL)))
	for jump_walls: bool in [false]:
		var path: Array[Vector2i] = _full_route(jump_walls)
		var into_wall: int = 0
		var elsewhere: int = 0
		for i: int in path.size() - 1:
			var blocked: bool = _capsule_blocked(section.cell_to_local(path[i]), section.cell_to_local(path[i + 1]))
			if blocked and LOW_WALLS.has(path[i + 1]):
				into_wall += 1
			elif blocked and not LOW_WALLS.has(path[i]):
				elsewhere += 1
		var label: String = "corto" if jump_walls else "andando"
		_check_int("Barrido %s: choques con W3" % label, into_wall, 1 if jump_walls else 0)
		_check_int("Barrido %s: ningún otro choque (desde la entrada)" % label, elsewhere, 0)


## Recorrido desde la casilla de entrada (CP3) hasta la E.
func _full_route(jump_walls: bool) -> Array[Vector2i]:
	var path: Array[Vector2i] = [ENTRY_CELL]
	path.append_array(Level5Data.route(_rows, jump_walls))
	return path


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
# Con un Player real (sección suelta)
# ---------------------------------------------------------------------------

## Pegado a W3 y parado: salta y sube encima.
func _test_standing_climb(section: Level5Maze, player: Player) -> void:
	var face_x: float = section.cell_to_local(Vector2i(4, 7)).x - 1.5
	await _place(player, section.to_global(Vector3(face_x - 0.45, 0.1, 18.0)))
	_check("Parado: de pie junto a W3", player.is_on_floor())
	_press_world(player, Vector3.RIGHT)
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
	_check("Parado: sube a W3 (0,8 m) de un salto", on_top, str(player.global_position))


func _test_each_low_wall(section: Level5Maze, player: Player) -> void:
	for cell: Vector2i in LOW_WALLS:
		for side: int in 2:
			var from: Vector2i = cell + (Vector2i.LEFT if side == 0 else Vector2i.RIGHT)
			var to: Vector2i = cell + (Vector2i.RIGHT if side == 0 else Vector2i.LEFT)
			await _place(player, section.to_global(section.cell_to_local(from)) + Vector3(0, 0.1, 0))
			var top_y: Array[float] = [-INF]
			var ok: bool = await _move_straight(section, player, to, true, 6.0, top_y)
			var at: Vector3 = section.to_global(section.cell_to_local(to))
			_check("Atajo W3 de %s a %s: pasa por encima y baja al otro lado" % [from, to],
				ok and absf(top_y[0] - 0.8) < 0.05 and absf(player.global_position.y) < 0.05
				and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 0.8,
				"cima %.2f, final %s" % [top_y[0], player.global_position])


## Al pisar la casilla de entrada, CP3 se activa y pasa a ser el checkpoint
## (en el nivel, el anterior era CP2, en el Bastión).
func _test_cp3(section: Level5Maze, player: Player) -> void:
	var cp3: Checkpoint = section.get_checkpoints()[0]
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, Vector3(100, 50, 100)))
	await _place(player, section.to_global(section.cell_to_local(START)) + Vector3(0, 0.1, 0))
	_check("CP3: aún no activado", not bool(cp3.get("_active")))
	var top_y: Array[float] = [-INF]
	await _move_straight(section, player, ENTRY_CELL, false, 3.0, top_y)
	_check("CP3: se activa al llegar a la entrada", bool(cp3.get("_active")))
	_check("CP3: pasa a ser el checkpoint",
		GameManager.checkpoint_transform.origin.distance_to(cp3.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))


# ---------------------------------------------------------------------------
# Con un Player real (escena de prueba)
# ---------------------------------------------------------------------------

func _test_with_player() -> void:
	var scene: Node3D = (load(TEST_SCENE) as PackedScene).instantiate() as Node3D
	add_child(scene)
	for i: int in 30:
		await get_tree().physics_frame
	var player: Player = scene.get_node("Player") as Player
	var section: Level5Maze = scene.get_node("Maze2") as Level5Maze
	var cp3: Checkpoint = section.get_checkpoints()[0]
	_check("Prueba: CP3 activado al empezar en la entrada", bool(cp3.get("_active")))
	_check("Prueba: el checkpoint está en CP3",
		GameManager.checkpoint_transform.origin.distance_to(cp3.global_position) < 0.6)

	await _test_spike_hit(section, player, cp3)
	await _test_spike_timing(section, player, cp3)
	var walk_time: float = await _test_full_route(section, player, false)
	_check("Recorrido completo cronometrando los pinchos (%.1f s)" % walk_time, walk_time > 0.0)
	await _test_shortcut_closed(section, player)

	_release_all()
	scene.queue_free()
	await get_tree().process_frame


## Parado sobre X1: el golpe llega al subir los pinchos y reaparece en CP3.
func _test_spike_hit(section: Level5Maze, player: Player, cp3: Checkpoint) -> void:
	await _wait_vulnerable()
	var trap: SpikeTrap = _trap_at(section.get_spike_traps(), Vector2i(5, 5))
	var before: int = trap.get_hit_count()
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	await _place(player, section.to_global(section.cell_to_local(Vector2i(5, 5))) + Vector3(0, 0.1, 0))
	for frame: int in int(4.5 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if finished[0]:
			break
	GameManager.respawn_finished.disconnect(on_finished)
	_check_int("Pincho X1: golpea una vez al jugador parado", trap.get_hit_count() - before, 1)
	_check("Pincho X1: reaparece en CP3, no en el Bastión",
		finished[0] and player.global_position.distance_to(cp3.global_position) < 0.3, str(player.global_position))
	await _wait_seconds(0.3)
	_check("Pincho X1: queda de pie", player.is_on_floor())


## Fracción del ciclo en que se puede cruzar un pincho desde la casilla
## anterior, y cruce en mal momento: el pincho golpea y reaparece en CP3.
func _test_spike_timing(section: Level5Maze, player: Player, cp3: Checkpoint) -> void:
	var trap: SpikeTrap = _trap_at(section.get_spike_traps(), Vector2i(5, 5))
	var safe: int = 0
	for i: int in 300:
		if _spike_crossing_safe(trap, trap.get_cycle_duration() * i / 300.0):
			safe += 1
	_check("Pinchos: se puede cruzar corriendo el %.0f %% del ciclo (obliga a cronometrar)" % (safe / 3.0),
		safe > 300 * 0.2 and safe < 300 * 0.9)

	await _wait_vulnerable()
	await _place(player, section.to_global(section.cell_to_local(Vector2i(4, 5))) + Vector3(0, 0.1, 0))
	var found: bool = false
	for frame: int in int(4.0 * Engine.physics_ticks_per_second):
		var now: float = trap.get_time()
		if not _spike_crossing_safe(trap, now - 0.15) and not _spike_crossing_safe(trap, now) 				and not _spike_crossing_safe(trap, now + 0.15):
			found = true
			break
		await get_tree().physics_frame
	_check("Mal momento: encuentra un instante en que los pinchos subirán al cruzar", found)
	var before: int = trap.get_hit_count()
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	var on_started := func() -> void: _release_all()
	GameManager.respawn_started.connect(on_started)
	GameManager.respawn_finished.connect(on_finished)
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	for frame: int in int(4.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if finished[0]:
			break
		if player.global_position.x > section.to_global(section.cell_to_local(Vector2i(6, 5))).x:
			_release_all()
	GameManager.respawn_started.disconnect(on_started)
	GameManager.respawn_finished.disconnect(on_finished)
	_release_all()
	_check_int("Mal momento: el pincho golpea al cruzar", trap.get_hit_count() - before, 1)
	_check("Mal momento: reaparece en CP3",
		finished[0] and player.global_position.distance_to(cp3.global_position) < 0.3, str(player.global_position))
	await _wait_seconds(0.3)


## Recorre CP3 → E con el bot (andando sin saltar, cronometrando cada pincho,
## o saltando W3) y devuelve el tiempo de juego, o -1 si se atasca.
func _test_full_route(section: Level5Maze, player: Player, jump_walls: bool) -> float:
	var label: String = "Recorrido saltando W3" if jump_walls else "Recorrido andando"
	await _wait_vulnerable()
	await _place(player, section.to_global(ENTRY))
	var route: Array[Vector2i] = _full_route(jump_walls)
	# Esquinas del recorrido; antes de cada pincho, una parada en la casilla
	# anterior para cronometrarlo.
	var stops: Array[Vector2i] = []
	for i: int in range(1, route.size() - 1):
		if SPIKES.has(route[i + 1]):
			stops.append(route[i])
		elif route[i] - route[i - 1] != route[i + 1] - route[i]:
			stops.append(route[i])
	stops.append(route[route.size() - 1])

	var traps: Array[SpikeTrap] = section.get_spike_traps()
	var hits_before: int = 0
	for trap: SpikeTrap in traps:
		hits_before += trap.get_hit_count()
	var respawns: Array[int] = [0]
	var on_respawn := func() -> void: respawns[0] += 1
	GameManager.respawn_started.connect(on_respawn)

	var started: int = Engine.get_physics_frames()
	var waited: float = 0.0
	var top_y: Array[float] = [-INF]
	var ok: bool = true
	for i: int in stops.size():
		var stop: Vector2i = stops[i]
		var index: int = route.find(stop)
		if not await _move_straight(section, player, stop, jump_walls, 12.0, top_y):
			print("  %s: atascado yendo a %s (%s)" % [label, stop, player.global_position])
			ok = false
			break
		# Si la siguiente casilla es un pincho, espera a que se pueda cruzar.
		if index >= 0 and index + 1 < route.size() and SPIKES.has(route[index + 1]):
			var trap: SpikeTrap = _trap_at(traps, route[index + 1])
			var safe: bool = false
			for frame: int in int(4.0 * Engine.physics_ticks_per_second):
				if _spike_crossing_safe(trap):
					safe = true
					break
				await get_tree().physics_frame
				waited += 1.0 / Engine.physics_ticks_per_second
			if not safe:
				ok = false
				break
	var seconds: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	GameManager.respawn_started.disconnect(on_respawn)
	var hits: int = -hits_before
	for trap: SpikeTrap in traps:
		hits += trap.get_hit_count()
	var exit: Vector3 = (section.get_node("Exit") as Node3D).global_position
	_check("%s: llega a la E (%d tramos, %.1f s, %.1f s esperando pinchos)" % [label, stops.size(), seconds, waited],
		ok and Vector2(player.global_position.x - exit.x, player.global_position.z - exit.z).length() < 0.8,
		str(player.global_position))
	_check_int("%s: ningún golpe de los pinchos" % label, hits, 0)
	_check_int("%s: ningún respawn" % label, respawns[0], 0)
	if jump_walls:
		_check("%s: pasa por encima de W3 (cima %.2f m)" % [label, top_y[0]], absf(top_y[0] - 0.8) < 0.05)
		_check("%s: no espera a ningún pincho" % label, waited == 0.0)
	else:
		_check("%s: nunca se sube a W3 (cima %.2f m)" % [label, top_y[0]], top_y[0] < 0.2)
	return seconds if ok else -1.0


## Salta W3 desde (3,7), baja hasta (7,9) e intenta seguir hacia la E: el muro
## de (8,9) le corta el paso.
func _test_shortcut_closed(section: Level5Maze, player: Player) -> void:
	await _wait_vulnerable()
	await _place(player, section.to_global(section.cell_to_local(Vector2i(3, 7))) + Vector3(0, 0.1, 0))
	var top_y: Array[float] = [-INF]
	var reached: bool = await _move_straight(section, player, Vector2i(7, 7), true, 6.0, top_y)
	reached = reached and await _move_straight(section, player, Vector2i(7, 9), false, 4.0, top_y)
	_check("Atajo: salta W3 (cima %.2f m) y llega a (7,9)" % top_y[0], reached and absf(top_y[0] - 0.8) < 0.05,
		str(player.global_position))
	var passed: bool = await _move_straight(section, player, Vector2i(11, 9), false, 3.0, top_y)
	var face_x: float = section.to_global(section.cell_to_local(SHORTCUT_WALL)).x - Level5Data.CELL_SIZE * 0.5
	_check("Atajo cerrado: el muro de (8,9) le corta el paso a la E (se queda en X = %.2f, el muro empieza en %.2f)" % [
		player.global_position.x, face_x], not passed and player.global_position.x < face_x - PLAYER_RADIUS + 0.05)


## Desde parado en la casilla anterior (a 3 m del centro del pincho), simula
## la carrera y comprueba que los pinchos no estarán arriba mientras la
## cápsula pisa la zona de golpe (2,5 m + radio), con margen.
func _spike_crossing_safe(trap: SpikeTrap, start_time: float = NAN) -> bool:
	var dt: float = 1.0 / 60.0
	var distance: float = 0.0
	var v: float = 0.0
	var now: float = trap.get_time() if is_nan(start_time) else start_time
	var reach: float = 1.25 + PLAYER_RADIUS + 0.3
	for step: int in 120:
		var t: float = step * dt
		v = minf(v + ACCELERATION * dt, RUN_SPEED)
		distance += v * dt
		var from_center: float = absf(3.0 - distance)
		if from_center < reach and (trap.is_dangerous_at(now + t) or trap.is_dangerous_at(now + t + 0.1)):
			return false
		if distance > 3.0 + reach:
			return true
	return true


## Avanza en línea recta (eje X o Z) hasta el centro de una casilla, corriendo
## y soltando a tiempo para frenar encima. Con jump_walls salta cuando un muro
## bajo queda a JUMP_LOOKAHEAD por delante.
func _move_straight(section: Level5Maze, player: Player, cell: Vector2i, jump_walls: bool,
		max_seconds: float, top_y: Array[float]) -> bool:
	var target: Vector3 = section.to_global(section.cell_to_local(cell))
	var delta: Vector3 = target - player.global_position
	delta.y = 0.0
	if delta.length() < 0.3:
		return true
	var dir: Vector3 = Vector3(signf(delta.x), 0, 0) if absf(delta.x) > absf(delta.z) else Vector3(0, 0, signf(delta.z))
	_press_world(player, dir)
	Input.action_press("run")
	var ok: bool = false
	var jump_held: bool = false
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
