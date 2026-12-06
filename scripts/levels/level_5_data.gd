class_name Level5Data
extends RefCounted
## Datos editables del Nivel 5 — La Ciudadela del Eclipse.
##
## Las secciones leen de aquí sus mapas, medidas y guías. Cambiar un valor y
## volver a generar la sección reconstruye la geometría sin tocar la lógica.
##
## Ejes: X derecha, Z abajo, Y altura. Una casilla mide CELL_SIZE metros.
##
## Leyenda de los mapas (además de la del MazeGenerator):
##   L = palanca (celda libre)
##   D = rastrillo; cerrado hasta activar la palanca
##   = = muro bajo (3 × 0,8 × 3 m): se salta, crea atajos opcionales
##
## Las rutas combinan las dos reglas: con el rastrillo cerrado "D" cuenta como
## muro; sin saltar, "=" también.

const CELL_SIZE: float = 3.0
const WALL_HEIGHT: float = 2.5
const FLOOR_THICKNESS: float = 0.5

const LEVER_SYMBOL: String = "L"
const GATE_SYMBOL: String = "D"
const LOW_WALL_SYMBOL: String = "="
## 0,8 m = 62,6 % de la altura de salto (1,28 m): se sube desde parado.
const LOW_WALL_HEIGHT: float = 0.8

## Remate dorado sobre los muros de obsidiana.
const TRIM_HEIGHT: float = 0.12
const TRIM_OVERHANG: float = 0.05

## Laberinto 1 — «La Cripta Sellada»: 21 × 13 casillas (63 × 39 m).
## S en (1,1), palanca en (5,9), rastrillo en (11,10), E en (20,11).
## Muros bajos W1 (8,9), junto a la palanca, y W2 (1,6), en la columna oeste.
## Con start_at_origin, E queda en (57, 0, 30).
const MAZE_1_MAP: String = """#####################
#S#       #     #   #
# # ### # # ### # # #
# #   # # # # #   # #
# ##### # # # ##### #
#       # #     # # #
#=####### ##### # # #
#       # #   #   # #
# ##### # # # ##### #
#   #L  = # # #   # #
# # ##### #D# # # # #
# #         #   #   E
#####################"""


## Guías del Laberinto 1.
##
## "phase" 1 = antes de la palanca (flechas de cristal cian que llevan a ella
## por el recorrido andando). "phase" 2 = después (flechas doradas hacia la
## salida). Hay flecha en la S y en cada cruce del recorrido andando; en
## (1,9) y (9,11) hay una de cada fase. (1,7) no es un cruce andando, pero el
## muro bajo W2 lo parece: su flecha aparta al jugador del salto que le
## devolvería a la S. Los atajos no llevan flecha.
static func maze_1_guides() -> Array[Dictionary]:
	var guides: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(7, 1), "direction": "EAST", "phase": 1},
		{"cell": Vector2i(9, 11), "direction": "WEST", "phase": 1},
		{"cell": Vector2i(1, 9), "direction": "NORTH", "phase": 1},
		{"cell": Vector2i(1, 7), "direction": "EAST", "phase": 1},
		{"cell": Vector2i(1, 9), "direction": "EAST", "phase": 2},
		{"cell": Vector2i(9, 11), "direction": "EAST", "phase": 2},
		{"cell": Vector2i(19, 11), "direction": "EAST", "phase": 2},
	]
	return guides


# ---------------------------------------------------------------------------
# Utilidades de mapa (rastrillo cerrado o abierto, andando o saltando muros)
# ---------------------------------------------------------------------------

## Celda transitable. Con door_open = false el rastrillo cuenta como muro;
## con jump_walls = false, el muro bajo también.
static func is_walkable(rows: PackedStringArray, cell: Vector2i, door_open: bool, jump_walls: bool) -> bool:
	var ch: String = Level3Data.cell_char(rows, cell)
	if ch == "#":
		return false
	if ch == GATE_SYMBOL:
		return door_open
	if ch == LOW_WALL_SYMBOL:
		return jump_walls
	return true


