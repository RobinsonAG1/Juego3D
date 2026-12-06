class_name DecorLevel1
extends DecorLevel
## Decoración del Nivel 1: El Patio de Piedra (mañana).
##
## La entrada al templo flota sobre un lecho de niebla matinal. Piedra clara
## con musgo, columnas rotas alrededor y, tras la meta, el portón del templo.
## Todo se ancla a los marcadores y a los mapas de las secciones.

## Altura a la que se montan los murales (ocupan de 1,6 a 2,3 m).
const MURAL_Y: float = 1.95
## Distancia mínima de la decoración a los bordes de una plataforma.
const PLATFORM_CLEARANCE: float = 3.0

@export_group("Nivel 1")
@export_range(0, 200) var pit_grass: int = 90
@export_range(0, 200) var mist_puffs: int = 150
@export var gate_distance: float = 34.0

var _column_index: int = 0


func _build_level() -> void:
	var maze_1: Node3D = level.get_node_or_null("Maze1") as Node3D
	var parkour_a: Node3D = level.get_node_or_null("ParkourA") as Node3D
	var maze_2: Node3D = level.get_node_or_null("Maze2") as Node3D
	var parkour_b: Node3D = level.get_node_or_null("ParkourB") as Node3D
	var info_1: MazeInfo = maze_info(maze_1)
	var info_2: MazeInfo = maze_info(maze_2)

	dress_maze(info_1, "Maze1Dressing")
	paint_floor(info_1, "Maze1Floor")
	dress_maze(info_2, "Maze2Dressing")
	paint_floor(info_2, "Maze2Floor")

	_build_murals(info_1, info_2)
	_build_columns(info_1, info_2)
	_build_pit(parkour_a, "PitA")
	_build_pit(parkour_b, "PitB")
	_build_goal(parkour_b)
	_build_mist(info_1, parkour_b)
	_build_particles(info_1, info_2, parkour_a)

	add_audio("Music", &"Music")
	add_audio("Ambient", &"Ambient")


# --- Murales -----------------------------------------------------------------

func _build_murals(info_1: MazeInfo, info_2: MazeInfo) -> void:
	var south := Vector2i(0, 1)
	if info_1 != null:
		# 1. Inicio: figura caminando hacia una puerta, en el muro que queda a
		#    la izquierda del primer pasillo.
		var first := Vector2i(info_1.start.x + 2, info_1.start.y - 1)
		if info_1.is_wall(first) and info_1.is_free(first + south):
			add_prop("mural", "MuralWalk", wall_mount(info_1, first, south, MURAL_Y), {"pictogram": DecorMural.Pictogram.WALK_TO_DOOR})
		# 2. Antes del Parkour A: figura saltando un hueco, en el último pasillo.
		var last := Vector2i(info_1.goal.x - 2, info_1.goal.y - 1)
		if info_1.is_wall(last) and info_1.is_free(last + south):
			add_prop("mural", "MuralJump", wall_mount(info_1, last, south, MURAL_Y), {"pictogram": DecorMural.Pictogram.JUMP_GAP})
	if info_2 != null:
		# 3. Junto a CP1: pilar que se enciende, en el muro exterior del
		#    Laberinto 2, de frente a quien llega por la pasarela.
		var beside := Vector2i(0, info_2.start.y + 1)
		if info_2.is_wall(beside):
			add_prop("mural", "MuralCheckpoint", wall_mount(info_2, beside, Vector2i(-1, 0), MURAL_Y), {"pictogram": DecorMural.Pictogram.PILLAR_LIGHT})


# --- Columnas alrededor de los laberintos ------------------------------------

func _build_columns(info_1: MazeInfo, info_2: MazeInfo) -> void:
	# Posiciones como fracción del laberinto; "outside" son metros hacia fuera.
	if info_1 != null:
		for spot: Array in [[0.2, -1], [0.55, -1], [0.9, -1], [0.15, 1], [0.5, 1]]:
			_add_islet_column(info_1, spot[0], spot[1])
	if info_2 != null:
		for spot: Array in [[0.5, -1], [0.3, 1], [0.8, 1]]:
			_add_islet_column(info_2, spot[0], spot[1])
		# Arco decorativo junto a la salida del segundo laberinto, fuera de los muros.
		var size: Vector3 = info_2.size()
		var where: Vector3 = info_2.xform * Vector3(size.x + 4.0, -1.4, info_2.cell_size * 1.5)
		_add_islet(where, 2.6)
		add_prop("arch", "ExitArch", Transform3D(info_2.xform.basis * Basis(Vector3.UP, PI * 0.5), where), {"broken": true, "column_height": 3.4})


