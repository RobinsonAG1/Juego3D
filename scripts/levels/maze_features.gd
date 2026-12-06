@tool
class_name MazeFeatures
extends Node3D
## Laberinto con elementos interactivos (Nivel 3 en adelante).
##
## El nodo hijo "Maze" debe tener un MazeGenerator. Este script le pasa el mapa
## y las medidas, lo reconstruye y después lee los símbolos especiales:
##   L = palanca    D = rastrillo (se enlaza con todas las palancas del mapa)
##   = = muro bajo (Nivel 4 en adelante): bloque de una casilla y
##       "low_wall_height" de alto que se puede saltar. Para el generador es
##       una celda libre; este script levanta el bloque encima del suelo.
##   X = trampa de pinchos (Nivel 5): SpikeTrap sobre la casilla. Se pisa el
##       suelo del laberinto; "spike_offsets" desfasa el reloj de cada trampa.
##
## Guías en dos fases: las de la fase 1 (cristal cian) llevan a la palanca y se
## apagan al activarla; las de la fase 2 (doradas) se encienden entonces y
## llevan a la salida. Si el mapa no tiene palanca, solo se usa la fase 1.
##
## Todo lo generado cuelga de "Features" y se reconstruye de forma idempotente.
## En el editor, activa "Regenerate" en el Inspector para previsualizarlo.

signal unlocked

const FEATURES_ROOT: String = "Features"
const LEVER_SCENE: PackedScene = preload("res://prefabs/world/lever.tscn")
const GATE_SCENE: PackedScene = preload("res://prefabs/world/gate.tscn")
const ARROW_SCENE: PackedScene = preload("res://prefabs/world/floor_arrow.tscn")
const BEACON_SCENE: PackedScene = preload("res://prefabs/world/beacon.tscn")
const ARROW_Y: float = 0.02
const GUIDE_LIGHT_Y: float = 2.0
const LOW_WALL_SYMBOL: String = "="
const SPIKE_SYMBOL: String = "X"

@export_multiline var maze_text: String = Level3Data.MAZE_1_MAP
## Guías: {"cell": Vector2i, "direction": "EAST"|..., "phase": 1|2}.
@export var guides: Array[Dictionary] = []
## Desfase en segundos del reloj de cada trampa de pinchos (celda → segundos).
@export var spike_offsets: Dictionary = {}
## Tiempos de las trampas de pinchos ("down_time", "warning_time", "up_time").
## Vacío = los de la escena de la trampa.
@export var spike_timing: Dictionary = {}
@export var spike_trap_scene: PackedScene = preload("res://prefabs/world/spike_trap.tscn")

@export_group("Medidas")
@export var cell_size: float = Level3Data.CELL_SIZE
@export var wall_height: float = Level3Data.WALL_HEIGHT
@export var floor_thickness: float = Level3Data.FLOOR_THICKNESS
## Altura de los muros bajos "=". 0,8 m se sube saltando desde parado.
@export var low_wall_height: float = 0.8

@export_group("Materiales")
@export var wall_material: Material = preload("res://assets/materials/mat_rock_dark.tres")
@export var floor_material: Material = preload("res://assets/materials/mat_floor_dark.tres")
@export var phase_1_material: Material = preload("res://assets/materials/mat_crystal.tres")
@export var phase_2_material: Material = preload("res://assets/materials/mat_goal.tres")
## Material de los muros bajos. Si está vacío se usa el de los muros.
@export var low_wall_material: Material

@export_group("Luces de guía")
@export var phase_1_light_color: Color = Color(0.35, 0.85, 1.0)
@export var phase_2_light_color: Color = Color(1.0, 0.85, 0.4)
@export_range(0.0, 8.0, 0.1) var guide_light_energy: float = 0.9
@export_range(0.5, 20.0, 0.1) var guide_light_range: float = 4.5

@export var regenerate: bool = false:
	set(value):
		regenerate = false
		if value and is_inside_tree():
			rebuild()

var _unlocked: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	rebuild()


## Reconstruye el laberinto, la palanca, los rastrillos y las guías.
func rebuild() -> void:
	var generator: MazeGenerator = get_node_or_null("Maze") as MazeGenerator
	if generator == null:
		push_error("MazeFeatures: falta el nodo hijo 'Maze' con MazeGenerator.")
		return

	generator.maze_text = maze_text
	generator.cell_size = cell_size
	generator.wall_height = wall_height
	generator.floor_thickness = floor_thickness
	generator.start_at_origin = true
	generator.generate_floor = true
	generator.beacon_scene = BEACON_SCENE
	generator.wall_material = wall_material
	generator.floor_material = floor_material
	generator.build()

	_unlocked = false
	_build_features()


