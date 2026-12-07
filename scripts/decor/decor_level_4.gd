class_name DecorLevel4
extends DecorLevel
## Decoración del Nivel 4: Los Jardines Colgantes (mañana).
##
## Terrazas ajardinadas que suben hacia el cielo. Setos con flores, guirnaldas
## que cuelgan de los bordes, árboles y columnas blancas sobre islotes, una
## fuente, un mar de nubes debajo y un templete tras la meta. La luz y los
## setos del nivel no cambian. Todo se ancla a los marcadores y a las tablas.

const MURAL_Y: float = 1.95

@export_group("Nivel 4")
## Probabilidad de flores sobre cada bloque de seto.
@export_range(0.0, 1.0, 0.05) var flower_density: float = 0.55
## Probabilidad de guirnalda en cada cara exterior del laberinto.
@export_range(0.0, 1.0, 0.05) var garland_density: float = 0.5
@export_range(0, 200) var pit_grass: int = 80
@export_range(0, 200) var sea_puffs: int = 170
@export var landmark_distance: float = 34.0


func _build_level() -> void:
	var maze_1: Node3D = level.get_node_or_null("Maze1") as Node3D
	var parkour_a: Node3D = level.get_node_or_null("ParkourA") as Node3D
	var maze_2: Node3D = level.get_node_or_null("Maze2") as Node3D
	var parkour_b: Node3D = level.get_node_or_null("ParkourB") as Node3D
	var info_1: MazeInfo = maze_info(maze_1)
	var info_2: MazeInfo = maze_info(maze_2)

	for pair: Array in [[info_1, "Maze1"], [info_2, "Maze2"]]:
		var info: MazeInfo = pair[0]
		if info == null:
			continue
		dress_maze(info, "%sDressing" % pair[1])
		_build_flowers(info, "%sFlowers" % pair[1])
		_build_garlands(info, "%sGarlands" % pair[1])
	_build_gardens(info_1, info_2)
	_build_murals(info_1)
	_build_pit(parkour_a, "PitA")
	_build_terrace_garden(parkour_a)
	_build_sky_stairs(parkour_b)
	_build_horizon(parkour_b)
	_build_clouds(info_1, parkour_b)
	_build_particles(info_1, info_2, parkour_a, parkour_b)

	add_audio("Music", &"Music")
	add_audio("Ambient", &"Ambient")


# --- Setos -------------------------------------------------------------------

## Flores pálidas encima de los setos. Nada baja de la cara superior.
func _build_flowers(info: MazeInfo, node_name: String) -> void:
	var colors: Array[Color] = [_color("petal", Color("#F2CCD1")), _color("trim", Color("#F7F5EB")), Color("#F0E3B8")]
	var builder := DecorMeshBuilder.new()
	var up: Vector3 = info.xform.basis.y
	for z: int in info.height:
		for x: int in info.width:
			var cell := Vector2i(x, z)
			if not info.is_wall(cell) or _rng.randf() > flower_density:
				continue
			var color: Color = colors[_rng.randi() % colors.size()]
			for i: int in _rng.randi_range(3, 6):
				var offset: Vector3 = info.xform.basis * Vector3(_rng.randf_range(-1.2, 1.2), 0.0, _rng.randf_range(-1.2, 1.2))
				builder.box(
					Transform3D(info.xform.basis * Basis(Vector3.UP, _rng.randf_range(0.0, TAU)), info.center(cell) + up * (info.wall_height + 0.1) + offset),
					Vector3(0.16, 0.07, 0.16), DecorMeshBuilder.shade(color, _rng, 0.04)
				)
	if builder.get_triangle_count() > 0:
		_add_mesh(node_name, builder.commit())


## Guirnaldas que cuelgan por fuera del laberinto, lejos de la entrada y la salida.
func _build_garlands(info: MazeInfo, node_name: String) -> void:
	var leaf: Color = _color("moss", Color("#668F54"))
	var builder := DecorMeshBuilder.new()
	var directions: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for z: int in info.height:
		for x: int in info.width:
			var cell := Vector2i(x, z)
			if not info.is_wall(cell) or _near(cell, info.start, 3) or _near(cell, info.goal, 3):
				continue
			for direction: Vector2i in directions:
				if info.in_bounds(cell + direction) or _rng.randf() > garland_density:
					continue
				DecorVegetation.add_vine(
					builder, wall_mount(info, cell, direction, _rng.randf_range(0.8, 2.2), _rng.randf_range(-1.0, 1.0)) * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 2.2), Vector3.ZERO),
					_rng.randf_range(1.2, 2.6) / 2.2, 1.0, DecorMeshBuilder.shade(leaf, _rng, 0.08), _rng
				)
	if builder.get_triangle_count() > 0:
		_add_mesh(node_name, builder.commit())


