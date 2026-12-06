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

## Alturas del parkour. La cara superior de las plataformas queda en Y = 0.
const PARKOUR_PLATFORM_HEIGHT: float = 0.5
const PARKOUR_TOP_Y: float = 0.0
const PARKOUR_CENTER_Y: float = -0.25
## Foso a 2,5 m: el jugador (1,8 m) cabe debajo de las plataformas (0,5 m de
## grosor) y no puede salir saltando (altura de salto 1,28 m).
const PIT_TOP_Y: float = -2.5
const PIT_CENTER_Y: float = -2.75
const PIT_WALL_CENTER_Y: float = -1.25
const PIT_WALL_HEIGHT: float = 2.5

## Borde dorado de la plataforma META.
const GOAL_EDGE_MATERIAL: Material = preload("res://assets/materials/mat_goal.tres")

## Laberinto 1: 17 columnas × 11 filas (51 × 33 m).
## S está en (1,1) y E en (16,9). Con start_at_origin, E queda en (45, 0, 24).
## No debe quedar ningún bloque macizo de muro (2×2 casillas "#" o más): los
## huecos se rellenan alargando un callejón sin salida, sin crear bucles.
const MAZE_1_MAP: String = """#################
#S      #       #
# ##### # ### # #
# #     # #   # #
# # ##### # ### #
# #       # #   #
### ### # # #####
# # # # # #     #
# # # # # ### # #
#   #   #   # # E
#################"""

## Laberinto 2: 11 columnas × 7 filas (33 × 21 m).
## La segunda línea empieza con un espacio: es la entrada abierta y debe
## conservarse. S está en (1,1); E en (10,5), en el borde este.
## Con start_at_origin, la casilla abierta queda en (-3, 0, 0) y E en (27, 0, 12).
const MAZE_2_MAP: String = """###########
 S    #   #
# ### # # #
# #   # # #
# # ### ###
# #       E
###########"""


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


## Puntos de decisión del Laberinto 2.
##
## (1,1) es la S: correcto ESTE, callejón SUR de 4 casillas.
## (7,5): correcto ESTE, callejón NORTE de 8 casillas en L (4 al norte,
## 2 al este y 2 al sur hasta el fondo).
## La antorcha se monta en el muro contiguo a la salida correcta.
static func maze_2_junctions() -> Array[Dictionary]:
	var junctions: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "EAST", "torch": Vector3(0.9, 1.35, -1.44)},
		{"cell": Vector2i(7, 5), "direction": "EAST", "torch": Vector3(2.4, 1.35, 1.44)},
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


# ---------------------------------------------------------------------------
# Parkour A
# ---------------------------------------------------------------------------
# Coordenadas locales: Entry en X = 0, línea central Z = 0. Todas las
# plataformas tienen la cara superior en Y = 0. El foso queda a Y = -2,5 y se
# sale de él por una rampa que sube hacia el oeste hasta la repisa del pad.

## Plataformas fijas, foso, repisa y paredes de contención.
## kind: "platform" (borde naranja), "floor" (material de foso, sin borde),
##       "wall" (igual que floor, sin borde).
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
			"position": Vector3(16.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "P3",
			"kind": "platform",
			"position": Vector3(27.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "Pasarela",
			"kind": "platform",
			"position": Vector3(32.0, PARKOUR_CENTER_Y, 0.0),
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
			"position": Vector3(14.5, PIT_CENTER_Y, 0.0),
			"size": Vector3(29.0, 0.5, 12.0),
		},
		{
			"name": "ParedNorte",
			"kind": "wall",
			"position": Vector3(14.5, PIT_WALL_CENTER_Y, -6.25),
			"size": Vector3(29.5, PIT_WALL_HEIGHT, 0.5),
		},
		{
			"name": "ParedEste",
			"kind": "wall",
			"position": Vector3(29.25, PIT_WALL_CENTER_Y, 0.0),
			"size": Vector3(0.5, PIT_WALL_HEIGHT, 12.5),
		},
		{
			"name": "ParedOeste",
			"kind": "wall",
			"position": Vector3(-0.25, PIT_WALL_CENTER_Y, 0.0),
			"size": Vector3(0.5, PIT_WALL_HEIGHT, 12.5),
		},
		{
			"name": "ParedSur",
			"kind": "wall",
			"position": Vector3(14.5, PIT_WALL_CENTER_Y, 6.25),
			"size": Vector3(29.5, PIT_WALL_HEIGHT, 0.5),
		},
	]
	return table


## Rampa de regreso dentro del foso: arranca en el suelo (X = 9,5) y sube
## hacia el oeste (yaw 180) hasta el borde este de la repisa (X = 4, Y = 0).
## Pendiente atan(2,5 / 5,5) = 24,4°. Ocupa Z ∈ [2, 5], fuera del paso de M1.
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


## M1 es una lanzadera en X; M2 es una lateral en Z.
## Ambas se detienen el tiempo suficiente para saltar en pausa.
static func parkour_a_moving_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "M1",
			"position": Vector3(7.0, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(4.0, 0.0, 0.0),
			"speed": 1.5,
			"pause_time": 1.0,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
		},
		{
			"name": "M2",
			"position": Vector3(21.5, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
			"travel": Vector3(0.0, 0.0, 4.0),
			"speed": 1.5,
			"pause_time": 0.75,
			"phase": 0.0,
			"centered": true,
			"smooth": false,
		},
	]
	return table