func get_rows() -> PackedStringArray:
	return Level2Data.parse_map(maze_text)


func get_levers() -> Array[Lever]:
	var result: Array[Lever] = []
	var parent: Node = get_node_or_null(FEATURES_ROOT + "/Levers")
	if parent != null:
		for child: Node in parent.get_children():
			if child is Lever:
				result.append(child as Lever)
	return result


## Trampas de pinchos generadas para los símbolos "X".
func get_spike_traps() -> Array[SpikeTrap]:
	var result: Array[SpikeTrap] = []
	var parent: Node = get_node_or_null(FEATURES_ROOT + "/Spikes")
	if parent != null:
		for child: Node in parent.get_children():
			if child is SpikeTrap:
				result.append(child as SpikeTrap)
	return result


## Bloques de muro bajo generados para los símbolos "=".
func get_low_walls() -> Array[StaticBody3D]:
	var result: Array[StaticBody3D] = []
	var parent: Node = get_node_or_null(FEATURES_ROOT + "/LowWalls")
	if parent != null:
		for child: Node in parent.get_children():
			if child is StaticBody3D:
				result.append(child as StaticBody3D)
	return result


func get_gates() -> Array[Gate]:
	var result: Array[Gate] = []
	var parent: Node = get_node_or_null(FEATURES_ROOT + "/Gates")
	if parent != null:
		for child: Node in parent.get_children():
			if child is Gate:
				result.append(child as Gate)
	return result


## true cuando se ha activado una palanca (o si el mapa no tiene ninguna).
func is_unlocked() -> bool:
	return _unlocked


## Posición local del centro de una celda (S = origen, a ras de suelo).
func cell_to_local(cell: Vector2i) -> Vector3:
	var start: Vector2i = Level2Data.find_cell(get_rows(), "S")
	return Level2Data.cell_to_local(cell, start, cell_size)


func _build_features() -> void:
	var old: Node = get_node_or_null(FEATURES_ROOT)
	if old != null:
		remove_child(old)
		old.queue_free()

	var rows: PackedStringArray = get_rows()
	if Level2Data.find_cell(rows, "S").x < 0:
		push_error("MazeFeatures: el mapa no contiene 'S'.")
		return

	var root := _add_group(self, FEATURES_ROOT)
	var levers_root := _add_group(root, "Levers")
	var gates_root := _add_group(root, "Gates")
	var low_walls_root := _add_group(root, "LowWalls")
	var guides_root := _add_group(root, "Guides")
	var phase_1 := _add_group(guides_root, "Phase1")
	var phase_2 := _add_group(guides_root, "Phase2")

	for cell: Vector2i in Level3Data.find_all(rows, LOW_WALL_SYMBOL):
		_add_low_wall(low_walls_root, cell)

	# El grupo de pinchos solo existe si el mapa los tiene: los laberintos
	# anteriores generan exactamente lo mismo que antes.
	var spike_cells: Array[Vector2i] = Level3Data.find_all(rows, SPIKE_SYMBOL)
	if not spike_cells.is_empty() and spike_trap_scene != null:
		var spikes_root := _add_group(root, "Spikes")
		for cell: Vector2i in spike_cells:
			var trap := spike_trap_scene.instantiate() as SpikeTrap
			trap.name = "Spikes_%d_%d" % [cell.x, cell.y]
			trap.position = cell_to_local(cell)
			for property: String in spike_timing:
				trap.set(property, float(spike_timing[property]))
			trap.time_offset = float(spike_offsets.get(cell, 0.0))
			trap.set_meta("cell", cell)
			spikes_root.add_child(trap)
			_set_owner(trap)

	var gates: Array[Gate] = []
	for cell: Vector2i in Level3Data.find_all(rows, Level3Data.GATE_SYMBOL):
		var gate := GATE_SCENE.instantiate() as Gate
		gate.name = "Gate_%d_%d" % [cell.x, cell.y]
		gate.position = cell_to_local(cell)
		gate.rotation.y = Level3Data.gate_yaw(rows, cell)
		gates_root.add_child(gate)
		_set_owner(gate)
		gates.append(gate)

	var lever_cells: Array[Vector2i] = Level3Data.find_all(rows, Level3Data.LEVER_SYMBOL)
	for cell: Vector2i in lever_cells:
		var lever := LEVER_SCENE.instantiate() as Lever
		lever.name = "Lever_%d_%d" % [cell.x, cell.y]
		lever.position = cell_to_local(cell)
		lever.rotation.y = _open_side_yaw(rows, cell)
		levers_root.add_child(lever)
		_set_owner(lever)
		for gate: Gate in gates:
			lever.link_gate(gate)
		if not Engine.is_editor_hint():
			lever.activated.connect(_on_lever_activated)

	for data: Dictionary in guides:
		var phase: int = int(data.get("phase", 1))
		_add_guide(phase_2 if phase == 2 else phase_1, data, phase)

	_unlocked = lever_cells.is_empty()
	_apply_phase()


