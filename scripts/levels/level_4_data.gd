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

const PARKOUR_PLATFORM_HEIGHT: float = 0.5
const PARKOUR_TOP_Y: float = 0.0
const PARKOUR_CENTER_Y: float = -0.25
## Foso a 2,5 m (el diseño proponía 2 m): así el jugador (1,8 m) cabe debajo
## de las plataformas de 0,5 m (Pad, P1, repisa) y nunca queda encajonado,
## igual que en los Niveles 2 y 3. Desde él no se alcanza nada saltando
## (altura de salto 1,28 m).
const PIT_TOP_Y: float = -2.5
const PIT_CENTER_Y: float = -2.75
const PIT_WALL_CENTER_Y: float = -1.25
const PIT_WALL_HEIGHT: float = 2.5
## Alturas de las terrazas del Parkour A.
const TERRACE_TOP_Y: float = 3.0
const UPPER_TOP_Y: float = 4.5
## Velocidad de los trampolines (vértice 3,84 m).
const JUMP_PAD_VELOCITY: float = 13.0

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


## Laberinto 2 — «El Jardín Alto»: 15 × 11 casillas (45 × 33 m), a Y = 4,5
## en el nivel ensamblado. La segunda línea empieza con un espacio: es la
## entrada oeste abierta, que en el nivel continúa la pasarela del Parkour A.
## S en (1,1) y E en (14,9). Muros bajos W4 (1,2) y W5 (8,7).
## Con start_at_origin, la Entry queda en (-3, 0, 0) y E en (39, 0, 24).
const MAZE_2_MAP: String = """###############
 S    #       #
#=### # ##### #
#     #     # #
# ####### # ###
#       # #   #
####### ##### #
#   #   =     #
# ### ### ### #
#         #   E
###############"""


## Guías del Laberinto 2: la S y cada cruce del recorrido andando.
static func maze_2_guides() -> Array[Dictionary]:
	var guides: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "EAST", "phase": 1},
		{"cell": Vector2i(5, 9), "direction": "EAST", "phase": 1},
		{"cell": Vector2i(13, 7), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(13, 9), "direction": "EAST", "phase": 1},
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


# ---------------------------------------------------------------------------
# Parkour A — «Las Terrazas» (foso recuperable)
# ---------------------------------------------------------------------------
# Coordenadas locales: Entry en X = 0, línea central Z = 0. Pad y P1 tienen la
# cara superior en Y = 0; P2 y P3 son pilares macizos hasta Y = 3; E1 sube de
# 3 a 4,5; P4 (CP1) y la pasarela están a Y = 4,5.
#
# Recorrido en X: Pad [0, 4] · P1 [5,5, 9,5] (T1 en [7,5, 9,5]) ·
# P2 [10,5, 16,5] · P3 [18,5, 22,5] · E1 [24, 27] · P4 [28,5, 32,5] ·
# Pasarela [32,5, 38,5].

## Pilar macizo desde el suelo del foso hasta "top_y".
static func _pillar(pillar_name: String, center_x: float, size_x: float, top_y: float) -> Dictionary:
	var height: float = top_y - PIT_TOP_Y
	return {
		"name": pillar_name,
		"kind": "platform",
		"position": Vector3(center_x, PIT_TOP_Y + height * 0.5, 0.0),
		"size": Vector3(size_x, height, 4.0),
	}


