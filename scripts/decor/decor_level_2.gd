class_name DecorLevel2
extends DecorLevel
## Decoración del Nivel 2: Las Ruinas Móviles (atardecer).
##
## Una ciudad antigua cuyos mecanismos siguen funcionando. Arenisca, sombras
## largas, ruinas que flotan sobre una niebla ámbar, engranajes que giran
## junto a las plataformas móviles y un acueducto roto en el horizonte.
## Todo se ancla a los marcadores y a las tablas de las secciones.

const MURAL_Y: float = 1.95
const PLATFORM_CLEARANCE: float = 3.0

@export_group("Nivel 2")
@export_range(0, 300) var mist_puffs: int = 230
@export var aqueduct_distance: float = 38.0
## Crujido de piedra de las plataformas móviles (ver docs/arte/audio_list.md).
@export var creak_stream: AudioStream

## [plataforma, reproductor, última posición] de cada plataforma móvil.
var _creaks: Array = []


func _build_level() -> void:
	_creaks.clear()
	var maze_1: Node3D = level.get_node_or_null("Maze1") as Node3D
	var parkour_a: Node3D = level.get_node_or_null("ParkourA") as Node3D
	var maze_2: Node3D = level.get_node_or_null("Maze2") as Node3D
	var parkour_b: Node3D = level.get_node_or_null("ParkourB") as Node3D
	var info_1: MazeInfo = maze_info(maze_1)
	var info_2: MazeInfo = maze_info(maze_2)

	dress_maze(info_1, "Maze1Dressing")
	dress_maze(info_2, "Maze2Dressing")
	_build_ruins(info_1, info_2)
	_build_murals(info_1, parkour_a)
	_build_mechanisms(parkour_a)
	_build_floating_ruins(parkour_b)
	_build_horizon(parkour_b)
	_build_mist(info_1, parkour_b)
	_build_particles(info_1, info_2, parkour_b)
	for section: Node3D in [parkour_a, parkour_b]:
		_add_creaks(section)

	add_audio("Music", &"Music")
	add_audio("Ambient", &"Ambient")
	set_physics_process(not _creaks.is_empty())


# --- Ruinas alrededor de los laberintos --------------------------------------

## Columnas altas y arcos rotos sobre islotes, a 3,5 m del muro exterior.
func _build_ruins(info_1: MazeInfo, info_2: MazeInfo) -> void:
	var spots: Array = []
	if info_1 != null:
		spots.append_array([[info_1, 0.25, -1, "column"], [info_1, 0.68, -1, "arch"], [info_1, 0.3, 1, "arch"], [info_1, 0.72, 1, "column"]])
	if info_2 != null:
		spots.append_array([[info_2, 0.5, -1, "column"], [info_2, 0.4, 1, "arch"]])
	for i: int in spots.size():
		var info: MazeInfo = spots[i][0]
		var where: Vector3 = outside_point(info, spots[i][1], spots[i][2], 3.5, -1.4)
		if String(spots[i][3]) == "column":
			add_islet(where, 1.7)
			add_prop("column", "RuinColumn%d" % i, Transform3D(info.xform.basis, where), {"height": 6.0, "broken": i % 2 == 0, "broken_fraction": 0.7, "seed_value": i + 1})
		else:
			add_islet(where, 2.7)
			add_prop("arch", "RuinArch%d" % i, Transform3D(info.xform.basis, where), {"broken": i % 2 == 0, "column_height": 3.6, "inner_width": 2.6})


# --- Murales -----------------------------------------------------------------

func _build_murals(info_1: MazeInfo, parkour_a: Node3D) -> void:
	# 1. Lanzadera: en el muro que el jugador tiene de frente al final del
	#    Laberinto 1, justo antes de la primera plataforma móvil.
	if info_1 != null:
		var facing: Array = facing_wall_before_exit(info_1)
		if not facing.is_empty():
			add_prop("mural", "MuralShuttle", wall_mount(info_1, facing[0], facing[1], MURAL_Y), {"pictogram": DecorMural.Pictogram.MOVING_SHUTTLE})
	if parkour_a == null:
		return
	# 2. Lateral: en una losa sobre el muro norte del foso, a la altura de la
	#    plataforma anterior a la primera lateral.
	var lateral: Dictionary = {}
	for entry: Dictionary in parkour_a.get("moving_platform_table"):
		var travel: Vector3 = entry["travel"]
		if absf(travel.z) > absf(travel.x):
			lateral = entry
			break
	var north: Dictionary = _table_entry(parkour_a, "platform_table", "ParedNorte")
	if lateral.is_empty() or north.is_empty():
		return
	var wall_center: Vector3 = north["position"]
	var wall_size: Vector3 = north["size"]
	var slab_x: float = (lateral["position"] as Vector3).x - 6.5
	var base: Vector3 = parkour_a.global_transform * Vector3(slab_x, wall_center.y + wall_size.y * 0.5, wall_center.z)
	var slab_basis: Basis = parkour_a.global_transform.basis.orthonormalized()
	var slab: DecorReliefWall = add_prop("relief_wall", "MuralSlab", Transform3D(slab_basis, base), {
		"symbol": DecorReliefWall.Symbol.NONE, "width": 2.4, "height": 2.5, "depth": 0.38,
	}) as DecorReliefWall
	add_prop("mural", "MuralLateral", Transform3D(slab_basis, base + slab_basis * Vector3(0.0, MURAL_Y, slab.depth * 0.5)), {"pictogram": DecorMural.Pictogram.MOVING_LATERAL})


