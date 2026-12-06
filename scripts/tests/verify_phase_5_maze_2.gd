extends Node3D
## Verificación de la Fase 5: Laberinto 2 del Nivel 2.
## Comprueba el mapa, la ruta, las dos bifurcaciones, las guías y la prueba.

const SECTION_PATH: String = "res://levels/level_2/maze_2.tscn"
const TEST_PATH: String = "res://levels/level_2/tests/test_maze_2.tscn"
const CELL: float = 3.0

var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_test_scene()

	print("RESULTADO FASE 5: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos y mapa
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var rows: PackedStringArray = Level2Data.parse_map(Level2Data.MAZE_2_MAP)
	_check_int("Mapa: filas", rows.size(), 7)
	_check_int("Mapa: columnas", rows[0].length(), 11)
	for z: int in rows.size():
		_check_int("Mapa: ancho fila %d" % z, rows[z].length(), 11)
	_check("Mapa: segunda línea empieza con espacio", rows[1].begins_with(" "), rows[1])

	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	_check_vector_i("Mapa: S", start, Vector2i(1, 1))
	_check_vector_i("Mapa: E", goal, Vector2i(10, 5))

	var free_cells: Array[Vector2i] = Level2Data.free_cells(rows)
	_check_int("Mapa: celdas libres", free_cells.size(), 31)
	_check_int("Mapa: bucles", Level2Data.count_loops(rows), 0)

	var path: Array[Vector2i] = Level2Data.solve_map(rows)
	_check_int("Mapa: celdas del camino", path.size(), 18)
	_check_int("Mapa: tramos del camino", maxi(path.size() - 1, 0), 17)
	_check_int("Mapa: longitud en metros", maxi(path.size() - 1, 0) * int(CELL), 51)

	var e_rel_s: Vector3 = Level2Data.cell_to_local(goal, start)
	var entry: Vector2i = Vector2i(0, 1)
	var entry_rel_s: Vector3 = Level2Data.cell_to_local(entry, start)
	_check_vector("Mapa: E relativa a S", e_rel_s, Vector3(27, 0, 12))
	_check_vector("Mapa: entrada relativa a S", entry_rel_s, Vector3(-3, 0, 0))
	_check_int("Mapa: camino desde la entrada", _path_distance(rows, entry, goal), 18)

	var junctions: Array[Dictionary] = Level2Data.maze_2_junctions()
	_check_int("Datos: bifurcaciones", junctions.size(), 2)
	var expected: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "torch": Vector3(0.9, 1.35, -1.44)},
		{"cell": Vector2i(7, 5), "torch": Vector3(2.4, 1.35, 1.44)},
	]
	for i: int in junctions.size():
		var data: Dictionary = junctions[i]
		var cell: Vector2i = data.get("cell", Vector2i(-1, -1))
		_check_vector_i("Datos: bifurcación %d" % (i + 1), cell, expected[i]["cell"])
		_check("Datos: bifurcación %d correcto ESTE" % (i + 1),
			String(data.get("direction", "")) == "EAST", String(data.get("direction", "")))
		_check_vector("Datos: bifurcación %d antorcha" % (i + 1),
			data.get("torch", Vector3.ZERO), expected[i]["torch"])

		var index: int = path.find(cell)
		_check("Datos: bifurcación %d está en el camino" % (i + 1), index >= 0)
		if index >= 0 and index + 1 < path.size():
			_check_vector_i("Datos: bifurcación %d sigue al ESTE" % (i + 1),
				path[index + 1], cell + Vector2i.RIGHT)

	_check_int("Mapa: callejón SUR de la S", _dead_end_steps(rows, Vector2i(1, 1), Vector2i(1, 2)), 4)
	_check_int("Mapa: callejón NORTE de (7,5)", _dead_end_steps(rows, Vector2i(7, 5), Vector2i(7, 4)), 8)


