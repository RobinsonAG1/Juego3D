class_name Level4Data
extends RefCounted
## Datos editables del Nivel 4 — Los Jardines Colgantes.
##
## Las secciones leen de aquí sus mapas, medidas y guías. Cambiar un valor y
## volver a generar la sección reconstruye la geometría sin tocar la lógica.
##
## Ejes: X derecha, Z abajo, Y altura. Una casilla mide CELL_SIZE metros.
##
## Leyenda de los mapas (además de la del MazeGenerator):
##   = = muro bajo de seto (3 × 0,8 × 3 m). Se puede saltar: crea atajos
##       opcionales. El camino andando nunca lo necesita.

const CELL_SIZE: float = 3.0
const WALL_HEIGHT: float = 2.5
const FLOOR_THICKNESS: float = 0.5

const LOW_WALL_SYMBOL: String = "="
## 0,8 m = 62,6 % de la altura de salto (1,28 m): se sube desde parado.
const LOW_WALL_HEIGHT: float = 0.8

## Laberinto 1 — «El Seto del Jardinero»: 19 × 13 casillas (57 × 39 m).
## S en (1,1) y E en (18,11). Muros bajos W1 (1,2), W2 (5,8) y W3 (14,11).
## Con start_at_origin, E queda en (51, 0, 30).
const MAZE_1_MAP: String = """###################
#S      #   #     #
#=##### # # # ### #
#   #   # #     # #
# # # ### ####### #
# # #   #   #     #
# # ### ### # #####
# #   # # # #     #
### #=# # # ##### #
#   #   #   #     #
# ### ####### ### #
#             =   E
###################"""


## Guías del Laberinto 1: la S y cada cruce del recorrido andando, con la
## dirección del siguiente paso. Los atajos no llevan flecha: son un premio
## por observar.
static func maze_1_guides() -> Array[Dictionary]:
	var guides: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "EAST", "phase": 1},
		{"cell": Vector2i(5, 11), "direction": "EAST", "phase": 1},
		{"cell": Vector2i(17, 9), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(17, 11), "direction": "EAST", "phase": 1},
	]
	return guides


# ---------------------------------------------------------------------------
# Utilidades de mapa (andando o saltando muros bajos)
# ---------------------------------------------------------------------------

## Celda transitable. Con jump_walls = false, el muro bajo cuenta como muro.
static func is_walkable(rows: PackedStringArray, cell: Vector2i, jump_walls: bool) -> bool:
	var ch: String = Level3Data.cell_char(rows, cell)
	if ch == "#":
		return false
	if ch == LOW_WALL_SYMBOL:
		return jump_walls
	return true


## Celdas transitables del mapa.
static func walkable_cells(rows: PackedStringArray, jump_walls: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for z: int in rows.size():
		for x: int in rows[z].length():
			if is_walkable(rows, Vector2i(x, z), jump_walls):
				cells.append(Vector2i(x, z))
	return cells


## Número de vecinos transitables.
static func degree(rows: PackedStringArray, cell: Vector2i, jump_walls: bool) -> int:
	var count: int = 0
	for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		if is_walkable(rows, cell + offset, jump_walls):
			count += 1
	return count


## Bucles independientes (aristas − celdas + componentes).
static func count_loops(rows: PackedStringArray, jump_walls: bool) -> int:
	var cells: Array[Vector2i] = walkable_cells(rows, jump_walls)
	var edges: int = 0
	for cell: Vector2i in cells:
		if is_walkable(rows, cell + Vector2i.RIGHT, jump_walls):
			edges += 1
		if is_walkable(rows, cell + Vector2i.DOWN, jump_walls):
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
				if is_walkable(rows, next, jump_walls) and not seen.has(next):
					seen[next] = true
					stack.append(next)
	return edges - cells.size() + components


## Callejones: celdas con un solo vecino, sin contar S ni E.
static func count_dead_ends(rows: PackedStringArray, jump_walls: bool) -> int:
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	var count: int = 0
	for cell: Vector2i in walkable_cells(rows, jump_walls):
		if cell != start and cell != goal and degree(rows, cell, jump_walls) == 1:
			count += 1
	return count


## Camino más corto entre dos celdas (incluye ambas) o vacío si no hay.
static func find_path(
	rows: PackedStringArray, from: Vector2i, to: Vector2i, jump_walls: bool
) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not is_walkable(rows, from, jump_walls):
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
			if is_walkable(rows, next, jump_walls) and not previous.has(next):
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


## Recorrido S → E andando (jump_walls = false) o saltando muros bajos.
static func route(rows: PackedStringArray, jump_walls: bool) -> Array[Vector2i]:
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	return find_path(rows, start, goal, jump_walls)


## Recorrido S → E andando en el que solo se pueden saltar los muros bajos de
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
