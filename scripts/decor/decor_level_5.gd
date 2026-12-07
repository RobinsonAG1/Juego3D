class_name DecorLevel5
extends DecorLevel
## Decoración del Nivel 5: La Ciudadela del Eclipse.
##
## Una ciudadela de obsidiana bajo un eclipse. Estandartes con el emblema del
## eclipse en los muros del camino, obeliscos y ruinas sobre islotes, murallas
## que salen de la bruma, una avenida de obeliscos que sube hacia la cumbre y,
## tras ella, la torre del homenaje. En el cielo, la luna avanza sobre el sol
## un paso por cada checkpoint y lo tapa del todo al tocar la meta.
##
## La luz, los muros y los remates dorados del nivel no cambian. No se añade
## ninguna luz. Todo se ancla a los marcadores y a las tablas de las secciones.

const MURAL_Y: float = 1.95
const SECTIONS: Array[String] = ["Maze1", "ParkourA", "Maze2", "ParkourB"]
## Un checkpoint cuenta si el aviso llega a esta distancia o menos de él.
const CHECKPOINT_REACH: float = 2.0

@export_group("Nivel 5")
## Probabilidad de estandarte en cada cara de muro que da al camino.
@export_range(0.0, 1.0, 0.05) var banner_density: float = 0.2
@export_range(0, 200) var mist_puffs: int = 120
@export_range(0, 400) var star_count: int = 180
@export_subgroup("Eclipse")
## Distancia y altura del eclipse respecto a la meta.
@export var eclipse_distance: float = 260.0
@export var eclipse_height: float = 115.0
@export var eclipse_radius: float = 24.0
## Para verlo en el editor o en capturas: fuerza ese paso (-1 = desactivado).
@export_range(-1, 12) var eclipse_preview: int = -1

var _eclipse: DecorEclipse
var _step: int = 0
var _complete: bool = false
var _checkpoints: Array[Vector3] = []
var _taken: Dictionary = {}
var _dust: GPUParticles3D
var _dust_hooked: Dictionary = {}
var _halo: GPUParticles3D


func _build_level() -> void:
	var maze_1: Node3D = level.get_node_or_null("Maze1") as Node3D
	var parkour_a: Node3D = level.get_node_or_null("ParkourA") as Node3D
	var maze_2: Node3D = level.get_node_or_null("Maze2") as Node3D
	var parkour_b: Node3D = level.get_node_or_null("ParkourB") as Node3D
	var info_1: MazeInfo = maze_info(maze_1)
	var info_2: MazeInfo = maze_info(maze_2)

	_taken.clear()
	_build_murals(info_1, info_2)
	for entry: Array in [[info_1, "Maze1", Level5Data.maze_1_guides()], [info_2, "Maze2", Level5Data.maze_2_guides()]]:
		var info: MazeInfo = entry[0]
		if info == null:
			continue
		dress_maze(info, "%sDressing" % entry[1])
		_build_banners(info, "%sBanners" % entry[1], entry[2])
	_build_surroundings(info_1, info_2)
	_build_ramparts(parkour_a)
	_build_stairway(parkour_b)
	_build_summit(parkour_b)
	_build_sky(info_1, parkour_b)
	_build_mist(parkour_a, parkour_b)
	_build_particles(info_1, info_2, parkour_a, parkour_b)
	_hook_crumbling()
	_hook_progress()

	add_audio("Music", &"Music")
	add_audio("Ambient", &"Ambient")
	_cue("Bell", &"SFX")
	_cue("Choir", &"Music")


# --- Murales -----------------------------------------------------------------