## Bloque de seto bajo que ocupa toda la casilla, apoyado en el suelo.
func _add_low_wall(parent: Node3D, cell: Vector2i) -> void:
	var box_size := Vector3(cell_size, low_wall_height, cell_size)
	var body := StaticBody3D.new()
	body.name = "LowWall_%d_%d" % [cell.x, cell.y]
	body.position = cell_to_local(cell) + Vector3(0.0, low_wall_height * 0.5, 0.0)
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("cell", cell)
	parent.add_child(body)
	_set_owner(body)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var box_mesh := BoxMesh.new()
	box_mesh.size = box_size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = low_wall_material if low_wall_material != null else wall_material
	body.add_child(mesh_instance)
	_set_owner(mesh_instance)

	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	var box_shape := BoxShape3D.new()
	box_shape.size = box_size
	collision.shape = box_shape
	body.add_child(collision)
	_set_owner(collision)


func _add_guide(parent: Node3D, data: Dictionary, phase: int) -> void:
	var cell: Vector2i = data.get("cell", Vector2i(-1, -1))
	if cell.x < 0:
		return
	var direction: String = String(data.get("direction", "EAST"))

	var guide := Node3D.new()
	guide.name = "Guide_%d_%d_%s" % [cell.x, cell.y, direction]
	guide.position = cell_to_local(cell)
	guide.set_meta("cell", cell)
	guide.set_meta("direction", direction)
	parent.add_child(guide)
	_set_owner(guide)

	var arrow := ARROW_SCENE.instantiate() as Node3D
	arrow.name = "Arrow"
	arrow.position = Vector3(0.0, ARROW_Y, 0.0)
	arrow.rotation.y = Level2Data.direction_yaw(direction)
	var material: Material = phase_2_material if phase == 2 else phase_1_material
	for child: Node in arrow.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = material
	guide.add_child(arrow)
	_set_owner_recursive(arrow)

	var light := OmniLight3D.new()
	light.name = "Light"
	light.position = Vector3(0.0, GUIDE_LIGHT_Y, 0.0)
	light.light_color = phase_2_light_color if phase == 2 else phase_1_light_color
	light.light_energy = guide_light_energy
	light.omni_range = guide_light_range
	guide.add_child(light)
	_set_owner(light)


## La palanca mira hacia el único lado abierto de su callejón.
func _open_side_yaw(rows: PackedStringArray, cell: Vector2i) -> float:
	for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if Level3Data.is_walkable(rows, cell + offset, true):
			return Level2Data.direction_yaw(Level3Data.step_direction(cell, cell + offset))
	return 0.0


func _on_lever_activated() -> void:
	if _unlocked:
		return
	_unlocked = true
	_apply_phase()
	unlocked.emit()


func _apply_phase() -> void:
	var phase_1: Node3D = get_node_or_null(FEATURES_ROOT + "/Guides/Phase1") as Node3D
	var phase_2: Node3D = get_node_or_null(FEATURES_ROOT + "/Guides/Phase2") as Node3D
	var has_levers: bool = not get_levers().is_empty()
	if phase_1 != null:
		phase_1.visible = not (has_levers and _unlocked)
	if phase_2 != null:
		phase_2.visible = _unlocked and has_levers


func _add_group(parent: Node, node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	parent.add_child(node)
	_set_owner(node)
	return node


func _set_owner(node: Node) -> void:
	if Engine.is_editor_hint() and get_tree() != null and get_tree().edited_scene_root != null:
		node.owner = get_tree().edited_scene_root


func _set_owner_recursive(node: Node) -> void:
	_set_owner(node)
	for child: Node in node.get_children():
		_set_owner_recursive(child)
