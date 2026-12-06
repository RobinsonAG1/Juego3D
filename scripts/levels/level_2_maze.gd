@tool
class_name Level2Maze
extends Node3D
## Construye el Laberinto 1 del Nivel 2 a partir de Level2Data.
##
## El nodo hijo "Maze" debe tener un MazeGenerator. Al iniciar, este script le
## pasa el mapa y las medidas desde level_2_data.gd, lo reconstruye y coloca las
## guías: flechas en las bifurcaciones, antorchas junto a la salida correcta y
## parches de suelo (camino claro, callejones oscuros).
##
## En el editor, activa "Regenerate" en el Inspector para ver el resultado.
## Las guías no tienen colisión.

const GUIDE_ROOT: String = "Guides"
const ARROW_SCENE: PackedScene = preload("res://prefabs/world/floor_arrow.tscn")
const TORCH_SCENE: PackedScene = preload("res://prefabs/world/torch.tscn")
const BEACON_SCENE: PackedScene = preload("res://prefabs/world/beacon.tscn")
const PATH_MATERIAL: Material = preload("res://assets/materials/mat_floor_path.tres")
const DEAD_END_MATERIAL: Material = preload("res://assets/materials/mat_floor_dark.tres")
const WALL_MATERIAL: Material = preload("res://assets/materials/mat_sandstone_wall.tres")
const FLOOR_MATERIAL: Material = preload("res://assets/materials/mat_sandstone.tres")

const PATCH_Y: float = 0.02
const ARROW_Y: float = 0.02
const PATCH_MARGIN: float = 0.08

## Mapa ASCII. Por defecto usa el del Laberinto 1.
@export_multiline var maze_text: String = Level2Data.MAZE_1_MAP

## Guías de las bifurcaciones. Si se deja vacío, usa Level2Data.maze_1_junctions().
@export var junctions: Array[Dictionary] = []

## Contraste del suelo: camino claro y callejones oscuros. El Laberinto 1 lo
## activa; el Laberinto 2 no lo necesita y lo desactiva.
@export var paint_floor_patches: bool = true

@export var regenerate: bool = false:
	set(value):
		regenerate = false
		if value and is_inside_tree():
			rebuild()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	rebuild()


## Reconstruye el laberinto y todas sus guías. Es idempotente.
func rebuild() -> void:
	var generator: MazeGenerator = get_node_or_null("Maze") as MazeGenerator
	if generator == null:
		push_error("Level2Maze: falta el nodo hijo 'Maze' con MazeGenerator.")
		return

	generator.maze_text = maze_text
	generator.cell_size = Level2Data.CELL_SIZE
	generator.wall_height = Level2Data.WALL_HEIGHT
	generator.floor_thickness = Level2Data.FLOOR_THICKNESS
	generator.start_at_origin = true
	generator.generate_floor = true
	generator.beacon_scene = BEACON_SCENE
	if generator.wall_material == null:
		generator.wall_material = WALL_MATERIAL
	if generator.floor_material == null:
		generator.floor_material = FLOOR_MATERIAL
	generator.build()

	_build_guides()


func _build_guides() -> void:
	_clear_guides()

	var rows: PackedStringArray = Level2Data.parse_map(maze_text)
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	if start.x < 0:
		push_error("Level2Maze: el mapa no contiene 'S'.")
		return

	var path: Array[Vector2i] = Level2Data.solve_map(rows)
	if path.is_empty():
		push_error("Level2Maze: no hay camino de 'S' a 'E'.")
		return

	var on_path: Dictionary = {}
	for cell: Vector2i in path:
		on_path[cell] = true

	var guides := Node3D.new()
	guides.name = GUIDE_ROOT
	add_child(guides)
	_set_owner(guides)

	var patches := Node3D.new()
	patches.name = "FloorPatches"
	guides.add_child(patches)
	_set_owner(patches)

	var arrows := Node3D.new()
	arrows.name = "Arrows"
	guides.add_child(arrows)
	_set_owner(arrows)

	var torches := Node3D.new()
	torches.name = "Torches"
	guides.add_child(torches)
	_set_owner(torches)

	if paint_floor_patches:
		for cell: Vector2i in Level2Data.free_cells(rows):
			_add_floor_patch(patches, cell, start, on_path.has(cell))

	var junction_data: Array[Dictionary] = junctions
	if junction_data.is_empty():
		junction_data = Level2Data.maze_1_junctions()
	for junction: Dictionary in junction_data:
		_add_junction(arrows, torches, junction, start)


func _add_floor_patch(parent: Node3D, cell: Vector2i, start: Vector2i, is_on_path: bool) -> void:
	var side: float = Level2Data.CELL_SIZE - PATCH_MARGIN
	var plane := PlaneMesh.new()
	plane.size = Vector2(side, side)

	var patch := MeshInstance3D.new()
	patch.name = "Patch_%d_%d" % [cell.x, cell.y]
	patch.mesh = plane
	patch.material_override = PATH_MATERIAL if is_on_path else DEAD_END_MATERIAL
	patch.position = Level2Data.cell_to_local(cell, start) + Vector3(0.0, PATCH_Y, 0.0)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)
	_set_owner(patch)


func _add_junction(arrows: Node3D, torches: Node3D, data: Dictionary, start: Vector2i) -> void:
	var cell: Vector2i = data.get("cell", Vector2i(-1, -1))
	if cell.x < 0:
		return

	var base: Vector3 = Level2Data.cell_to_local(cell, start)

	var arrow := ARROW_SCENE.instantiate() as Node3D
	if arrow != null:
		arrow.name = "Arrow_%d_%d" % [cell.x, cell.y]
		arrow.position = base + Vector3(0.0, ARROW_Y, 0.0)
		arrow.rotation.y = Level2Data.direction_yaw(String(data.get("direction", "EAST")))
		arrows.add_child(arrow)
		_set_owner_recursive(arrow)

	var torch := TORCH_SCENE.instantiate() as Node3D
	if torch != null:
		var offset: Vector3 = data.get("torch", Vector3.ZERO)
		torch.name = "Torch_%d_%d" % [cell.x, cell.y]
		torch.position = base + offset
		torches.add_child(torch)
		_set_owner_recursive(torch)


func _clear_guides() -> void:
	var old: Node = get_node_or_null(GUIDE_ROOT)
	if old != null:
		remove_child(old)
		old.queue_free()


func _set_owner(node: Node) -> void:
	if Engine.is_editor_hint() and get_tree() != null and get_tree().edited_scene_root != null:
		node.owner = get_tree().edited_scene_root


func _set_owner_recursive(node: Node) -> void:
	_set_owner(node)
	for child: Node in node.get_children():
		_set_owner_recursive(child)