func _near(cell: Vector2i, other: Vector2i, reach: int) -> bool:
	return absi(cell.x - other.x) <= reach and absi(cell.y - other.y) <= reach


# --- Jardines alrededor de los laberintos ------------------------------------

func _build_gardens(info_1: MazeInfo, info_2: MazeInfo) -> void:
	var spots: Array = []
	if info_1 != null:
		spots.append_array([
			[info_1, 0.12, -1, "tree"], [info_1, 0.45, -1, "column"], [info_1, 0.8, -1, "tree"],
			[info_1, 0.25, 1, "column"], [info_1, 0.55, 1, "tree"], [info_1, 0.86, 1, "tree"],
		])
	if info_2 != null:
		spots.append_array([[info_2, 0.3, -1, "tree"], [info_2, 0.72, -1, "column"], [info_2, 0.25, 1, "tree"], [info_2, 0.65, 1, "tree"]])
	for i: int in spots.size():
		var info: MazeInfo = spots[i][0]
		var where: Vector3 = outside_point(info, spots[i][1], spots[i][2], _rng.randf_range(4.0, 6.0), -0.8)
		_add_garden(where, String(spots[i][3]), i)


## Islote ajardinado con un árbol o una columna blanca con arbusto.
func _add_garden(where: Vector3, kind: String, index: int) -> void:
	add_islet(where, _rng.randf_range(2.0, 2.8))
	var ground: Vector3 = where - Vector3(0.0, 0.25, 0.0)
	if kind == "tree":
		add_prop_at("tree", "Tree%d" % index, ground, 0.0, {
			"height": _rng.randf_range(4.2, 5.6), "canopy_radius": _rng.randf_range(1.5, 1.9), "blossoms": 10 if index % 2 == 0 else 0, "seed_value": index + 1,
		})
	else:
		add_prop_at("column", "GardenColumn%d" % index, ground, 0.0, {"height": 4.0, "broken": index % 4 == 1, "seed_value": index + 1})
		add_prop_at("vegetation", "GardenBush%d" % index, ground + Vector3(0.9, 0.0, 0.3), 0.0, {"kind": DecorVegetation.Kind.BUSH, "size": 1.3, "seed_value": index + 1})


# --- Murales -----------------------------------------------------------------

func _build_murals(info_1: MazeInfo) -> void:
	if info_1 == null:
		return
	var south := Vector2i(0, 1)
	# 1. Muro bajo: en el seto a la izquierda del primer pasillo, junto al
	#    primer atajo.
	var first := Vector2i(info_1.start.x + 2, info_1.start.y - 1)
	if info_1.is_wall(first) and info_1.is_free(first + south):
		add_prop("mural", "MuralLowWall", wall_mount(info_1, first, south, MURAL_Y), {"pictogram": DecorMural.Pictogram.LOW_WALL})
	# 2. Trampolín: de frente al final del Laberinto 1, antes del primero.
	#    El camino más corto llega por un atajo, así que no sirve el "muro de
	#    frente": se usa el seto del fondo del último pasillo que baja a la E.
	var last := Vector2i(info_1.goal.x - 1, info_1.goal.y + 1)
	if info_1.is_wall(last) and info_1.is_free(last - south) and info_1.is_free(last - south * 2):
		add_prop("mural", "MuralJumpPad", wall_mount(info_1, last, -south, MURAL_Y), {"pictogram": DecorMural.Pictogram.JUMP_PAD})


# --- Parkour A: foso y fuente ------------------------------------------------

