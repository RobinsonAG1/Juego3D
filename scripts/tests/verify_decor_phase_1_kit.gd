extends Node
## Verificación de la Fase 1 de dirección de arte: temas, ThemeApplier,
## kit de props y galería.
##
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_1.tscn --quit-after 2000

const THEME_PATH: String = "res://themes/theme_level_%d.tres"
const PROP_PATH: String = "res://scenes/decor/props/%s.tscn"
const GALLERY_PATH: String = "res://scenes/decor/decor_gallery.tscn"
const PROPS: Array[String] = [
	"column", "arch", "relief_wall", "torch", "crystal", "vegetation",
	"rock", "gear", "clouds", "stalactite", "banner",
]
## Presupuestos.
const MAX_PROP_TRIANGLES: int = 800
const MAX_LEVEL_TRIANGLES: int = 60000
const MAX_OMNI: int = 12
## El entorno va desaturado; las luces pequeñas (llamas) tienen algo más de margen.
const MAX_SATURATION: float = 0.45
const MAX_EMISSIVE_SATURATION: float = 0.55
const DARK_VALUE: float = 0.35
## Colores con significado de juego: nada de la decoración puede parecerse.
const RESERVED: Dictionary = {
	"naranja": Color(1.0, 0.55, 0.1), "violeta": Color(0.65, 0.35, 1.0), "rojo": Color(1.0, 0.25, 0.2),
	"cian": Color(0.2, 0.9, 1.0), "dorado": Color("#FFD24A"), "lima": Color("#B6E02A"),
}
## Colores de paleta que el documento fija como excepción (oscuros y mates).
const PALETTE_EXCEPTIONS: Array[String] = ["flame", "lava", "lava_light"]

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await get_tree().physics_frame
	_test_themes()
	await _test_applier()
	await _test_props()
	await _test_gallery()
	print("RESULTADO DECORACIÓN FASE 1: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _check(label: String, ok: bool, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("%s: FALLO (%s)" % [label, detail])


func _is_reserved_like(color: Color) -> bool:
	if color.s < 0.5 or color.v < 0.6:
		return false
	for reserved_name: String in RESERVED:
		var reserved: Color = RESERVED[reserved_name]
		var hue_gap: float = absf(color.h - reserved.h)
		hue_gap = minf(hue_gap, 1.0 - hue_gap)
		if hue_gap < 0.045:
			return true
	return false


func _test_themes() -> void:
	for level: int in range(1, 6):
		var level_theme: LevelTheme = load(THEME_PATH % level) as LevelTheme
		_check("Tema %d: carga como LevelTheme" % level, level_theme != null)
		if level_theme == null:
			continue
		_check("Tema %d: tiene nombre" % level, level_theme.display_name != "")
		for key: String in LevelTheme.PALETTE_KEYS:
			_check("Tema %d: paleta '%s'" % [level, key], level_theme.palette.get(key) is Color)
		for key: String in level_theme.palette:
			var color: Color = level_theme.palette[key]
			if PALETTE_EXCEPTIONS.has(key):
				continue
			# Un color muy oscuro (noche, basalto) no se confunde con nada aunque esté saturado.
			_check("Tema %d: '%s' desaturado" % [level, key], color.s <= MAX_SATURATION or color.v <= DARK_VALUE, color.s)
			_check("Tema %d: '%s' no parece reservado" % [level, key], not _is_reserved_like(color), color)
		for property: String in ["wall_material", "floor_material", "floor_correct_material", "floor_deadend_material"]:
			var material: StandardMaterial3D = level_theme.get(property) as StandardMaterial3D
			_check("Tema %d: %s" % [level, property], material != null)
			if material != null:
				_check("Tema %d: %s desaturado" % [level, property], material.albedo_color.s <= MAX_SATURATION, material.albedo_color.s)
		var correct: StandardMaterial3D = level_theme.floor_correct_material as StandardMaterial3D
		var deadend: StandardMaterial3D = level_theme.floor_deadend_material as StandardMaterial3D
		var base: StandardMaterial3D = level_theme.floor_material as StandardMaterial3D
		if correct != null and deadend != null and base != null:
			# Prueba de escala de grises: el camino correcto es el más claro.
			_check("Tema %d: camino más claro que el suelo" % level, correct.albedo_color.get_luminance() > base.albedo_color.get_luminance())
			_check("Tema %d: callejón más oscuro que el suelo" % level, deadend.albedo_color.get_luminance() < base.albedo_color.get_luminance())
		_check("Tema %d: acentos" % level, not level_theme.accent_materials.is_empty())
		_check("Tema %d: niebla ligera" % level, level_theme.fog_density <= 0.02, level_theme.fog_density)


func _test_applier() -> void:
	var root := Node3D.new()
	add_child(root)
	var world := WorldEnvironment.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	var maze := MazeGenerator.new()
	maze.maze_text = "#####\n#S E#\n#####"
	root.add_child(maze)
	var column: DecorColumn = (load(PROP_PATH % "column") as PackedScene).instantiate() as DecorColumn
	root.add_child(column)
	var applier := ThemeApplier.new()
	applier.apply_on_ready = false
	root.add_child(applier)
	applier.environment_path = applier.get_path_to(world)
	applier.sun_path = applier.get_path_to(sun)
	applier.targets_root = applier.get_path_to(root)
	await get_tree().physics_frame

	var wall_before: Vector3 = (maze.get_node("Generated/Walls").get_child(0) as Node3D).global_position
	var wall_count: int = maze.get_node("Generated/Walls").get_child_count()
	var emitted: Array = []
	applier.theme_applied.connect(func(applied: LevelTheme) -> void: emitted.append(applied))

	for level: int in range(1, 6):
		var level_theme: LevelTheme = load(THEME_PATH % level) as LevelTheme
		applier.apply(level_theme)
		var env: Environment = world.environment
		var tag: String = "Aplicar tema %d" % level
		_check("%s: entorno creado" % tag, env != null)
		if env == null:
			continue
		var sky_material: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
		_check("%s: cielo" % tag, sky_material.sky_top_color.is_equal_approx(level_theme.sky_top) and sky_material.sky_horizon_color.is_equal_approx(level_theme.sky_horizon))
		_check("%s: ambiente" % tag, env.ambient_light_color.is_equal_approx(level_theme.ambient_color) and is_equal_approx(env.ambient_light_energy, level_theme.ambient_energy))
		_check("%s: niebla" % tag, env.fog_enabled and env.fog_light_color.is_equal_approx(level_theme.fog_color) and is_equal_approx(env.fog_density, level_theme.fog_density))
		_check("%s: glow y exposición" % tag, env.glow_enabled == level_theme.glow_enabled and is_equal_approx(env.tonemap_exposure, level_theme.tonemap_exposure))
		_check("%s: sol" % tag, sun.light_color.is_equal_approx(level_theme.sun_color) and is_equal_approx(sun.light_energy, level_theme.sun_energy))
		_check("%s: giro del sol" % tag, sun.rotation_degrees.is_equal_approx(level_theme.sun_rotation), sun.rotation_degrees)
		var wall_mesh: MeshInstance3D = maze.get_node("Generated/Walls").get_child(0).get_node("Mesh") as MeshInstance3D
		var floor_mesh: MeshInstance3D = maze.get_node("Generated/Floor/Mesh") as MeshInstance3D
		_check("%s: muros del laberinto" % tag, wall_mesh.material_override == level_theme.wall_material)
		_check("%s: suelo del laberinto" % tag, floor_mesh.material_override == level_theme.floor_material)
		_check("%s: generador" % tag, maze.wall_material == level_theme.wall_material and maze.floor_material == level_theme.floor_material)
		_check("%s: color del prop" % tag, column.stone_color.is_equal_approx(level_theme.get_color("stone")))

	_check("Aplicar: señal emitida 5 veces", emitted.size() == 5, emitted.size())
	_check("Aplicar: un solo Environment y un solo cielo", world.environment != null and world.environment.sky != null)
	_check("Aplicar: no mueve los muros", (maze.get_node("Generated/Walls").get_child(0) as Node3D).global_position.is_equal_approx(wall_before))
	_check("Aplicar: no reconstruye el laberinto", maze.get_node("Generated/Walls").get_child_count() == wall_count)
	root.queue_free()
	await get_tree().physics_frame


func _test_props() -> void:
	for prop_name: String in PROPS:
		var scene: PackedScene = load(PROP_PATH % prop_name) as PackedScene
		_check("Prop %s: escena" % prop_name, scene != null)
		if scene == null:
			continue
		var prop: DecorProp = scene.instantiate() as DecorProp
		_check("Prop %s: es DecorProp" % prop_name, prop != null)
		if prop == null:
			continue
		add_child(prop)
		var twin: DecorProp = scene.instantiate() as DecorProp
		add_child(twin)
		await get_tree().physics_frame

		_check("Prop %s: grupo decor" % prop_name, prop.is_in_group(&"decor"))
		_check("Prop %s: sin colisión" % prop_name, _count_collision(prop) == 0)
		var triangles: int = prop.get_triangle_count()
		_check("Prop %s: tiene malla" % prop_name, triangles > 0, triangles)
		_check("Prop %s: %d triángulos dentro del presupuesto" % [prop_name, triangles], triangles <= MAX_PROP_TRIANGLES, triangles)
		_check("Prop %s: malla compartida entre copias" % prop_name, prop.get_mesh() == twin.get_mesh())
		_check("Prop %s: como mucho 3 superficies" % prop_name, prop.get_mesh() != null and prop.get_mesh().get_surface_count() <= 3)
		_check_mesh_colors(prop_name, prop.get_mesh())
		for light: OmniLight3D in _find_lights(prop):
			_check("Prop %s: luz sin sombras" % prop_name, not light.shadow_enabled)
			_check("Prop %s: luz dentro de límites" % prop_name, light.light_energy <= 1.2 + 0.001 and light.omni_range <= 4.0 + 0.001)

		# Con cada tema sigue siendo válido.
		for level: int in range(1, 6):
			prop.apply_theme(load(THEME_PATH % level) as LevelTheme)
			_check_mesh_colors("%s (tema %d)" % [prop_name, level], prop.get_mesh())
		prop.queue_free()
		twin.queue_free()

	# Variantes.
	var broken: DecorColumn = (load(PROP_PATH % "column") as PackedScene).instantiate() as DecorColumn
	broken.broken = true
	add_child(broken)
	var whole: DecorColumn = (load(PROP_PATH % "column") as PackedScene).instantiate() as DecorColumn
	add_child(whole)
	_check("Columna rota: más baja que la entera", broken.get_mesh().get_aabb().size.y < whole.get_mesh().get_aabb().size.y)
	_check("Columna: altura 4 m", is_equal_approx(whole.get_mesh().get_aabb().size.y, 4.0), whole.get_mesh().get_aabb().size.y)
	broken.queue_free()
	whole.queue_free()

	var torch: DecorTorch = (load(PROP_PATH % "torch") as PackedScene).instantiate() as DecorTorch
	add_child(torch)
	var torch_box: AABB = torch.get_mesh().get_aabb()
	_check("Antorcha de pared: sobresale 0,15 m como máximo", torch_box.end.z <= 0.15 + 0.001 and torch_box.position.z >= -0.001, torch_box)
	_check("Antorcha: luz encendida", torch.get_light() != null)
	torch.light_enabled = false
	torch.rebuild()
	_check("Antorcha: la luz se puede apagar", torch.get_light() == null or torch.get_light().is_queued_for_deletion())
	torch.queue_free()

	var vine: DecorVegetation = (load(PROP_PATH % "vegetation") as PackedScene).instantiate() as DecorVegetation
	vine.kind = DecorVegetation.Kind.VINE
	add_child(vine)
	_check("Enredadera: sobresale 0,15 m como máximo", vine.get_mesh().get_aabb().end.z <= 0.15 + 0.001, vine.get_mesh().get_aabb())
	vine.queue_free()

	var wall: DecorReliefWall = (load(PROP_PATH % "relief_wall") as PackedScene).instantiate() as DecorReliefWall
	add_child(wall)
	_check("Muro con relieve: emisión 0,3 como máximo", wall.relief_energy <= 0.3)
	_check("Muro con relieve: el relieve sobresale 0,15 m como máximo", wall.get_mesh().get_aabb().end.z <= wall.depth * 0.5 + 0.15)
	_check("Muro con relieve: símbolo entre 1,6 y 2,3 m", wall.symbol_height >= 1.6 and wall.symbol_height + wall.symbol_radius * 1.4 <= 2.3)
	wall.queue_free()

	var scatter := DecorScatter.new()
	scatter.prop_scene = load(PROP_PATH % "vegetation") as PackedScene
	scatter.prop_settings = {"kind": 1}
	scatter.count = 50
	add_child(scatter)
	_check("Scatter: un solo MultiMesh", _count_type(scatter, "MultiMeshInstance3D") == 1 and _count_type(scatter, "MeshInstance3D") == 0)
	_check("Scatter: 50 copias", scatter.get_triangle_count() == DecorProp.mesh_triangles(scatter.get_mesh()) * 50 and scatter.get_triangle_count() > 0)
	_check("Scatter: grupo decor y sin colisión", scatter.is_in_group(&"decor") and _count_collision(scatter) == 0)
	scatter.queue_free()
	await get_tree().physics_frame


func _test_gallery() -> void:
	var gallery: Node3D = (load(GALLERY_PATH) as PackedScene).instantiate() as Node3D
	add_child(gallery)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var triangles: int = gallery.call("get_decor_triangles")
	_check("Galería: %d triángulos de decoración (máx. 60 000)" % triangles, triangles > 0 and triangles <= MAX_LEVEL_TRIANGLES, triangles)
	var omni: int = gallery.call("get_omni_count")
	_check("Galería: %d luces omni (máx. 12)" % omni, omni <= MAX_OMNI, omni)
	_check("Galería: cinco temas", (gallery.get("themes") as Array).size() == 5)
	var world: WorldEnvironment = gallery.get_node("WorldEnvironment") as WorldEnvironment
	var maze: MazeGenerator = gallery.get_node("SampleMaze") as MazeGenerator
	for level: int in range(1, 6):
		gallery.call("set_theme", level - 1)
		var level_theme: LevelTheme = load(THEME_PATH % level) as LevelTheme
		_check("Galería: tema %d aplicado" % level, world.environment.ambient_light_color.is_equal_approx(level_theme.ambient_color))
		_check("Galería: tema %d en el laberinto de muestra" % level, maze.wall_material == level_theme.wall_material)
		_check("Galería: tema %d mantiene el presupuesto" % level, int(gallery.call("get_decor_triangles")) == triangles)
	# Simula las teclas 1 a 5.
	for level: int in range(1, 6):
		var event := InputEventKey.new()
		event.physical_keycode = (KEY_1 + level - 1) as Key
		event.pressed = true
		gallery.call("_unhandled_key_input", event)
		_check("Galería: tecla %d cambia al tema %d" % [level, level], int(gallery.get("theme_index")) == level - 1)
	var decor_collision: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"decor"):
		decor_collision += _count_collision(node)
	_check("Galería: decoración sin colisión", decor_collision == 0, decor_collision)
	_check("Galería: ningún prop proyecta sombra desde una luz omni", _find_lights(gallery).all(func(light: OmniLight3D) -> bool: return not light.shadow_enabled))
	gallery.queue_free()
	await get_tree().physics_frame