func _build_murals(info_1: MazeInfo, info_2: MazeInfo) -> void:
	if info_1 != null:
		# 1. Palanca y rastrillo: a la vista al empezar, junto a la primera
		#    guía (que ocupa el muro de enfrente) y al lado del primer paso.
		var front: Vector2i = (info_1.route[1] if info_1.route.size() > 1 else info_1.start) + Vector2i(1, 0)
		_add_mural(info_1, "MuralLever", [front, Vector2i(-1, 0)] if info_1.is_wall(front) else [], DecorMural.Pictogram.LEVER_GATE)
		# 2. Barredora: de frente antes de salir a Las Murallas.
		_add_mural(info_1, "MuralSweeper", facing_wall_before_exit(info_1), DecorMural.Pictogram.SWEEPER)
	if info_2 != null:
		# 3. Pinchos: de frente al entrar en El Patio de los Pinchos.
		var ahead: Vector2i = info_2.start + Vector2i(1, 0)
		_add_mural(info_2, "MuralSpikes", [ahead, Vector2i(-1, 0)] if info_2.is_wall(ahead) else [], DecorMural.Pictogram.SPIKES)
		# 4. Péndulo: de frente antes de salir a La Escalera del Eclipse.
		_add_mural(info_2, "MuralPendulum", facing_wall_before_exit(info_2), DecorMural.Pictogram.PENDULUM)


func _add_mural(info: MazeInfo, node_name: String, mount: Array, pictogram: DecorMural.Pictogram) -> void:
	if mount.is_empty():
		return
	var cell: Vector2i = mount[0]
	var direction: Vector2i = mount[1]
	_taken[_face_key(info, cell, direction)] = true
	add_prop("mural", node_name, wall_mount(info, cell, direction, MURAL_Y), {"pictogram": pictogram})


func _face_key(info: MazeInfo, cell: Vector2i, direction: Vector2i) -> String:
	return "%d|%s|%s" % [info.get_instance_id(), cell, direction]


# --- Estandartes -------------------------------------------------------------

## Estandartes planos con el emblema del eclipse en los muros del camino S→E,
## entre 1,6 y 2,3 m. No van en casillas con guía, palanca, rastrillo, muro
## bajo o pinchos, ni junto a la entrada o la salida, ni donde hay un mural.
func _build_banners(info: MazeInfo, node_name: String, guides: Array) -> void:
	# Algo de brillo propio: con la luz del eclipse la tela se perdería en la obsidiana.
	var cloth: Color = _color("cloth", Color("#453857")).lightened(0.12)
	var metal: Color = _color("metal", Color("#3D384D"))
	var emblem: Color = DecorMeshBuilder.glow(_color("corona", Color("#F2E6CC")), 0.25)
	var guided: Dictionary = {}
	for guide: Dictionary in guides:
		guided[guide["cell"]] = true
	var builder := DecorMeshBuilder.new()
	for cell: Vector2i in info.route:
		if info.rows[cell.y][cell.x] != " " or guided.has(cell) or _near(cell, info.start, 1) or _near(cell, info.goal, 1):
			continue
		for direction: Vector2i in DIRECTIONS:
			var wall: Vector2i = cell + direction
			if not info.is_wall(wall) or _taken.has(_face_key(info, wall, -direction)) or _rng.randf() > banner_density:
				continue
			var mount: Transform3D = wall_mount(info, wall, -direction, MURAL_Y, _rng.randf_range(-0.6, 0.6))
			builder.box(mount * DecorMeshBuilder.xf(Vector3(0.0, 0.33, 0.03)), Vector3(0.7, 0.04, 0.05), metal)
			builder.box(
				mount * DecorMeshBuilder.xf(Vector3(0.0, -0.01, 0.018)), Vector3(0.6, 0.64, 0.025),
				DecorMeshBuilder.glow(DecorMeshBuilder.shade(cloth, _rng, 0.05), 0.3), DecorMeshBuilder.SURFACE_EMISSIVE
			)
			for i: int in 8:
				var angle: float = TAU * float(i) / 8.0
				builder.box(
					mount * DecorMeshBuilder.xf(Vector3(cos(angle) * 0.15, 0.03 + sin(angle) * 0.15, 0.036), Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0)),
					Vector3(0.124, 0.035, 0.015), emblem, DecorMeshBuilder.SURFACE_EMISSIVE
				)
	if builder.get_triangle_count() > 0:
		_add_mesh(node_name, builder.commit())