## Césped, flores y matas en el foso, a 3 m o más de plataformas, pilares,
## trampolín, elevador y rampa.
func _build_pit(section: Node3D, node_name: String) -> void:
	if section == null:
		return
	var layout: Dictionary = pit_layout(section)
	if layout.is_empty():
		return
	var area: Rect2 = layout["area"]
	var floor_top: float = layout["floor_top"]
	var blocked: Array = layout["blocked"]
	var leaf: Color = _color("moss", Color("#668F54"))
	var petal: Color = _color("petal", Color("#F2CCD1"))
	var builder := DecorMeshBuilder.new()
	var xform: Transform3D = section.global_transform
	# Manchas de hierba corta y flores caídas: planas, van en cualquier parte.
	for i: int in 16:
		var spot := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		builder.blob(
			xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top + 0.005, spot.y), Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(_rng.randf_range(0.8, 1.6), 0.012, _rng.randf_range(0.6, 1.1)),
			DecorMeshBuilder.shade(leaf.darkened(0.12) if i % 4 != 0 else petal, _rng, 0.06), DecorMeshBuilder.SURFACE_OPAQUE, _rng, 0.2, 7, 2
		)
	for i: int in pit_grass:
		var spot: Vector2 = free_spot(area, blocked)
		if spot.x == INF:
			continue
		DecorVegetation.add_grass(builder, xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top, spot.y)), _rng.randf_range(0.8, 1.3), leaf, _rng, 5)
	for i: int in 10:
		var spot: Vector2 = free_spot(area, blocked)
		if spot.x == INF:
			continue
		builder.blob(
			xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top + 0.2, spot.y), Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(_rng.randf_range(0.3, 0.5), _rng.randf_range(0.25, 0.4), _rng.randf_range(0.3, 0.45)),
			DecorMeshBuilder.shade(leaf, _rng, 0.1), DecorMeshBuilder.SURFACE_OPAQUE, _rng, 0.2, 5, 2
		)
	_add_mesh(node_name, builder.commit())


## Una fuente y dos jardines flotando junto a las terrazas, a 9 m o más.
func _build_terrace_garden(parkour_a: Node3D) -> void:
	if parkour_a == null:
		return
	var xform: Transform3D = parkour_a.global_transform
	var fountain: Vector3 = xform * Vector3(7.0, -0.9, -12.5)
	add_islet(fountain + Vector3(0.0, 0.1, 0.0), 3.6)
	add_prop_at("fountain", "Fountain", fountain, 0.0)
	_add_garden(xform * Vector3(19.0, 1.4, -13.5), "tree", 30)
	_add_garden(xform * Vector3(28.0, 2.8, 13.0), "tree", 31)


# --- Parkour B: jardines que suben -------------------------------------------

func _build_sky_stairs(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
	if exit_marker == null:
		return
	var length: float = exit_marker.position.x
	var rise: float = exit_marker.position.y
	var kinds: Array[String] = ["tree", "column", "tree", "tree", "column", "tree", "tree"]
	for i: int in kinds.size():
		var fraction: float = 0.1 + 0.14 * float(i)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_add_garden(
			parkour_b.global_transform * Vector3(length * fraction, rise * fraction + _rng.randf_range(-2.5, 1.0), side * _rng.randf_range(14.0, 22.0)),
			kinds[i], 40 + i
		)


# --- Horizonte: templete y ciudadela -----------------------------------------

func _build_horizon(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
	if exit_marker == null:
		return
	var forward: Vector3 = parkour_b.global_transform.basis.x.normalized()
	var lateral: Vector3 = parkour_b.global_transform.basis.z.normalized()
	var base: Vector3 = exit_marker.global_position + forward * landmark_distance - Vector3(0.0, 4.0, 0.0)
	# Landmark: un templete blanco sobre la terraza más alta.
	add_islet(base + Vector3(0.0, 0.3, 0.0), 9.5)
	add_prop_at("pavilion", "Pavilion", base, 0.0)
	for side: float in [-1.0, 1.0]:
		add_prop_at("tree", "PavilionTree%d" % int(side), base + lateral * side * 8.0 + forward * 1.5 - Vector3(0.0, 0.4, 0.0), 0.0, {
			"height": 5.5, "canopy_radius": 2.0, "blossoms": 12, "seed_value": 60 + int(side),
		})
	# Adelanto del Nivel 5: la ciudadela, lejos, con el eclipse empezando.
	var far: Vector3 = exit_marker.global_position + forward * 105.0 + lateral * 58.0 + Vector3(0.0, 2.0, 0.0)
	add_islet(far + Vector3(0.0, 0.5, 0.0), 14.0)
	add_prop("citadel", "Citadel", Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)), far), {"use_theme": false})


# --- Nubes y partículas ------------------------------------------------------

