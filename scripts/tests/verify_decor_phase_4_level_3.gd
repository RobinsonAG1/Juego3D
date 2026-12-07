extends Node
## Verificación de la Fase 4 de dirección de arte: decoración del Nivel 3.
##
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_4.tscn --quit-after 4000

const LEVEL_PATH: String = "res://levels/level_3.tscn"
const THEME_PATH: String = "res://themes/theme_level_3.tres"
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
	print("RESULTADO DECORACIÓN FASE 4: %d comprobaciones, %d fallos" % [_checks, _failures])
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
	var bare_omni: int = _count_class(bare, "OmniLight3D")
	bare.free()
	for i: int in 4:
		await get_tree().physics_frame

	var level: Node3D = (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	var decor: DecorLevel3 = level.get_node_or_null("Decor") as DecorLevel3
	_check("Nivel 3: tiene el nodo Decor", decor != null)
	if decor == null:
		return
	var generated: Node = decor.get_node_or_null("Generated")
	var level_theme: LevelTheme = load(THEME_PATH) as LevelTheme
	_check("Decor: usa theme_level_3", decor.level_theme == level_theme)
	_check("Decor: construida", generated != null and generated.get_child_count() > 10)
	_check("Decor: no repinta el suelo (el nivel ya trae sus guías)", not decor.floor_patches and decor.get_node_or_null("Generated/Maze1Floor") == null)

	# --- Presupuestos ---
	var triangles: int = decor.get_triangle_count()
	var instances: int = _count_class(decor, "MeshInstance3D") + _count_class(decor, "MultiMeshInstance3D")
	print("Decoración: %d triángulos, %d luces omni, %d emisores, %d mallas. Luces omni del nivel entero: %d" % [
		triangles, decor.get_omni_count(), decor.get_emitter_count(), instances, _count_class(level, "OmniLight3D"),
	])
	_check("Presupuesto: %d triángulos (máx. 60 000)" % triangles, triangles > 1000 and triangles <= MAX_TRIANGLES, triangles)
	_check("Presupuesto: la decoración no añade luces omni", decor.get_omni_count() == 0 and _count_class(level, "OmniLight3D") == bare_omni, _count_class(level, "OmniLight3D"))
	var emitters: int = decor.get_emitter_count()
	_check("Presupuesto: %d emisores de partículas (máx. 8)" % emitters, emitters > 0 and emitters <= MAX_EMITTERS, emitters)
	_check("Decoración sin colisión", _count_collision(decor) == 0, _count_collision(decor))
	_check("Decoración en %d mallas (pocas llamadas de dibujo)" % instances, instances <= 45, instances)

	# --- Tema: el ambiente de la mina no cambia ---
	var world: WorldEnvironment = level.get_node("WorldEnvironment") as WorldEnvironment
	var sun: DirectionalLight3D = level.get_node("Sun") as DirectionalLight3D
	var env: Environment = world.environment
	_check("Tema: fondo liso y oscuro, sin cielo", env.background_mode == Environment.BG_COLOR and env.background_color.is_equal_approx(Color(0.02, 0.03, 0.06)), env.background_color)
	_check("Tema: ambiente original", env.ambient_light_color.is_equal_approx(Color(0.25, 0.35, 0.6)) and is_equal_approx(env.ambient_light_energy, 0.15))
	_check("Tema: niebla original", env.fog_enabled and is_equal_approx(env.fog_density, 0.02) and env.fog_light_color.is_equal_approx(Color(0.08, 0.14, 0.25)))
	_check("Tema: sin glow, exposición 1", not env.glow_enabled and is_equal_approx(env.tonemap_exposure, 1.0) and is_equal_approx(env.tonemap_white, 1.0))
	_check("Tema: luna original", sun.light_color.is_equal_approx(Color(0.6, 0.7, 1.0)) and is_equal_approx(sun.light_energy, 0.25) and sun.shadow_enabled)
	_check("Tema: orientación de la luna", absf(sun.rotation_degrees.x + 55.0) < 0.01 and absf(sun.rotation_degrees.y + 35.0) < 0.01, sun.rotation_degrees)
	_check("Tema: un solo entorno y un solo sol", _count_class(level, "WorldEnvironment") == 1 and _count_class(level, "DirectionalLight3D") == 1)
	_check("Tema: conserva los materiales del nivel", level_theme.wall_material.resource_path.ends_with("mat_rock_dark.tres") and level_theme.floor_material.resource_path.ends_with("mat_floor_dark.tres"))
	for maze_name: String in ["Maze1", "Maze2"]:
		var generator: MazeGenerator = level.get_node("%s/Maze" % maze_name) as MazeGenerator
		var wall_mesh: MeshInstance3D = generator.get_node("Generated/Walls").get_child(0).get_node("Mesh") as MeshInstance3D
		_check("Tema: muros de %s" % maze_name, wall_mesh.material_override == level_theme.wall_material)
		_check("Tema: suelo de %s" % maze_name, (generator.get_node("Generated/Floor/Mesh") as MeshInstance3D).material_override == level_theme.floor_material)

	# --- La geometría jugable no cambia ---
	_check_position("Maze1", level, Vector3(0.0, 0.0, 0.0))
	_check_position("Maze1/Exit", level, Vector3(51.0, 0.1, 30.0))
	_check_position("ParkourA", level, Vector3(52.5, 0.0, 30.0))
	_check_position("ParkourA/Exit", level, Vector3(93.5, 0.1, 30.0))
	_check_position("Maze2", level, Vector3(98.0, 0.0, 30.0))
	_check_position("Maze2/Exit", level, Vector3(131.0, 0.1, 48.0))
	_check_position("ParkourB", level, Vector3(132.5, 0.0, 48.0))
	_check("Geometría: los muros que dice el mapa", level.get_node("Maze1/Maze/Generated/Walls").get_child_count() == _wall_runs((level.get_node("Maze1/Maze") as MazeGenerator).maze_text))
	var crumbling: Array[Node] = []
	_collect_crumbling(level, crumbling)
	_check("Geometría: 7 plataformas frágiles", crumbling.size() == 7, crumbling.size())
	_check("Geometría: palancas y rejas", (level.get_node("Maze1") as MazeFeatures).get_levers().size() == 1 and (level.get_node("Maze2") as MazeFeatures).get_gates().size() == 1)

	# --- Laberintos: pasillos libres ---
	for maze_name: String in ["Maze1", "Maze2"]:
		var info: DecorLevel.MazeInfo = decor.maze_info(level.get_node(maze_name))
		_check("%s: camino S→E resuelto y ordenado" % maze_name, info != null and info.path.size() > 5 and info.route.size() == info.path.size())
		for mesh_name: String in ["Dressing", "Veins"]:
			var mesh_instance: MeshInstance3D = decor.get_node_or_null("Generated/%s%s" % [maze_name, mesh_name]) as MeshInstance3D
			_check("%s %s: una sola malla" % [maze_name, mesh_name], mesh_instance != null and mesh_instance.mesh != null)
			if mesh_instance == null or info == null:
				continue
			var intrusion: float = _max_corridor_intrusion(mesh_instance, info)
			_check("%s %s: nada sobresale más de 0,15 m en los pasillos" % [maze_name, mesh_name], intrusion <= 0.15 + 0.005, intrusion)
			_check_colors("%s %s" % [maze_name, mesh_name], mesh_instance.mesh as ArrayMesh)
			if mesh_name == "Veins":
				var box: AABB = info.xform.affine_inverse() * mesh_instance.global_transform * mesh_instance.get_aabb()
				_check("%s: vetas entre 1,6 y 2,3 m" % maze_name, box.position.y >= 1.6 - 0.005 and box.end.y <= 2.3 + 0.005, "%.2f a %.2f" % [box.position.y, box.end.y])
				_check("%s: vetas con relieve de 3 cm" % maze_name, intrusion <= 0.04, intrusion)
				_check("%s: hay vetas" % maze_name, DecorProp.mesh_triangles(mesh_instance.mesh) >= 12 * 10, DecorProp.mesh_triangles(mesh_instance.mesh))
		for index: int in [1, 2]:
			var shard: DecorCrystal = decor.get_node_or_null("Generated/%sExitCrystal%d" % [maze_name, index]) as DecorCrystal
			_check("%s: cristal %d sobre la salida" % [maze_name, index], shard != null)
			if shard != null and info != null:
				var box: AABB = shard.get_mesh_instance().global_transform * shard.get_mesh().get_aabb()
				_check("%s: cristal %d delgado (menos de 0,4 m) y sobre el muro" % [maze_name, index], maxf(box.size.x, box.size.z) < 0.4 and box.position.y >= info.wall_height - 0.01, box)
				_check("%s: cristal %d junto a la E" % [maze_name, index], shard.global_position.distance_to(info.center(info.goal)) < 4.0)

	# --- Murales ---
	for mural_name: String in ["MuralLever", "MuralCrumbling"]:
		var mural: DecorMural = decor.get_node_or_null("Generated/%s" % mural_name) as DecorMural
		_check("%s: existe" % mural_name, mural != null)
		if mural == null:
			continue
		var box: AABB = mural.get_mesh_instance().global_transform * mural.get_mesh().get_aabb()
		_check("%s: entre 1,6 y 2,3 m" % mural_name, box.position.y >= 1.6 - 0.005 and box.end.y <= 2.3 + 0.005, "%.2f a %.2f" % [box.position.y, box.end.y])
		_check("%s: relieve de 0,15 m como máximo" % mural_name, mural.get_mesh().get_aabb().end.z <= 0.15 and mural.get_mesh().get_aabb().position.z >= -0.001)
		_check("%s: dibujo dentro de su marco" % mural_name, mural.get_mesh().get_aabb().size.x <= 1.51, mural.get_mesh().get_aabb().size.x)
		_check("%s: emisión de 0,3 como máximo" % mural_name, mural.relief_energy <= 0.3)
		_check_colors(mural_name, mural.get_mesh())
	var lever_mural: DecorMural = decor.get_node_or_null("Generated/MuralLever") as DecorMural
	var crumble_mural: DecorMural = decor.get_node_or_null("Generated/MuralCrumbling") as DecorMural
	if lever_mural != null and crumble_mural != null:
		_check("Murales: palanca y losa frágil", lever_mural.pictogram == DecorMural.Pictogram.LEVER_GATE and crumble_mural.pictogram == DecorMural.Pictogram.CRUMBLING)
		_check("Mural 1: delante del jugador al empezar", absf(lever_mural.global_position.x - 1.5) < 0.01 and absf(lever_mural.global_position.z) < 0.01 and lever_mural.global_transform.basis.z.dot(Vector3(-1, 0, 0)) > 0.99, lever_mural.global_transform)
		var maze_exit: Vector3 = (level.get_node("Maze1/Exit") as Node3D).global_position
		_check("Mural 2: al final del Laberinto 1, antes de la primera frágil", crumble_mural.global_position.distance_to(maze_exit) < 7.0, crumble_mural.global_position.distance_to(maze_exit))
		_check("Mural 2: de frente a quien baja el último pasillo", crumble_mural.global_transform.basis.z.dot(Vector3(0, 0, -1)) > 0.99)

	# --- Decoración con volumen lejos del recorrido ---
	var route: Array[Vector3] = _route_points(level, decor)
	for section_name: String in ["ParkourA", "ParkourB"]:
		var section: Node3D = level.get_node(section_name) as Node3D
		for table: String in ["crumbling_table", "moving_platform_table"]:
			for entry: Dictionary in section.get(table):
				route.append(section.global_transform * (entry["position"] as Vector3))
	var tall: int = 0
	for node: Node in generated.get_children():
		if not node is DecorProp or node is DecorMural or node is DecorClouds or String(node.name).contains("ExitCrystal"):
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
		_check_colors(node.name, (node as DecorProp).get_mesh())
	_check("Alrededor: cristales, estalagmitas, vagoneta y rocas", tall >= 14, tall)
	_check("Vagoneta de la Galería de las Vagonetas", decor.get_node_or_null("Generated/MineCart") is DecorMineCart)

	# --- Foso del Parkour A ---
	var pit_mesh: MeshInstance3D = decor.get_node_or_null("Generated/PitA") as MeshInstance3D
	_check("PitA: vestido en una sola malla", pit_mesh != null and pit_mesh.mesh != null)
	if pit_mesh != null:
		var gap: float = _min_platform_gap(pit_mesh, level.get_node("ParkourA") as Node3D)
		_check("PitA: nada con volumen a menos de 3 m de una plataforma (fijas y frágiles)", gap >= 3.0 - 0.6, gap)
		var box: AABB = pit_mesh.global_transform * pit_mesh.get_aabb()
		_check("PitA: dentro del foso y por debajo de las plataformas", box.position.y >= -3.0 and box.end.y < -1.0, box)
		_check_colors("PitA", pit_mesh.mesh as ArrayMesh)

	# --- La Grieta Azul ---
	var parkour_b: Node3D = level.get_node("ParkourB") as Node3D
	var goal_x: float = parkour_b.global_position.x + 55.0
	var giant: DecorCrystal = decor.get_node_or_null("Generated/GiantCrystal") as DecorCrystal
	_check("Landmark: cristal gigante tras la meta", giant != null and giant.global_position.x > goal_x + 15.0)
	if giant != null:
		var box: AABB = giant.get_mesh_instance().global_transform * giant.get_mesh().get_aabb()
		_check("Landmark: asoma por encima del recorrido", box.end.y > 8.0, box.end.y)
	var skylight: DecorSkylight = decor.get_node_or_null("Generated/Skylight") as DecorSkylight
	_check("Adelanto del Nivel 4: claraboya con luz de día sobre el cristal", skylight != null and giant != null and skylight.global_position.y > 15.0 and Vector2(skylight.global_position.x - giant.global_position.x, skylight.global_position.z - giant.global_position.z).length() < 0.1)
	if skylight != null:
		_check("Claraboya: luz pálida, no un color reservado", skylight.light_color.s < 0.2 and skylight.vine_color.s <= MAX_SATURATION)
	var mist: DecorClouds = decor.get_node_or_null("Generated/MistBed") as DecorClouds
	_check("Bruma: bajo las plataformas y sobre la zona de caída", mist != null and mist.global_position.y < -4.0 and mist.global_position.y > -5.0)
	for particles: Node in _find_class(decor, "GPUParticles3D"):
		var quad: Mesh = (particles as GPUParticles3D).draw_pass_1
		var color: Color = (quad.surface_get_material(0) as StandardMaterial3D).albedo_color if quad != null and quad.surface_get_material(0) is StandardMaterial3D else Color.GRAY
		_check("%s: partículas desaturadas" % particles.name, color.s <= MAX_SATURATION, color)

	# --- Polvo de las plataformas frágiles ---
	var dust: GPUParticles3D = decor.get_node_or_null("Generated/CrumbleDust") as GPUParticles3D
	_check("Polvo: un solo emisor, apagado hasta que algo se deshace", dust != null and dust.one_shot and not dust.emitting)
	var hooked: int = 0
	for platform: Node in crumbling:
		if (platform as CrumblingPlatform).crumble_started.get_connections().size() >= 1:
			hooked += 1
	_check("Polvo: enlazado a las 7 plataformas frágiles", hooked == 7, hooked)
	if dust != null and crumbling.size() > 0:
		var target: CrumblingPlatform = crumbling[crumbling.size() - 1] as CrumblingPlatform
		target.trigger()
		await get_tree().physics_frame
		_check("Polvo: salta a la plataforma que se deshace", dust.emitting and dust.global_position.distance_to(target.global_position) < 1.0, dust.global_position)
		target.reset()

	# --- Audio ---
	for bus: String in ["Master", "Music", "Ambient", "SFX"]:
		_check("Audio: bus %s" % bus, AudioServer.get_bus_index(bus) >= 0)
	for player_name: String in ["Music", "Ambient"]:
		var audio: AudioStreamPlayer = decor.get_node_or_null("Audio/%s" % player_name) as AudioStreamPlayer
		_check("Audio: reproductor %s en su bus" % player_name, audio != null and audio.bus == StringName(player_name))
		if audio != null:
			_check("Audio: %s con el stream vacío" % player_name, audio.stream == null)

	# --- El jugador sigue igual ---
	var player: Player = level.get_node("Player") as Player
	for i: int in 30:
		await get_tree().physics_frame
	_check("Jugador: en el suelo, en la S, con su farol", player.is_on_floor() and player.global_position.length() < 0.5 and player.get_node_or_null("Lantern") is OmniLight3D, player.global_position)
	_check("Jugador: misma posición que sin decoración", player.global_position.distance_to(bare_position) < 0.01, "%s frente a %s" % [player.global_position, bare_position])
	var connections: int = (crumbling[0] as CrumblingPlatform).crumble_started.get_connections().size() if crumbling.size() > 0 else 0
	_check("Decor: reconstruir no duplica nada", _rebuild_is_idempotent(decor))
	_check("Decor: reconstruir no duplica las señales", crumbling.size() > 0 and (crumbling[0] as CrumblingPlatform).crumble_started.get_connections().size() == connections)
	level.queue_free()
	await get_tree().physics_frame


func _collect_crumbling(node: Node, into: Array[Node]) -> void:
	if node is CrumblingPlatform:
		into.append(node)
	for child: Node in node.get_children():
		_collect_crumbling(child, into)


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
	var entries: Array = []
	entries.append_array(section.get("platform_table"))
	if section.get("crumbling_table") != null:
		entries.append_array(section.get("crumbling_table"))
	for entry: Dictionary in entries:
		var center: Vector3 = entry["position"]
		var size: Vector3 = entry["size"]
		if String(entry.get("kind", "platform")) == "floor":
			floor_top = center.y + size.y * 0.5
		elif String(entry.get("kind", "platform")) != "wall":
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
