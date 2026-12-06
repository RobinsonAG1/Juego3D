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


## Laberinto 2 — «El Patio de los Pinchos»: 15 × 11 casillas (45 × 33 m), a
## Y = 3,5 en el nivel ensamblado. La segunda línea empieza con un espacio: es
## la entrada oeste abierta, que continúa la Pasarela del Parkour A.
## S en (1,1) y E en (14,9). Pinchos X1 (5,5) y X2 (11,3); muro bajo W3 (4,7).
## El muro de (8,9) cierra el atajo: W3 solo lleva a un callejón y el único
## camino a la E es el largo, por los dos pinchos (ajuste tras la prueba manual).
## Con start_at_origin, la Entry queda en (-3, 0, 0) y E en (39, 0, 24).
const MAZE_2_MAP: String = """###############
 S#   #       #
# # ### ##### #
# #     #  X  #
# ####### ### #
# #  X    # # #
# # ####### # #
#   =     #   #
##### # ### ###
#     # #     E
###############"""

const SPIKE_SYMBOL: String = "X"
## Ritmo de los pinchos del Laberinto 2: ciclo de 2,0 s, más rápido que el de
## la escena (3,0 s), para que suban y bajen casi sin parar y haya que elegir
## el momento de cruzar. Quedan 1,3 s sin pinchos arriba por ciclo.
const SPIKE_DOWN_TIME: float = 1.0
const SPIKE_WARNING_TIME: float = 0.3
const SPIKE_UP_TIME: float = 0.7
## Desfase entre las dos trampas (medio ciclo): X2 está arriba cuando X1 está
## abajo.
const SPIKE_OFFSET: float = 1.0


## Guías del Laberinto 2: la S y cada cruce del recorrido andando. El atajo
## de W3 no lleva flecha.
static func maze_2_guides() -> Array[Dictionary]:
	var guides: Array[Dictionary] = [
		{"cell": Vector2i(1, 1), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(13, 3), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(11, 7), "direction": "SOUTH", "phase": 1},
		{"cell": Vector2i(11, 9), "direction": "EAST", "phase": 1},
	]
	return guides


## Desfase del reloj de cada trampa de pinchos (celda → segundos).
static func maze_2_spike_offsets() -> Dictionary:
	return {
		Vector2i(5, 5): 0.0,
		Vector2i(11, 3): SPIKE_OFFSET,
	}


## Tiempos de las trampas de pinchos del Laberinto 2 (propiedades de SpikeTrap).
static func maze_2_spike_timing() -> Dictionary:
	return {
		"down_time": SPIKE_DOWN_TIME,
		"warning_time": SPIKE_WARNING_TIME,
		"up_time": SPIKE_UP_TIME,
	}


## CP3 en la casilla de entrada: un pincho devuelve aquí y no al Bastión.
static func maze_2_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "CP3", "cell": Vector2i(0, 1), "yaw_degrees": 0.0},
	]
	return table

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
## sin contar S, E ni las entradas abiertas del borde del mapa.
static func count_dead_ends(rows: PackedStringArray) -> int:
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	var count: int = 0
	for cell: Vector2i in walkable_cells(rows, true, false):
		var on_border: bool = (
			cell.x == 0 or cell.y == 0 or cell.y == rows.size() - 1 or cell.x == rows[cell.y].length() - 1
		)
		if cell != start and cell != goal and not on_border and degree(rows, cell, true, false) == 1:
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


# ---------------------------------------------------------------------------
# Parkour A — «Las Murallas» (vacío real)
# ---------------------------------------------------------------------------
# Coordenadas locales: Y = 0 es la cara superior de PlataformaCP1 (la salida
# del Laberinto 1). No hay foso: caer lleva a la KillZone local (Y = -6) y se
# reaparece en CP1 o CP2.
#
# Recorrido en X: CP1 [0, 4] · P1 [6,5, 9,5] · P2 [11,5, 17,5] (barredora) ·
# C1 [19,5, 22,5] · C2 [24,5, 27,5] · P3 [29,5, 33,5] (T1 en [31,5, 33,5]) ·
# Bastión [34,5, 44,5] (péndulo en 40, CP2 en 43) · Pasarela [44,5, 50,5].