## Plataformas, pilares, foso, repisa y paredes de contención.
static func parkour_a_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "Pad",
			"kind": "platform",
			"position": Vector3(2.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "P1",
			"kind": "platform",
			"position": Vector3(7.5, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		_pillar("P2", 13.5, 6.0, TERRACE_TOP_Y),
		_pillar("P3", 20.5, 4.0, TERRACE_TOP_Y),
		_pillar("P4", 30.5, 4.0, UPPER_TOP_Y),
		{
			"name": "Pasarela",
			"kind": "platform",
			"position": Vector3(35.5, UPPER_TOP_Y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
			"size": Vector3(6.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
		},
		{
			"name": "Repisa",
			"kind": "platform",
			"position": Vector3(2.0, PARKOUR_CENTER_Y, 3.5),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
		},
		{
			"name": "Foso",
			"kind": "floor",
			"position": Vector3(16.25, PIT_CENTER_Y, 0.0),
			"size": Vector3(32.5, 0.5, 12.0),
		},
		{
			"name": "ParedNorte",
			"kind": "wall",
			"position": Vector3(16.25, PIT_WALL_CENTER_Y, -6.25),
			"size": Vector3(33.0, PIT_WALL_HEIGHT, 0.5),
		},
		{
			"name": "ParedSur",
			"kind": "wall",
			"position": Vector3(16.25, PIT_WALL_CENTER_Y, 6.25),
			"size": Vector3(33.0, PIT_WALL_HEIGHT, 0.5),
		},
		{
			"name": "ParedEste",
			"kind": "wall",
			"position": Vector3(32.75, PIT_WALL_CENTER_Y, 0.0),
			"size": Vector3(0.5, PIT_WALL_HEIGHT, 12.5),
		},
		{
			"name": "ParedOeste",
			"kind": "wall",
			"position": Vector3(-0.25, PIT_WALL_CENTER_Y, 0.0),
			"size": Vector3(0.5, PIT_WALL_HEIGHT, 12.5),
		},
	]
	return table


## Rampa de regreso: arranca en el suelo del foso (X = 9,5) y sube hacia el
## oeste (yaw 180) hasta el borde este de la repisa (X = 4, Y = 0).
static func parkour_a_ramps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "RampaFoso",
			"position": Vector3(9.5, PIT_TOP_Y, 3.5),
			"yaw_degrees": 180.0,
			"run": 5.5,
			"rise": 2.5,
			"width": 3.0,
			"thickness": 0.4,
		},
	]
	return table


## Trampolín T1: 2 × 2, con el borde lejano a ras del borde de P1 (X = 9,5).
static func parkour_a_jump_pads() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "T1",
			"position": Vector3(8.5, PARKOUR_TOP_Y, 0.0),
			"size": Vector3(2.0, 0.1, 2.0),
			"launch_velocity": JUMP_PAD_VELOCITY,
		},
	]
	return table


## Elevador E1: sube 1,5 m de P3 (Y = 3) a P4 (Y = 4,5). Ciclo de 6 s.
## "elevator" marca las móviles verticales: llevan flecha y zumbido.
static func parkour_a_moving_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "E1",
			"position": Vector3(25.5, TERRACE_TOP_Y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(0.0, UPPER_TOP_Y - TERRACE_TOP_Y, 0.0),
			"speed": 1.0,
			"pause_time": 1.5,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
			"elevator": true,
		},
	]
	return table


## CP1 en el centro de P4, un pilar fijo.
static func parkour_a_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "CP1",
			"position": Vector3(30.5, UPPER_TOP_Y, 0.0),
			"yaw_degrees": 0.0,
		},
	]
	return table


## Saltos obligatorios del Parkour A. A2 es con trampolín; A6 es continuo.
static func parkour_a_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "A1 Pad a P1", "gap": 1.5, "rise": 0.0},
		{"name": "A2 T1 a P2 (trampolín)", "gap": 1.0, "rise": 3.0, "launch_velocity": JUMP_PAD_VELOCITY},
		{"name": "A3 P2 a P3", "gap": 2.0, "rise": 0.0},
		{"name": "A4 P3 a E1 (abajo)", "gap": 1.5, "rise": 0.0},
		{"name": "A5 E1 (arriba) a P4", "gap": 1.5, "rise": 0.0},
		{"name": "A6 P4 a pasarela", "gap": 0.0, "rise": 0.0},
	]
	return table


# ---------------------------------------------------------------------------
# Parkour B — «La Escalera del Viento» (vacío real)
# ---------------------------------------------------------------------------
# Coordenadas locales: Y = 0 es la cara superior de CP2 (Y = 4,5 en el mundo).
# No hay foso: caer lleva a la KillZone local y se reaparece en CP2 o CP3.
#
# Recorrido en X: CP2 [0, 4] · J1 [6, 10] (T2 en [8, 10]) · J2 [11, 17] ·
# M7 [19, 22] → [23, 26] · Isla [28, 33] · E2 [34,5, 37,5] · J3 [39, 43]
# (T3 en [41, 43]) · J4 [44, 50] · META [52, 56].

const GOAL_EDGE_MATERIAL: Material = preload("res://assets/materials/mat_goal.tres")
## Alturas de las caras superiores del Parkour B.
const B_LOW_TOP_Y: float = 0.0
const B_TERRACE_TOP_Y: float = 3.0
const B_ISLAND_TOP_Y: float = 3.5
const B_UPPER_TOP_Y: float = 5.5
const B_HIGH_TOP_Y: float = 8.5
const B_GOAL_TOP_Y: float = 9.0


