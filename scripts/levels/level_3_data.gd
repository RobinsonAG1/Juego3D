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

const PARKOUR_PLATFORM_HEIGHT: float = 0.5
const PARKOUR_TOP_Y: float = 0.0
const PARKOUR_CENTER_Y: float = -0.25
## Foso a 2,5 m: el jugador (1,8 m) cabe debajo de las plataformas (0,5 m de
## grosor), así una frágil que se restaura nunca lo atrapa, y no puede salir
## saltando (altura de salto 1,28 m).
const PIT_TOP_Y: float = -2.5
const PIT_CENTER_Y: float = -2.75
const PIT_WALL_CENTER_Y: float = -1.25
const PIT_WALL_HEIGHT: float = 2.5

## Tamaño de las plataformas frágiles: 3 × 3 m, como las del diseño.
const CRUMBLING_SIZE: Vector3 = Vector3(3.0, 0.5, 3.0)

## Borde dorado de la plataforma META.
const GOAL_EDGE_MATERIAL: Material = preload("res://assets/materials/mat_goal.tres")

## Alturas del tramo final del Parkour B: J1 sube 0,5 y la isla 1,0.
const B_MID_TOP_Y: float = 0.5
const B_HIGH_TOP_Y: float = 1.0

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


# ---------------------------------------------------------------------------
# Parkour A — «El Puente de Cuarzo» (foso recuperable)
# ---------------------------------------------------------------------------
# Coordenadas locales: Entry en X = 0, línea central Z = 0. Todas las
# plataformas tienen la cara superior en Y = 0. El foso queda a Y = -2,5 bajo
# X ∈ [0, 35]; se sale de él por una rampa que sube hacia el oeste hasta la
# repisa del Pad.
#
# Recorrido en X: Pad [0, 4] · C1 [5,5, 8,5] · C2 [10, 13] · P2 [15, 19] ·
# C3 [21, 24] · C4 [26, 29] · P3 [31, 35] · Pasarela [35, 41].

## Plataformas fijas, foso, repisa y paredes de contención.
static func parkour_a_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "Pad",
			"kind": "platform",
			"position": Vector3(2.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "P2",
			"kind": "platform",
			"position": Vector3(17.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "P3",
			"kind": "platform",
			"position": Vector3(33.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "Pasarela",
			"kind": "platform",
			"position": Vector3(38.0, PARKOUR_CENTER_Y, 0.0),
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
			"position": Vector3(17.5, PIT_CENTER_Y, 0.0),
			"size": Vector3(35.0, 0.5, 12.0),
		},
		{
			"name": "ParedNorte",
			"kind": "wall",
			"position": Vector3(17.5, PIT_WALL_CENTER_Y, -6.25),
			"size": Vector3(35.5, PIT_WALL_HEIGHT, 0.5),
		},
		{
			"name": "ParedSur",
			"kind": "wall",
			"position": Vector3(17.5, PIT_WALL_CENTER_Y, 6.25),
			"size": Vector3(35.5, PIT_WALL_HEIGHT, 0.5),
		},
		{
			"name": "ParedEste",
			"kind": "wall",
			"position": Vector3(35.25, PIT_WALL_CENTER_Y, 0.0),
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
## Pendiente atan(2,5 / 5,5) = 24,4°.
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


## Plataformas frágiles: dos parejas separadas por P2. Usan los tiempos del
## prefab (caen a los 0,7 s y vuelven a los 3 s).
static func parkour_a_crumbling() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "C1", "position": Vector3(7.0, PARKOUR_CENTER_Y, 0.0), "size": CRUMBLING_SIZE},
		{"name": "C2", "position": Vector3(11.5, PARKOUR_CENTER_Y, 0.0), "size": CRUMBLING_SIZE},
		{"name": "C3", "position": Vector3(22.5, PARKOUR_CENTER_Y, 0.0), "size": CRUMBLING_SIZE},
		{"name": "C4", "position": Vector3(27.5, PARKOUR_CENTER_Y, 0.0), "size": CRUMBLING_SIZE},
	]
	return table


## CP1 en el centro de P3, una plataforma fija.
static func parkour_a_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "CP1",
			"position": Vector3(33.0, PARKOUR_TOP_Y, 0.0),
			"yaw_degrees": 0.0,
		},
	]
	return table


## Saltos obligatorios del Parkour A. A7 es continuo (hueco 0).
static func parkour_a_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "A1 Pad a C1", "gap": 1.5, "rise": 0.0},
		{"name": "A2 C1 a C2", "gap": 1.5, "rise": 0.0},
		{"name": "A3 C2 a P2", "gap": 2.0, "rise": 0.0},
		{"name": "A4 P2 a C3", "gap": 2.0, "rise": 0.0},
		{"name": "A5 C3 a C4", "gap": 2.0, "rise": 0.0},
		{"name": "A6 C4 a P3", "gap": 2.0, "rise": 0.0},
		{"name": "A7 P3 a pasarela", "gap": 0.0, "rise": 0.0},
	]
	return table