func _near(cell: Vector2i, other: Vector2i, reach: int) -> bool:
	return absi(cell.x - other.x) <= reach and absi(cell.y - other.y) <= reach


# --- Alrededor de los laberintos ---------------------------------------------

## Obeliscos y ruinas sobre islotes. Dos de ellos recuerdan niveles
## anteriores con la piedra de este: un arco (Nivel 1) y cuarzo (Nivel 3).
func _build_surroundings(info_1: MazeInfo, info_2: MazeInfo) -> void:
	var spots: Array = []
	if info_1 != null:
		spots.append_array([
			[info_1, 0.1, -1, "obelisk"], [info_1, 0.38, -1, "arch"], [info_1, 0.7, -1, "broken"], [info_1, 0.92, -1, "column"],
			[info_1, 0.2, 1, "column"], [info_1, 0.5, 1, "obelisk"], [info_1, 0.82, 1, "broken"],
		])
	if info_2 != null:
		spots.append_array([[info_2, 0.25, -1, "obelisk"], [info_2, 0.75, -1, "crystal"], [info_2, 0.3, 1, "crystal"], [info_2, 0.7, 1, "obelisk"]])
	for i: int in spots.size():
		var info: MazeInfo = spots[i][0]
		var where: Vector3 = outside_point(info, spots[i][1], spots[i][2], _rng.randf_range(4.0, 6.0), -0.8)
		# Los obeliscos miran hacia el laberinto.
		var yaw: float = rad_to_deg(info.xform.basis.get_euler().y) + (0.0 if int(spots[i][2]) < 0 else 180.0)
		add_islet(where, _rng.randf_range(1.9, 2.6))
		var ground: Vector3 = where - Vector3(0.0, 0.25, 0.0)
		match String(spots[i][3]):
			"obelisk":
				add_prop_at("obelisk", "Obelisk%d" % i, ground, yaw, {"height": _rng.randf_range(7.0, 9.0), "seed_value": i + 1})
			"broken":
				add_prop_at("obelisk", "Obelisk%d" % i, ground, yaw, {"height": 8.0, "broken": true, "seed_value": i + 1})
			"column":
				add_prop_at("column", "RuinColumn%d" % i, ground, 0.0, {"height": 4.2, "broken": i % 2 == 0, "seed_value": i + 1})
			"arch":
				add_prop_at("arch", "MemoryArch", ground, yaw, {"inner_width": 2.2, "column_height": 3.2, "broken": true, "seed_value": i + 1})
			"crystal":
				add_prop_at("crystal", "MemoryCrystal%d" % i, ground, _rng.randf_range(0.0, 360.0), {
					"count": 5, "height": _rng.randf_range(2.4, 3.2), "radius": 0.26, "glow_energy": 0.5, "seed_value": i + 1,
				})


# --- Parkour A: Las Murallas -------------------------------------------------