## Columna sobre un islote de roca que asoma de la niebla, a 3,5 m del muro
## exterior (más de 6 m de cualquier pasillo).
func _add_islet_column(info: MazeInfo, fraction: float, side: int) -> void:
	var size: Vector3 = info.size()
	var z: float = -3.5 if side < 0 else size.z + 3.5
	var where: Vector3 = info.xform * Vector3(size.x * fraction, -1.4, z)
	_column_index += 1
	_add_islet(where, 1.7)
	add_prop("column", "Column%d" % _column_index, Transform3D(info.xform.basis, where), {
		"height": 5.5 if _column_index % 2 == 0 else 6.0,
		"broken": _column_index % 2 == 1,
		"broken_fraction": 0.45 + 0.08 * float(_column_index % 3),
		"seed_value": _column_index,
	})


func _add_islet(top: Vector3, radius: float) -> void:
	add_prop_at("rock", "Islet%d" % _root.get_child_count(), top - Vector3(0.0, radius * 1.25, 0.0), _rng.randf_range(0.0, 360.0), {
		"pieces": 1, "radii": Vector3(radius, radius * 0.78, radius), "jitter": 0.14, "seed_value": _root.get_child_count(),
	})


# --- Fosos de los parkours ---------------------------------------------------

## Tierra, raíces, rocas pequeñas y hierba en el fondo del foso, en una sola
## malla. Nada queda a menos de 3 m de una plataforma ni sobre la rampa.
func _build_pit(section: Node3D, node_name: String) -> void:
	if section == null:
		return
	var floor_rect := Rect2()
	var floor_top: float = 0.0
	var blocked: Array[Rect2] = []
	for entry: Dictionary in section.get("platform_table"):
		var center: Vector3 = entry["position"]
		var size: Vector3 = entry["size"]
		var rect := Rect2(center.x - size.x * 0.5, center.z - size.z * 0.5, size.x, size.z)
		if String(entry.get("kind", "platform")) == "floor":
			floor_rect = rect
			floor_top = center.y + size.y * 0.5
		else:
			blocked.append(rect.grow(PLATFORM_CLEARANCE))
	for entry: Dictionary in section.get("ramp_table"):
		var origin: Vector3 = entry["position"]
		var forward: Vector3 = Basis(Vector3.UP, deg_to_rad(float(entry.get("yaw_degrees", 0.0)))) * Vector3.RIGHT
		var end: Vector3 = origin + forward * float(entry["run"])
		var ramp := Rect2(Vector2(minf(origin.x, end.x), minf(origin.z, end.z)), Vector2(absf(end.x - origin.x), absf(end.z - origin.z)))
		blocked.append(ramp.grow(float(entry.get("width", 3.0)) * 0.5 + 0.6))
	if floor_rect.size == Vector2.ZERO:
		return

	var area: Rect2 = floor_rect.grow(-0.5)
	var moss: Color = _color("moss", Color("#5E7A45"))
	var rock: Color = _color("stone_dark", Color("#8F8A7A"))
	var earth := Color("#8A7B62")
	var root_color := Color("#6E5A45")
	var builder := DecorMeshBuilder.new()
	var xform: Transform3D = section.global_transform

	for i: int in pit_grass:
		var spot: Vector2 = _free_spot(area, blocked)
		if spot.x == INF:
			continue
		DecorVegetation.add_grass(builder, xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top, spot.y)), _rng.randf_range(0.8, 1.3), moss, _rng, 5)
	for i: int in 7:
		var spot: Vector2 = _free_spot(area, blocked)
		if spot.x == INF:
			continue
		# Manchas de tierra: casi planas.
		builder.blob(
			xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top + 0.005, spot.y), Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(_rng.randf_range(0.7, 1.3), 0.015, _rng.randf_range(0.5, 0.9)),
			DecorMeshBuilder.shade(earth, _rng, 0.08), DecorMeshBuilder.SURFACE_OPAQUE, _rng, 0.2, 7, 2
		)
	for i: int in 6:
		var spot: Vector2 = _free_spot(area, blocked)
		if spot.x == INF:
			continue
		builder.blob(
			xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top + 0.08, spot.y), Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(_rng.randf_range(0.22, 0.4), _rng.randf_range(0.14, 0.24), _rng.randf_range(0.2, 0.34)),
			DecorMeshBuilder.shade(rock, _rng, 0.1), DecorMeshBuilder.SURFACE_OPAQUE, _rng, 0.2
		)
	for i: int in 4:
		var spot: Vector2 = _free_spot(area, blocked)
		if spot.x == INF:
			continue
		# Raíces: cilindros finos tumbados en el suelo.
		builder.cylinder(
			xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top + 0.05, spot.y), Vector3(0.0, _rng.randf_range(0.0, 360.0), 86.0)),
			0.07, 0.03, _rng.randf_range(1.0, 1.8), 5, DecorMeshBuilder.shade(root_color, _rng, 0.1)
		)
	_add_mesh(node_name, builder.commit())


## Punto al azar del rectángulo que no cae en ninguna zona bloqueada.
func _free_spot(area: Rect2, blocked: Array[Rect2]) -> Vector2:
	for attempt: int in 12:
		var spot := Vector2(
			_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y)
		)
		var free: bool = true
		for rect: Rect2 in blocked:
			if rect.has_point(spot):
				free = false
				break
		if free:
			return spot
	return Vector2(INF, INF)


