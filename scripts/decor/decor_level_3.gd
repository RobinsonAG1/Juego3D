class_name DecorLevel3
extends DecorLevel
## Decoración del Nivel 3: Las Minas de Cuarzo (subsuelo).
##
## Una mina abandonada y oscura que el jugador recorre con su farol. Vetas de
## cuarzo pálido en los muros del camino, cristales y estalagmitas alrededor,
## una vagoneta cargada, y sobre el vacío de La Grieta Azul un cristal
## gigante bajo una claraboya. Casi todo se ve por su propio brillo: no se
## añade ninguna luz. Se ancla a los marcadores y a las tablas de las secciones.

const MURAL_Y: float = 1.95
const PLATFORM_CLEARANCE: float = 3.0
const VEIN_DEPTH: float = 0.03

@export_group("Nivel 3")
## Probabilidad de veta en cada cara de muro que da al camino.
@export_range(0.0, 1.0, 0.05) var vein_density: float = 0.45
@export_range(0, 200) var mist_puffs: int = 160
@export var landmark_distance: float = 22.0

var _dust: GPUParticles3D
var _dust_hooked: Dictionary = {}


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
		_build_veins(info, "%sVeins" % pair[1])
		_build_exit_crystals(info, String(pair[1]))
	_build_surroundings(info_1, info_2)
	_build_murals(info_1)
	_build_pit(parkour_a, "PitA")
	_build_void(parkour_b)
	_build_particles(info_1, info_2, parkour_b)
	_hook_crumbling()

	add_audio("Music", &"Music")
	add_audio("Ambient", &"Ambient")


# --- Laberintos --------------------------------------------------------------

## Vetas de cuarzo en los muros que dan al camino S→E: trazos finos y pálidos
## entre 1,6 y 2,3 m. Donde hay más cuarzo, por ahí se sale.
func _build_veins(info: MazeInfo, node_name: String) -> void:
	var crystal: Color = _color("crystal", Color("#D6E4F2"))
	var builder := DecorMeshBuilder.new()
	var directions: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for cell: Vector2i in info.route:
		for direction: Vector2i in directions:
			if not info.is_wall(cell + direction) or _rng.randf() > vein_density:
				continue
			# La cara del muro vecino que mira hacia esta casilla.
			var mount: Transform3D = wall_mount(info, cell + direction, -direction, MURAL_Y, _rng.randf_range(-0.8, 0.8))
			var strokes: int = _rng.randi_range(2, 3)
			var lean: float = _rng.randf_range(-16.0, 16.0)
			for i: int in strokes:
				var color: Color = DecorMeshBuilder.glow(DecorMeshBuilder.shade(crystal, _rng, 0.05), _rng.randf_range(0.35, 0.6))
				builder.box(
					mount * DecorMeshBuilder.xf(
						Vector3(_rng.randf_range(-0.25, 0.25), (float(i) - float(strokes - 1) * 0.5) * 0.13, VEIN_DEPTH * 0.5),
						Vector3(0.0, 0.0, lean + _rng.randf_range(-5.0, 5.0))
					),
					Vector3(_rng.randf_range(0.35, 0.7), _rng.randf_range(0.025, 0.045), VEIN_DEPTH), color, DecorMeshBuilder.SURFACE_EMISSIVE
				)
	if builder.get_triangle_count() > 0:
		_add_mesh(node_name, builder.commit())


## Dos racimos de cristal sobre los muros que flanquean la salida.
func _build_exit_crystals(info: MazeInfo, prefix: String) -> void:
	var index: int = 0
	for offset: Vector2i in [Vector2i(0, -1), Vector2i(0, 1)]:
		var cell: Vector2i = info.goal + offset
		if not info.is_wall(cell):
			continue
		index += 1
		add_prop("crystal", "%sExitCrystal%d" % [prefix, index], Transform3D(info.xform.basis, info.center(cell) + info.xform.basis.y * info.wall_height), {
			"count": 1, "height": 1.6, "radius": 0.15, "max_tilt": 0.0, "glow_energy": 0.7, "seed_value": index,
		})


# --- Alrededor de los laberintos ---------------------------------------------