# ---------------------------------------------------------------------------
# Parkour B — «La Grieta Azul» (vacío real)
# ---------------------------------------------------------------------------
# Coordenadas locales: Entry en X = 0 (borde oeste de CP2), línea central
# Z = 0. CP2, M5 y C5 a Y = 0; J1 a +0,5; de la isla a la META, a +1,0.
# Sin suelo: caer lleva a la KillZone local y se reaparece en CP2 o CP3.
#
# Recorrido en X: CP2 [0, 4] · M5 [6, 9] ↔ [10, 13] · C5 [15, 18] ·
# J1 [20, 23] · Isla [25, 30] · M6 [32, 35] (lateral en Z) · J2 [37, 41] ·
# C6 [43, 46] · C7 [48, 51] · META [53, 57].

## Plataformas fijas. META lleva borde dorado.
static func parkour_b_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "PlataformaCP2",
			"kind": "platform",
			"position": Vector3(2.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "J1",
			"kind": "platform",
			"position": Vector3(21.5, B_MID_TOP_Y - 0.25, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
		},
		{
			"name": "Isla",
			"kind": "platform",
			"position": Vector3(27.5, B_HIGH_TOP_Y - 0.25, 0.0),
			"size": Vector3(5.0, PARKOUR_PLATFORM_HEIGHT, 5.0),
		},
		{
			"name": "J2",
			"kind": "platform",
			"position": Vector3(39.0, B_HIGH_TOP_Y - 0.25, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "META",
			"kind": "platform",
			"position": Vector3(55.0, B_HIGH_TOP_Y - 0.25, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
			"edge_material": GOAL_EDGE_MATERIAL,
		},
	]
	return table


## M5 es una lanzadera en X que deja en C5; M6 es una lateral en Z que lleva
## de la isla a J2. Las pausas (0,8 s) superan el tiempo de salto (0,68 s).
static func parkour_b_moving_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "M5",
			"position": Vector3(7.5, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(4.0, 0.0, 0.0),
			"speed": 2.0,
			"pause_time": 0.8,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
		},
		{
			"name": "M6",
			"position": Vector3(33.5, B_HIGH_TOP_Y - 0.25, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
			"travel": Vector3(0.0, 0.0, 4.0),
			"speed": 1.5,
			"pause_time": 0.8,
			"phase": 0.5,
			"centered": true,
			"smooth": false,
		},
	]
	return table


## Frágiles: C5 tras la lanzadera y la pareja C6-C7 antes de la META.
## Ninguna precede a una móvil.
static func parkour_b_crumbling() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "C5", "position": Vector3(16.5, PARKOUR_CENTER_Y, 0.0), "size": CRUMBLING_SIZE},
		{"name": "C6", "position": Vector3(44.5, B_HIGH_TOP_Y - 0.25, 0.0), "size": CRUMBLING_SIZE},
		{"name": "C7", "position": Vector3(49.5, B_HIGH_TOP_Y - 0.25, 0.0), "size": CRUMBLING_SIZE},
	]
	return table


## CP2 al inicio y CP3 en el centro de la isla, ambos sobre plataformas fijas.
static func parkour_b_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "CP2", "position": Vector3(2.0, PARKOUR_TOP_Y, 0.0), "yaw_degrees": 0.0},
		{"name": "CP3", "position": Vector3(27.5, B_HIGH_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table


## Rieles violeta flotantes bajo M5 y M6; los postes de 1 m llegan a la cara
## inferior de cada móvil.
static func parkour_b_rails() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "RailM5",
			"position": Vector3(9.5, -1.5, 0.0),
			"length": 4.0,
			"yaw_degrees": 0.0,
			"posts": true,
			"post_height": 1.0,
		},
		{
			"name": "RailM6",
			"position": Vector3(33.5, B_HIGH_TOP_Y - 1.5, 0.0),
			"length": 4.0,
			"yaw_degrees": 90.0,
			"posts": true,
			"post_height": 1.0,
		},
	]
	return table


## Saltos obligatorios del Parkour B. B3 y B4 suben 0,5 m.
static func parkour_b_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "B1 CP2 a M5", "gap": 2.0, "rise": 0.0},
		{"name": "B2 M5 a C5", "gap": 2.0, "rise": 0.0},
		{"name": "B3 C5 a J1", "gap": 2.0, "rise": 0.5},
		{"name": "B4 J1 a isla", "gap": 2.0, "rise": 0.5},
		{"name": "B5 isla a M6", "gap": 2.0, "rise": 0.0},
		{"name": "B6 M6 a J2", "gap": 2.0, "rise": 0.0},
		{"name": "B7 J2 a C6", "gap": 2.0, "rise": 0.0},
		{"name": "B8 C6 a C7", "gap": 2.0, "rise": 0.0},
		{"name": "B9 C7 a META", "gap": 2.0, "rise": 0.0},
	]
	return table


## Meta sobre la plataforma META (superficie en Y = 1,0).
static func parkour_b_goals() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "Meta", "position": Vector3(55.0, B_HIGH_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table