const PARKOUR_PLATFORM_HEIGHT: float = 0.5
## Velocidad de los trampolines (vértice 3,84 m), como en el Nivel 4.
const JUMP_PAD_VELOCITY: float = 13.0
## Altura de la cara superior del Bastión y de la Pasarela.
const RAMPART_TOP_Y: float = 3.5
## El Bastión es un lienzo de muralla macizo hasta Y = -2,5 (6 m de alto).
const RAMPART_BOTTOM_Y: float = -2.5
const A_KILL_Y: float = -6.0


## Plataforma fija de 0,5 m de grosor con la cara superior en "top_y".
static func _slab(slab_name: String, center_x: float, size_x: float, size_z: float, top_y: float) -> Dictionary:
	return {
		"name": slab_name,
		"kind": "platform",
		"position": Vector3(center_x, top_y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
		"size": Vector3(size_x, PARKOUR_PLATFORM_HEIGHT, size_z),
	}


## Plataformas fijas. El Bastión es un bloque macizo de muralla.
static func parkour_a_platforms() -> Array[Dictionary]:
	var rampart_height: float = RAMPART_TOP_Y - RAMPART_BOTTOM_Y
	var table: Array[Dictionary] = [
		_slab("PlataformaCP1", 2.0, 4.0, 4.0, 0.0),
		_slab("P1", 8.0, 3.0, 3.0, 0.0),
		_slab("P2", 14.5, 6.0, 6.0, 0.0),
		_slab("P3", 31.5, 4.0, 4.0, 0.5),
		{
			"name": "Bastion",
			"kind": "platform",
			"position": Vector3(39.5, RAMPART_BOTTOM_Y + rampart_height * 0.5, 0.0),
			"size": Vector3(10.0, rampart_height, 4.0),
		},
		_slab("Pasarela", 47.5, 6.0, 3.0, RAMPART_TOP_Y),
	]
	return table


## Frágiles C1 y C2 (tiempos de su escena: 0,7 s hasta caer, 3 s en volver).
static func parkour_a_crumbling() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "C1", "position": Vector3(21.0, -PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0), "size": Vector3(3.0, 0.5, 3.0)},
		{"name": "C2", "position": Vector3(26.0, -PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0), "size": Vector3(3.0, 0.5, 3.0)},
	]
	return table


## Trampolín T1: 2 × 2, con el borde lejano a ras del borde este de P3.
static func parkour_a_jump_pads() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "T1",
			"position": Vector3(32.5, 0.5, 0.0),
			"size": Vector3(2.0, 0.1, 2.0),
			"launch_velocity": JUMP_PAD_VELOCITY,
		},
	]
	return table