func _check_mesh_colors(label: String, mesh: ArrayMesh) -> void:
	if mesh == null:
		return
	var worst: float = 0.0
	var reserved_like: bool = false
	for surface: int in mesh.get_surface_count():
		var material: Material = mesh.surface_get_material(surface)
		var emissive: bool = material != null and material.resource_path.ends_with("mat_decor_emissive.tres")
		var limit: float = MAX_EMISSIVE_SATURATION if emissive else MAX_SATURATION
		var colors: PackedColorArray = mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
		for linear: Color in colors:
			var color: Color = linear.linear_to_srgb()
			worst = maxf(worst, color.s - limit)
			if _is_reserved_like(color) and not emissive:
				reserved_like = true
	_check("Prop %s: colores desaturados" % label, worst <= 0.005, worst)
	_check("Prop %s: ningún color reservado" % label, not reserved_like)


func _count_collision(node: Node) -> int:
	var total: int = 1 if (node is CollisionObject3D or node is CollisionShape3D) else 0
	for child: Node in node.get_children(true):
		total += _count_collision(child)
	return total


func _count_type(node: Node, type_name: String) -> int:
	var total: int = 1 if node.is_class(type_name) else 0
	for child: Node in node.get_children(true):
		total += _count_type(child, type_name)
	return total


func _find_lights(node: Node) -> Array[OmniLight3D]:
	var found: Array[OmniLight3D] = []
	if node is OmniLight3D:
		found.append(node as OmniLight3D)
	for child: Node in node.get_children(true):
		found.append_array(_find_lights(child))
	return found
