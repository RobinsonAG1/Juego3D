extends Node
## Verificación de la Fase 3 de dirección de arte: decoración del Nivel 2.
##
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_3.tscn --quit-after 4000

const LEVEL_PATH: String = "res://levels/level_2.tscn"
const THEME_PATH: String = "res://themes/theme_level_2.tres"
const MAX_TRIANGLES: int = 60000
const MAX_OMNI: int = 12
const MAX_EMITTERS: int = 8
const MAX_SATURATION: float = 0.45
const MAX_EMISSIVE_SATURATION: float = 0.55

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await get_tree().physics_frame
	await _test_level()
	print("RESULTADO DECORACIÓN FASE 3: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _check(label: String, ok: bool, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("%s: FALLO (%s)" % [label, detail])


func _test_level() -> void:
	# Referencia: el mismo nivel sin decoración, para comparar al jugador.
	var bare: Node3D = (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	bare.get_node("Decor").free()
	add_child(bare)
	for i: int in 36:
		await get_tree().physics_frame
	var bare_position: Vector3 = (bare.get_node("Player") as Node3D).global_position
	bare.free()
	for i: int in 4:
		await get_tree().physics_frame

	var level: Node3D = (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	var decor: DecorLevel2 = level.get_node_or_null("Decor") as DecorLevel2
	_check("Nivel 2: tiene el nodo Decor", decor != null)
	if decor == null:
		return
	var generated: Node = decor.get_node_or_null("Generated")
	var level_theme: LevelTheme = load(THEME_PATH) as LevelTheme
	_check("Decor: usa theme_level_2", decor.level_theme == level_theme)
	_check("Decor: construida", generated != null and generated.get_child_count() > 10)
	_check("Decor: no repinta el suelo (el nivel ya trae sus guías)", not decor.floor_patches and decor.get_node_or_null("Generated/Maze1Floor") == null)

	# --- Presupuestos ---
	var triangles: int = decor.get_triangle_count()
	_check("Presupuesto: %d triángulos (máx. 60 000)" % triangles, triangles > 1000 and triangles <= MAX_TRIANGLES, triangles)
	print("Decoración: %d triángulos, %d luces omni, %d emisores, %d mallas. Luces omni del nivel entero: %d" % [
		triangles, decor.get_omni_count(), decor.get_emitter_count(),
		_count_class(decor, "MeshInstance3D") + _count_class(decor, "MultiMeshInstance3D"), _count_class(level, "OmniLight3D"),
	])
	_check("Presupuesto: la decoración no añade luces omni", decor.get_omni_count() == 0, decor.get_omni_count())
	var emitters: int = decor.get_emitter_count()
	_check("Presupuesto: %d emisores de partículas (máx. 8)" % emitters, emitters > 0 and emitters <= MAX_EMITTERS, emitters)
	_check("Decoración sin colisión", _count_collision(decor) == 0, _count_collision(decor))
	var instances: int = _count_class(decor, "MeshInstance3D") + _count_class(decor, "MultiMeshInstance3D")
	_check("Decoración en %d mallas (pocas llamadas de dibujo)" % instances, instances <= 45, instances)

	# --- Tema aplicado ---
	var world: WorldEnvironment = level.get_node("WorldEnvironment") as WorldEnvironment
	var sun: DirectionalLight3D = level.get_node("Sun") as DirectionalLight3D
	var env: Environment = world.environment
	_check("Tema: ambiente", env.ambient_light_color.is_equal_approx(level_theme.ambient_color) and is_equal_approx(env.ambient_light_energy, level_theme.ambient_energy))
	_check("Tema: niebla", env.fog_enabled and is_equal_approx(env.fog_density, level_theme.fog_density) and is_equal_approx(env.fog_sky_affect, level_theme.fog_sky_affect))
	_check("Tema: cielo", (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color.is_equal_approx(level_theme.sky_top))
	_check("Tema: sol", sun.light_color.is_equal_approx(level_theme.sun_color) and is_equal_approx(sun.light_energy, level_theme.sun_energy) and sun.shadow_enabled)
	_check("Tema: sol bajo de atardecer", sun.rotation_degrees.x > -35.0 and sun.rotation_degrees.x < -15.0, sun.rotation_degrees)
	_check("Tema: un solo entorno y un solo sol", _count_class(level, "WorldEnvironment") == 1 and _count_class(level, "DirectionalLight3D") == 1)
	_check("Tema: conserva los materiales de arenisca del nivel", level_theme.wall_material.resource_path.ends_with("mat_sandstone_wall.tres") and level_theme.floor_material.resource_path.ends_with("mat_sandstone.tres") and level_theme.floor_correct_material.resource_path.ends_with("mat_floor_path.tres") and level_theme.floor_deadend_material.resource_path.ends_with("mat_floor_dark.tres"))
	for maze_name: String in ["Maze1", "Maze2"]:
		var generator: MazeGenerator = level.get_node("%s/Maze" % maze_name) as MazeGenerator
		var wall_mesh: MeshInstance3D = generator.get_node("Generated/Walls").get_child(0).get_node("Mesh") as MeshInstance3D
		_check("Tema: muros de %s" % maze_name, wall_mesh.material_override == level_theme.wall_material)
		_check("Tema: suelo de %s" % maze_name, (generator.get_node("Generated/Floor/Mesh") as MeshInstance3D).material_override == level_theme.floor_material)

	# --- La geometría jugable no cambia ---
	_check_position("Maze1", level, Vector3(0.0, 0.0, 0.0))
	_check_position("Maze1/Exit", level, Vector3(45.0, 0.1, 24.0))
	_check_position("ParkourA", level, Vector3(46.5, 0.0, 24.0))
	_check_position("ParkourA/Exit", level, Vector3(81.5, 0.1, 24.0))
	_check_position("Maze2", level, Vector3(86.0, 0.0, 24.0))
	_check_position("Maze2/Exit", level, Vector3(113.0, 0.1, 36.0))
	_check_position("ParkourB", level, Vector3(114.5, 0.0, 36.0))
	_check_position("ParkourB/Exit", level, Vector3(156.5, 0.6, 36.0))
	_check("Geometría: los muros que dice el mapa", level.get_node("Maze1/Maze/Generated/Walls").get_child_count() == _wall_runs((level.get_node("Maze1/Maze") as MazeGenerator).maze_text))
	var moving: Array[Node3D] = []
	for section_name: String in ["ParkourA", "ParkourB"]:
		var section: Node3D = level.get_node(section_name) as Node3D
		for entry: Dictionary in section.get("moving_platform_table"):
			var platform: Node3D = section.get_node("Generated").find_child(String(entry["name"]), true, false) as Node3D
			_check("Geometría: plataforma móvil %s" % entry["name"], platform != null)
			if platform != null:
				moving.append(platform)
	_check("Geometría: 4 plataformas móviles", moving.size() == 4, moving.size())
	var torches: int = _count_class(level, "OmniLight3D")
	_check("Antorchas del nivel intactas (14 luces)", torches == 14, torches)

	# --- Laberintos: pasillos libres ---
	for maze_name: String in ["Maze1", "Maze2"]:
		var info: DecorLevel.MazeInfo = decor.maze_info(level.get_node(maze_name))
		_check("%s: camino S→E resuelto y ordenado" % maze_name, info != null and info.path.size() > 5 and info.route.size() == info.path.size() and info.route[0] == info.start and info.route[-1] == info.goal)
		var dressing: MeshInstance3D = decor.get_node_or_null("Generated/%sDressing" % maze_name) as MeshInstance3D
		_check("%s: vestido en una sola malla" % maze_name, dressing != null and dressing.mesh != null)
		if dressing != null and info != null:
			var intrusion: float = _max_corridor_intrusion(dressing, info)
			_check("%s: nada sobresale más de 0,15 m en los pasillos" % maze_name, intrusion <= 0.15 + 0.005, intrusion)
			_check_colors("%s vestido" % maze_name, dressing.mesh as ArrayMesh)

	# --- Murales ---
	var murals: Array[String] = ["MuralShuttle", "MuralLateral"]
	for mural_name: String in murals:
		var mural: DecorMural = decor.get_node_or_null("Generated/%s" % mural_name) as DecorMural
		_check("%s: existe" % mural_name, mural != null)
		if mural == null:
			continue
		var box: AABB = mural.get_mesh_instance().global_transform * mural.get_mesh().get_aabb()
		_check("%s: entre 1,6 y 2,3 m" % mural_name, box.position.y >= 1.6 - 0.005 and box.end.y <= 2.3 + 0.005, "%.2f a %.2f" % [box.position.y, box.end.y])
		_check("%s: relieve de 0,15 m como máximo" % mural_name, mural.get_mesh().get_aabb().end.z <= 0.15 and mural.get_mesh().get_aabb().position.z >= -0.001)
		_check("%s: emisión de 0,3 como máximo" % mural_name, mural.relief_energy <= 0.3)
		_check_colors(mural_name, mural.get_mesh())
	var shuttle: DecorMural = decor.get_node_or_null("Generated/MuralShuttle") as DecorMural
	var lateral: DecorMural = decor.get_node_or_null("Generated/MuralLateral") as DecorMural
	if shuttle != null and lateral != null:
		_check("Murales: lanzadera y lateral", shuttle.pictogram == DecorMural.Pictogram.MOVING_SHUTTLE and lateral.pictogram == DecorMural.Pictogram.MOVING_LATERAL)
		var maze_exit: Vector3 = (level.get_node("Maze1/Exit") as Node3D).global_position
		_check("Mural 1: al final del Laberinto 1, antes de la primera móvil", shuttle.global_position.distance_to(maze_exit) < 7.0, shuttle.global_position.distance_to(maze_exit))
		_check("Mural 1: sobre un muro, mirando al pasillo", absf(shuttle.global_position.z - 25.5) < 0.01 and shuttle.global_transform.basis.z.dot(Vector3(0, 0, -1)) > 0.99, shuttle.global_transform)
		var m2: Node3D = level.get_node("ParkourA/Generated").find_child("M2", true, false) as Node3D
		_check("Mural 2: antes de la primera plataforma lateral", m2 != null and lateral.global_position.x < m2.global_position.x - 3.0 and lateral.global_position.x > m2.global_position.x - 9.0, lateral.global_position)
		_check("Mural 2: mira hacia el recorrido", lateral.global_transform.basis.z.dot(Vector3(0, 0, 1)) > 0.99)
	var slab: DecorReliefWall = decor.get_node_or_null("Generated/MuralSlab") as DecorReliefWall
	_check("Mural 2: losa de apoyo de 2,5 m sobre el muro del foso", slab != null and slab.height <= 2.5 and absf(slab.global_position.y) < 0.01)
	if slab != null:
		_check("Mural 2: la losa, a 3 m o más de las plataformas", _min_platform_gap_box(slab.get_mesh_instance(), level.get_node("ParkourA") as Node3D, -INF) >= 3.0, _min_platform_gap_box(slab.get_mesh_instance(), level.get_node("ParkourA") as Node3D, -INF))

	# --- Mecanismos del foso ---
	var gears: Array[Node] = []
	for node: Node in generated.get_children():
		if node is DecorGear:
			gears.append(node)
	_check("Mecanismos: 4 engranajes (dos por plataforma móvil del foso)", gears.size() == 4, gears.size())
	var parkour_a: Node3D = level.get_node("ParkourA") as Node3D
	for gear: DecorGear in gears:
		var box: AABB = gear.get_mesh_instance().global_transform * gear.get_mesh().get_aabb()
		_check("%s: por debajo de las plataformas" % gear.name, box.end.y <= parkour_a.global_position.y - 0.25 + 0.001, box.end.y)
		_check("%s: pegado al muro norte (0,45 m como máximo)" % gear.name, box.end.z <= parkour_a.global_position.z - 6.0 + 0.45 and box.position.z >= parkour_a.global_position.z - 6.01, box)
		_check("%s: gira" % gear.name, absf(gear.rotation_speed) > 1.0)
		_check_colors(gear.name, gear.get_mesh())
	if gears.size() == 4:
		_check("Mecanismos: cada pareja gira en sentidos opuestos", (gears[0] as DecorGear).rotation_speed * (gears[1] as DecorGear).rotation_speed < 0.0)
	var grooves: MeshInstance3D = decor.get_node_or_null("Generated/PitGrooves") as MeshInstance3D
	_check("Raíles grabados: una malla", grooves != null and grooves.mesh != null)
	if grooves != null:
		var box: AABB = grooves.global_transform * grooves.get_aabb()
		_check("Raíles grabados: planos (0,02 m como máximo) sobre el suelo del foso", box.position.y >= -2.5 - 0.001 and box.end.y <= -2.5 + 0.02, box)
		_check("Raíles grabados: dentro del foso", box.position.x >= 46.5 and box.end.x <= 46.5 + 29.0 and box.position.z >= 18.0 and box.end.z <= 30.0, box)

	# --- Decoración alta lejos del recorrido ---
	var route: Array[Vector3] = _route_points(level, decor)
	var tall: int = 0
	for node: Node in generated.get_children():
		if not (node is DecorColumn or node is DecorArch or node is DecorAqueduct or node is DecorRock or node is DecorRift):
			continue
		var mesh_instance: MeshInstance3D = (node as DecorProp).get_mesh_instance()
		var box: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		if node is DecorRock and box.end.y < 0.0:
			continue  # Islote que queda entero por debajo del suelo: no tapa nada.
		tall += 1
		var nearest: float = INF
		for point: Vector3 in route:
			var dx: float = maxf(maxf(box.position.x - point.x, 0.0), point.x - box.end.x)
			var dz: float = maxf(maxf(box.position.z - point.z, 0.0), point.z - box.end.z)
			nearest = minf(nearest, Vector2(dx, dz).length())
		_check("%s: a 6 m o más del recorrido" % node.name, nearest >= 6.0, nearest)
		if not node is DecorRift:
			_check_colors(node.name, (node as DecorProp).get_mesh())
	_check("Decoración alta: ruinas, islotes y acueducto", tall >= 14, tall)
	var goal_position: Vector3 = (level.get_node("ParkourB/Exit") as Node3D).global_position
	var aqueduct: DecorAqueduct = decor.get_node_or_null("Generated/Aqueduct") as DecorAqueduct
	_check("Landmark: acueducto roto tras la meta", aqueduct != null and aqueduct.global_position.x > goal_position.x + 30.0 and aqueduct.missing_bays.size() >= 1)
	if aqueduct != null:
		var box: AABB = aqueduct.get_mesh_instance().global_transform * aqueduct.get_mesh().get_aabb()
		_check("Landmark: cruza el horizonte (más de 100 m de lado a lado)", box.size.z > 100.0 and box.size.x < 8.0, box.size)
		_check("Landmark: asoma por encima de los muros", box.end.y > 10.0, box.end.y)
	var rift: DecorRift = decor.get_node_or_null("Generated/Rift") as DecorRift
	_check("Adelanto del Nivel 3: grieta tras la meta", rift != null and rift.global_position.x > goal_position.x + 30.0)
	if rift != null:
		_check("Grieta: resplandor granate apagado, no el rojo de peligro", rift.glow_color.v < 0.6 and rift.glow_color.s < 0.75, rift.glow_color)
	var mist: DecorClouds = decor.get_node_or_null("Generated/MistBed") as DecorClouds
	_check("Niebla: lecho bajo el foso y el vacío, en un MultiMesh", mist != null and mist.global_position.y < -3.5 and mist.global_position.y > -6.0)
	for particles: Node in _find_class(decor, "GPUParticles3D"):
		var color: Color = ((particles as GPUParticles3D).draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color if (particles as GPUParticles3D).draw_pass_1 != null and (particles as GPUParticles3D).draw_pass_1.surface_get_material(0) is StandardMaterial3D else Color.GRAY
		_check("%s: partículas desaturadas" % particles.name, color.s <= MAX_SATURATION, color)

	# --- Audio ---
	for bus: String in ["Master", "Music", "Ambient", "SFX"]:
		_check("Audio: bus %s" % bus, AudioServer.get_bus_index(bus) >= 0)
	for player_name: String in ["Music", "Ambient"]:
		var audio: AudioStreamPlayer = decor.get_node_or_null("Audio/%s" % player_name) as AudioStreamPlayer
		_check("Audio: reproductor %s en su bus" % player_name, audio != null and audio.bus == StringName(player_name))
		if audio != null:
			_check("Audio: %s con el stream vacío" % player_name, audio.stream == null)
	var creaks: Array[Node] = _find_class(decor, "AudioStreamPlayer3D")
	_check("Audio: un crujido por plataforma móvil", creaks.size() == 4, creaks.size())
	for creak: Node in creaks:
		_check("Audio: %s en el bus SFX, vacío" % creak.name, (creak as AudioStreamPlayer3D).bus == &"SFX" and (creak as AudioStreamPlayer3D).stream == null)

	# --- El jugador y las plataformas siguen igual ---
	var player: Player = level.get_node("Player") as Player
	var before: Array[Vector3] = []
	for platform: Node3D in moving:
		before.append(platform.global_position)
	for i: int in 30:
		await get_tree().physics_frame
	_check("Jugador: en el suelo, en la S", player.is_on_floor() and player.global_position.length() < 0.5, player.global_position)
	_check("Jugador: misma posición que sin decoración", player.global_position.distance_to(bare_position) < 0.01, "%s frente a %s" % [player.global_position, bare_position])
	Input.action_press("move_forward")
	for i: int in 90:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check("Jugador: recorre el primer pasillo sin tropezar", player.global_position.x > 5.0 and absf(player.global_position.z) < 0.5 and player.is_on_floor(), player.global_position)
	var moved: int = 0
	for i: int in moving.size():
		if not moving[i].global_position.is_equal_approx(before[i]):
			moved += 1
	_check("Plataformas móviles: siguen moviéndose", moved >= 2, moved)
	var followed: bool = true
	for creak: Node in creaks:
		var nearest: float = INF
		for platform: Node3D in moving:
			nearest = minf(nearest, (creak as Node3D).global_position.distance_to(platform.global_position))
		followed = followed and nearest < 0.2
	_check("Audio: cada crujido sigue a su plataforma", followed)
	_check("Decor: reconstruir no duplica nada", _rebuild_is_idempotent(decor))
	level.queue_free()
	await get_tree().physics_frame


## Bloques de muro que genera MazeGenerator: tramos de "#" seguidos por fila.
func _wall_runs(map_text: String) -> int:
	var runs: int = 0
	for line: String in map_text.split("
"):
		var inside: bool = false
		for character: String in line.replace("", ""):
			if character == "#" and not inside:
				runs += 1
			inside = character == "#"
	return runs


func _rebuild_is_idempotent(decor: DecorLevel) -> bool:
	var before: int = decor.get_node("Generated").get_child_count()
	decor.build()
	return decor.get_node("Generated").get_child_count() == before and _count_class(decor, "AudioStreamPlayer") == 2 and _count_class(decor, "AudioStreamPlayer3D") == 4


func _check_position(path: String, level: Node3D, expected: Vector3) -> void:
	var node: Node3D = level.get_node_or_null(path) as Node3D
	_check("Geometría: %s en su sitio" % path, node != null and node.global_position.is_equal_approx(expected), node.global_position if node != null else "falta")


## Centros de las casillas libres y de las plataformas: el recorrido.
func _route_points(level: Node3D, decor: DecorLevel) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for maze_name: String in ["Maze1", "Maze2"]:
		var info: DecorLevel.MazeInfo = decor.maze_info(level.get_node(maze_name))
		for z: int in info.height:
			for x: int in info.width:
				if info.is_free(Vector2i(x, z)):
					points.append(info.center(Vector2i(x, z)))
	for section_name: String in ["ParkourA", "ParkourB"]:
		var section: Node3D = level.get_node(section_name) as Node3D
		for entry: Dictionary in section.get("platform_table"):
			if String(entry.get("kind", "platform")) != "floor":
				points.append(section.global_transform * (entry["position"] as Vector3))
	return points


## Cuánto se mete en un pasillo, como máximo, la malla que viste el laberinto.
func _max_corridor_intrusion(dressing: MeshInstance3D, info: DecorLevel.MazeInfo) -> float:
	var to_maze: Transform3D = info.xform.affine_inverse() * dressing.global_transform
	var worst: float = 0.0
	for surface: int in dressing.mesh.get_surface_count():
		var vertices: PackedVector3Array = dressing.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for vertex: Vector3 in vertices:
			var local: Vector3 = to_maze * vertex
			if local.y < 0.03 or local.y > info.wall_height - 0.01:
				continue
			var cell := Vector2i(floori(local.x / info.cell_size), floori(local.z / info.cell_size))
			if not info.is_free(cell):
				continue
			var fx: float = local.x - float(cell.x) * info.cell_size
			var fz: float = local.z - float(cell.y) * info.cell_size
			var depth: float = minf(minf(fx, info.cell_size - fx), minf(fz, info.cell_size - fz))
			worst = maxf(worst, depth)
	return worst


## Distancia mínima (en planta) de la caja de una malla a una plataforma.
func _min_platform_gap_box(mesh_instance: MeshInstance3D, section: Node3D, _unused: float) -> float:
	var box: AABB = section.global_transform.affine_inverse() * mesh_instance.global_transform * mesh_instance.get_aabb()
	var nearest: float = INF
	var tables: Array = []
	tables.append_array(section.get("platform_table"))
	for entry: Dictionary in tables:
		if String(entry.get("kind", "platform")) in ["floor", "wall"]:
			continue
		var center: Vector3 = entry["position"]
		var size: Vector3 = entry["size"]
		var dx: float = maxf(maxf(box.position.x - (center.x + size.x * 0.5), 0.0), (center.x - size.x * 0.5) - box.end.x)
		var dz: float = maxf(maxf(box.position.z - (center.z + size.z * 0.5), 0.0), (center.z - size.z * 0.5) - box.end.z)
		nearest = minf(nearest, Vector2(dx, dz).length())
	for entry: Dictionary in section.get("moving_platform_table"):
		var center: Vector3 = entry["position"]
		var size: Vector3 = entry.get("size", Vector3(3.0, 0.5, 3.0))
		var travel: Vector3 = entry["travel"]
		var reach := Vector3(absf(travel.x), 0.0, absf(travel.z))
		var low: Vector3 = center - size * 0.5 - reach
		var high: Vector3 = center + size * 0.5 + reach
		var dx: float = maxf(maxf(box.position.x - high.x, 0.0), low.x - box.end.x)
		var dz: float = maxf(maxf(box.position.z - high.z, 0.0), low.z - box.end.z)
		nearest = minf(nearest, Vector2(dx, dz).length())
	return nearest


func _check_colors(label: String, mesh: ArrayMesh) -> void:
	if mesh == null:
		return
	var worst: float = 0.0
	for surface: int in mesh.get_surface_count():
		var material: Material = mesh.surface_get_material(surface)
		var emissive: bool = material != null and material.resource_path.ends_with("mat_decor_emissive.tres")
		var limit: float = MAX_EMISSIVE_SATURATION if emissive else MAX_SATURATION
		var colors: PackedColorArray = mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
		for linear: Color in colors:
			worst = maxf(worst, linear.linear_to_srgb().s - limit)
	# Margen por el redondeo al pasar de lineal a sRGB.
	_check("%s: colores desaturados" % label, worst <= 0.02, worst)


func _count_collision(node: Node) -> int:
	var total: int = 1 if (node is CollisionObject3D or node is CollisionShape3D) else 0
	for child: Node in node.get_children(true):
		total += _count_collision(child)
	return total


func _count_class(node: Node, type_name: String) -> int:
	return _find_class(node, type_name).size()


func _find_class(node: Node, type_name: String) -> Array[Node]:
	var found: Array[Node] = []
	if node.is_class(type_name) and not node.is_queued_for_deletion():
		found.append(node)
	for child: Node in node.get_children(true):
		found.append_array(_find_class(child, type_name))
	return found