## CP1 al principio y CP2 en el extremo este del Bastión, pasado el péndulo.
static func parkour_a_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "CP1", "position": Vector3(2.0, 0.0, 0.0), "yaw_degrees": 0.0},
		{"name": "CP2", "position": Vector3(43.0, RAMPART_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table


## Barredora en el centro de P2 y péndulo sobre el Bastión, oscilando a lo
## ancho (plano YZ): se cruza en X por una franja de 1,1 m.
static func parkour_a_hazards() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "Barredora", "kind": "sweeper", "position": Vector3(14.5, 0.0, 0.0)},
		{"name": "Pendulo", "kind": "pendulum", "position": Vector3(40.0, RAMPART_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table


## Saltos obligatorios del Parkour A. A6 es con trampolín; A7 es continuo.
static func parkour_a_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "A1 CP1 a P1", "gap": 2.5, "rise": 0.0},
		{"name": "A2 P1 a P2", "gap": 2.0, "rise": 0.0},
		{"name": "A3 P2 a C1", "gap": 2.0, "rise": 0.0},
		{"name": "A4 C1 a C2", "gap": 2.0, "rise": 0.0},
		{"name": "A5 C2 a P3", "gap": 2.0, "rise": 0.5},
		{"name": "A6 T1 a Bastión (trampolín)", "gap": 1.0, "rise": 3.0, "launch_velocity": JUMP_PAD_VELOCITY},
		{"name": "A7 Bastión a Pasarela", "gap": 0.0, "rise": 0.0},
	]
	return table


# ---------------------------------------------------------------------------
# Parkour B — «La Escalera del Eclipse» (vacío real)
# ---------------------------------------------------------------------------
# Coordenadas locales: Y = 0 es la cara superior de PlataformaCP4 (Y = 3,5 en
# el nivel). Caer lleva a la KillZone local (Y = -6) y se reaparece en CP4,
# CP5 o CP6.
#
# Recorrido en X: CP4 [0, 4] · M8 [6, 9] → [10, 13] · J1 [15, 19] · J2 [21, 27]
# (barredora) · Rellano [29, 32] · E3 [33,5, 36,5] · Isla [38, 43] (CP5) ·
# C3 [45, 48] · C4 [50, 53] · C5 [55,5, 58,5] · J3 [60,5, 64,5] (T2 en
# [62,5, 64,5]) · Puerta [65,5, 79,5] (CP6, péndulos en 72 y 76) ·
# CUMBRE [81,5, 87,5] (meta final).

const GOAL_EDGE_MATERIAL: Material = preload("res://assets/materials/mat_goal.tres")
## Alturas de las caras superiores del Parkour B.
const B_LOW_TOP_Y: float = 0.0
const B_STEP_TOP_Y: float = 0.5
const B_ISLAND_TOP_Y: float = 3.0
const B_GATE_TOP_Y: float = 6.0
## La Puerta del Eclipse es un bloque macizo desde Y = 0 (6 m de muro): el
## salto con trampolín nunca puede pasar por debajo.
const B_GATE_BOTTOM_Y: float = 0.0
const B_KILL_Y: float = -6.0
## Desfase del segundo péndulo de la Puerta: un cuarto de periodo (0,6 s).
const GATE_PENDULUM_OFFSET: float = 0.6


## Plataformas fijas. La Puerta es maciza y la CUMBRE lleva borde dorado.
static func parkour_b_platforms() -> Array[Dictionary]:
	var gate_height: float = B_GATE_TOP_Y - B_GATE_BOTTOM_Y
	var summit: Dictionary = _slab("CUMBRE", 84.5, 6.0, 6.0, B_GATE_TOP_Y)
	summit["edge_material"] = GOAL_EDGE_MATERIAL
	var table: Array[Dictionary] = [
		_slab("PlataformaCP4", 2.0, 4.0, 4.0, B_LOW_TOP_Y),
		_slab("J1", 17.0, 4.0, 4.0, B_STEP_TOP_Y),
		_slab("J2", 24.0, 6.0, 6.0, B_STEP_TOP_Y),
		_slab("Rellano", 30.5, 3.0, 3.0, B_STEP_TOP_Y),
		_slab("Isla", 40.5, 5.0, 5.0, B_ISLAND_TOP_Y),
		_slab("J3", 62.5, 4.0, 4.0, B_ISLAND_TOP_Y),
		{
			"name": "Puerta",
			"kind": "platform",
			"position": Vector3(72.5, B_GATE_BOTTOM_Y + gate_height * 0.5, 0.0),
			"size": Vector3(14.0, gate_height, 4.0),
		},
		summit,
	]
	return table


## M8: lanzadera en X de CP4 a J1 (pausas de 0,75 s > 0,68 s de salto).
## E3: elevador del Rellano (Y = 0,5) a la Isla (Y = 3); ciclo de 6,4 s.
static func parkour_b_moving_platforms() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "M8",
			"position": Vector3(7.5, B_LOW_TOP_Y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(4.0, 0.0, 0.0),
			"speed": 2.0,
			"pause_time": 0.75,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
		},
		{
			"name": "E3",
			"position": Vector3(35.0, B_STEP_TOP_Y - PARKOUR_PLATFORM_HEIGHT * 0.5, 0.0),
			"size": Vector3(3.0, PARKOUR_PLATFORM_HEIGHT, 3.0),
			"travel": Vector3(0.0, B_ISLAND_TOP_Y - B_STEP_TOP_Y, 0.0),
			"speed": 1.25,
			"pause_time": 1.2,
			"phase": 0.0,
			"centered": false,
			"smooth": false,
			"elevator": true,
		},
	]
	return table