func _build_clouds(info_1: MazeInfo, parkour_b: Node3D) -> void:
	if info_1 == null or parkour_b == null:
		return
	var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
	if exit_marker == null:
		return
	var from: Vector3 = info_1.corner()
	var to: Vector3 = exit_marker.global_position
	var span: Vector3 = (to - from).abs()
	# Mar de nubes bajo todo el nivel, por debajo del foso.
	if sea_puffs > 0:
		add_prop_at("clouds", "CloudSea", Vector3((from.x + to.x) * 0.5, from.y - 5.2, (from.z + to.z) * 0.5), 0.0, {
			"count": sea_puffs, "area": Vector3(span.x + 130.0, 1.0, span.z + 110.0),
			"puff_radii": Vector3(10.0, 0.9, 8.0), "scale_range": Vector2(0.8, 1.5), "seed_value": seed_value,
		})
	# Otro banco justo bajo La Escalera del Viento, sobre su zona de caída.
	add_prop_at("clouds", "CloudsVoid", parkour_b.global_transform * Vector3(exit_marker.position.x * 0.5, -4.3, 0.0), 0.0, {
		"count": 90, "area": Vector3(exit_marker.position.x + 50.0, 0.6, 70.0),
		"puff_radii": Vector3(9.0, 0.7, 7.0), "scale_range": Vector2(0.8, 1.4), "seed_value": seed_value + 1,
	})
	# Fondo liso justo debajo: tapa la zona de caída entre las nubes.
	add_void_bed("CloudsVoidFloor", parkour_b.global_transform * Vector3(exit_marker.position.x * 0.5, -4.7, 0.0), Vector3(exit_marker.position.x + 74.0, 0.2, 94.0), _color("cloud", Color("#CCDBF0")))
	# Nubes altas y lejanas a los dos lados.
	for side: float in [-1.0, 1.0]:
		add_prop_at("clouds", "SkyClouds%d" % int(side), Vector3((from.x + to.x) * 0.5, to.y + 14.0, (from.z + to.z) * 0.5 + side * 95.0), 0.0, {
			"count": 9, "area": Vector3(span.x + 60.0, 12.0, 30.0),
			"puff_radii": Vector3(9.0, 2.6, 6.0), "scale_range": Vector2(0.7, 1.4), "seed_value": seed_value + 2 + int(side),
		})


func _build_particles(info_1: MazeInfo, info_2: MazeInfo, parkour_a: Node3D, parkour_b: Node3D) -> void:
	var petal: Color = _color("petal", Color("#F2CCD1"))
	petal.a = 0.85
	for pair: Array in [[info_1, "PetalsMaze1", 36], [info_2, "PetalsMaze2", 24]]:
		var info: MazeInfo = pair[0]
		if info == null:
			continue
		var size: Vector3 = info.size()
		add_particles(pair[1], info.xform * Vector3(size.x * 0.5, 2.6, size.z * 0.5), Vector3(size.x * 0.5, 1.2, size.z * 0.5), pair[2], petal, 0.07, 9.0, Vector3(0.04, -0.03, 0.02), 0.15)
	if parkour_a != null:
		# Mariposas crema y salpicaduras junto a la fuente.
		var fountain: Vector3 = parkour_a.global_transform * Vector3(7.0, -0.9, -12.5)
		add_particles("Butterflies", fountain + Vector3(4.0, 2.5, -1.0), Vector3(7.0, 1.5, 3.0), 8, Color(0.98, 0.95, 0.82, 0.9), 0.1, 6.0, Vector3.ZERO, 0.5)
		add_particles("FountainSpray", fountain + Vector3(0.0, 2.0, 0.0), Vector3(0.5, 0.2, 0.5), 12, Color(0.86, 0.93, 0.96, 0.8), 0.05, 1.1, Vector3(0.0, -1.6, 0.0), 0.5)
	if parkour_b != null:
		# Hojas que sube el viento, lejos del recorrido.
		var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
		if exit_marker != null:
			add_particles("Leaves", parkour_b.global_transform * Vector3(exit_marker.position.x * 0.5, exit_marker.position.y * 0.5, -17.0), Vector3(exit_marker.position.x * 0.5, 5.0, 4.0), 18, Color(0.62, 0.72, 0.5, 0.9), 0.1, 8.0, Vector3(0.05, 0.06, 0.0), 0.4)