## Dos lienzos de muralla que salen de la bruma a los lados, a 26 m, una torre
## junto a cada uno y un islote con un engranaje (recuerdo del Nivel 2).
func _build_ramparts(parkour_a: Node3D) -> void:
	if parkour_a == null:
		return
	var xform: Transform3D = parkour_a.global_transform
	var length: float = _section_length(parkour_a)
	var stone: Color = _color("stone", Color("#231F30"))
	for side: float in [-1.0, 1.0]:
		var facing := Basis(Vector3.UP, 0.0 if side < 0.0 else PI)
		add_prop("aqueduct", "Rampart%s" % ("N" if side < 0.0 else "S"), xform * Transform3D(facing, Vector3(length * 0.5, -15.0, side * 26.0)), {
			"bays": 3, "span": 9.0, "pier_width": 3.0, "height": 17.0, "depth": 3.0,
			"missing_bays": PackedInt32Array([1]) if side < 0.0 else PackedInt32Array(), "seed_value": 3 + int(side),
		})
		add_prop("citadel", "Tower%s" % ("N" if side < 0.0 else "S"), xform * Transform3D(facing, Vector3(length * (0.2 if side < 0.0 else 0.8), -16.0, side * 35.0)), {
			"width": 16.0, "height": 22.0, "eclipse": false, "windows": 3, "wall_color": stone, "seed_value": 5 + int(side),
		})
	var memory: Vector3 = xform * Vector3(length * 0.45, -1.2, 14.5)
	add_islet(memory, 2.6)
	add_prop("gear", "MemoryGear", Transform3D(xform.basis, memory + Vector3(0.0, 1.2, 0.0)), {"radius": 1.3, "rotation_speed": 5.0, "seed_value": 2})
	add_prop_at("column", "MemoryColumn", memory + xform.basis.x.normalized() * 1.6 - Vector3(0.0, 0.25, 0.0), 0.0, {"height": 3.4, "broken": true, "seed_value": 9})


# --- Parkour B: La Escalera del Eclipse --------------------------------------

## Avenida de obeliscos que salen de la bruma y crecen con la escalera, a 15 m
## o más a cada lado, y un árbol sobre un islote (recuerdo del Nivel 4).
func _build_stairway(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var xform: Transform3D = parkour_b.global_transform
	var length: float = _section_length(parkour_b)
	var rise: float = _section_rise(parkour_b)
	var yaw: float = rad_to_deg(xform.basis.get_euler().y)
	for i: int in 6:
		var fraction: float = 0.1 + 0.16 * float(i)
		for side: float in [-1.0, 1.0]:
			var base: Vector3 = xform * Vector3(length * fraction, -5.5, side * _rng.randf_range(15.0, 17.0))
			add_prop_at("obelisk", "StairObelisk%d%s" % [i, "N" if side < 0.0 else "S"], base, yaw + (0.0 if side < 0.0 else 180.0), {
				"height": snappedf(8.0 + rise * fraction + 1.2 * float(i), 0.1), "width": 1.6, "rune_energy": 0.6, "seed_value": 20 + i,
			})
	var memory: Vector3 = xform * Vector3(length * 0.42, rise * 0.42 - 3.0, 24.0)
	add_islet(memory, 2.8)
	add_prop_at("tree", "MemoryTree", memory - Vector3(0.0, 0.25, 0.0), 0.0, {
		"height": 5.0, "canopy_radius": 1.7, "blossoms": 8, "seed_value": 4,
		"leaf_color": _color("leaf", Color("#383347")), "blossom_color": _color("petal", Color("#CCC2E6")), "trunk_color": _color("wood", Color("#332B33")),
	})


# --- La cumbre: obeliscos, torre del homenaje y eclipse ----------------------

func _build_summit(parkour_b: Node3D) -> void:
	if parkour_b == null:
		return
	var goal: Vector3 = _goal_position(parkour_b)
	var forward: Vector3 = parkour_b.global_transform.basis.x.normalized()
	var lateral: Vector3 = parkour_b.global_transform.basis.z.normalized()
	var yaw: float = rad_to_deg(parkour_b.global_transform.basis.get_euler().y)
	var stone: Color = _color("stone", Color("#231F30"))
	# Dos obeliscos altos enmarcan la meta, a 13 m por detrás.
	for side: float in [-1.0, 1.0]:
		add_prop_at("obelisk", "SummitObelisk%s" % ("N" if side < 0.0 else "S"), goal + forward * 13.0 + lateral * side * 10.0 - Vector3(0.0, 10.0, 0.0), yaw - 90.0, {
			"height": 24.0, "width": 2.6, "rune_energy": 0.7, "seed_value": 40,
		})
	# Landmark: la torre del homenaje, que sale de la bruma tras la cumbre.
	add_prop("citadel", "Keep", Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)), goal + forward * 52.0 - Vector3(0.0, 22.0, 0.0)), {
		"width": 70.0, "height": 40.0, "eclipse": false, "windows": 5, "wall_color": stone, "seed_value": 11,
	})
	# El eclipse, sobre la torre. La luna avanza con cada checkpoint.
	var where: Vector3 = goal + forward * eclipse_distance + Vector3(0.0, eclipse_height, 0.0)
	var target: Vector3 = goal - forward * 60.0
	_eclipse = add_prop("eclipse", "Eclipse", Transform3D(Basis.looking_at(where - target, Vector3.UP), where), {
		"radius": eclipse_radius, "sun_color": _color("corona", Color("#F2E6CC")),
	}) as DecorEclipse


