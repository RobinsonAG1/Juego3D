extends Node
## Verificación de la Fase 6 de dirección de arte: decoración del Nivel 5.
##
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_6.tscn --quit-after 4000

const LEVEL_PATH: String = "res://levels/level_5.tscn"
const THEME_PATH: String = "res://themes/theme_level_5.tres"
const MAX_TRIANGLES: int = 60000
const MAX_OMNI: int = 12
const MAX_EMITTERS: int = 8
const MAX_SATURATION: float = 0.45
const MAX_EMISSIVE_SATURATION: float = 0.55
## Secciones y marcadores que deben quedar donde están sin la decoración.
const MARKERS: Array[String] = [
	"Maze1", "Maze1/Entry", "Maze1/Exit", "ParkourA", "ParkourA/Entry", "ParkourA/Exit",
	"Maze2", "Maze2/Entry", "Maze2/Exit", "ParkourB", "ParkourB/Entry",
]

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await get_tree().physics_frame
	await _test_level()
	print("RESULTADO DECORACIÓN FASE 6: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _check(label: String, ok: bool, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("%s: FALLO (%s)" % [label, detail])


func _test_level() -> void:
	# Referencia: el mismo nivel sin decoración.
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
		"ambient_color": bare_env.ambient_light_color,
		"fog_color": bare_env.fog_light_color, "fog_density": bare_env.fog_density,
		"exposure": bare_env.tonemap_exposure, "white": bare_env.tonemap_white, "glow": bare_env.glow_enabled,
		"sun_color": (bare.get_node("Sun") as DirectionalLight3D).light_color,
		"sun_energy": (bare.get_node("Sun") as DirectionalLight3D).light_energy,
		"sun_rotation": (bare.get_node("Sun") as DirectionalLight3D).rotation_degrees,
	}
	var bare_places: Dictionary = {}
	for path: String in MARKERS:
		bare_places[path] = (bare.get_node(path) as Node3D).global_position
	var bare_counts: Dictionary = _gameplay_counts(bare)
	# El mismo paseo que hará después el jugador con la decoración puesta.
	Input.action_press("move_right")
	for i: int in 90:
		await get_tree().physics_frame
	Input.action_release("move_right")
	var bare_walk: Vector3 = (bare.get_node("Player") as Node3D).global_position
	bare.free()
	for i: int in 4:
		await get_tree().physics_frame

	var level: Node3D = (load(LEVEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	var decor: DecorLevel5 = level.get_node_or_null("Decor") as DecorLevel5
	_check("Nivel 5: tiene el nodo Decor", decor != null)
	if decor == null:
		return
	var generated: Node = decor.get_node_or_null("Generated")
	var level_theme: LevelTheme = load(THEME_PATH) as LevelTheme
	_check("Decor: usa theme_level_5", decor.level_theme == level_theme)
	_check("Decor: construida", generated != null and generated.get_child_count() > 10)
	_check("Decor: no repinta el suelo ni cambia los muros", not decor.floor_patches and not decor.theme_mazes and decor.get_node_or_null("Generated/Maze1Floor") == null)
	_check("Decor: sin vista previa del eclipse", decor.eclipse_preview < 0)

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
	_check("Decoración en %d mallas (pocas llamadas de dibujo)" % instances, instances <= 75, instances)

	# --- Tema: la luz del eclipse no cambia ---
	var world: WorldEnvironment = level.get_node("WorldEnvironment") as WorldEnvironment
	var sun: DirectionalLight3D = level.get_node("Sun") as DirectionalLight3D
	var env: Environment = world.environment
	var sky: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
	_check("Tema: cielo original", env.background_mode == Environment.BG_SKY and sky.sky_top_color.is_equal_approx(original["top"]) and sky.sky_horizon_color.is_equal_approx(original["horizon"]) and sky.ground_bottom_color.is_equal_approx(original["ground"]), sky.ground_bottom_color)
	_check("Tema: luz ambiental violeta, como antes", env.ambient_light_source == int(original["ambient_source"]) and env.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR and is_equal_approx(env.ambient_light_energy, float(original["ambient_energy"])) and env.ambient_light_color.is_equal_approx(original["ambient_color"]))
	_check("Tema: niebla original", env.fog_enabled and is_equal_approx(env.fog_density, 0.008) and is_equal_approx(env.fog_density, float(original["fog_density"])) and env.fog_light_color.is_equal_approx(original["fog_color"]))
	_check("Tema: la niebla deja ver el cielo oscuro", is_equal_approx(env.fog_sky_affect, 0.5))
	_check("Tema: exposición y glow originales", is_equal_approx(env.tonemap_exposure, float(original["exposure"])) and is_equal_approx(env.tonemap_white, float(original["white"])) and env.glow_enabled == bool(original["glow"]))
	_check("Tema: sol original", sun.light_color.is_equal_approx(original["sun_color"]) and is_equal_approx(sun.light_energy, float(original["sun_energy"])) and sun.shadow_enabled)
	_check("Tema: orientación del sol", (sun.rotation_degrees - (original["sun_rotation"] as Vector3)).length() < 0.01, sun.rotation_degrees)
	_check("Tema: un solo entorno y un solo sol", _count_class(level, "WorldEnvironment") == 1 and _count_class(level, "DirectionalLight3D") == 1)
	for maze_name: String in ["Maze1", "Maze2"]:
		var generator: MazeGenerator = level.get_node("%s/Maze" % maze_name) as MazeGenerator
		var wall_mesh: MeshInstance3D = generator.get_node("Generated/Walls").get_child(0).get_node("Mesh") as MeshInstance3D
		_check("Tema: obsidiana de %s intacta" % maze_name, wall_mesh.material_override != null and wall_mesh.material_override.resource_path.ends_with("mat_obsidian.tres"))

	# --- La geometría jugable no cambia ---
	for path: String in MARKERS:
		var node: Node3D = level.get_node_or_null(path) as Node3D
		_check("Geometría: %s en su sitio" % path, node != null and node.global_position.is_equal_approx(bare_places[path]), node.global_position if node != null else "falta")
	_check("Geometría: los muros que dice el mapa", level.get_node("Maze1/Maze/Generated/Walls").get_child_count() == _wall_runs((level.get_node("Maze1/Maze") as MazeGenerator).maze_text))
	var counts: Dictionary = _gameplay_counts(level)
	for key: String in counts:
		_check("Geometría: mismos %s que sin decoración (%d)" % [key, counts[key]], counts[key] == bare_counts[key] and int(counts[key]) > 0, "%s frente a %s" % [counts[key], bare_counts[key]])
	_check("Geometría: 6 checkpoints, 3 péndulos, 2 barredoras, 2 pinchos", counts["checkpoints"] == 6 and counts["péndulos"] == 3 and counts["barredoras"] == 2 and counts["pinchos"] == 2, counts)

	# --- Laberintos ---
	var guides: Dictionary = {"Maze1": Level5Data.maze_1_guides(), "Maze2": Level5Data.maze_2_guides()}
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
		var banners: MeshInstance3D = decor.get_node_or_null("Generated/%sBanners" % maze_name) as MeshInstance3D
		_check("%s: estandartes en una sola malla" % maze_name, banners != null and banners.mesh != null)
		if banners != null:
			var intrusion: float = _max_corridor_intrusion(banners, info)
			_check("%s: estandartes de 0,15 m de relieve como máximo" % maze_name, intrusion <= 0.15 + 0.005, intrusion)
			var box: AABB = info.xform.affine_inverse() * banners.global_transform * banners.get_aabb()
			_check("%s: estandartes entre 1,6 y 2,3 m" % maze_name, box.position.y >= 1.6 - 0.005 and box.end.y <= 2.3 + 0.005, "%.2f a %.2f" % [box.position.y, box.end.y])
			var guided: Dictionary = {}
			for guide: Dictionary in guides[maze_name]:
				guided[guide["cell"]] = true
			var bad: int = 0
			var to_maze: Transform3D = info.xform.affine_inverse() * banners.global_transform
			for surface: int in banners.mesh.get_surface_count():
				for vertex: Vector3 in (banners.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					var local: Vector3 = to_maze * vertex
					var cell := Vector2i(floori(local.x / info.cell_size), floori(local.z / info.cell_size))
					if not info.is_free(cell):
						continue
					if info.rows[cell.y][cell.x] != " " or guided.has(cell) or not info.path.has(cell):
						bad += 1
			_check("%s: estandartes solo en el camino, lejos de guías, palanca, rastrillo, muros bajos y pinchos" % maze_name, bad == 0, bad)
			_check_colors("%s estandartes" % maze_name, banners.mesh as ArrayMesh)

	# --- Murales ---
	var pictograms: Dictionary = {
		"MuralLever": DecorMural.Pictogram.LEVER_GATE, "MuralSweeper": DecorMural.Pictogram.SWEEPER,
		"MuralSpikes": DecorMural.Pictogram.SPIKES, "MuralPendulum": DecorMural.Pictogram.PENDULUM,
	}
	for mural_name: String in pictograms:
		var mural: DecorMural = decor.get_node_or_null("Generated/%s" % mural_name) as DecorMural
		_check("%s: existe" % mural_name, mural != null)
		if mural == null:
			continue
		var floor_y: float = (level.get_node("Maze1" if mural_name in ["MuralLever", "MuralSweeper"] else "Maze2") as Node3D).global_position.y
		var box: AABB = mural.get_mesh_instance().global_transform * mural.get_mesh().get_aabb()
		_check("%s: entre 1,6 y 2,3 m" % mural_name, box.position.y - floor_y >= 1.6 - 0.005 and box.end.y - floor_y <= 2.3 + 0.005, "%.2f a %.2f" % [box.position.y - floor_y, box.end.y - floor_y])
		_check("%s: relieve de 0,15 m como máximo" % mural_name, mural.get_mesh().get_aabb().end.z <= 0.15 and mural.get_mesh().get_aabb().position.z >= -0.001)
		_check("%s: dibujo dentro de su marco" % mural_name, mural.get_mesh().get_aabb().size.x <= 1.51, mural.get_mesh().get_aabb().size.x)
		_check("%s: emisión de 0,3 como máximo" % mural_name, mural.relief_energy <= 0.3)
		_check("%s: su pictograma" % mural_name, mural.pictogram == pictograms[mural_name])
		_check_colors(mural_name, mural.get_mesh())
	var lever_mural: DecorMural = decor.get_node_or_null("Generated/MuralLever") as DecorMural
	var sweeper_mural: DecorMural = decor.get_node_or_null("Generated/MuralSweeper") as DecorMural
	var spikes_mural: DecorMural = decor.get_node_or_null("Generated/MuralSpikes") as DecorMural
	var pendulum_mural: DecorMural = decor.get_node_or_null("Generated/MuralPendulum") as DecorMural
	if lever_mural != null and sweeper_mural != null and spikes_mural != null and pendulum_mural != null:
		_check("Mural 1: a la vista desde el inicio", lever_mural.global_position.distance_to(Vector3(0.0, 1.95, 0.0)) < 6.0, lever_mural.global_position)
		_check("Mural 1: no tapa la primera guía (muro de enfrente)", Vector2(lever_mural.global_position.x - 1.5, lever_mural.global_position.z).length() > 2.0, lever_mural.global_position)
		var exit_1: Vector3 = (level.get_node("Maze1/Exit") as Node3D).global_position
		_check("Mural 2: al final del Laberinto 1, antes de la primera barredora", sweeper_mural.global_position.distance_to(exit_1) < 10.0, sweeper_mural.global_position.distance_to(exit_1))
		var entry_2: Vector3 = (level.get_node("Maze2/Entry") as Node3D).global_position
		_check("Mural 3: de frente al entrar en el Laberinto 2", spikes_mural.global_position.distance_to(entry_2) < 7.0 and spikes_mural.global_transform.basis.z.dot(Vector3(-1, 0, 0)) > 0.99, spikes_mural.global_position.distance_to(entry_2))
		var exit_2: Vector3 = (level.get_node("Maze2/Exit") as Node3D).global_position
		_check("Mural 4: al final del Laberinto 2, antes de los péndulos", pendulum_mural.global_position.distance_to(exit_2) < 10.0, pendulum_mural.global_position.distance_to(exit_2))

	# --- Decoración con volumen lejos del recorrido ---
	var route: Array[Vector3] = _route_points(level, decor)
	for section_name: String in ["ParkourA", "ParkourB"]:
		var section: Node3D = level.get_node(section_name) as Node3D
		for table: String in ["jump_pad_table", "moving_platform_table", "crumbling_table", "checkpoint_table", "hazard_table", "goal_table"]:
			for entry: Dictionary in section.get(table):
				route.append(section.global_transform * (entry["position"] as Vector3))
				if entry.has("travel"):
					route.append(section.global_transform * ((entry["position"] as Vector3) + (entry["travel"] as Vector3)))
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
		_check_colors(node.name, (node as DecorProp).get_mesh())
	_check("Ciudadela: obeliscos, ruinas, murallas y torres", tall >= 28, tall)
	for memory: String in ["MemoryArch", "MemoryGear", "MemoryTree"]:
		_check("Recuerdo de un nivel anterior: %s" % memory, decor.get_node_or_null("Generated/%s" % memory) is DecorProp)

	# --- Cumbre: torre del homenaje ---
	var goals: Array[Node] = _find_script(level, func(node: Node) -> bool: return node is FinalGoal)
	_check("Meta final: una sola", goals.size() == 1, goals.size())
	var goal: FinalGoal = goals[0] as FinalGoal
	var goal_position: Vector3 = goal.global_position
	var keep: DecorCitadel = decor.get_node_or_null("Generated/Keep") as DecorCitadel
	_check("Landmark: torre del homenaje tras la meta", keep != null and keep.global_position.x > goal_position.x + 40.0)
	if keep != null:
		var box: AABB = keep.get_mesh_instance().global_transform * keep.get_mesh().get_aabb()
		_check("Landmark: más alto que la meta", box.end.y > goal_position.y + 8.0, box.end.y)
		_check("Landmark: silueta oscura, sin su propio eclipse", keep.wall_color.v < 0.35 and not keep.eclipse, keep.wall_color)
	_check("Cumbre: dos obeliscos enmarcan la meta", decor.get_node_or_null("Generated/SummitObeliskN") is DecorObelisk and decor.get_node_or_null("Generated/SummitObeliskS") is DecorObelisk)

	# --- Bruma ---
	for section_name: String in ["ParkourA", "ParkourB"]:
		var section: Node3D = level.get_node(section_name) as Node3D
		var suffix: String = section_name.right(1)
		var mist: DecorClouds = decor.get_node_or_null("Generated/Mist%s" % suffix) as DecorClouds
		var bed: MeshInstance3D = decor.get_node_or_null("Generated/Mist%sBed" % suffix) as MeshInstance3D
		_check("Bruma %s: banco de nubes y fondo" % suffix, mist != null and bed != null)
		if mist == null or bed == null:
			continue
		var kill: KillZone = section.get_node("KillZone") as KillZone
		var kill_top: float = kill.global_position.y + kill.size.y * 0.5
		var bed_box: AABB = bed.global_transform * bed.get_aabb()
		_check("Bruma %s: bajo las plataformas" % suffix, mist.global_position.y < section.global_position.y - 4.0 and bed_box.end.y < section.global_position.y - 4.0, mist.global_position.y)
		_check("Bruma %s: el fondo tapa la zona de caída" % suffix, bed_box.end.y > kill_top and bed_box.position.x <= kill.global_position.x - kill.size.x * 0.5 and bed_box.end.x >= kill.global_position.x + kill.size.x * 0.5 and bed_box.position.z <= kill.global_position.z - kill.size.z * 0.5 and bed_box.end.z >= kill.global_position.z + kill.size.z * 0.5, bed_box)
		var bed_material: StandardMaterial3D = bed.material_override as StandardMaterial3D
		_check("Bruma %s: fondo oscuro y desaturado" % suffix, bed_material != null and bed_material.albedo_color.s <= MAX_SATURATION and bed_material.albedo_color.v < 0.35, bed_material.albedo_color if bed_material != null else "sin material")

	# --- Cielo: estrellas ---
	var stars: MeshInstance3D = decor.get_node_or_null("Generated/Stars") as MeshInstance3D
	_check("Estrellas: una sola malla", stars != null and stars.mesh != null)
	if stars != null:
		var star_material: StandardMaterial3D = stars.material_override as StandardMaterial3D
		_check("Estrellas: sin iluminación ni niebla", star_material != null and star_material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and star_material.disable_fog)
		_check("Estrellas: dos triángulos cada una", DecorProp.mesh_triangles(stars.mesh) == decor.star_count * 2, DecorProp.mesh_triangles(stars.mesh))
		var nearest_star: float = INF
		var lowest: float = INF
		for vertex: Vector3 in (stars.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			lowest = minf(lowest, vertex.y)
			for point: Vector3 in [Vector3.ZERO, goal_position]:
				nearest_star = minf(nearest_star, vertex.distance_to(point))
		_check("Estrellas: muy lejos y por encima del horizonte", nearest_star > 1000.0 and lowest > 100.0, "%s / %s" % [nearest_star, lowest])
		_check_colors("Estrellas", stars.mesh as ArrayMesh)

	for particles: Node in _find_class(decor, "GPUParticles3D"):
		var quad: Mesh = (particles as GPUParticles3D).draw_pass_1
		var color: Color = (quad.surface_get_material(0) as StandardMaterial3D).albedo_color if quad != null and quad.surface_get_material(0) is StandardMaterial3D else Color.GRAY
		_check("%s: partículas desaturadas" % particles.name, color.s <= MAX_SATURATION, color)
	var halo: GPUParticles3D = decor.get_node_or_null("Generated/Halo") as GPUParticles3D
	var dust: GPUParticles3D = decor.get_node_or_null("Generated/CrumbleDust") as GPUParticles3D
	_check("Partículas puntuales: apagadas hasta su momento", halo != null and dust != null and not halo.emitting and not dust.emitting and halo.one_shot and dust.one_shot)

	# --- Audio ---
	for bus: String in ["Master", "Music", "Ambient", "SFX"]:
		_check("Audio: bus %s" % bus, AudioServer.get_bus_index(bus) >= 0)
	var buses: Dictionary = {"Music": &"Music", "Ambient": &"Ambient", "Bell": &"SFX", "Choir": &"Music"}
	for player_name: String in buses:
		var audio: AudioStreamPlayer = decor.get_node_or_null("Audio/%s" % player_name) as AudioStreamPlayer
		_check("Audio: reproductor %s en su bus" % player_name, audio != null and audio.bus == buses[player_name])
		if audio != null:
			_check("Audio: %s con el stream vacío y en silencio" % player_name, audio.stream == null and not audio.playing)

	# --- El jugador sigue igual ---
	var player: Player = level.get_node("Player") as Player
	for i: int in 30:
		await get_tree().physics_frame
	_check("Jugador: en el suelo, en la S", player.is_on_floor() and player.global_position.length() < 0.5, player.global_position)
	_check("Jugador: misma posición que sin decoración", player.global_position.distance_to(bare_position) < 0.01, "%s frente a %s" % [player.global_position, bare_position])
	Input.action_press("move_right")
	for i: int in 90:
		await get_tree().physics_frame
	Input.action_release("move_right")
	_check("Jugador: baja el primer pasillo sin tropezar", player.global_position.z > 4.0 and absf(player.global_position.x) < 0.6 and player.is_on_floor(), player.global_position)
	_check("Jugador: el mismo paseo que sin decoración", player.global_position.distance_to(bare_walk) < 0.05, "%s frente a %s" % [player.global_position, bare_walk])

	# --- Eclipse ---
	var eclipse: DecorEclipse = decor.get_eclipse()
	_check("Eclipse: existe y es el del nodo generado", eclipse != null and eclipse == decor.get_node_or_null("Generated/Eclipse"))
	if eclipse == null:
		return
	var checkpoints: Array[Node] = _find_script(level, func(node: Node) -> bool: return node is Checkpoint)
	checkpoints.sort_custom(func(a: Node, b: Node) -> bool: return (a as Node3D).global_position.x < (b as Node3D).global_position.x)
	_check("Eclipse: un paso por checkpoint y otro por la meta (7)", decor.get_eclipse_steps() == checkpoints.size() + 1 and eclipse.total_steps == 7, eclipse.total_steps)
	_check("Eclipse: empieza sin avanzar y sin anillo", eclipse.step == 0 and is_zero_approx(eclipse.progress) and not (eclipse.get_node("Ring") as Node3D).visible)
	_check("Eclipse: lejos, tras la meta y en lo alto", eclipse.global_position.x > goal_position.x + 150.0 and eclipse.global_position.y > goal_position.y + 60.0, eclipse.global_position)
	_check("Eclipse: mira hacia el nivel", eclipse.global_transform.basis.z.dot(goal_position - eclipse.global_position) > 0.0)
	_check("Eclipse: por encima de la torre del homenaje", keep != null and (eclipse.global_position.y - eclipse.radius * 1.5 - goal_position.y) / (eclipse.global_position.x - goal_position.x) > ((keep.get_mesh_instance().global_transform * keep.get_mesh().get_aabb()).end.y - goal_position.y) / (keep.global_position.x - goal_position.x) - 0.12)
	var eclipse_materials_ok: bool = true
	for part: String in ["Halo", "Sun", "Moon", "Ring"]:
		var material: StandardMaterial3D = (eclipse.get_node(part) as MeshInstance3D).material_override as StandardMaterial3D
		eclipse_materials_ok = eclipse_materials_ok and material != null and material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and material.disable_fog
	_check("Eclipse: discos sin iluminación ni niebla, sin luces", eclipse_materials_ok and _count_class(eclipse, "Light3D") == 0 and _count_class(eclipse, "OmniLight3D") == 0)
	_check("Eclipse: sol crema pálido y luna oscura, no el dorado de la meta", eclipse.sun_color.s < 0.3 and eclipse.moon_color.v < 0.1, eclipse.sun_color)
	_check("Eclipse: %d triángulos" % eclipse.get_triangle_count(), eclipse.get_triangle_count() > 100 and eclipse.get_triangle_count() < 1500, eclipse.get_triangle_count())
	var moon: Node3D = eclipse.get_node("Moon") as Node3D
	var moon_start: float = moon.position.x
	_check("Eclipse: la luna empieza apartada", moon_start > eclipse.radius * 1.2, moon_start)
	eclipse.step_time = 0.1
	# Un aviso lejos de cualquier checkpoint (el del inicio) no cuenta.
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.0)))
	_check("Eclipse: el punto de inicio no cuenta", eclipse.step == 0)
	GameManager.set_checkpoint((checkpoints[0] as Node3D).global_transform)
	_check("Eclipse: CP1 lo adelanta un paso", eclipse.step == 1, eclipse.step)
	for i: int in 20:
		await get_tree().physics_frame
	_check("Eclipse: la luna se desliza hacia el sol", moon.position.x < moon_start - 1.0 and is_equal_approx(eclipse.progress, 1.0 / 7.0), moon.position.x)
	GameManager.set_checkpoint((checkpoints[0] as Node3D).global_transform)
	_check("Eclipse: repetir un checkpoint no cuenta dos veces", eclipse.step == 1, eclipse.step)
	GameManager.set_checkpoint((checkpoints[3] as Node3D).global_transform)
	_check("Eclipse: CP4 lo lleva al paso 4", eclipse.step == 4, eclipse.step)
	GameManager.set_checkpoint((checkpoints[1] as Node3D).global_transform)
	_check("Eclipse: volver a un checkpoint anterior no lo hace retroceder", eclipse.step == 4, eclipse.step)
	GameManager.set_checkpoint((checkpoints[5] as Node3D).global_transform)
	for i: int in 20:
		await get_tree().physics_frame
	_check("Eclipse: con CP6 queda casi total, aún sin anillo", eclipse.step == 6 and not eclipse.is_complete() and moon.position.x > 0.5 and moon.position.x < eclipse.radius * 0.4 and not (eclipse.get_node("Ring") as Node3D).visible, moon.position.x)
	goal.completed.emit()
	_check("Eclipse: la meta lo completa", eclipse.is_complete() and eclipse.step == 7)
	for i: int in 30:
		await get_tree().physics_frame
	_check("Eclipse: total, con el anillo de luz", is_zero_approx(moon.position.x) and (eclipse.get_node("Ring") as Node3D).visible, moon.position.x)
	_check("Eclipse: chispas sobre la cumbre al completarse", halo != null and halo.emitting)
	var before: int = generated.get_child_count()
	decor.build()
	var rebuilt: DecorEclipse = decor.get_eclipse()
	_check("Decor: reconstruir no duplica nada", decor.get_node("Generated").get_child_count() == before and _count_class(decor, "AudioStreamPlayer") == 4, decor.get_node("Generated").get_child_count())
	_check("Decor: al reconstruir, el eclipse conserva su avance", rebuilt != null and rebuilt.is_complete() and (rebuilt.get_node("Ring") as Node3D).visible)
	level.queue_free()
	await get_tree().physics_frame


## Elementos jugables que la decoración no debe añadir ni quitar.
func _gameplay_counts(level: Node) -> Dictionary:
	return {
		"checkpoints": _find_script(level, func(node: Node) -> bool: return node is Checkpoint).size(),
		"péndulos": _find_script(level, func(node: Node) -> bool: return node is Pendulum).size(),
		"barredoras": _find_script(level, func(node: Node) -> bool: return node is Sweeper).size(),
		"pinchos": _find_script(level, func(node: Node) -> bool: return node is SpikeTrap).size(),
		"plataformas frágiles": _find_script(level, func(node: Node) -> bool: return node is CrumblingPlatform).size(),
		"plataformas móviles": _find_script(level, func(node: Node) -> bool: return node is MovingPlatform).size(),
		"cuerpos con colisión": _count_class(level, "CollisionShape3D"),
	}


func _find_script(node: Node, matches: Callable) -> Array[Node]:
	var found: Array[Node] = []
	if matches.call(node):
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_find_script(child, matches))
	return found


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
