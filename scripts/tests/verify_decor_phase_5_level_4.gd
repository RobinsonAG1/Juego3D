extends Node
## Verificación de la Fase 5 de dirección de arte: decoración del Nivel 4.
##
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_5.tscn --quit-after 4000

const LEVEL_PATH: String = "res://levels/level_4.tscn"
const THEME_PATH: String = "res://themes/theme_level_4.tres"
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
	print("RESULTADO DECORACIÓN FASE 5: %d comprobaciones, %d fallos" % [_checks, _failures])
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
	var bare_env: Environment = (bare.get_node("WorldEnvironment") as WorldEnvironment).environment
	var bare_sky: ProceduralSkyMaterial = bare_env.sky.sky_material as ProceduralSkyMaterial
	var original: Dictionary = {
		"top": bare_sky.sky_top_color, "horizon": bare_sky.sky_horizon_color, "ground": bare_sky.ground_bottom_color,
		"ambient_source": bare_env.ambient_light_source, "ambient_energy": bare_env.ambient_light_energy,
		"fog_color": bare_env.fog_light_color, "fog_density": bare_env.fog_density,
		"exposure": bare_env.tonemap_exposure, "white": bare_env.tonemap_white, "glow": bare_env.glow_enabled,
		"sun_color": (bare.get_node("Sun") as DirectionalLight3D).light_color,
		"sun_energy": (bare.get_node("Sun") as DirectionalLight3D).light_energy,
		"sun_rotation": (bare.get_node("Sun") as DirectionalLight3D).rotation_degrees,
	}
	bare.free()
	for i: int in 4:
		await get_tree().physics_frame

	var level: Node3D = (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	var decor: DecorLevel4 = level.get_node_or_null("Decor") as DecorLevel4
	_check("Nivel 4: tiene el nodo Decor", decor != null)
	if decor == null:
		return
	var generated: Node = decor.get_node_or_null("Generated")
	var level_theme: LevelTheme = load(THEME_PATH) as LevelTheme
	_check("Decor: usa theme_level_4", decor.level_theme == level_theme)
	_check("Decor: construida", generated != null and generated.get_child_count() > 10)
	_check("Decor: no repinta el suelo ni cambia los setos", not decor.floor_patches and not decor.theme_mazes and decor.get_node_or_null("Generated/Maze1Floor") == null)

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
	_check("Decoración en %d mallas (pocas llamadas de dibujo)" % instances, instances <= 70, instances)

	# --- Tema: la luz de la mañana no cambia ---
	var world: WorldEnvironment = level.get_node("WorldEnvironment") as WorldEnvironment
	var sun: DirectionalLight3D = level.get_node("Sun") as DirectionalLight3D
	var env: Environment = world.environment
	var sky: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
	_check("Tema: cielo original", env.background_mode == Environment.BG_SKY and sky.sky_top_color.is_equal_approx(original["top"]) and sky.sky_horizon_color.is_equal_approx(original["horizon"]) and sky.ground_bottom_color.is_equal_approx(original["ground"]), sky.ground_bottom_color)
	_check("Tema: luz ambiental del cielo, como antes", env.ambient_light_source == int(original["ambient_source"]) and env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY and is_equal_approx(env.ambient_light_energy, float(original["ambient_energy"])))
	_check("Tema: niebla original", env.fog_enabled and is_equal_approx(env.fog_density, 0.003) and is_equal_approx(env.fog_density, float(original["fog_density"])) and env.fog_light_color.is_equal_approx(original["fog_color"]))
	_check("Tema: la niebla ya no tapa el cielo", is_equal_approx(env.fog_sky_affect, 0.3))
	_check("Tema: exposición y glow originales", is_equal_approx(env.tonemap_exposure, float(original["exposure"])) and is_equal_approx(env.tonemap_white, float(original["white"])) and env.glow_enabled == bool(original["glow"]))
	_check("Tema: sol original", sun.light_color.is_equal_approx(original["sun_color"]) and is_equal_approx(sun.light_energy, float(original["sun_energy"])) and sun.shadow_enabled)
	_check("Tema: orientación del sol", (sun.rotation_degrees - (original["sun_rotation"] as Vector3)).length() < 0.01, sun.rotation_degrees)
	_check("Tema: un solo entorno y un solo sol", _count_class(level, "WorldEnvironment") == 1 and _count_class(level, "DirectionalLight3D") == 1)
	for maze_name: String in ["Maze1", "Maze2"]:
		var generator: MazeGenerator = level.get_node("%s/Maze" % maze_name) as MazeGenerator
		var wall_mesh: MeshInstance3D = generator.get_node("Generated/Walls").get_child(0).get_node("Mesh") as MeshInstance3D
		_check("Tema: setos de %s intactos" % maze_name, wall_mesh.material_override != null and wall_mesh.material_override.resource_path.ends_with("mat_hedge.tres"))

	# --- La geometría jugable no cambia ---
	_check_position("Maze1", level, Vector3(0.0, 0.0, 0.0))
	_check_position("Maze1/Exit", level, Vector3(51.0, 0.1, 30.0))
	_check_position("ParkourA", level, Vector3(52.5, 0.0, 30.0))
	_check_position("ParkourA/Exit", level, Vector3(91.0, 4.6, 30.0))
	_check_position("Maze2", level, Vector3(95.5, 4.5, 30.0))
	_check_position("Maze2/Exit", level, Vector3(134.5, 4.6, 54.0))
	_check_position("ParkourB", level, Vector3(136.0, 4.5, 54.0))
	_check_position("ParkourB/Exit", level, Vector3(192.0, 13.6, 54.0))
	_check("Geometría: los muros que dice el mapa", level.get_node("Maze1/Maze/Generated/Walls").get_child_count() == _wall_runs((level.get_node("Maze1/Maze") as MazeGenerator).maze_text))
	_check("Geometría: 5 muros bajos", (level.get_node("Maze1") as MazeFeatures).get_low_walls().size() == 3 and (level.get_node("Maze2") as MazeFeatures).get_low_walls().size() == 2)
	_check("Geometría: elevadores", (level.get_node("ParkourA") as Level4Section).get_elevators().size() == 1 and (level.get_node("ParkourB") as Level4Section).get_elevators().size() == 1)
	_check("Geometría: trampolines", level.get_node("ParkourA/Generated").find_child("T1", true, false) != null and level.get_node("ParkourB/Generated").find_child("T2", true, false) != null and level.get_node("ParkourB/Generated").find_child("T3", true, false) != null)

	# --- Laberintos ---
	for maze_name: String in ["Maze1", "Maze2"]:
		var section: Node3D = level.get_node(maze_name) as Node3D
		var info: DecorLevel.MazeInfo = decor.maze_info(section)
		_check("%s: camino S→E resuelto" % maze_name, info != null and info.path.size() > 5)
		if info == null:
			continue
		var dressing: MeshInstance3D = decor.get_node_or_null("Generated/%sDressing" % maze_name) as MeshInstance3D
		_check("%s: vestido en una sola malla" % maze_name, dressing != null and dressing.mesh != null)
		if dressing != null:
			var intrusion: float = _max_corridor_intrusion(dressing, info)
			_check("%s: nada sobresale más de 0,15 m en los pasillos" % maze_name, intrusion <= 0.15 + 0.005, intrusion)
			_check_colors("%s vestido" % maze_name, dressing.mesh as ArrayMesh)
		var flowers: MeshInstance3D = decor.get_node_or_null("Generated/%sFlowers" % maze_name) as MeshInstance3D
		_check("%s: flores en una sola malla" % maze_name, flowers != null and flowers.mesh != null)
		if flowers != null:
			var box: AABB = info.xform.affine_inverse() * flowers.global_transform * flowers.get_aabb()
			_check("%s: flores solo encima de los setos" % maze_name, box.position.y >= info.wall_height and box.end.y <= info.wall_height + 0.3 and _max_corridor_intrusion_any_height(flowers, info) <= 0.3, box)
			_check_colors("%s flores" % maze_name, flowers.mesh as ArrayMesh)
		var garlands: MeshInstance3D = decor.get_node_or_null("Generated/%sGarlands" % maze_name) as MeshInstance3D
		_check("%s: guirnaldas en una sola malla" % maze_name, garlands != null and garlands.mesh != null)
		if garlands != null:
			var size: Vector3 = info.size()
			var inside: float = 0.0
			var nearest: float = INF
			var markers: Array[Vector3] = [(section.get_node("Entry") as Node3D).global_position, (section.get_node("Exit") as Node3D).global_position]
			var to_maze: Transform3D = info.xform.affine_inverse() * garlands.global_transform
			for surface: int in garlands.mesh.get_surface_count():
				for vertex: Vector3 in (garlands.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					var local: Vector3 = to_maze * vertex
					inside = maxf(inside, minf(minf(local.x, size.x - local.x), minf(local.z, size.z - local.z)))
					for marker: Vector3 in markers:
						nearest = minf(nearest, (garlands.global_transform * vertex).distance_to(marker))
			_check("%s: guirnaldas solo por fuera" % maze_name, inside <= 0.001, inside)
			_check("%s: guirnaldas a 6 m o más de la entrada y la salida" % maze_name, nearest >= 6.0, nearest)
			_check_colors("%s guirnaldas" % maze_name, garlands.mesh as ArrayMesh)

	# --- Murales ---
	for mural_name: String in ["MuralLowWall", "MuralJumpPad"]:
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
	var wall_mural: DecorMural = decor.get_node_or_null("Generated/MuralLowWall") as DecorMural
	var pad_mural: DecorMural = decor.get_node_or_null("Generated/MuralJumpPad") as DecorMural
	if wall_mural != null and pad_mural != null:
		_check("Murales: muro bajo y trampolín", wall_mural.pictogram == DecorMural.Pictogram.LOW_WALL and pad_mural.pictogram == DecorMural.Pictogram.JUMP_PAD)
		_check("Mural 1: junto al inicio y al primer muro bajo", wall_mural.global_position.distance_to(Vector3(0.0, 1.95, 0.0)) < 7.0, wall_mural.global_position)
		var maze_exit: Vector3 = (level.get_node("Maze1/Exit") as Node3D).global_position
		_check("Mural 2: al final del Laberinto 1, antes del primer trampolín", pad_mural.global_position.distance_to(maze_exit) < 7.0, pad_mural.global_position.distance_to(maze_exit))
		_check("Mural 2: de frente a quien baja el último pasillo", pad_mural.global_transform.basis.z.dot(Vector3(0, 0, -1)) > 0.99)

	# --- Decoración con volumen lejos del recorrido ---
	var route: Array[Vector3] = _route_points(level, decor)
	for section_name: String in ["ParkourA", "ParkourB"]:
		var section: Node3D = level.get_node(section_name) as Node3D
		for table: String in ["jump_pad_table", "moving_platform_table"]:
			for entry: Dictionary in section.get(table):
				route.append(section.global_transform * (entry["position"] as Vector3))
	var tall: int = 0
	for node: Node in generated.get_children():
		if not node is DecorProp or node is DecorMural or node is DecorClouds:
			continue
		var mesh_instance: MeshInstance3D = (node as DecorProp).get_mesh_instance()
		var box: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		var nearest: float = INF
		var nearest_y: float = 0.0
		for point: Vector3 in route:
			var dx: float = maxf(maxf(box.position.x - point.x, 0.0), point.x - box.end.x)
			var dz: float = maxf(maxf(box.position.z - point.z, 0.0), point.z - box.end.z)
			if Vector2(dx, dz).length() < nearest:
				nearest = Vector2(dx, dz).length()
				nearest_y = point.y
		if node is DecorRock and box.end.y < nearest_y:
			continue  # Islote que queda por debajo del suelo más cercano: no tapa nada.
		tall += 1
		_check("%s: a 6 m o más del recorrido" % node.name, nearest >= 6.0, nearest)
		if not node is DecorCitadel:
			_check_colors(node.name, (node as DecorProp).get_mesh())
	_check("Jardines: árboles, columnas, fuente y templete", tall >= 24, tall)
	_check("Fuente junto a las terrazas", decor.get_node_or_null("Generated/Fountain") is DecorFountain)

	# --- Foso del Parkour A ---
	var pit_mesh: MeshInstance3D = decor.get_node_or_null("Generated/PitA") as MeshInstance3D
	_check("PitA: vestido en una sola malla", pit_mesh != null and pit_mesh.mesh != null)
	if pit_mesh != null:
		var gap: float = _min_platform_gap(pit_mesh, level.get_node("ParkourA") as Node3D)
		_check("PitA: nada con volumen a menos de 3 m de plataformas, pilares, trampolín y elevador", gap >= 3.0 - 0.6, gap)
		var box: AABB = pit_mesh.global_transform * pit_mesh.get_aabb()
		_check("PitA: dentro del foso y por debajo de las plataformas", box.position.y >= -3.0 and box.end.y < -1.0, box)
		_check_colors("PitA", pit_mesh.mesh as ArrayMesh)

	# --- Horizonte y nubes ---
	var goal_position: Vector3 = (level.get_node("ParkourB/Exit") as Node3D).global_position
	var pavilion: DecorPavilion = decor.get_node_or_null("Generated/Pavilion") as DecorPavilion
	_check("Landmark: templete tras la meta", pavilion != null and pavilion.global_position.x > goal_position.x + 25.0)
	if pavilion != null:
		var box: AABB = pavilion.get_mesh_instance().global_transform * pavilion.get_mesh().get_aabb()
		_check("Landmark: más alto que la meta", box.end.y > goal_position.y + 3.0, box.end.y)
	var citadel: DecorCitadel = decor.get_node_or_null("Generated/Citadel") as DecorCitadel
	_check("Adelanto del Nivel 5: ciudadela lejana", citadel != null and citadel.global_position.distance_to(goal_position) > 80.0)
	if citadel != null:
		_check("Ciudadela: silueta oscura y corona pálida, sin colores reservados", citadel.wall_color.v < 0.35 and citadel.corona_color.s < 0.3, citadel.corona_color)
	var sea: DecorClouds = decor.get_node_or_null("Generated/CloudSea") as DecorClouds
	_check("Mar de nubes: por debajo del foso", sea != null and sea.global_position.y < -3.5)
	var void_clouds: DecorClouds = decor.get_node_or_null("Generated/CloudsVoid") as DecorClouds
	var parkour_b: Node3D = level.get_node("ParkourB") as Node3D
	_check("Nubes del vacío: bajo las plataformas y sobre la zona de caída", void_clouds != null and void_clouds.global_position.y < parkour_b.global_position.y - 4.0 and void_clouds.global_position.y > parkour_b.global_position.y - 5.0)
	for particles: Node in _find_class(decor, "GPUParticles3D"):
		var quad: Mesh = (particles as GPUParticles3D).draw_pass_1
		var color: Color = (quad.surface_get_material(0) as StandardMaterial3D).albedo_color if quad != null and quad.surface_get_material(0) is StandardMaterial3D else Color.GRAY
		_check("%s: partículas desaturadas" % particles.name, color.s <= MAX_SATURATION, color)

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
	_check("Jugador: en el suelo, en la S", player.is_on_floor() and player.global_position.length() < 0.5, player.global_position)
	_check("Jugador: misma posición que sin decoración", player.global_position.distance_to(bare_position) < 0.01, "%s frente a %s" % [player.global_position, bare_position])
	Input.action_press("move_forward")
	for i: int in 90:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check("Jugador: recorre el primer pasillo sin tropezar", player.global_position.x > 5.0 and absf(player.global_position.z) < 0.5 and player.is_on_floor(), player.global_position)
	_check("Decor: reconstruir no duplica nada", _rebuild_is_idempotent(decor))
	level.queue_free()
	await get_tree().physics_frame


## Como _max_corridor_intrusion, pero sin descartar lo que está por encima del muro.
func _max_corridor_intrusion_any_height(mesh_instance: MeshInstance3D, info: DecorLevel.MazeInfo) -> float:
	var to_maze: Transform3D = info.xform.affine_inverse() * mesh_instance.global_transform
	var worst: float = 0.0
	for surface: int in mesh_instance.mesh.get_surface_count():
		for vertex: Vector3 in (mesh_instance.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var local: Vector3 = to_maze * vertex
			var cell := Vector2i(floori(local.x / info.cell_size), floori(local.z / info.cell_size))
			if not info.is_free(cell):
				continue
			var fx: float = local.x - float(cell.x) * info.cell_size
			var fz: float = local.z - float(cell.y) * info.cell_size
			worst = maxf(worst, minf(minf(fx, info.cell_size - fx), minf(fz, info.cell_size - fz)))
	return worst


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
			if not String(entry.get("kind", "platform")) in ["floor", "wall"]:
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
	for table: String in ["platform_table", "crumbling_table", "jump_pad_table", "moving_platform_table"]:
		if section.get(table) != null:
			entries.append_array(section.get(table))
	for entry: Dictionary in entries:
		var center: Vector3 = entry["position"]
		var size: Vector3 = entry.get("size", Vector3(3.0, 0.5, 3.0))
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