## Posición de la meta final: el nodo, o la tabla si aún no existe.
func _goal_position(parkour_b: Node3D) -> Vector3:
	var goals: Array[Node] = _find_nodes(level, func(node: Node) -> bool: return node is FinalGoal)
	if not goals.is_empty():
		return (goals[0] as Node3D).global_position
	var table: Variant = parkour_b.get("goal_table")
	if table != null and not (table as Array).is_empty():
		return parkour_b.global_transform * ((table as Array)[0]["position"] as Vector3)
	return parkour_b.global_transform * Vector3(_section_length(parkour_b), _section_rise(parkour_b), 0.0)


# --- Cielo, bruma y partículas -----------------------------------------------

## Estrellas: una sola malla de puntos pálidos muy lejanos, sin niebla.
func _build_sky(info_1: MazeInfo, parkour_b: Node3D) -> void:
	if info_1 == null or parkour_b == null or star_count <= 0:
		return
	var center: Vector3 = (info_1.corner() + _goal_position(parkour_b)) * 0.5
	var builder := DecorMeshBuilder.new()
	for i: int in star_count:
		var azimuth: float = _rng.randf() * TAU
		var elevation: float = deg_to_rad(_rng.randf_range(9.0, 85.0))
		var direction := Vector3(cos(azimuth) * cos(elevation), sin(elevation), sin(azimuth) * cos(elevation))
		var star: Vector3 = center + direction * 1400.0
		var size: float = _rng.randf_range(2.5, 5.0)
		var side: Vector3 = direction.cross(Vector3.UP).normalized() * size
		var up: Vector3 = side.cross(direction).normalized() * size
		var shade: float = _rng.randf_range(0.55, 1.0)
		builder.quad(star - side - up, star + side - up, star + side + up, star - side + up, center, Color(0.86 * shade, 0.84 * shade, shade))
	var stars: MeshInstance3D = _add_mesh("Stars", builder.commit())
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	stars.material_override = material
	stars.extra_cull_margin = 16000.0


## Bruma violeta oscura bajo los dos tramos de vacío: un banco de nubes y,
## justo debajo, un fondo liso del mismo color que cierra los huecos.
func _build_mist(parkour_a: Node3D, parkour_b: Node3D) -> void:
	if mist_puffs <= 0:
		return
	if parkour_a != null:
		var length: float = _section_length(parkour_a)
		_add_mist("MistA", parkour_a.global_transform * Vector3(length * 0.5, -4.4, 0.0), Vector3(length + 60.0, 0.6, 84.0), maxi(1, mist_puffs * 2 / 3), seed_value)
	if parkour_b != null:
		var length: float = _section_length(parkour_b)
		_add_mist("MistB", parkour_b.global_transform * Vector3(length * 0.5 + 50.0, -4.4, 0.0), Vector3(length + 130.0, 0.6, 90.0), mist_puffs, seed_value + 1)