## Frágiles C3, C4 y C5: tres seguidas, el máximo permitido. C4 → C5 es el
## salto más exigente del juego (2,5 m).
static func parkour_b_crumbling() -> Array[Dictionary]:
	var y: float = B_ISLAND_TOP_Y - PARKOUR_PLATFORM_HEIGHT * 0.5
	var table: Array[Dictionary] = [
		{"name": "C3", "position": Vector3(46.5, y, 0.0), "size": Vector3(3.0, 0.5, 3.0)},
		{"name": "C4", "position": Vector3(51.5, y, 0.0), "size": Vector3(3.0, 0.5, 3.0)},
		{"name": "C5", "position": Vector3(57.0, y, 0.0), "size": Vector3(3.0, 0.5, 3.0)},
	]
	return table


## Trampolín T2: 2 × 2, con el borde lejano a ras del borde este de J3.
static func parkour_b_jump_pads() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{
			"name": "T2",
			"position": Vector3(63.5, B_ISLAND_TOP_Y, 0.0),
			"size": Vector3(2.0, 0.1, 2.0),
			"launch_velocity": JUMP_PAD_VELOCITY,
		},
	]
	return table


## CP4 al principio, CP5 en la Isla (tras el elevador) y CP6 en la Puerta,
## antes de los péndulos.
static func parkour_b_checkpoints() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "CP4", "position": Vector3(2.0, B_LOW_TOP_Y, 0.0), "yaw_degrees": 0.0},
		{"name": "CP5", "position": Vector3(40.5, B_ISLAND_TOP_Y, 0.0), "yaw_degrees": 0.0},
		{"name": "CP6", "position": Vector3(67.0, B_GATE_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table


## Barredora en el centro de J2 y los dos péndulos de la Puerta, oscilando a
## lo ancho y desfasados un cuarto de periodo.
static func parkour_b_hazards() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "Barredora", "kind": "sweeper", "position": Vector3(24.0, B_STEP_TOP_Y, 0.0)},
		{"name": "Pendulo1", "kind": "pendulum", "position": Vector3(72.0, B_GATE_TOP_Y, 0.0), "yaw_degrees": 0.0},
		{
			"name": "Pendulo2",
			"kind": "pendulum",
			"position": Vector3(76.0, B_GATE_TOP_Y, 0.0),
			"yaw_degrees": 0.0,
			"time_offset": GATE_PENDULUM_OFFSET,
		},
	]
	return table


## Saltos obligatorios del Parkour B. B11 es con trampolín.
static func parkour_b_jumps() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "B1 CP4 a M8 (pausa)", "gap": 2.0, "rise": 0.0},
		{"name": "B2 M8 (pausa lejana) a J1", "gap": 2.0, "rise": 0.5},
		{"name": "B3 J1 a J2", "gap": 2.0, "rise": 0.0},
		{"name": "B4 J2 a Rellano", "gap": 2.0, "rise": 0.0},
		{"name": "B5 Rellano a E3 (abajo)", "gap": 1.5, "rise": 0.0},
		{"name": "B6 E3 (arriba) a Isla", "gap": 1.5, "rise": 0.0},
		{"name": "B7 Isla a C3", "gap": 2.0, "rise": 0.0},
		{"name": "B8 C3 a C4", "gap": 2.0, "rise": 0.0},
		{"name": "B9 C4 a C5", "gap": 2.5, "rise": 0.0},
		{"name": "B10 C5 a J3", "gap": 2.0, "rise": 0.0},
		{"name": "B11 T2 a Puerta (trampolín)", "gap": 1.0, "rise": 3.0, "launch_velocity": JUMP_PAD_VELOCITY},
		{"name": "B12 Puerta a CUMBRE", "gap": 2.0, "rise": 0.0},
	]
	return table


## Meta final en el centro de la CUMBRE.
static func parkour_b_goals() -> Array[Dictionary]:
	var table: Array[Dictionary] = [
		{"name": "Meta", "position": Vector3(84.5, B_GATE_TOP_Y, 0.0), "yaw_degrees": 0.0},
	]
	return table