func _build_surroundings(info_1: MazeInfo, info_2: MazeInfo) -> void:
	var spots: Array = []
	if info_1 != null:
		spots.append_array([
			[info_1, 0.14, -1, "crystal"], [info_1, 0.82, -1, "spikes"], [info_1, 0.2, 1, "spikes"],
			[info_1, 0.5, 1, "crystal"], [info_1, 0.8, 1, "crystal"],
		])
	if info_2 != null:
		spots.append_array([[info_2, 0.3, -1, "crystal"], [info_2, 0.75, -1, "spikes"], [info_2, 0.45, 1, "crystal"]])
	for i: int in spots.size():
		var info: MazeInfo = spots[i][0]
		var where: Vector3 = outside_point(info, spots[i][1], spots[i][2], _rng.randf_range(3.5, 5.5), -1.0)
		add_islet(where, _rng.randf_range(1.6, 2.4))
		if String(spots[i][3]) == "crystal":
			add_prop_at("crystal", "OuterCrystal%d" % i, where - Vector3(0.0, 0.2, 0.0), _rng.randf_range(0.0, 360.0), {
				"count": 5, "height": _rng.randf_range(2.4, 3.6), "radius": 0.28, "glow_energy": 0.6, "seed_value": i + 3,
			})
		else:
			# Estalagmitas: el prop de estalactita, puesto del revés.
			add_prop("stalactite", "Stalagmite%d" % i, Transform3D(Basis(Vector3.RIGHT, PI), where - Vector3(0.0, 0.3, 0.0)), {
				"count": 4, "length": _rng.randf_range(3.0, 4.5), "radius": 0.45, "seed_value": i + 3,
			})
	# La vagoneta de «La Galería de las Vagonetas», en una repisa al norte.
	if info_1 != null:
		var ledge: Vector3 = outside_point(info_1, 0.5, -1, 4.5, -0.25)
		add_islet(ledge + Vector3(0.0, 0.1, 0.0), 3.4)
		add_prop("minecart", "MineCart", Transform3D(info_1.xform.basis, ledge), {"track_length": 5.5})


# --- Murales -----------------------------------------------------------------

func _build_murals(info_1: MazeInfo) -> void:
	if info_1 == null:
		return
	# 1. Palanca y reja: en el muro que el jugador tiene delante al empezar.
	var ahead := Vector2i(info_1.start.x + 1, info_1.start.y)
	if info_1.is_wall(ahead):
		add_prop("mural", "MuralLever", wall_mount(info_1, ahead, Vector2i(-1, 0), MURAL_Y), {"pictogram": DecorMural.Pictogram.LEVER_GATE})
	# 2. Losa que se deshace: de frente al final del Laberinto 1, antes de la
	#    primera plataforma frágil.
	var facing: Array = facing_wall_before_exit(info_1)
	if not facing.is_empty():
		add_prop("mural", "MuralCrumbling", wall_mount(info_1, facing[0], facing[1], MURAL_Y), {"pictogram": DecorMural.Pictogram.CRUMBLING})


# --- Foso del Parkour A ------------------------------------------------------