# --- Mecanismos del Parkour A ------------------------------------------------

## Engranajes y poleas en el muro norte del foso, a la altura de cada
## plataforma móvil, y raíles grabados en el suelo. Quedan por debajo de las
## plataformas: no tapan ningún salto.
func _build_mechanisms(parkour_a: Node3D) -> void:
	if parkour_a == null:
		return
	var north: Dictionary = _table_entry(parkour_a, "platform_table", "ParedNorte")
	var pit: Dictionary = _table_entry(parkour_a, "platform_table", "Foso")
	if north.is_empty() or pit.is_empty():
		return
	var xform: Transform3D = parkour_a.global_transform
	var face_z: float = (north["position"] as Vector3).z + (north["size"] as Vector3).z * 0.5
	var pit_center: Vector3 = pit["position"]
	var pit_size: Vector3 = pit["size"]
	var floor_top: float = pit_center.y + pit_size.y * 0.5
	var index: int = 0
	for entry: Dictionary in parkour_a.get("moving_platform_table"):
		var x: float = (entry["position"] as Vector3).x + (entry["travel"] as Vector3).x * 0.5
		var y: float = floor_top + 1.1
		index += 1
		# Dos ruedas que engranan y giran en sentidos opuestos.
		add_prop("gear", "Gear%dA" % index, xform * DecorMeshBuilder.xf(Vector3(x - 0.72, y, face_z + 0.2)), {"radius": 0.8, "thickness": 0.22, "teeth": 12, "rotation_speed": 14.0})
		add_prop("gear", "Gear%dB" % index, xform * DecorMeshBuilder.xf(Vector3(x + 0.72, y - 0.35, face_z + 0.2)), {"radius": 0.5, "thickness": 0.22, "teeth": 8, "rotation_speed": -23.8, "seed_value": 2})

	# Raíles grabados: tiras planas y oscuras en el suelo del foso.
	var groove: Color = _color("stone_dark", Color("#7E6A4C"))
	var builder := DecorMeshBuilder.new()
	for entry: Dictionary in parkour_a.get("rail_table"):
		var center: Vector3 = entry["position"]
		var yaw: float = float(entry.get("yaw_degrees", 0.0))
		var length: float = float(entry["length"])
		for side: float in [-1.0, 1.0]:
			builder.box(
				xform * DecorMeshBuilder.xf(Vector3(center.x, floor_top + 0.006, center.z), Vector3(0.0, -yaw, 0.0)) * DecorMeshBuilder.xf(Vector3(0.0, 0.0, side * 0.9)),
				Vector3(length + 5.0, 0.012, 0.12), groove
			)
		# Traviesas.
		for step: int in 7:
			builder.box(
				xform * DecorMeshBuilder.xf(Vector3(center.x, floor_top + 0.006, center.z), Vector3(0.0, -yaw, 0.0)) * DecorMeshBuilder.xf(Vector3((float(step) - 3.0) * (length + 4.0) / 6.0, 0.0, 0.0)),
				Vector3(0.14, 0.012, 2.1), groove
			)
	_add_mesh("PitGrooves", builder.commit())


# --- Parkour B: ruinas que flotan --------------------------------------------

## Fragmentos de ruinas flotando a los lados del vacío, a 14 m o más.
func _build_floating_ruins(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var xform: Transform3D = parkour_b.global_transform
	var length: float = (parkour_b.get_node("Exit") as Node3D).position.x
	var kinds: Array[String] = ["column", "arch", "column", "rock", "arch", "column"]
	for i: int in kinds.size():
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var where: Vector3 = xform * Vector3(
			length * (0.12 + 0.15 * float(i)), _rng.randf_range(-3.0, 3.5), side * _rng.randf_range(14.0, 24.0)
		)
		add_islet(where, _rng.randf_range(1.8, 2.8))
		var facing := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		match kinds[i]:
			"column":
				add_prop("column", "FloatColumn%d" % i, Transform3D(facing, where), {"height": 5.0, "broken": i % 4 == 0, "seed_value": 10 + i})
			"arch":
				add_prop("arch", "FloatArch%d" % i, Transform3D(facing, where), {"broken": true, "column_height": 3.0, "inner_width": 2.4})


# --- Horizonte: acueducto y grieta -------------------------------------------

func _build_horizon(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var exit_marker: Node3D = parkour_b.get_node_or_null("Exit") as Node3D
	if exit_marker == null:
		return
	var forward: Vector3 = parkour_b.global_transform.basis.x.normalized()
	var base: Vector3 = exit_marker.global_position + forward * aqueduct_distance
	base.y = parkour_b.global_position.y - 9.0
	# El acueducto cruza el horizonte de lado a lado, detrás de la meta.
	var across := Basis(Vector3.UP, atan2(-forward.z, -forward.x) + PI * 0.5)
	add_prop("aqueduct", "Aqueduct", Transform3D(across, base), {"bays": 9, "missing_bays": PackedInt32Array([2, 6])})
	# Adelanto del Nivel 3: una grieta con resplandor rojizo bajo el arco central.
	add_prop("rift", "Rift", Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)), base + forward * 5.0 + Vector3(0.0, 4.0, 0.0)), {"use_theme": false})


