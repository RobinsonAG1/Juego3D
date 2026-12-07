extends Node
## Verificación de la Fase 2 de dirección de arte: decoración del Nivel 1.
##
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_2.tscn --quit-after 4000

const LEVEL_PATH: String = "res://levels/level_1.tscn"
const THEME_PATH: String = "res://themes/theme_level_1.tres"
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
	print("RESULTADO DECORACIÓN FASE 2: %d comprobaciones, %d fallos" % [_checks, _failures])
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
	var bare_position: Vector3 = (bare.get_node("Maze1/Player") as Node3D).global_position
	bare.free()
	for i: int in 4:
		await get_tree().physics_frame

	var level: Node3D = (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	var decor: DecorLevel = level.get_node_or_null("Decor") as DecorLevel
	_check("Nivel 1: tiene el nodo Decor", decor != null)
	if decor == null:
		return
	var level_theme: LevelTheme = load(THEME_PATH) as LevelTheme
	_check("Decor: usa theme_level_1", decor.level_theme == level_theme)
	_check("Decor: construida", decor.get_node_or_null("Generated") != null and decor.get_node("Generated").get_child_count() > 10)

	# --- Presupuestos ---
	var triangles: int = decor.get_triangle_count()
	_check("Presupuesto: %d triángulos (máx. 60 000)" % triangles, triangles > 1000 and triangles <= MAX_TRIANGLES, triangles)
	_check("Presupuesto: %d luces omni de decoración (máx. 12)" % decor.get_omni_count(), decor.get_omni_count() <= MAX_OMNI)
	var emitters: int = decor.get_emitter_count()
	_check("Presupuesto: %d emisores de partículas (máx. 8)" % emitters, emitters > 0 and emitters <= MAX_EMITTERS, emitters)
	_check("Decoración sin colisión", _count_collision(decor) == 0, _count_collision(decor))
	var instances: int = _count_class(decor, "MeshInstance3D") + _count_class(decor, "MultiMeshInstance3D")
	_check("Decoración en %d mallas (pocas llamadas de dibujo)" % instances, instances <= 40, instances)
	for light: Node in _find_class(decor, "OmniLight3D"):
		_check("Luz de decoración sin sombras", not (light as OmniLight3D).shadow_enabled)

	# --- Tema aplicado ---
	var world: WorldEnvironment = level.get_node("Maze1/WorldEnvironment") as WorldEnvironment
	var sun: DirectionalLight3D = level.get_node("Maze1/Sun") as DirectionalLight3D
	var env: Environment = world.environment
	_check("Tema: ambiente", env.ambient_light_color.is_equal_approx(level_theme.ambient_color) and is_equal_approx(env.ambient_light_energy, level_theme.ambient_energy))
	_check("Tema: niebla", env.fog_enabled and is_equal_approx(env.fog_density, level_theme.fog_density))
	_check("Tema: exposición", is_equal_approx(env.tonemap_exposure, level_theme.tonemap_exposure))
	_check("Tema: cielo", (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color.is_equal_approx(level_theme.sky_top))
	_check("Tema: sol", sun.light_color.is_equal_approx(level_theme.sun_color) and is_equal_approx(sun.light_energy, level_theme.sun_energy))
	_check("Tema: un solo entorno y un solo sol", _count_class(level, "WorldEnvironment") == 1 and _count_class(level, "DirectionalLight3D") == 1)
	for maze_name: String in ["Maze1", "Maze2"]:
		var generator: MazeGenerator = level.get_node("%s/Maze" % maze_name) as MazeGenerator
		var wall_mesh: MeshInstance3D = generator.get_node("Generated/Walls").get_child(0).get_node("Mesh") as MeshInstance3D
		_check("Tema: muros de %s" % maze_name, wall_mesh.material_override == level_theme.wall_material)
		_check("Tema: suelo de %s" % maze_name, (generator.get_node("Generated/Floor/Mesh") as MeshInstance3D).material_override == level_theme.floor_material)

	# --- La geometría jugable no cambia ---
	_check_position("Maze1/Exit", level, Vector3(40.5, 0.1, 24.0))
	_check_position("ParkourA", level, Vector3(40.5, 0.0, 24.0))
	_check_position("Maze2", level, Vector3(66.5, 0.7, 24.0))
	_check_position("ParkourB", level, Vector3(89.0, 0.7, 36.0))
	_check_position("ParkourB/Exit", level, Vector3(116.0, 2.3, 36.0))
	_check_position("Goal", level, Vector3(116.0, 2.2, 36.0))
	_check("Geometría: los muros que dice el mapa", level.get_node("Maze1/Maze/Generated/Walls").get_child_count() == _wall_runs((level.get_node("Maze1/Maze") as MazeGenerator).maze_text))
	_check("Geometría: 3 plataformas de ParkourA y su foso", level.get_node("ParkourA/Generated").find_child("P3", true, false) != null and level.get_node("ParkourA/Generated").find_child("Foso", true, false) != null)

	# --- Laberintos: pasillos libres ---
	for maze_name: String in ["Maze1", "Maze2"]:
		var info: DecorLevel.MazeInfo = decor.maze_info(level.get_node(maze_name))
		_check("%s: camino S→E resuelto" % maze_name, info != null and info.path.size() > 5)
		var dressing: MeshInstance3D = decor.get_node_or_null("Generated/%sDressing" % maze_name) as MeshInstance3D
		_check("%s: vestido en una sola malla" % maze_name, dressing != null and dressing.mesh != null)
		if dressing != null and info != null:
			var intrusion: float = _max_corridor_intrusion(dressing, info)
			_check("%s: nada sobresale más de 0,15 m en los pasillos" % maze_name, intrusion <= 0.15 + 0.005, intrusion)
			_check_colors("%s vestido" % maze_name, dressing.mesh as ArrayMesh)
		var floor_mesh: MeshInstance3D = decor.get_node_or_null("Generated/%sFloor" % maze_name) as MeshInstance3D
		_check("%s: decals de suelo" % maze_name, floor_mesh != null and floor_mesh.mesh.get_surface_count() == 2)
		if floor_mesh != null and info != null:
			var box: AABB = floor_mesh.global_transform * floor_mesh.get_aabb()
			_check("%s: decals planos (0,02 m como máximo)" % maze_name, box.end.y - info.corner().y <= 0.02 and box.size.y <= 0.02, box)
			_check("%s: camino claro y callejón oscuro" % maze_name, floor_mesh.mesh.surface_get_material(0) == level_theme.floor_correct_material and floor_mesh.mesh.surface_get_material(1) == level_theme.floor_deadend_material)
			var path_triangles: int = floor_mesh.mesh.surface_get_array_len(0) / 3
			_check("%s: un decal por casilla del camino" % maze_name, path_triangles == info.path.size() * 2, path_triangles)

	# --- Murales ---
	var floors: Dictionary = {"MuralWalk": 0.0, "MuralJump": 0.0, "MuralCheckpoint": 0.7}
	for mural_name: String in floors:
		var mural: DecorMural = decor.get_node_or_null("Generated/%s" % mural_name) as DecorMural
		_check("%s: existe" % mural_name, mural != null)
		if mural == null:
			continue
		var box: AABB = mural.get_mesh_instance().global_transform * mural.get_mesh().get_aabb()
		var low: float = box.position.y - float(floors[mural_name])
		var high: float = box.end.y - float(floors[mural_name])
		_check("%s: entre 1,6 y 2,3 m" % mural_name, low >= 1.6 - 0.005 and high <= 2.3 + 0.005, "%.2f a %.2f" % [low, high])
		_check("%s: relieve de 0,15 m como máximo" % mural_name, mural.get_mesh().get_aabb().end.z <= 0.15 and mural.get_mesh().get_aabb().position.z >= -0.001)
		_check("%s: emisión de 0,3 como máximo" % mural_name, mural.relief_energy <= 0.3)
		_check_colors(mural_name, mural.get_mesh())
	var pictograms: Array = []
	for mural_name: String in floors:
		var mural: DecorMural = decor.get_node_or_null("Generated/%s" % mural_name) as DecorMural
		if mural != null:
			pictograms.append(mural.pictogram)
	_check("Murales: tres pictogramas distintos", pictograms.size() == 3 and pictograms[0] != pictograms[1] and pictograms[1] != pictograms[2] and pictograms[0] != pictograms[2])
	var walk: Node3D = decor.get_node_or_null("Generated/MuralWalk") as Node3D
	var spawn: Vector3 = (level.get_node("Maze1/Entry") as Node3D).global_position
	if walk != null:
		_check("Mural 1: junto al inicio", walk.global_position.distance_to(spawn) < 9.0, walk.global_position)
	var jump: Node3D = decor.get_node_or_null("Generated/MuralJump") as Node3D
	if jump != null:
		_check("Mural 2: antes del Parkour A", jump.global_position.distance_to((level.get_node("Maze1/Exit") as Node3D).global_position) < 9.0, jump.global_position)
	var pillar: Node3D = decor.get_node_or_null("Generated/MuralCheckpoint") as Node3D
	var checkpoint: Node3D = level.get_node("ParkourA/Generated").find_child("CP1", true, false) as Node3D
	if pillar != null and checkpoint != null:
		_check("Mural 3: junto a CP1", pillar.global_position.distance_to(checkpoint.global_position) < 10.0, pillar.global_position.distance_to(checkpoint.global_position))

	# --- Decoración alta lejos del recorrido ---
	var route: Array[Vector3] = _route_points(level, decor)
	var tall: int = 0
	for node: Node in decor.get_node("Generated").get_children():
		if not (node is DecorColumn or node is DecorArch or node is DecorGate):
			continue
		if String(node.name).begins_with("GoalColumn"):
			continue  # Enmarcan la meta, detrás del final del recorrido.
		tall += 1
		var nearest: float = INF
		for point: Vector3 in route:
			nearest = minf(nearest, Vector2(point.x - (node as Node3D).global_position.x, point.z - (node as Node3D).global_position.z).length())
		_check("%s: a 6 m o más del recorrido" % node.name, nearest >= 6.0, nearest)
	_check("Decoración alta: columnas, arco y portón", tall >= 10, tall)
	var gate: DecorGate = decor.get_node_or_null("Generated/TempleGate") as DecorGate
	_check("Landmark: portón tras la meta", gate != null and gate.global_position.x > (level.get_node("Goal") as Node3D).global_position.x + 20.0)
	if gate != null:
		_check("Landmark: asoma por encima de los muros", gate.global_position.y + gate.height > 20.0)
	_check("Meta: dos columnas la enmarcan", decor.get_node_or_null("Generated/GoalColumnL") != null and decor.get_node_or_null("Generated/GoalColumnR") != null)

	# --- Fosos ---
	for pit: Array in [["PitA", "ParkourA"], ["PitB", "ParkourB"]]:
		var pit_mesh: MeshInstance3D = decor.get_node_or_null("Generated/%s" % pit[0]) as MeshInstance3D
		_check("%s: vestido en una sola malla" % pit[0], pit_mesh != null and pit_mesh.mesh != null and pit_mesh.mesh.get_surface_count() >= 1)
		if pit_mesh == null:
			continue
		var gap: float = _min_platform_gap(pit_mesh, level.get_node(pit[1]) as Node3D)
		_check("%s: nada a menos de 3 m de una plataforma" % pit[0], gap >= 3.0 - 0.6, gap)
		_check_colors(pit[0], pit_mesh.mesh as ArrayMesh)
	var mist: DecorClouds = decor.get_node_or_null("Generated/MistBed") as DecorClouds
	_check("Niebla: lecho bajo el nivel en un MultiMesh", mist != null and mist.global_position.y < -2.5)

	# --- Audio ---
	for bus: String in ["Master", "Music", "Ambient", "SFX"]:
		_check("Audio: bus %s" % bus, AudioServer.get_bus_index(bus) >= 0)
	for player_name: String in ["Music", "Ambient"]:
		var audio: AudioStreamPlayer = decor.get_node_or_null("Audio/%s" % player_name) as AudioStreamPlayer
		_check("Audio: reproductor %s en su bus" % player_name, audio != null and audio.bus == StringName(player_name))
		if audio != null:
			_check("Audio: %s con el stream vacío" % player_name, audio.stream == null)

	# --- El jugador sigue jugando igual ---
	var player: Player = level.get_node("Maze1/Player") as Player
	for i: int in 30:
		await get_tree().physics_frame
	# Cargado en caliente, el Nivel 1 desplazaba al jugador 0,4 m en el primer
	# paso; level_1.gd lo evita desde el pase final (Fase 7).
	_check("Jugador: en el suelo, en la S, sin deriva", player.is_on_floor() and player.global_position.length() < 0.05, player.global_position)
	_check("Jugador: misma posición que sin decoración", player.global_position.distance_to(bare_position) < 0.01, "%s frente a %s" % [player.global_position, bare_position])
	Input.action_press("move_forward")
	for i: int in 90:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check("Jugador: recorre el primer pasillo sin tropezar", player.global_position.x > 5.0 and absf(player.global_position.z) < 0.5 and player.is_on_floor(), player.global_position)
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
	return decor.get_node("Generated").get_child_count() == before and _count_class(decor, "AudioStreamPlayer") == 2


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


## Distancia mínima (en planta) de la decoración del foso con volumen a una plataforma.
func _min_platform_gap(pit_mesh: MeshInstance3D, section: Node3D) -> float:
	var rects: Array[Rect2] = []
	var floor_top: float = 0.0
	for entry: Dictionary in section.get("platform_table"):
		var center: Vector3 = entry["position"]
		var size: Vector3 = entry["size"]
		if String(entry.get("kind", "platform")) == "floor":
			floor_top = center.y + size.y * 0.5
		else:
			rects.append(Rect2(center.x - size.x * 0.5, center.z - size.z * 0.5, size.x, size.z))
	var to_section: Transform3D = section.global_transform.affine_inverse() * pit_mesh.global_transform
	var nearest: float = INF
	for surface: int in pit_mesh.mesh.get_surface_count():
		var vertices: PackedVector3Array = pit_mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for vertex: Vector3 in vertices:
			var local: Vector3 = to_section * vertex
			if local.y < floor_top + 0.05:
				continue  # Manchas planas de tierra.
			var point := Vector2(local.x, local.z)
			for rect: Rect2 in rects:
				var dx: float = maxf(maxf(rect.position.x - point.x, 0.0), point.x - rect.end.x)
				var dz: float = maxf(maxf(rect.position.y - point.y, 0.0), point.y - rect.end.y)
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