# ---------------------------------------------------------------------------
# Sección jugable
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var packed: PackedScene = load(SECTION_PATH) as PackedScene
	var section: Level2Maze2 = packed.instantiate() as Level2Maze2
	add_child(section)
	await get_tree().process_frame
	await get_tree().physics_frame

	_check("Sección: carga", section != null)
	if section == null:
		return

	_check("Sección: mapa de datos", section.maze_text == Level2Data.MAZE_2_MAP)
	_check("Sección: sin contraste de suelo", not section.paint_floor_patches)
	_check_int("Sección: bifurcaciones", section.junctions.size(), 2)

	var entry := section.get_node_or_null("Entry") as Node3D
	var exit_marker := section.get_node_or_null("Exit") as Node3D
	_check("Sección: Entry", entry != null)
	_check("Sección: Exit", exit_marker != null)
	if entry != null:
		_check_vector("Sección: Entry posición", entry.position, Vector3(-3, 0.1, 0))
	if exit_marker != null:
		_check_vector("Sección: Exit posición", exit_marker.position, Vector3(27, 0.1, 12))
	_check("Sección: sin KillZone local", section.get_node_or_null("KillZone") == null)

	var generator := section.get_node_or_null("Maze") as MazeGenerator
	_check("Sección: MazeGenerator", generator != null)
	if generator != null:
		_check("Sección: mapa aplicado", generator.maze_text == Level2Data.MAZE_2_MAP)

	var generated := section.get_node_or_null("Maze/Generated") as Node3D
	_check("Sección: geometría generada", generated != null)
	if generated != null:
		_check_generated(generated)

	_check_guides(section)

	section.queue_free()
	await get_tree().process_frame


func _check_generated(generated: Node3D) -> void:
	var spawn := generated.get_node_or_null("SpawnPoint") as Node3D
	var exit_point := generated.get_node_or_null("ExitPoint") as Node3D
	var beacon := generated.get_node_or_null("Beacon") as Node3D
	_check("Generado: SpawnPoint", spawn != null)
	_check("Generado: ExitPoint", exit_point != null)
	_check("Generado: faro", beacon != null)
	if spawn != null:
		_check_vector("Generado: SpawnPoint en la S", spawn.global_position, Vector3(0, 0.1, 0))
	if exit_point != null:
		_check_vector("Generado: ExitPoint en la E", exit_point.global_position, Vector3(27, 0.1, 12))
	if beacon != null:
		_check_vector("Generado: faro en la E", beacon.global_position, Vector3(27, 0.1, 12))

	var floor_body := generated.get_node_or_null("Floor") as StaticBody3D
	_check("Generado: suelo", floor_body != null)
	if floor_body != null:
		_check_int("Generado: capa del suelo", floor_body.collision_layer, 1)
		var collision := floor_body.get_node_or_null("Collision") as CollisionShape3D
		var box: BoxShape3D = null
		if collision != null:
			box = collision.shape as BoxShape3D
		_check("Generado: colisión del suelo", box != null)
		if box != null:
			_check_vector("Generado: suelo 33x21", box.size, Vector3(33, 0.5, 21))

	var walls := generated.get_node_or_null("Walls") as Node3D
	_check("Generado: muros", walls != null and walls.get_child_count() > 0)
	if walls != null and walls.get_child_count() > 0:
		var wall_body := walls.get_child(0) as StaticBody3D
		var collision := wall_body.get_node_or_null("Collision") as CollisionShape3D
		var box: BoxShape3D = null
		if collision != null:
			box = collision.shape as BoxShape3D
		_check("Generado: colisión de muro", box != null)
		if box != null:
			_check_float("Generado: altura de muro", box.size.y, 2.5)