## CP1 en el centro exacto de P3. El origen del checkpoint queda a ras de suelo.
static func parkour_a_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "CP1",
			"position": Vector3(27.0, PARKOUR_TOP_Y, 0.0),
			"yaw_degrees": 0.0,
		},
	]
	return table


## Rieles emisivos sobre el suelo del foso, bajo la trayectoria de M1 y M2.
## Cada riel lleva un poste de 1 m en cada extremo del recorrido.
static func parkour_a_rails() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "RailM1",
			"position": Vector3(9.0, PIT_TOP_Y + 0.05, 0.0),
			"length": 4.0,
			"yaw_degrees": 0.0,
			"posts": true,
			"post_height": 1.0,
		},
		{
			"name": "RailM2",
			"position": Vector3(21.5, PIT_TOP_Y + 0.05, 0.0),
			"length": 4.0,
			"yaw_degrees": 90.0,
			"posts": true,
			"post_height": 1.0,
		},
	]
	return table


## Saltos obligatorios del Parkour A. A5 es continuo (hueco 0).
static func parkour_a_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "A1 Pad a M1", "gap": 1.5, "rise": 0.0},
		{"name": "A2 M1 a P2", "gap": 1.5, "rise": 0.0},
		{"name": "A3 P2 a M2", "gap": 2.0, "rise": 0.0},
		{"name": "A4 M2 a P3", "gap": 2.0, "rise": 0.0},
		{"name": "A5 P3 a pasarela", "gap": 0.0, "rise": 0.0},
	]
	return table


# ---------------------------------------------------------------------------
# Parkour B
# ---------------------------------------------------------------------------
# Coordenadas locales: Entry en X = 0 (borde de CP2), línea central Z = 0.
# CP2, J1, M3 e isla están a Y = 0; J2, M4 y META suben +0,5.

## Plataformas fijas del Parkour B. META lleva borde dorado.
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
			"position": Vector3(7.5, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
		},
		{
			"name": "Isla",
			"kind": "platform",
			"position": Vector3(22.5, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(5.0, PARKOUR_PLATFORM_HEIGHT, 5.0),
		},
		{
			"name": "J2",
			"kind": "platform",
			"position": Vector3(29.0, 0.25, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
		},
		{
			"name": "META",
			"kind": "platform",
			"position": Vector3(40.0, 0.25, 0.0),
			"size": Vector3(4.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
			"edge_material": GOAL_EDGE_MATERIAL,
		},
	]
	return table


## M3 es una lanzadera rápida en X; M4 es una lateral en Z con phase 0,5.
## Ambas se detienen lo suficiente para saltar en pausa.
static func parkour_b_moving_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "M3",
			"position": Vector3(12.5, PARKOUR_CENTER_Y, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(4.0, 0.0, 0.0),
			"speed": 2.0,
			"pause_time": 1.0,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
		},
		{
			"name": "M4",
			"position": Vector3(34.5, 0.25, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 4.0),
			"travel": Vector3(0.0, 0.0, 4.0),
			"speed": 1.5,
			"pause_time": 0.75,
			"phase": 0.5,
			"centered": true,
			"smooth": false,
		},
	]
	return table


## CP2 al inicio del Parkour B y CP3 en el centro de la isla.
static func parkour_b_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "CP2",
			"position": Vector3(2.0, PARKOUR_TOP_Y, 0.0),
			"yaw_degrees": 0.0,
		},
		{
			"name": "CP3",
			"position": Vector3(22.5, PARKOUR_TOP_Y, 0.0),
			"yaw_degrees": 0.0,
		},
	]
	return table


## Rieles violeta flotantes bajo la trayectoria de M3 y M4, sin suelo.
## Los postes de 1 m llegan justo a la cara inferior de cada móvil.
static func parkour_b_rails() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "RailM3",
			"position": Vector3(14.5, -1.5, 0.0),
			"length": 4.0,
			"yaw_degrees": 0.0,
			"posts": true,
			"post_height": 1.0,
		},
		{
			"name": "RailM4",
			"position": Vector3(34.5, -1.0, 0.0),
			"length": 4.0,
			"yaw_degrees": 90.0,
			"posts": true,
			"post_height": 1.0,
		},
	]
	return table


## Saltos obligatorios del Parkour B. B4 es el único con desnivel (+0,5).
static func parkour_b_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "B1 CP2 a J1", "gap": 2.0, "rise": 0.0},
		{"name": "B2 J1 a M3", "gap": 2.0, "rise": 0.0},
		{"name": "B3 M3 a isla", "gap": 2.0, "rise": 0.0},
		{"name": "B4 isla a J2", "gap": 2.0, "rise": 0.5},
		{"name": "B5 J2 a M4", "gap": 2.0, "rise": 0.0},
		{"name": "B6 M4 a META", "gap": 2.0, "rise": 0.0},
	]
	return table


## Meta del Parkour B sobre la plataforma META (superficie en Y = 0,5).
static func parkour_b_goals() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "Meta",
			"position": Vector3(40.0, 0.5, 0.0),
			"yaw_degrees": 0.0,
		},
	]
	return table
