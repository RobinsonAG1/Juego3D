@tool
class_name Level5Maze
extends MazeFeatures
## Laberintos del Nivel 5. Carga el mapa y las guías desde Level5Data según
## "maze_index", delega la construcción en MazeFeatures (palanca, rastrillo,
## muros bajos y guías por fases) y añade el remate dorado de la ciudadela:
## una losa fina sobre cada tramo de muro y sobre cada muro bajo.
##
## El remate es solo visual (sin colisión) y vive en "Features/Trim", así que
## se regenera con el resto de piezas. Los checkpoints propios del laberinto
## (CP3 en la entrada del Laberinto 2) viven en "Features/Checkpoints".

const TRIM_ROOT: String = "Trim"
const CHECKPOINTS_ROOT: String = "Checkpoints"

## 0 = Laberinto 1 «La Cripta Sellada», 1 = Laberinto 2 «El Patio de los Pinchos».
@export_enum("Laberinto 1", "Laberinto 2") var maze_index: int = 0
@export var checkpoint_scene: PackedScene = preload("res://prefabs/world/checkpoint_l2.tscn")

@export_group("Remate")
@export var trim_material: Material = preload("res://assets/materials/mat_gold_trim.tres")
@export var trim_height: float = Level5Data.TRIM_HEIGHT
## Lo que sobresale el remate por cada lado del muro.
@export var trim_overhang: float = Level5Data.TRIM_OVERHANG


func rebuild() -> void:
	_load_data()
	super.rebuild()
	_build_trim()
	_build_checkpoints()


## Checkpoints del laberinto, en el orden de sus datos.
func get_checkpoints() -> Array[Checkpoint]:
	var result: Array[Checkpoint] = []
	var parent: Node = get_node_or_null(FEATURES_ROOT + "/" + CHECKPOINTS_ROOT)
	if parent != null:
		for child: Node in parent.get_children():
			if child is Checkpoint:
				result.append(child as Checkpoint)
	return result


## Losas del remate (muros altos y bajos).
func get_trims() -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	var parent: Node = get_node_or_null(FEATURES_ROOT + "/" + TRIM_ROOT)
	if parent != null:
		for child: Node in parent.get_children():
			if child is MeshInstance3D:
				result.append(child as MeshInstance3D)
	return result


func _load_data() -> void:
	cell_size = Level5Data.CELL_SIZE
	wall_height = Level5Data.WALL_HEIGHT
	floor_thickness = Level5Data.FLOOR_THICKNESS
	low_wall_height = Level5Data.LOW_WALL_HEIGHT
	match maze_index:
		1:
			maze_text = Level5Data.MAZE_2_MAP
			guides = Level5Data.maze_2_guides()
			spike_offsets = Level5Data.maze_2_spike_offsets()
			spike_timing = Level5Data.maze_2_spike_timing()
		_:
			maze_text = Level5Data.MAZE_1_MAP
			guides = Level5Data.maze_1_guides()
			spike_offsets = {}
			spike_timing = {}


func _checkpoint_data() -> Array[Dictionary]:
	if maze_index == 1:
		return Level5Data.maze_2_checkpoints()
	var none: Array[Dictionary] = []
	return none


func _build_checkpoints() -> void:
	var features: Node = get_node_or_null(FEATURES_ROOT)
	var table: Array[Dictionary] = _checkpoint_data()
	if features == null or table.is_empty() or checkpoint_scene == null:
		return
	var root := _add_group(features, CHECKPOINTS_ROOT)
	for data: Dictionary in table:
		var checkpoint := checkpoint_scene.instantiate() as Node3D
		checkpoint.name = String(data.get("name", "Checkpoint"))
		checkpoint.position = cell_to_local(data.get("cell", Vector2i.ZERO) as Vector2i)
		checkpoint.rotation.y = deg_to_rad(float(data.get("yaw_degrees", 0.0)))
		root.add_child(checkpoint)
		_set_owner(checkpoint)


func _build_trim() -> void:
	var features: Node = get_node_or_null(FEATURES_ROOT)
	if features == null or trim_material == null:
		return
	var root := _add_group(features, TRIM_ROOT)
	var rows: PackedStringArray = get_rows()

	# Un remate por cada tramo horizontal de muro, como los genera MazeGenerator.
	for z: int in rows.size():
		var row: String = rows[z]
		var x: int = 0
		while x < row.length():
			if row[x] != "#":
				x += 1
				continue
			var start_x: int = x
			while x < row.length() and row[x] == "#":
				x += 1
			_add_trim(root, "Trim_%d_%d" % [start_x, z], Vector2i(start_x, z), x - start_x, wall_height)

	for cell: Vector2i in Level3Data.find_all(rows, LOW_WALL_SYMBOL):
		_add_trim(root, "LowTrim_%d_%d" % [cell.x, cell.y], cell, 1, low_wall_height)


func _add_trim(parent: Node3D, node_name: String, first: Vector2i, length: int, top: float) -> void:
	var last := Vector2i(first.x + length - 1, first.y)
	var center: Vector3 = (cell_to_local(first) + cell_to_local(last)) * 0.5
	center.y = top + trim_height * 0.5
	var mesh := BoxMesh.new()
	mesh.size = Vector3(length * cell_size + trim_overhang * 2.0, trim_height, cell_size + trim_overhang * 2.0)
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = trim_material
	instance.position = center
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	_set_owner(instance)