# --- Meta y portón -----------------------------------------------------------

func _build_goal(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
	if exit_marker == null:
		return
	var forward: Vector3 = parkour_b.global_transform.basis.x.normalized()
	var side: Vector3 = parkour_b.global_transform.basis.z.normalized()
	var exit_point: Vector3 = exit_marker.global_position
	var pit_y: float = parkour_b.global_position.y - 2.0

	# Dos columnas enmarcan el portal dorado, justo detrás del Mirador.
	for flip: float in [-1.0, 1.0]:
		var where: Vector3 = exit_point + forward * 2.6 + side * flip * 2.4
		where.y = pit_y
		add_prop("column", "GoalColumn%s" % ("L" if flip < 0.0 else "R"), Transform3D(parkour_b.global_transform.basis.orthonormalized(), where), {"height": 6.0})

	# Landmark: el portón del templo, de cara al jugador.
	var gate_basis := Basis(Vector3.UP, atan2(-forward.x, -forward.z))
	var gate_position: Vector3 = exit_point + forward * gate_distance
	gate_position.y = pit_y - 4.0
	var gate: DecorGate = add_prop("gate", "TempleGate", Transform3D(gate_basis, gate_position)) as DecorGate

	# Adelanto del Nivel 2: siluetas de ruinas de arenisca dentro del vano,
	# recortadas contra el resplandor ámbar. Conservan su paleta (use_theme).
	var sandstone := Color("#7E6A4C")
	for flip: float in [-1.0, 1.0]:
		add_prop("column", "RuinSilhouette%s" % ("L" if flip < 0.0 else "R"),
			Transform3D(gate_basis, gate_position + gate_basis * Vector3(flip * gate.door_width * 0.27, 0.0, -0.6)), {
				"height": 6.0, "radius": 0.7, "broken": flip > 0.0, "rubble_count": 0, "use_theme": false,
				"stone_color": sandstone, "dark_color": sandstone.darkened(0.15), "cast_shadows": false,
			}).scale = Vector3.ONE * 2.2


# --- Niebla y partículas -----------------------------------------------------

## Lecho de niebla bajo todo el nivel: el vacío se lee como niebla, no como
## un fondo vacío. Un solo MultiMesh.
func _build_mist(info_1: MazeInfo, parkour_b: Node3D) -> void:
	if info_1 == null or parkour_b == null or mist_puffs <= 0:
		return
	var from: Vector3 = info_1.corner()
	var to: Vector3 = parkour_b.get_node("Exit").global_position
	var center: Vector3 = (from + to) * 0.5
	# Por encima del plano de la KillZone y por debajo del suelo de los fosos.
	center.y = from.y - 3.35
	var span: Vector3 = (to - from).abs()
	add_prop_at("clouds", "MistBed", center, 0.0, {
		"count": mist_puffs,
		"area": Vector3(span.x + 90.0, 0.6, span.z + 80.0),
		"puff_radii": Vector3(7.0, 0.65, 5.5),
		"scale_range": Vector2(0.8, 1.5),
		"seed_value": seed_value,
	})


func _build_particles(info_1: MazeInfo, info_2: MazeInfo, parkour_a: Node3D) -> void:
	var dust := Color(1.0, 0.97, 0.88, 0.55)
	if info_1 != null:
		var size: Vector3 = info_1.size()
		# Motas de polvo en la luz, sobre el primer laberinto.
		add_particles("DustMaze1", info_1.xform * Vector3(size.x * 0.5, 1.7, size.z * 0.5), Vector3(size.x * 0.5, 1.2, size.z * 0.5), 48, dust, 0.05, 10.0, Vector3(0.0, 0.01, 0.0))
		# Mariposas lejanas, fuera del laberinto.
		add_particles("Butterflies", info_1.xform * Vector3(size.x * 0.5, 3.0, -11.0), Vector3(size.x * 0.4, 1.5, 3.0), 14, Color("#F3EBD3"), 0.14, 6.0, Vector3.ZERO, 0.6)
	if info_2 != null:
		var size_2: Vector3 = info_2.size()
		add_particles("DustMaze2", info_2.xform * Vector3(size_2.x * 0.5, 1.7, size_2.z * 0.5), Vector3(size_2.x * 0.5, 1.2, size_2.z * 0.5), 24, dust, 0.05, 10.0, Vector3(0.0, 0.01, 0.0))
	if parkour_a != null:
		# Hojas sueltas que caen al fondo del foso, lejos de las plataformas.
		add_particles("Leaves", parkour_a.global_transform * Vector3(8.0, 2.5, 5.8), Vector3(8.0, 2.0, 1.0), 10, Color(0.49, 0.54, 0.35, 0.9), 0.12, 9.0, Vector3(0.05, -0.1, 0.0), 0.2)
