extends Node3D
## Verificación de la Fase 3: Laberinto 1 del Nivel 2.
## Comprueba el mapa, el camino, las guías, las colisiones y la escena de prueba.

const SECTION_PATH: String = "res://levels/level_2/maze_1.tscn"
const TEST_PATH: String = "res://levels/level_2/tests/test_maze_1.tscn"
const CELL: float = 3.0

const MAP_ROWS: Array[String] = [
	"#################",
	"#S      #       #",
	"# ##### # ### # #",
	"# #     # #   # #",
	"# # ##### # #####",
	"# #       # #####",
	"### ### # # #####",
	"### ### # #     #",
	"### ### # ### # #",
	"#   ### #   # # E",
	"#################",
]

var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_map_data()
	await _test_section()
	await _test_test_scene()

	print("RESULTADO FASE 3: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _test_map_data() -> void:
	var analysis: Dictionary = _analyze_map()
	_check_int("Mapa: columnas", analysis["width"], 17)
	_check_int("Mapa: filas", analysis["height"], 11)
	_check_int("Mapa: celdas libres", analysis["free"], 70)
	_check_int("Mapa: bucles", analysis["loops"], 0)
	_check_int("Mapa: celdas del camino", analysis["path_cells"], 44)
	_check_int("Mapa: tramos del camino", analysis["steps"], 43)
	_check_int("Mapa: longitud en metros", int(analysis["steps"]) * int(CELL), 129)
	_check_vector("Mapa: S", _cell_local(analysis["start"]), Vector3.ZERO)
	_check_vector("Mapa: E", _cell_local(analysis["goal"]), Vector3(45, 0, 24))

	var junctions: Array[Vector2i] = analysis["junctions"]
	_check_int("Mapa: cruces de grado 3", junctions.size(), 5)
	_check("Mapa: S + 5 cruces = 6 guías", junctions.size() + 1 == 6, Vector3.ZERO)

	var expected_cells: Array[Vector2i] = [
		Vector2i(1, 1), Vector2i(3, 5), Vector2i(7, 5),
		Vector2i(9, 5), Vector2i(13, 1), Vector2i(13, 7),
	]
	for cell: Vector2i in expected_cells:
		var covered: bool = cell == analysis["start"] or junctions.has(cell)
		_check("Bifurcación %s cubierta" % cell, covered, Vector3.ZERO)


func _test_section() -> void:
	var packed: PackedScene = load(SECTION_PATH) as PackedScene
	var section: Level2Maze = packed.instantiate() as Level2Maze
	add_child(section)
	await get_tree().process_frame
	await get_tree().physics_frame

	_check("Sección carga", section != null, Vector3.ZERO)
	if section == null:
		return

	var entry: Node3D = section.get_node_or_null("Entry") as Node3D
	var exit_marker: Node3D = section.get_node_or_null("Exit") as Node3D
	_check("Marcador Entry", entry != null, Vector3.ZERO)
	_check("Marcador Exit", exit_marker != null, Vector3.ZERO)
	if entry != null:
		_check_vector("Entry en la S", entry.position, Vector3(0, 0.1, 0))
	if exit_marker != null:
		_check_vector("Exit en la E", exit_marker.position, Vector3(45, 0.1, 24))
	_check("Sin KillZone local", section.get_node_or_null("KillZone") == null, Vector3.ZERO)

	var generator: MazeGenerator = section.get_node_or_null("Maze") as MazeGenerator
	_check("MazeGenerator", generator != null, Vector3.ZERO)
	if generator != null:
		_check("Mapa aplicado", generator.maze_text == Level2Data.MAZE_1_MAP, Vector3.ZERO)

	var generated: Node3D = section.get_node_or_null("Maze/Generated") as Node3D
	_check("Geometría generada", generated != null, Vector3.ZERO)
	if generated != null:
		_check_generated(section, generated)

	_check_guides(section)
	section.queue_free()
	await get_tree().process_frame


func _check_generated(section: Node3D, generated: Node3D) -> void:
	var spawn: Node3D = generated.get_node_or_null("SpawnPoint") as Node3D
	var exit_point: Node3D = generated.get_node_or_null("ExitPoint") as Node3D
	var beacon: Node3D = generated.get_node_or_null("Beacon") as Node3D
	_check("SpawnPoint", spawn != null, Vector3.ZERO)
	_check("ExitPoint", exit_point != null, Vector3.ZERO)
	_check("Faro", beacon != null, Vector3.ZERO)
	if spawn != null:
		_check_vector("SpawnPoint en la S", spawn.global_position, Vector3(0, 0.1, 0))
	if exit_point != null:
		_check_vector("ExitPoint en la E", exit_point.global_position, Vector3(45, 0.1, 24))
	if beacon != null:
		_check_vector("Faro en la E", beacon.global_position, Vector3(45, 0.1, 24))

	var floor_body: StaticBody3D = generated.get_node_or_null("Floor") as StaticBody3D
	_check("Suelo", floor_body != null, Vector3.ZERO)
	if floor_body != null:
		_check_int("Capa del suelo", floor_body.collision_layer, 1)
		var floor_collision: CollisionShape3D = floor_body.get_node_or_null("Collision") as CollisionShape3D
		var floor_box: BoxShape3D = floor_collision.shape as BoxShape3D if floor_collision != null else null
		_check("Colisión del suelo", floor_box != null, Vector3.ZERO)
		if floor_box != null:
			_check_vector("Suelo 51x33", floor_box.size, Vector3(51, 0.5, 33))

	var walls: Node3D = generated.get_node_or_null("Walls") as Node3D
	_check("Muros", walls != null and walls.get_child_count() > 0, Vector3.ZERO)
	if walls != null and walls.get_child_count() > 0:
		var wall_body: StaticBody3D = walls.get_child(0) as StaticBody3D
		var wall_collision: CollisionShape3D = wall_body.get_node_or_null("Collision") as CollisionShape3D
		var wall_box: BoxShape3D = wall_collision.shape as BoxShape3D if wall_collision != null else null
		_check("Colisión de muro", wall_box != null, Vector3.ZERO)
		if wall_box != null:
			_check_float("Altura de muro", wall_box.size.y, 2.5, 0.001)


func _check_guides(section: Level2Maze) -> void:
	var patches: Node3D = section.get_node_or_null("Guides/FloorPatches") as Node3D
	_check("Parches de suelo", patches != null, Vector3.ZERO)
	if patches != null:
		_check_int("Parches: total", patches.get_child_count(), 70)
		var path_count: int = 0
		var dead_count: int = 0
		var plane_ok: bool = true
		for child: Node in patches.get_children():
			var patch: MeshInstance3D = child as MeshInstance3D
			if patch == null:
				continue
			if not (patch.mesh is PlaneMesh):
				plane_ok = false
			var material_path: String = _material_path(patch.material_override)
			if material_path.ends_with("mat_floor_path.tres"):
				path_count += 1
			elif material_path.ends_with("mat_floor_dark.tres"):
				dead_count += 1
		_check_int("Parches: camino claro", path_count, 44)
		_check_int("Parches: callejones oscuros", dead_count, 26)
		_check("Parches: quads", plane_ok, Vector3.ZERO)
		var start_patch: Node3D = patches.get_node_or_null("Patch_1_1") as Node3D
		_check("Parche en la S", start_patch != null, Vector3.ZERO)
		if start_patch != null:
			_check_vector("Parche de la S", start_patch.position, Vector3(0, 0.02, 0))

	var arrows: Node3D = section.get_node_or_null("Guides/Arrows") as Node3D
	var torches: Node3D = section.get_node_or_null("Guides/Torches") as Node3D
	_check("Flechas", arrows != null, Vector3.ZERO)
	_check("Antorchas", torches != null, Vector3.ZERO)
	if arrows == null or torches == null:
		return

	_check_int("Flechas: total", arrows.get_child_count(), 6)
	_check_int("Antorchas: total", torches.get_child_count(), 6)

	var expected: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "yaw": 0.0, "torch": Vector3(0.9, 1.35, -1.44)},
		{"cell": Vector2i(3, 5), "yaw": 0.0, "torch": Vector3(2.4, 1.35, -1.44)},
		{"cell": Vector2i(7, 5), "yaw": 0.0, "torch": Vector3(2.4, 1.35, -1.44)},
		{"cell": Vector2i(9, 5), "yaw": PI / 2.0, "torch": Vector3(1.44, 1.35, -2.4)},
		{"cell": Vector2i(13, 1), "yaw": -PI / 2.0, "torch": Vector3(-1.44, 1.35, 2.4)},
		{"cell": Vector2i(13, 7), "yaw": 0.0, "torch": Vector3(2.4, 1.35, -1.44)},
	]

	for data: Dictionary in expected:
		var cell: Vector2i = data["cell"]
		var base: Vector3 = _cell_local(cell)
		var arrow_name: String = "Arrow_%d_%d" % [cell.x, cell.y]
		var arrow: Node3D = arrows.get_node_or_null(arrow_name) as Node3D
		_check("Flecha %s" % arrow_name, arrow != null, Vector3.ZERO)
		if arrow != null:
			_check_vector("Flecha %s posición" % arrow_name, arrow.position, base + Vector3(0, 0.02, 0))
			_check_float("Flecha %s giro" % arrow_name, arrow.rotation.y, float(data["yaw"]), 0.01)

		var torch_name: String = "Torch_%d_%d" % [cell.x, cell.y]
		var torch: Node3D = torches.get_node_or_null(torch_name) as Node3D
		_check("Antorcha %s" % torch_name, torch != null, Vector3.ZERO)
		if torch != null:
			var torch_offset: Vector3 = data["torch"]
			_check_vector("Antorcha %s posición" % torch_name, torch.position, base + torch_offset)
			var light: OmniLight3D = torch.get_node_or_null("Light") as OmniLight3D
			_check("Antorcha %s encendida" % torch_name, light != null and light.light_energy > 0.0, Vector3.ZERO)