static func walkable_cells(rows: PackedStringArray, door_open: bool, jump_walls: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z: int in rows.size():
		for x: int in rows[z].length():
			if is_walkable(rows, Vector2i(x, z), door_open, jump_walls):
				cells.append(Vector2i(x, z))
	return cells


static func degree(rows: PackedStringArray, cell: Vector2i, door_open: bool, jump_walls: bool) -> int:
	var count: int = 0
	for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if is_walkable(rows, cell + offset, door_open, jump_walls):
			count += 1
	return count


## Bucles independientes (aristas − celdas + componentes).
static func count_loops(rows: PackedStringArray, door_open: bool, jump_walls: bool) -> int:
	var cells: Array[Vector2i] = walkable_cells(rows, door_open, jump_walls)
	var edges: int = 0
	for cell: Vector2i in cells:
		if is_walkable(rows, cell + Vector2i.RIGHT, door_open, jump_walls):
			edges += 1
		if is_walkable(rows, cell + Vector2i.DOWN, door_open, jump_walls):
			edges += 1
	var seen: Dictionary = {}
	var components: int = 0
	for cell: Vector2i in cells:
		if seen.has(cell):
			continue
		components += 1
		var stack: Array[Vector2i] = [cell]
		seen[cell] = true
		while not stack.is_empty():
			var current: Vector2i = stack.pop_back()
			for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var next: Vector2i = current + offset
				if is_walkable(rows, next, door_open, jump_walls) and not seen.has(next):
					seen[next] = true
					stack.append(next)
	return edges - cells.size() + components


## Callejones andando con el rastrillo abierto: celdas con un solo vecino,
## sin contar S ni E.
static func count_dead_ends(rows: PackedStringArray) -> int:
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	var count: int = 0
	for cell: Vector2i in walkable_cells(rows, true, false):
		if cell != start and cell != goal and degree(rows, cell, true, false) == 1:
			count += 1
	return count


## Camino más corto entre dos celdas (incluye ambas) o vacío si no hay.
static func find_path(
	rows: PackedStringArray, from: Vector2i, to: Vector2i, door_open: bool, jump_walls: bool
) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not is_walkable(rows, from, door_open, jump_walls):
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
			if is_walkable(rows, next, door_open, jump_walls) and not previous.has(next):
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


## Camino principal: S → E con el rastrillo abierto, andando.
static func main_path(rows: PackedStringArray) -> Array[Vector2i]:
	return find_path(rows, Level2Data.find_cell(rows, "S"), Level2Data.find_cell(rows, "E"), true, false)


## Recorrido real del jugador: S → palanca (rastrillo cerrado) → E (abierto),
## andando o saltando muros bajos. Sin palanca, es S → E. Las celdas se
## repiten al volver sobre los pasos, como hace el jugador.
static func route(rows: PackedStringArray, jump_walls: bool) -> Array[Vector2i]:
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	var lever: Vector2i = Level2Data.find_cell(rows, LEVER_SYMBOL)
	if lever.x < 0:
		return find_path(rows, start, goal, true, jump_walls)
	var first: Array[Vector2i] = find_path(rows, start, lever, false, jump_walls)
	var second: Array[Vector2i] = find_path(rows, lever, goal, true, jump_walls)
	if first.is_empty() or second.is_empty():
		return []
	var full: Array[Vector2i] = first.duplicate()
	full.append_array(second.slice(1))
	return full


## Recorrido real andando en el que solo se pueden saltar los muros bajos de
## "jumpable" (el resto cuentan como muro).
static func route_with_walls(rows: PackedStringArray, jumpable: Array[Vector2i]) -> Array[Vector2i]:
	var edited := PackedStringArray()
	for z: int in rows.size():
		var row: String = rows[z]
		var chars: PackedStringArray = []
		for x: int in row.length():
			var ch: String = row[x]
			if ch == LOW_WALL_SYMBOL:
				ch = " " if jumpable.has(Vector2i(x, z)) else "#"
			chars.append(ch)
		edited.append("".join(chars))
	return route(edited, false)


## Casillas que separan la palanca del camino principal, siguiendo el camino
## andando desde la S con el rastrillo cerrado.
static func lever_off_path(rows: PackedStringArray) -> int:
	var lever: Vector2i = Level2Data.find_cell(rows, LEVER_SYMBOL)
	if lever.x < 0:
		return 0
	var main: Array[Vector2i] = main_path(rows)
	var to_lever: Array[Vector2i] = find_path(rows, Level2Data.find_cell(rows, "S"), lever, false, false)
	var steps: int = 0
	for i: int in range(to_lever.size() - 1, -1, -1):
		if main.has(to_lever[i]):
			break
		steps += 1
	return steps