func _add_mist(node_name: String, center: Vector3, area: Vector3, puffs: int, puff_seed: int) -> void:
	add_prop_at("clouds", node_name, center, 0.0, {
		"count": puffs, "area": area, "puff_radii": Vector3(10.0, 0.6, 8.0), "scale_range": Vector2(0.8, 1.4), "seed_value": puff_seed,
	})
	var color: Color = _color("cloud", Color("#2B213B"))
	var builder := DecorMeshBuilder.new()
	# El color va en el material: el de vértice se queda en blanco.
	builder.box(DecorMeshBuilder.xf(center - Vector3(0.0, 0.4, 0.0)), Vector3(area.x + 24.0, 0.2, area.z + 24.0), Color.WHITE)
	var bed: MeshInstance3D = _add_mesh("%sBed" % node_name, builder.commit())
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.18
	bed.material_override = material


func _build_particles(info_1: MazeInfo, info_2: MazeInfo, parkour_a: Node3D, parkour_b: Node3D) -> void:
	var motes := Color(0.8, 0.76, 0.92, 0.5)
	for pair: Array in [[info_1, "DustMaze1", 36], [info_2, "DustMaze2", 20]]:
		var info: MazeInfo = pair[0]
		if info == null:
			continue
		var size: Vector3 = info.size()
		add_particles(pair[1], info.xform * Vector3(size.x * 0.5, 1.5, size.z * 0.5), Vector3(size.x * 0.5, 1.1, size.z * 0.5), pair[2], motes, 0.04, 10.0, Vector3(0.0, 0.01, 0.0), 0.1)
	# Ceniza clara que sube despacio desde la bruma, lejos del recorrido.
	var ash := Color(0.92, 0.88, 0.82, 0.75)
	if parkour_a != null:
		var length: float = _section_length(parkour_a)
		add_particles("AshA", parkour_a.global_transform * Vector3(length * 0.5, -1.0, 17.0), Vector3(length * 0.5, 2.5, 5.0), 14, ash, 0.07, 8.0, Vector3(0.0, 0.05, 0.0), 0.2)
	if parkour_b != null:
		var length: float = _section_length(parkour_b)
		var rise: float = _section_rise(parkour_b)
		add_particles("AshB", parkour_b.global_transform * Vector3(length * 0.5, rise * 0.5 - 1.0, -19.0), Vector3(length * 0.5, rise * 0.5 + 2.0, 4.0), 18, ash, 0.07, 8.0, Vector3(0.0, 0.05, 0.0), 0.2)
		# Lluvia de chispas claras sobre la cumbre cuando el eclipse se completa.
		_halo = add_particles("Halo", _goal_position(parkour_b) + Vector3(0.0, 13.0, 0.0), Vector3(9.0, 5.0, 9.0), 40, Color(1.0, 0.92, 0.7, 0.9), 0.12, 3.5, Vector3(0.0, -0.7, 0.0), 0.6)
		_halo.one_shot = true
		_halo.explosiveness = 0.5
		_halo.preprocess = 0.0
		_halo.emitting = false

	# Un solo emisor de polvo para todas las plataformas frágiles.
	_dust = add_particles("CrumbleDust", level.global_position, Vector3(1.3, 0.1, 1.3), 14, Color(0.6, 0.56, 0.7, 0.7), 0.1, 0.9, Vector3(0.0, -2.5, 0.0), 0.6)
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


## Altura que gana la sección: la de su Exit o la de su plataforma más alta.
func _section_rise(section: Node3D) -> float:
	var exit_marker: Node3D = section.get_node_or_null("Exit") as Node3D
	if exit_marker != null:
		return exit_marker.position.y
	var top: float = 0.0
	for entry: Dictionary in section.get("platform_table"):
		top = maxf(top, (entry["position"] as Vector3).y + (entry["size"] as Vector3).y * 0.5)
	return top


