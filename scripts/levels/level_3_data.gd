class_name Level3Data
extends RefCounted
## Datos editables del Nivel 3 — Las Minas de Cuarzo.
##
## Las secciones leen de aquí sus mapas, medidas y guías. Cambiar un valor y
## volver a generar la sección reconstruye la geometría sin tocar la lógica.
##
## Ejes: X derecha, Z abajo, Y altura. Una casilla mide CELL_SIZE metros.
##
## Leyenda de los mapas (además de la del MazeGenerator):
##   L = palanca (celda libre)
##   D = rastrillo; cerrado hasta activar la palanca (celda libre para el
##       generador, bloqueada en los cálculos de ruta mientras está cerrado)

const CELL_SIZE: float = 3.0
const WALL_HEIGHT: float = 2.5
const FLOOR_THICKNESS: float = 0.5

const LEVER_SYMBOL: String = "L"
const GATE_SYMBOL: String = "D"

## Laberinto 1 — «La Galería de las Vagonetas»: 19 × 13 casillas (57 × 39 m).
## S en (1,1), palanca en (3,7), rastrillo en (10,9) y E en (18,11).
## Con start_at_origin, E queda en (51, 0, 30).
const MAZE_1_MAP: String = """###################
#S#               #
# ##### ### ##### #
#     # #   #   # #
##### # ### # # ###
#   # #   # # #   #
# # # # # ### ### #
# #L# # #     #   #
# ### ######### # #
# #   #   D   # # #
# # ### ##### # # #
#       #       # E
###################"""

## Laberinto 2 — «Las Vetas Profundas»: 13 × 9 casillas (39 × 27 m).
## La segunda línea empieza con un espacio: es la entrada oeste abierta.
## S en (1,1), palanca en (1,5), rastrillo en (6,7) y E en (12,7).
const MAZE_2_MAP: String = """#############
 S#         #
# ### ### ###
#   #   #   #
### # ##### #
#L# # #     #
# # ### ### #
#     D #   E
#############"""


## Guías del Laberinto 1.
##
## "phase" 1 = antes de la palanca (flechas de cristal cian que llevan a ella).
## "phase" 2 = después (flechas doradas que llevan a la salida). En (3,11) hay
## una de cada fase apuntando en sentidos opuestos.
static func maze_1_guides() -> Array[Dictionary]:
	var guides: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(3, 11), "direction": "WEST", "phase": 1},
		{"cell": Vector2i(3, 11), "direction": "EAST", "phase": 2},
		{"cell": Vector2i(13, 11), "direction": "EAST", "phase": 2},
		{"cell": Vector2i(17, 7), "direction": "SOUTH", "phase": 2},
	]
	return guides


## Guías del Laberinto 2 (mismo criterio de fases).
static func maze_2_guides() -> Array[Dictionary]:
	var guides: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(3, 7), "direction": "WEST", "phase": 1},
		{"cell": Vector2i(3, 7), "direction": "EAST", "phase": 2},
		{"cell": Vector2i(11, 5), "direction": "SOUTH", "phase": 2},
		{"cell": Vector2i(11, 7), "direction": "EAST", "phase": 2},
	]
	return guides


# ---------------------------------------------------------------------------
# Utilidades de mapa
# ---------------------------------------------------------------------------

## Carácter de una celda, o "#" si está fuera del mapa.
static func cell_char(rows: PackedStringArray, cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size():
		return "#"
	var row: String = rows[cell.y]
	if cell.x < 0 or cell.x >= row.length():
		return "#"
	return row[cell.x]


## Celda transitable. Con door_open = false, el rastrillo cuenta como muro.
static func is_walkable(rows: PackedStringArray, cell: Vector2i, door_open: bool) -> bool:
	var ch: String = cell_char(rows, cell)
	if ch == "#":
		return false
	if ch == GATE_SYMBOL:
		return door_open
	return true


## Todas las celdas con un símbolo dado.
static func find_all(rows: PackedStringArray, symbol: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z: int in rows.size():
		var row: String = rows[z]
		for x: int in row.length():
			if row[x] == symbol:
				cells.append(Vector2i(x, z))
	return cells


## Camino más corto entre dos celdas (incluye ambas) o vacío si no hay.
static func find_path(
	rows: PackedStringArray, from: Vector2i, to: Vector2i, door_open: bool
) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not is_walkable(rows, from, door_open):
		return path

	var previous: Dictionary = {from: from}
	var queue: Array[Vector2i] = [from]
	var head: int = 0
	var found: bool = false
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if cell == to:
			found = true
			break
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = cell + offset
			if is_walkable(rows, next, door_open) and not previous.has(next):
				previous[next] = cell
				queue.append(next)

	if not found:
		return path
	var current: Vector2i = to
	while current != from:
		path.append(current)
		current = previous[current]
	path.append(from)
	path.reverse()
	return path


## Recorrido real del jugador: S → palanca (rastrillo cerrado) → E (abierto).
## Sin palanca, es el camino S → E. Las celdas se repiten al volver sobre
## los pasos, como hace el jugador.
static func route(rows: PackedStringArray) -> Array[Vector2i]:
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	var lever: Vector2i = Level2Data.find_cell(rows, LEVER_SYMBOL)
	if lever.x < 0:
		return find_path(rows, start, goal, true)

	var first: Array[Vector2i] = find_path(rows, start, lever, false)
	var second: Array[Vector2i] = find_path(rows, lever, goal, true)
	if first.is_empty() or second.is_empty():
		return []
	var full: Array[Vector2i] = first.duplicate()
	full.append_array(second.slice(1))
	return full


## Número de vecinos transitables (rastrillo abierto).
static func degree(rows: PackedStringArray, cell: Vector2i) -> int:
	var count: int = 0
	for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if is_walkable(rows, cell + offset, true):
			count += 1
	return count


## Giro del rastrillo según su pasillo. Sin rotar bloquea el paso en Z; si el
## pasillo es este-oeste se gira 90° para bloquear el paso en X.
static func gate_yaw(rows: PackedStringArray, cell: Vector2i) -> float:
	var east_west: bool = (
		is_walkable(rows, cell + Vector2i.LEFT, true)
		and is_walkable(rows, cell + Vector2i.RIGHT, true)
	)
	return PI / 2.0 if east_west else 0.0


## Dirección (EAST, WEST, SOUTH, NORTH) del paso entre dos celdas vecinas.
static func step_direction(from: Vector2i, to: Vector2i) -> String:
	var delta: Vector2i = to - from
	if delta == Vector2i.RIGHT:
		return "EAST"
	if delta == Vector2i.LEFT:
		return "WEST"
	if delta == Vector2i.DOWN:
		return "SOUTH"
	if delta == Vector2i.UP:
		return "NORTH"
	return ""
