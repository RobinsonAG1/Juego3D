class_name Level2Data
extends RefCounted
## Datos editables del Nivel 2.
##
## Las secciones leen de aquí sus mapas, medidas y guías. Cambiar un valor y
## volver a generar la sección reconstruye la geometría sin tocar la lógica.
##
## Ejes: X derecha, Z abajo, Y altura. Una casilla mide CELL_SIZE metros.

const CELL_SIZE: float = 3.0
const WALL_HEIGHT: float = 2.5
const FLOOR_THICKNESS: float = 0.5

## Laberinto 1: 17 columnas × 11 filas (51 × 33 m).
## S está en (1,1) y E en (16,9). Con start_at_origin, E queda en (45, 0, 24).
const MAZE_1_MAP: String = """#################
#S      #       #
# ##### # ### # #
# #     # #   # #
# # ##### # #####
# #       # #####
### ### # # #####
### ### # #     #
### ### # ### # #
#   ### #   # # E
#################"""


## Puntos de decisión del Laberinto 1.
##
## "cell" es (columna, fila) del mapa. "direction" es el camino correcto.
## "torch" es el desplazamiento local desde el centro de la celda hasta la
## pared situada junto a la salida correcta. La Y de la antorcha ya está
## incluida para que quede montada sobre el muro.
##
## El primer punto es la S: tiene dos salidas (este y el callejón sur), por eso
## el brief la cuenta como bifurcación. Los otros cinco son cruces de grado 3.
static func maze_1_junctions() -> Array[Dictionary]:
	var junctions: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "EAST", "torch": Vector3(0.9, 1.35, -1.44)},
		{"cell": Vector2i(3, 5), "direction": "EAST", "torch": Vector3(2.4, 1.35, -1.44)},
		{"cell": Vector2i(7, 5), "direction": "EAST", "torch": Vector3(2.4, 1.35, -1.44)},
		{"cell": Vector2i(9, 5), "direction": "NORTH", "torch": Vector3(1.44, 1.35, -2.4)},
		{"cell": Vector2i(13, 1), "direction": "SOUTH", "torch": Vector3(-1.44, 1.35, 2.4)},
		{"cell": Vector2i(13, 7), "direction": "EAST", "torch": Vector3(2.4, 1.35, -1.44)},
	]
	return junctions


## Filas del mapa sin líneas vacías. Conserva espacios iniciales y finales,
## igual que MazeGenerator, para que los mapas con bordes abiertos funcionen.
static func parse_map(map_text: String) -> PackedStringArray:
	var rows := PackedStringArray()
	for line: String in map_text.split("\n"):
		var clean: String = line.replace("\r", "").trim_suffix("\t")
		if clean.strip_edges() == "":
			continue
		rows.append(clean)
	return rows


## Posición (columna, fila) del primer símbolo encontrado, o (-1,-1).
static func find_cell(rows: PackedStringArray, symbol: String) -> Vector2i:
	for z: int in rows.size():
		var row: String = rows[z]
		for x: int in row.length():
			if row[x] == symbol:
				return Vector2i(x, z)
	return Vector2i(-1, -1)


## Una celda es libre si está dentro del mapa y no es muro.
static func is_free(rows: PackedStringArray, cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= rows.size():
		return false
	var row: String = rows[cell.y]
	if cell.x < 0 or cell.x >= row.length():
		return false
	return row[cell.x] != "#"


## Todas las celdas libres del mapa, en orden de filas y columnas.
static func free_cells(rows: PackedStringArray) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z: int in rows.size():
		var row: String = rows[z]
		for x: int in row.length():
			if row[x] != "#":
				cells.append(Vector2i(x, z))
	return cells


## Camino más corto de S a E mediante BFS. Incluye la S y la E.
static func solve_map(rows: PackedStringArray) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var start: Vector2i = find_cell(rows, "S")
	var goal: Vector2i = find_cell(rows, "E")
	if start.x < 0 or goal.x < 0:
		return path

	var previous: Dictionary = {start: start}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	var found: bool = false

	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if cell == goal:
			found = true
			break
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = cell + offset
			if is_free(rows, next) and not previous.has(next):
				previous[next] = cell
				queue.append(next)

	if not found:
		return path

	var current: Vector2i = goal
	while current != start:
		path.append(current)
		current = previous[current]
	path.append(start)
	path.reverse()
	return path


## Bucles del laberinto: aristas menos (celdas libres - 1). Un árbol da 0.
static func count_loops(rows: PackedStringArray) -> int:
	var cells: Array[Vector2i] = free_cells(rows)
	if cells.is_empty():
		return 0
	var edges: int = 0
	for cell: Vector2i in cells:
		if is_free(rows, cell + Vector2i.RIGHT):
			edges += 1
		if is_free(rows, cell + Vector2i.DOWN):
			edges += 1
	return edges - (cells.size() - 1)


## Giro en Y para una flecha que por defecto apunta al ESTE (+X).
static func direction_yaw(direction: String) -> float:
	match direction.to_upper():
		"EAST":
			return 0.0
		"SOUTH":
			return -PI / 2.0
		"WEST":
			return PI
		"NORTH":
			return PI / 2.0
	return 0.0


## Centro de una celda en coordenadas locales de la sección (S = origen).
static func cell_to_local(cell: Vector2i, start: Vector2i, cell_size: float = CELL_SIZE) -> Vector3:
	return Vector3(
		(cell.x - start.x) * cell_size,
		0.0,
		(cell.y - start.y) * cell_size
	)