## Polvo de roca, cascotes y esquirlas de cuarzo. Lo que tiene volumen queda
## a 3 m o más de cualquier plataforma, también de las frágiles.
func _build_pit(section: Node3D, node_name: String) -> void:
	if section == null:
		return
	var floor_rect := Rect2()
	var floor_top: float = 0.0
	var blocked: Array[Rect2] = []
	var entries: Array = []
	entries.append_array(section.get("platform_table"))
	entries.append_array(section.get("crumbling_table"))
	for entry: Dictionary in entries:
		var center: Vector3 = entry["position"]
		var size: Vector3 = entry["size"]
		var rect := Rect2(center.x - size.x * 0.5, center.z - size.z * 0.5, size.x, size.z)
		match String(entry.get("kind", "platform")):
			"floor":
				floor_rect = rect
				floor_top = center.y + size.y * 0.5
			"wall":
				pass
			_:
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
	var rock: Color = _color("stone_dark", Color("#22242B"))
	var dust: Color = _color("trim", Color("#6B7385")).darkened(0.35)
	var crystal: Color = _color("crystal", Color("#D6E4F2"))
	var builder := DecorMeshBuilder.new()
	var xform: Transform3D = section.global_transform
	# Manchas de polvo: planas, pueden ir en cualquier parte del suelo.
	for i: int in 12:
		var spot := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		builder.blob(
			xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top + 0.005, spot.y), Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(_rng.randf_range(0.7, 1.4), 0.012, _rng.randf_range(0.5, 1.0)),
			DecorMeshBuilder.shade(dust, _rng, 0.06), DecorMeshBuilder.SURFACE_OPAQUE, _rng, 0.2, 7, 2
		)
	for i: int in 12:
		var spot: Vector2 = _free_spot(area, blocked)
		if spot.x == INF:
			continue
		builder.blob(
			xform * DecorMeshBuilder.xf(Vector3(spot.x, floor_top + 0.12, spot.y), Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(_rng.randf_range(0.25, 0.5), _rng.randf_range(0.18, 0.3), _rng.randf_range(0.25, 0.45)),
			DecorMeshBuilder.shade(rock, _rng, 0.1), DecorMeshBuilder.SURFACE_OPAQUE, _rng, 0.22, 5, 2
		)
	for i: int in 8:
		var spot: Vector2 = _free_spot(area, blocked)
		if spot.x == INF:
			continue
		var t: Transform3D = xform * DecorMeshBuilder.xf(
			Vector3(spot.x, floor_top, spot.y), Vector3(_rng.randf_range(-20.0, 20.0), _rng.randf_range(0.0, 360.0), _rng.randf_range(-20.0, 20.0))
		)
		var size: float = _rng.randf_range(0.35, 0.7)
		var color: Color = DecorMeshBuilder.glow(DecorMeshBuilder.shade(crystal, _rng, 0.05), 0.45)
		builder.cylinder(t, 0.08, 0.08, size * 0.7, 6, color, DecorMeshBuilder.SURFACE_EMISSIVE, false, false)
		builder.cylinder(t * DecorMeshBuilder.xf(Vector3(0.0, size * 0.7, 0.0)), 0.08, 0.0, size * 0.3, 6, color, DecorMeshBuilder.SURFACE_EMISSIVE)
	_add_mesh(node_name, builder.commit())


func _free_spot(area: Rect2, blocked: Array[Rect2]) -> Vector2:
	for attempt: int in 16:
		var spot := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		var free: bool = true
		for rect: Rect2 in blocked:
			if rect.has_point(spot):
				free = false
				break
		if free:
			return spot
	return Vector2(INF, INF)


# --- La Grieta Azul (Parkour B) ----------------------------------------------

func _build_void(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var xform: Transform3D = parkour_b.global_transform
	var length: float = _section_length(parkour_b)
	var forward: Vector3 = xform.basis.x.normalized()

	# Bruma azul oscura en el fondo de la grieta.
	if mist_puffs > 0:
		add_prop_at("clouds", "MistBed", xform * Vector3(length * 0.5, -4.4, 0.0), 0.0, {
			"count": mist_puffs,
			"area": Vector3(length + 70.0, 0.6, 76.0),
			"puff_radii": Vector3(10.0, 0.6, 8.0),
			"scale_range": Vector2(0.8, 1.4),
			"seed_value": seed_value,
		})
		# Fondo liso justo debajo: tapa la zona de caída entre la bruma.
		add_void_bed("MistBedFloor", xform * Vector3(length * 0.5, -4.8, 0.0), Vector3(length + 94.0, 0.2, 100.0), _color("cloud", Color("#21262F")))

	# Rocas flotantes con cuarzo a los lados, a 14 m o más.
	for i: int in 6:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var where: Vector3 = xform * Vector3(length * (0.1 + 0.16 * float(i)), _rng.randf_range(-2.5, 3.0), side * _rng.randf_range(14.0, 22.0))
		add_islet(where, _rng.randf_range(1.8, 2.8))
		add_prop_at("crystal", "FloatCrystal%d" % i, where - Vector3(0.0, 0.25, 0.0), _rng.randf_range(0.0, 360.0), {
			"count": 4 + i % 3, "height": _rng.randf_range(2.2, 3.8), "radius": 0.3, "glow_energy": 0.7, "seed_value": 20 + i,
		})

	# Landmark: un cristal gigante tras la meta, bajo una claraboya por la que
	# entra luz de día y cuelgan plantas (adelanto del Nivel 4).
	var base: Vector3 = xform * Vector3(length, 0.0, 0.0) + forward * landmark_distance
	base.y = parkour_b.global_position.y - 6.5
	add_islet(base + Vector3(0.0, 0.6, 0.0), 6.5)
	add_prop_at("crystal", "GiantCrystal", base, 30.0, {
		"count": 7, "height": 17.0, "radius": 1.5, "max_tilt": 16.0, "glow_energy": 0.9, "seed_value": 5,
	})
	add_prop_at("skylight", "Skylight", base + Vector3(0.0, 27.0, 0.0), 0.0, {"use_theme": false})
	# Haz de luz de día, muy tenue, de la claraboya al cristal: una sola malla
	# translúcida y lejana.
	var builder := DecorMeshBuilder.new()
	builder.cylinder(DecorMeshBuilder.xf(base + Vector3(0.0, 1.0, 0.0)), 4.5, 2.0, 26.0, 10, Color.WHITE, DecorMeshBuilder.SURFACE_OPAQUE, false, false)
	var shaft: MeshInstance3D = _add_mesh("SkylightShaft", builder.commit())
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(0.82, 0.9, 1.0, 0.07)
	shaft.material_override = material


# --- Partículas y polvo de las plataformas frágiles --------------------------

func _build_particles(info_1: MazeInfo, info_2: MazeInfo, parkour_b: Node3D) -> void:
	var motes := Color(0.72, 0.78, 0.86, 0.5)
	for pair: Array in [[info_1, "DustMaze1", 36], [info_2, "DustMaze2", 18]]:
		var info: MazeInfo = pair[0]
		if info == null:
			continue
		var size: Vector3 = info.size()
		add_particles(pair[1], info.xform * Vector3(size.x * 0.5, 1.5, size.z * 0.5), Vector3(size.x * 0.5, 1.1, size.z * 0.5), pair[2], motes, 0.04, 10.0, Vector3(0.0, 0.01, 0.0), 0.1)
	if parkour_b != null:
		# Destellos que suben despacio desde el fondo de la grieta, lejos del camino.
		var length: float = _section_length(parkour_b)
		add_particles("Glints", parkour_b.global_transform * Vector3(length * 0.5, -2.0, -17.0), Vector3(length * 0.5, 2.0, 5.0), 16, Color(0.84, 0.9, 0.96, 0.8), 0.07, 8.0, Vector3(0.0, 0.05, 0.0), 0.2)

	# Un solo emisor de polvo para todas las plataformas frágiles: salta a la
	# que empieza a deshacerse.
	_dust = add_particles("CrumbleDust", level.global_position, Vector3(1.3, 0.1, 1.3), 14, Color(0.62, 0.66, 0.74, 0.7), 0.1, 0.9, Vector3(0.0, -2.5, 0.0), 0.6)
	_dust.one_shot = true
	_dust.explosiveness = 0.85
	_dust.preprocess = 0.0
	_dust.emitting = false


## Largo de la sección: hasta su Exit o, si no tiene, hasta su última plataforma.
func _section_length(section: Node3D) -> float:
	var exit_marker: Node3D = section.get_node_or_null("Exit") as Node3D
	if exit_marker != null:
		return exit_marker.position.x
	var far: float = 0.0
	for entry: Dictionary in section.get("platform_table"):
		far = maxf(far, (entry["position"] as Vector3).x + (entry["size"] as Vector3).x * 0.5)
	return far


func _hook_crumbling() -> void:
	for platform: Node in _find_crumbling(level):
		var id: int = platform.get_instance_id()
		if _dust_hooked.has(id):
			continue
		_dust_hooked[id] = true
		(platform as CrumblingPlatform).crumble_started.connect(_on_crumble_started.bind(platform))


func _find_crumbling(node: Node) -> Array[Node]:
	var found: Array[Node] = []
	if node is CrumblingPlatform:
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_find_crumbling(child))
	return found


func _on_crumble_started(platform: Node3D) -> void:
	if not is_instance_valid(_dust) or not is_instance_valid(platform):
		return
	_dust.global_position = platform.global_position - Vector3(0.0, 0.3, 0.0)
	_dust.restart()
	_dust.emitting = true