func _test_test_scene() -> void:
	var packed: PackedScene = load(TEST_PATH) as PackedScene
	var scene: Node3D = packed.instantiate() as Node3D
	add_child(scene)

	var player: Player = scene.get_node_or_null("Player") as Player
	_check("Test: Player", player != null, Vector3.ZERO)
	if player != null:
		_check_vector("Test: Player en la S", player.position, Vector3(0, 0.1, 0))
		_check_float("Test: Player mira al este", player.rotation.y, -PI / 2.0, 0.01)
	_check("Test: nivel registrado", GameManager.current_level_path == TEST_PATH, Vector3.ZERO)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint, Vector3.ZERO)
	_check("Test: KillZone de prueba", scene.get_node_or_null("KillZone") != null, Vector3.ZERO)

	await get_tree().process_frame
	scene.queue_free()
	await get_tree().process_frame


func _analyze_map() -> Dictionary:
	var height: int = MAP_ROWS.size()
	var width: int = MAP_ROWS[0].length()
	var start: Vector2i = Vector2i(-1, -1)
	var goal: Vector2i = Vector2i(-1, -1)
	var free_cells: Array[Vector2i] = []

	for z: int in height:
		var row: String = MAP_ROWS[z]
		for x: int in row.length():
			var symbol: String = row[x]
			if symbol == "S":
				start = Vector2i(x, z)
			elif symbol == "E":
				goal = Vector2i(x, z)
			if symbol != "#":
				free_cells.append(Vector2i(x, z))

	var previous: Dictionary = {start: start}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if cell == goal:
			break
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = cell + offset
			if _is_open(next) and not previous.has(next):
				previous[next] = cell
				queue.append(next)

	var path: Array[Vector2i] = []
	if previous.has(goal):
		var current: Vector2i = goal
		while current != start:
			path.append(current)
			current = previous[current]
		path.append(start)
		path.reverse()

	var edges: int = 0
	for cell: Vector2i in free_cells:
		if _is_open(cell + Vector2i.RIGHT):
			edges += 1
		if _is_open(cell + Vector2i.DOWN):
			edges += 1

	var junctions: Array[Vector2i] = []
	for cell: Vector2i in free_cells:
		var degree: int = 0
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			if _is_open(cell + offset):
				degree += 1
		if degree >= 3:
			junctions.append(cell)

	return {
		"width": width,
		"height": height,
		"start": start,
		"goal": goal,
		"free": free_cells.size(),
		"path_cells": path.size(),
		"steps": maxi(path.size() - 1, 0),
		"loops": edges - (free_cells.size() - 1),
		"junctions": junctions,
	}


func _is_open(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= MAP_ROWS.size():
		return false
	var row: String = MAP_ROWS[cell.y]
	if cell.x < 0 or cell.x >= row.length():
		return false
	return row[cell.x] != "#"


func _cell_local(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - 1) * CELL, 0.0, (cell.y - 1) * CELL)


func _material_path(material: Material) -> String:
	return material.resource_path if material != null else ""


func _check(label: String, condition: bool, position: Vector3) -> void:
	if not condition:
		_failures += 1
	print("%s: %s%s" % [
		label,
		"OK" if condition else "FALLO",
		"" if condition else " (pos=%s)" % position
	])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected, Vector3.ZERO)


func _check_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f, esperado %.3f)" % [label, actual, expected], absf(actual - expected) <= tolerance, Vector3.ZERO)


func _check_vector(label: String, actual: Vector3, expected: Vector3) -> void:
	_check("%s (%s)" % [label, actual], actual.distance_to(expected) <= 0.01, actual)