## Plataforma fija de 0,5 m de grosor con la cara superior en "top_y".
static func _slab(slab_name: String, center_x: float, size_x: float, size_z: float, top_y: float) -> Dictionary:
	return {
		"name": slab_name,
		"kind": "platform",
		"position": Vector3(center_x, top_y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
		"size": Vector3(size_x, PARKOUR_PLATFORM_HEIGHT, size_z),
	}


## Plataformas fijas. La META lleva borde dorado.
static func parkour_b_platforms() -> Array[Dictionary]:
	var meta: Dictionary = _slab("META", 54.0, 4.0, 4.0, B_GOAL_TOP_Y)
	meta["edge_material"] = GOAL_EDGE_MATERIAL
	var table: Array[Dictionary] = [
		_slab("PlataformaCP2", 2.0, 4.0, 4.0, B_LOW_TOP_Y),
		_slab("J1", 8.0, 4.0, 4.0, B_LOW_TOP_Y),
		_slab("J2", 14.0, 6.0, 4.0, B_TERRACE_TOP_Y),
		_slab("Isla", 30.5, 5.0, 5.0, B_ISLAND_TOP_Y),
		_slab("J3", 41.0, 4.0, 4.0, B_UPPER_TOP_Y),
		_slab("J4", 47.0, 6.0, 4.0, B_HIGH_TOP_Y),
		meta,
	]
	return table


## M7: lanzadera en X de J2 a la Isla (pausas de 0,8 s > 0,68 s de salto).
## E2: elevador de la Isla (Y = 3,5) a J3 (Y = 5,5); ciclo de 7 s.
static func parkour_b_moving_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "M7",
			"position": Vector3(20.5, B_TERRACE_TOP_Y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(4.0, 0.0, 0.0),
			"speed": 2.0,
			"pause_time": 0.8,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
		},
		{
			"name": "E2",
			"position": Vector3(36.0, B_ISLAND_TOP_Y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(0.0, B_UPPER_TOP_Y - B_ISLAND_TOP_Y, 0.0),
			"speed": 1.0,
			"pause_time": 1.5,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
			"elevator": true,
		},
	]
	return table


## Trampolines T2 y T3: 2 × 2, con el borde lejano a ras del de su plataforma.
static func parkour_b_jump_pads() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "T2",
			"position": Vector3(9.0, B_LOW_TOP_Y, 0.0),
			"size": Vector3(2.0, 0.1, 2.0),
			"launch_velocity": JUMP_PAD_VELOCITY,
		},
		{
			"name": "T3",
			"position": Vector3(42.0, B_UPPER_TOP_Y, 0.0),
			"size": Vector3(2.0, 0.1, 2.0),
			"launch_velocity": JUMP_PAD_VELOCITY,
		},
	]
	return table


## CP2 al principio y CP3 en el centro de la Isla, donde se espera a E2.
static func parkour_b_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "CP2", "position": Vector3(2.0, B_LOW_TOP_Y, 0.0), "yaw_degrees": 0.0},
		{"name": "CP3", "position": Vector3(30.5, B_ISLAND_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table


## Saltos obligatorios del Parkour B. B2 y B7 son con trampolín; B4 y B8
## suben 0,5 m.
static func parkour_b_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "B1 CP2 a J1", "gap": 2.0, "rise": 0.0},
		{"name": "B2 T2 a J2 (trampolín)", "gap": 1.0, "rise": 3.0, "launch_velocity": JUMP_PAD_VELOCITY},
		{"name": "B3 J2 a M7 (pausa cercana)", "gap": 2.0, "rise": 0.0},
		{"name": "B4 M7 (pausa lejana) a Isla", "gap": 2.0, "rise": 0.5},
		{"name": "B5 Isla a E2 (abajo)", "gap": 1.5, "rise": 0.0},
		{"name": "B6 E2 (arriba) a J3", "gap": 1.5, "rise": 0.0},
		{"name": "B7 T3 a J4 (trampolín)", "gap": 1.0, "rise": 3.0, "launch_velocity": JUMP_PAD_VELOCITY},
		{"name": "B8 J4 a META", "gap": 2.0, "rise": 0.5},
	]
	return table


## Meta sobre la META (cara superior en Y = 9).
static func parkour_b_goals() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "Meta", "position": Vector3(54.0, B_GOAL_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table
