@tool
class_name MazeGenerator
extends Node3D
## Genera un laberinto 3D (muros, suelo y marcadores) a partir de un mapa ASCII.
##
## Leyenda del mapa:
##   #  = muro
##   S  = inicio (crea un Marker3D "SpawnPoint")
##   E  = salida (crea un Marker3D "ExitPoint" y, opcionalmente, un faro)
##   cualquier otro carácter (espacio, '.') = pasillo libre
##
## Uso: añade un Node3D a tu escena, asígnale este script, pega el mapa en
## "Maze Text" y pulsa la casilla "Regenerate" en el Inspector para verlo en el editor.

const GENERATED_NAME := "Generated"

@export_multiline var maze_text: String = """###############
#S            #
##### # #######
#     #     # #
# ######### # #
#         # # #
##### ### # # #
#   #   # #   #
# # ### # #####
# #     #     E
###############"""

@export_group("Medidas")
## Tamaño de cada casilla en metros (ancho de pasillo).
@export var cell_size: float = 3.0
## Altura de los muros en metros.
@export var wall_height: float = 2.5
## Grosor del suelo (su cara superior queda en Y = 0).
@export var floor_thickness: float = 0.5

@export_group("Opciones")
## Si está activo, el nodo se desplaza para que la casilla 'S' quede en el origen (0,0,0).
@export var start_at_origin: bool = true
## Genera un suelo bajo todo el laberinto.
@export var generate_floor: bool = true
## Escena opcional (faro de luz) que se instancia sobre la casilla 'E'.
@export var beacon_scene: PackedScene

@export_group("Materiales")
@export var wall_material: Material
@export var floor_material: Material

## Pulsa esta casilla en el Inspector para (re)generar el laberinto en el editor.
@export var regenerate: bool = false:
	set(value):
		regenerate = false
		if value and is_inside_tree():
			build()


func _ready() -> void:
	# En el juego se genera al iniciar. En el editor solo con el botón "regenerate".
	if not Engine.is_editor_hint():
		build()


## Construye (o reconstruye) todo el laberinto.
func build() -> void:
	_clear()

	var rows: PackedStringArray = _parse_rows()
	if rows.is_empty():
		push_warning("MazeGenerator: el mapa está vacío.")
		return

	var width: int = 0
	for r: String in rows:
		width = maxi(width, r.length())
	var height: int = rows.size()

	var root := Node3D.new()
	root.name = GENERATED_NAME
	add_child(root)
	_set_owner(root)

	var start_cell := Vector2i(-1, -1)
	var exit_cell := Vector2i(-1, -1)

	# --- Muros: se unen las casillas '#' contiguas de cada fila en un solo bloque ---
	var walls := Node3D.new()
	walls.name = "Walls"
	root.add_child(walls)
	_set_owner(walls)

	for z: int in height:
		var row: String = rows[z].rpad(width, " ")
		var x: int = 0
		while x < width:
			var ch: String = row[x]
			if ch == "S":
				start_cell = Vector2i(x, z)
			elif ch == "E":
				exit_cell = Vector2i(x, z)

			if ch == "#":
				var run_start: int = x
				while x < width and row[x] == "#":
					x += 1
				_add_wall_block(walls, run_start, x - run_start, z)
			else:
				x += 1

	# --- Suelo ---
	if generate_floor:
		_add_floor(root, width, height)

	# --- Marcadores ---
	if start_cell.x >= 0:
		var spawn := Marker3D.new()
		spawn.name = "SpawnPoint"
		spawn.position = _cell_center(start_cell.x, start_cell.y) + Vector3(0, 0.1, 0)
		root.add_child(spawn)
		_set_owner(spawn)
	else:
		push_warning("MazeGenerator: no hay casilla 'S' (inicio).")

	if exit_cell.x >= 0:
		var exit_marker := Marker3D.new()
		exit_marker.name = "ExitPoint"
		exit_marker.position = _cell_center(exit_cell.x, exit_cell.y) + Vector3(0, 0.1, 0)
		root.add_child(exit_marker)
		_set_owner(exit_marker)

		if beacon_scene:
			var beacon: Node3D = beacon_scene.instantiate() as Node3D
			if beacon:
				beacon.name = "Beacon"
				beacon.position = exit_marker.position
				root.add_child(beacon)
				_set_owner(beacon)
	else:
		push_warning("MazeGenerator: no hay casilla 'E' (salida).")

	# --- Colocar el laberinto para que 'S' quede en el origen ---
	if start_at_origin and start_cell.x >= 0:
		root.position = -_cell_center(start_cell.x, start_cell.y)


# ----------------------------------------------------------------------------
# Auxiliares
# ----------------------------------------------------------------------------

## Devuelve las filas del mapa sin líneas vacías ni retornos de carro.
func _parse_rows() -> PackedStringArray:
	var result := PackedStringArray()
	for line: String in maze_text.split("\n"):
		var clean: String = line.replace("\r", "").trim_suffix("\t")
		if clean.strip_edges() == "":
			continue
		result.append(clean)
	return result


## Centro de una casilla en coordenadas locales (X derecha, Z hacia abajo, Y = 0 suelo).
func _cell_center(x: int, z: int) -> Vector3:
	return Vector3((x + 0.5) * cell_size, 0.0, (z + 0.5) * cell_size)


func _add_wall_block(parent: Node3D, start_x: int, length: int, z: int) -> void:
	var size := Vector3(length * cell_size, wall_height, cell_size)
	var center := Vector3(
		(start_x + length * 0.5) * cell_size,
		wall_height * 0.5,
		(z + 0.5) * cell_size
	)
	var body: StaticBody3D = _make_box("Wall_%d_%d" % [start_x, z], size, center, wall_material, Color(0.55, 0.55, 0.6))
	parent.add_child(body)
	_set_owner_recursive(body)


func _add_floor(parent: Node3D, width: int, height: int) -> void:
	var size := Vector3(width * cell_size, floor_thickness, height * cell_size)
	var center := Vector3(size.x * 0.5, -floor_thickness * 0.5, size.z * 0.5)
	var body: StaticBody3D = _make_box("Floor", size, center, floor_material, Color(0.8, 0.78, 0.7))
	parent.add_child(body)
	_set_owner_recursive(body)


## Crea un StaticBody3D con malla y colisión de caja.
func _make_box(node_name: String, size: Vector3, center: Vector3, material: Material, fallback_color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	if material:
		mesh_instance.material_override = material
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = fallback_color
		mesh_instance.material_override = mat
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	return body


func _clear() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old:
		remove_child(old)
		old.queue_free()


## En el editor, asigna dueño para que los nodos aparezcan en el árbol de la escena.
func _set_owner(node: Node) -> void:
	if Engine.is_editor_hint() and get_tree() and get_tree().edited_scene_root:
		node.owner = get_tree().edited_scene_root


func _set_owner_recursive(node: Node) -> void:
	_set_owner(node)
	for child: Node in node.get_children():
		_set_owner_recursive(child)