func _find_nodes(node: Node, matches: Callable) -> Array[Node]:
	var found: Array[Node] = []
	if matches.call(node):
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_find_nodes(child, matches))
	return found


# --- Plataformas frágiles ----------------------------------------------------

func _hook_crumbling() -> void:
	for platform: Node in _find_nodes(level, func(node: Node) -> bool: return node is CrumblingPlatform):
		var id: int = platform.get_instance_id()
		if _dust_hooked.has(id):
			continue
		_dust_hooked[id] = true
		(platform as CrumblingPlatform).crumble_started.connect(_on_crumble_started.bind(platform))


func _on_crumble_started(platform: Node3D) -> void:
	if not is_instance_valid(_dust) or not is_instance_valid(platform):
		return
	_dust.global_position = platform.global_position - Vector3(0.0, 0.3, 0.0)
	_dust.restart()
	_dust.emitting = true


# --- Avance del eclipse ------------------------------------------------------

## Pasos del eclipse: uno por checkpoint y el último al tocar la meta.
func get_eclipse_steps() -> int:
	return _checkpoints.size() + 1


func get_eclipse() -> DecorEclipse:
	return _eclipse


func _hook_progress() -> void:
	_checkpoints.clear()
	for section_name: String in SECTIONS:
		var section: Node3D = level.get_node_or_null(section_name) as Node3D
		if section == null:
			continue
		var found: Array[Node] = _find_nodes(section, func(node: Node) -> bool: return node is Checkpoint)
		found.sort_custom(func(a: Node, b: Node) -> bool:
			return section.to_local((a as Node3D).global_position).x < section.to_local((b as Node3D).global_position).x)
		for checkpoint: Node in found:
			_checkpoints.append((checkpoint as Node3D).global_position)
	if not GameManager.checkpoint_activated.is_connected(_on_checkpoint_activated):
		GameManager.checkpoint_activated.connect(_on_checkpoint_activated)
	for goal: Node in _find_nodes(level, func(node: Node) -> bool: return node is FinalGoal):
		if not (goal as FinalGoal).completed.is_connected(_on_goal_completed):
			(goal as FinalGoal).completed.connect(_on_goal_completed)
	if _eclipse != null:
		_eclipse.total_steps = get_eclipse_steps()
		var shown: int = get_eclipse_steps() if _complete else _step
		_eclipse.set_step(eclipse_preview if eclipse_preview >= 0 else shown, false)


## Cada checkpoint cuenta una sola vez y nunca hace retroceder el eclipse.
func _on_checkpoint_activated(checkpoint_position: Vector3) -> void:
	for i: int in _checkpoints.size():
		if _checkpoints[i].distance_to(checkpoint_position) > CHECKPOINT_REACH or i + 1 <= _step:
			continue
		_step = i + 1
		if is_instance_valid(_eclipse) and not _complete:
			_eclipse.set_step(_step)
		_play_cue("Bell")
		return


func _on_goal_completed() -> void:
	if _complete:
		return
	_complete = true
	if is_instance_valid(_eclipse):
		_eclipse.set_step(get_eclipse_steps())
	if is_instance_valid(_halo):
		_halo.restart()
		_halo.emitting = true
	_play_cue("Choir")


# --- Sonidos puntuales -------------------------------------------------------

## Reproductor que no suena al empezar: lo dispara un evento del nivel.
func _cue(node_name: String, bus: StringName) -> AudioStreamPlayer:
	var audio: Node = get_node_or_null("Audio")
	if audio == null:
		audio = Node.new()
		audio.name = "Audio"
		add_child(audio)
	var player: AudioStreamPlayer = audio.get_node_or_null(node_name) as AudioStreamPlayer
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = node_name
		audio.add_child(player)
	player.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	return player


func _play_cue(node_name: String) -> void:
	var player: AudioStreamPlayer = get_node_or_null("Audio/%s" % node_name) as AudioStreamPlayer
	if player != null and player.stream != null:
		player.play()