# --- Niebla, partículas y sonido ---------------------------------------------

func _build_mist(info_1: MazeInfo, parkour_b: Node3D) -> void:
	if info_1 == null or parkour_b == null or mist_puffs <= 0:
		return
	var from: Vector3 = info_1.corner()
	var to: Vector3 = parkour_b.get_node("Exit").global_position
	var center: Vector3 = (from + to) * 0.5
	# Por debajo del suelo del foso (−3 m) y de las plataformas del vacío.
	center.y = from.y - 4.6
	var span: Vector3 = (to - from).abs()
	add_prop_at("clouds", "MistBed", center, 0.0, {
		"count": mist_puffs,
		"area": Vector3(span.x + 110.0, 0.8, span.z + 90.0),
		"puff_radii": Vector3(10.0, 0.7, 8.0),
		"scale_range": Vector2(0.8, 1.5),
		"seed_value": seed_value,
	})
	# Fondo liso justo debajo: tapa las zonas de caída entre las nubes.
	add_void_bed("MistBedFloor", center - Vector3(0.0, 0.3, 0.0), Vector3(span.x + 134.0, 0.2, span.z + 114.0), _color("cloud", Color("#E8D9C4")))


func _build_particles(info_1: MazeInfo, info_2: MazeInfo, parkour_b: Node3D) -> void:
	# Polvo de arena (nunca dorado).
	var dust: Color = _color("sand_dust", Color("#E3D2B0"))
	dust.a = 0.6
	for pair: Array in [[info_1, "DustMaze1", 44], [info_2, "DustMaze2", 24]]:
		var info: MazeInfo = pair[0]
		if info == null:
			continue
		var size: Vector3 = info.size()
		add_particles(pair[1], info.xform * Vector3(size.x * 0.5, 1.6, size.z * 0.5), Vector3(size.x * 0.5, 1.2, size.z * 0.5), pair[2], dust, 0.05, 9.0, Vector3(0.03, 0.0, 0.01), 0.15)
	if parkour_b != null:
		# Siluetas de pájaros muy lejanas, altas sobre el vacío.
		var length: float = (parkour_b.get_node("Exit") as Node3D).position.x
		add_particles("Birds", parkour_b.global_transform * Vector3(length * 0.6, 22.0, -40.0), Vector3(40.0, 4.0, 10.0), 9, Color(0.24, 0.2, 0.2, 0.9), 0.5, 14.0, Vector3.ZERO, 1.6)


## Un AudioStreamPlayer3D por plataforma móvil; suena mientras se mueve.
func _add_creaks(section: Node3D) -> void:
	if section == null:
		return
	var generated: Node = section.get_node_or_null("Generated")
	if generated == null:
		return
	for entry: Dictionary in section.get("moving_platform_table"):
		var platform: Node3D = generated.find_child(String(entry["name"]), true, false) as Node3D
		if platform == null:
			continue
		var player := AudioStreamPlayer3D.new()
		player.name = "Creak%s" % platform.name
		player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
		player.stream = creak_stream
		player.max_distance = 25.0
		player.unit_size = 4.0
		_root.add_child(player)
		player.global_position = platform.global_position
		_creaks.append([platform, player, platform.global_position])


func _physics_process(_delta: float) -> void:
	for creak: Array in _creaks:
		var platform: Node3D = creak[0]
		var player: AudioStreamPlayer3D = creak[1]
		if not is_instance_valid(platform) or not is_instance_valid(player):
			continue
		var moving: bool = not platform.global_position.is_equal_approx(creak[2])
		creak[2] = platform.global_position
		player.global_position = platform.global_position
		if player.stream == null:
			continue
		if moving and not player.playing:
			player.play()
		elif not moving and player.playing:
			player.stop()


func _table_entry(section: Node3D, table: String, entry_name: String) -> Dictionary:
	for entry: Dictionary in section.get(table):
		if String(entry.get("name", "")) == entry_name:
			return entry
	return {}