func _check_guides(section: Level2Maze2) -> void:
	var patches := section.get_node_or_null("Guides/FloorPatches") as Node3D
	_check("Guías: FloorPatches", patches != null)
	if patches != null:
		_check_int("Guías: sin parches de suelo", patches.get_child_count(), 0)

	var arrows := section.get_node_or_null("Guides/Arrows") as Node3D
	var torches := section.get_node_or_null("Guides/Torches") as Node3D
	_check("Guías: flechas", arrows != null)
	_check("Guías: antorchas", torches != null)
	if arrows == null or torches == null:
		return

	_check_int("Guías: total flechas", arrows.get_child_count(), 2)
	_check_int("Guías: total antorchas", torches.get_child_count(), 2)

	var expected: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "torch": Vector3(0.9, 1.35, -1.44)},
		{"cell": Vector2i(7, 5), "torch": Vector3(2.4, 1.35, 1.44)},
	]
	for data: Dictionary in expected:
		var cell: Vector2i = data["cell"]
		var base: Vector3 = Level2Data.cell_to_local(cell, Vector2i(1, 1))
		var arrow_name: String = "Arrow_%d_%d" % [cell.x, cell.y]
		var arrow := arrows.get_node_or_null(arrow_name) as Node3D
		_check("Guías: %s" % arrow_name, arrow != null)
		if arrow != null:
			_check_vector("Guías: %s posición" % arrow_name, arrow.position,
				base + Vector3(0, 0.02, 0))
			_check_float("Guías: %s giro" % arrow_name, arrow.rotation.y, 0.0, 0.01)

		var torch_name: String = "Torch_%d_%d" % [cell.x, cell.y]
		var torch := torches.get_node_or_null(torch_name) as Node3D
		_check("Guías: %s" % torch_name, torch != null)
		if torch != null:
			var offset: Vector3 = data["torch"]
			_check_vector("Guías: %s posición" % torch_name, torch.position, base + offset)
			var light := torch.get_node_or_null("Light") as OmniLight3D
			_check("Guías: %s encendida" % torch_name, light != null and light.light_energy > 0.0)


# ---------------------------------------------------------------------------
# Escena de prueba
# ---------------------------------------------------------------------------

func _test_test_scene() -> void:
	var packed: PackedScene = load(TEST_PATH) as PackedScene
	var scene := packed.instantiate() as Node3D
	add_child(scene)
	await get_tree().process_frame
	await get_tree().physics_frame

	var player := scene.get_node_or_null("Player") as Player
	_check("Test: Player", player != null)
	if player != null:
		_check_float("Test: Player X", player.position.x, -3.0, 0.01)
		_check_float("Test: Player Z", player.position.z, 0.0, 0.01)
		_check("Test: Player sobre el suelo al inicio",
			player.position.y >= -0.1 and player.position.y <= 0.2, str(player.position))
		_check_float("Test: Player mira al este", player.rotation.y, -PI / 2.0, 0.01)

	_check("Test: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint)
	_check("Test: sección", scene.get_node_or_null("Maze2") is Level2Maze2)

	var kill_zone := scene.get_node_or_null("KillZone") as KillZone
	_check("Test: KillZone", kill_zone != null)
	if kill_zone != null:
		_check_vector("Test: KillZone posición", kill_zone.position, Vector3(12, -8, 6))
		_check_vector("Test: KillZone tamaño", kill_zone.size, Vector3(40, 2, 28))

	for i: int in 20:
		await get_tree().physics_frame

	if player != null:
		_check("Test: Player sigue sobre el suelo", player.global_position.y > -0.2,
			str(player.global_position))
		_check("Test: Player no cae al vacío", player.global_position.y < 0.6,
			str(player.global_position))

	scene.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

## Distancia en pasos entre dos celdas libres, o -1 si no hay ruta.
func _path_distance(rows: PackedStringArray, from_cell: Vector2i, to_cell: Vector2i) -> int:
	var distance: Dictionary = {from_cell: 0}
	var queue: Array[Vector2i] = [from_cell]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if cell == to_cell:
			return int(distance[cell])
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = cell + offset
			if Level2Data.is_free(rows, next) and not distance.has(next):
				distance[next] = int(distance[cell]) + 1
				queue.append(next)
	return -1


## Longitud del callejón que empieza en "first_step", sin volver a la bifurcación.
func _dead_end_steps(rows: PackedStringArray, junction: Vector2i, first_step: Vector2i) -> int:
	var visited: Dictionary = {junction: true}
	var distance: Dictionary = {first_step: 1}
	var queue: Array[Vector2i] = [first_step]
	var head: int = 0
	var longest: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		longest = maxi(longest, int(distance[cell]))
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = cell + offset
			if visited.has(next) or not Level2Data.is_free(rows, next):
				continue
			visited[next] = true
			distance[next] = int(distance[cell]) + 1
			queue.append(next)
	return longest


func _check(label: String, condition: bool, detail: String = "") -> void:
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
	_check("%s (%.3f, esperado %.3f)" % [label, actual, expected],
		absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3,
		tolerance: float = 0.01) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected],
		actual.distance_to(expected) <= tolerance, str(actual))


func _check_vector_i(label: String, actual: Vector2i, expected: Vector2i) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected], actual == expected)
