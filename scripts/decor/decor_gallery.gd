extends Node3D
## Galería de decoración: todos los props del kit y los 5 temas.
##
## Teclas: 1-5 cambia de tema · flechas orbitan la cámara · Q/E acercan y
## alejan · A/D desplazan la vista a lo largo de la fila.
##
## Capturas desde la línea de comandos:
##   godot --path . res://scenes/decor/decor_gallery.tscn -- --theme=3 --yaw=20 --pitch=18 --distance=24 --focus=10 --wait=0.5 --shot=C:/ruta/img.png

const THEME_PATH: String = "res://themes/theme_level_%d.tres"
const PROP_PATH: String = "res://scenes/decor/props/%s.tscn"
const THEME_COUNT: int = 5
const SPACING: float = 4.5
const SAMPLE_MAP: String = """#######
#S    #
# ### #
#     E
#######"""

## Fila delantera: [nombre, escena, propiedades, altura].
const FRONT_ROW: Array = [
	["Columna", "column", {}, 0.0],
	["Columna rota", "column", {"broken": true, "seed_value": 3}, 0.0],
	["Brasero", "torch", {"kind": 1}, 0.0],
	["Cristal", "crystal", {}, 0.0],
	["Arbusto", "vegetation", {"kind": 0}, 0.0],
	["Roca", "rock", {}, 0.0],
	["Engranaje", "gear", {}, 1.4],
	["Estalactita", "stalactite", {}, 4.0],
	["Banderín", "banner", {}, 0.0],
]
## Fila trasera.
const BACK_ROW: Array = [
	["Arco", "arch", {}, 0.0],
	["Arco roto", "arch", {"broken": true}, 0.0],
	["Muro con relieve", "relief_wall", {}, 0.0],
	["Antorcha + enredadera", "relief_wall", {"symbol": 0}, 0.0],
]

var themes: Array[LevelTheme] = []
var theme_index: int = 0
var yaw: float = 0.0
var pitch: float = 14.0
var distance: float = 15.0
var focus_x: float = 9.0
var shot_wait: float = 0.5

var _applier: ThemeApplier
var _camera: Camera3D
var _ground: MeshInstance3D
var _correct_patch: MeshInstance3D
var _deadend_patch: MeshInstance3D
var _hud: Label


func _ready() -> void:
	for i: int in THEME_COUNT:
		themes.append(load(THEME_PATH % (i + 1)) as LevelTheme)
	_build_world()
	_build_props()

	var shot: String = ""
	var start_theme: int = 0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--theme="):
			start_theme = int(argument.trim_prefix("--theme=")) - 1
		elif argument.begins_with("--yaw="):
			yaw = float(argument.trim_prefix("--yaw="))
		elif argument.begins_with("--pitch="):
			pitch = float(argument.trim_prefix("--pitch="))
		elif argument.begins_with("--distance="):
			distance = float(argument.trim_prefix("--distance="))
		elif argument.begins_with("--focus="):
			focus_x = float(argument.trim_prefix("--focus="))
		elif argument.begins_with("--wait="):
			shot_wait = float(argument.trim_prefix("--wait="))
		elif argument.begins_with("--shot="):
			shot = argument.trim_prefix("--shot=")
	set_theme(start_theme)
	_place_camera()
	if shot != "":
		_take_shot(shot)


## Cambia al tema "index" (0 a 4).
func set_theme(index: int) -> void:
	theme_index = clampi(index, 0, themes.size() - 1)
	var level_theme: LevelTheme = themes[theme_index]
	_applier.apply(level_theme)
	_ground.material_override = level_theme.floor_material
	_correct_patch.material_override = level_theme.floor_correct_material
	_deadend_patch.material_override = level_theme.floor_deadend_material
	_update_hud()


func get_decor_triangles() -> int:
	var total: int = 0
	for node: Node in get_tree().get_nodes_in_group(DecorProp.GROUP):
		if node.has_method("get_triangle_count"):
			total += node.call("get_triangle_count")
	return total


func get_omni_count() -> int:
	return _count_omni(self)


func _count_omni(node: Node) -> int:
	var total: int = 1 if node is OmniLight3D else 0
	for child: Node in node.get_children(true):
		total += _count_omni(child)
	return total


func _process(delta: float) -> void:
	var turn: float = Input.get_axis("ui_left", "ui_right")
	var tilt: float = Input.get_axis("ui_down", "ui_up")
	var zoom: float = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	var pan: float = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	if turn != 0.0 or tilt != 0.0 or zoom != 0.0 or pan != 0.0:
		yaw += turn * 60.0 * delta
		pitch = clampf(pitch + tilt * 40.0 * delta, 3.0, 80.0)
		distance = clampf(distance + zoom * 15.0 * delta, 5.0, 70.0)
		focus_x += pan * 12.0 * delta
		_place_camera()
	if Engine.get_process_frames() % 30 == 0:
		_update_hud()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_5:
		set_theme(key.physical_keycode - KEY_1)


func _place_camera() -> void:
	var target := Vector3(focus_x, 1.6, -2.0)
	var direction: Vector3 = Basis.from_euler(Vector3(deg_to_rad(-pitch), deg_to_rad(yaw), 0.0)) * Vector3(0.0, 0.0, 1.0)
	_camera.position = target + direction * distance
	_camera.look_at(target, Vector3.UP)


func _update_hud() -> void:
	if _hud == null or themes.is_empty():
		return
	_hud.text = "Tema %d: %s\nDecoración: %d triángulos · %d luces omni · %d FPS\n1-5 tema · flechas órbita · Q/E zoom · A/D desplazar" % [
		theme_index + 1, themes[theme_index].display_name, get_decor_triangles(), get_omni_count(),
		roundi(Engine.get_frames_per_second()),
	]


func _build_world() -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)

	_ground = MeshInstance3D.new()
	_ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(140.0, 90.0)
	_ground.mesh = plane
	_ground.position = Vector3(18.0, -0.02, -8.0)
	add_child(_ground)

	# Laberinto de muestra: enseña los materiales de muro y suelo del tema.
	var maze := MazeGenerator.new()
	maze.name = "SampleMaze"
	maze.maze_text = SAMPLE_MAP
	maze.start_at_origin = false
	maze.position = Vector3(44.0, 0.0, -9.0)
	add_child(maze)
	_correct_patch = _make_patch(maze, Vector3(7.5, 0.02, 4.5), Vector2(14.6, 2.8))
	_correct_patch.name = "CorrectPatch"
	_deadend_patch = _make_patch(maze, Vector3(7.5, 0.02, 10.5), Vector2(14.6, 2.8))
	_deadend_patch.name = "DeadEndPatch"

	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 50.0
	_camera.far = 300.0
	add_child(_camera)
	_camera.make_current()

	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(16.0, 12.0)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(_hud)

	_applier = ThemeApplier.new()
	_applier.name = "ThemeApplier"
	_applier.apply_on_ready = false
	add_child(_applier)
	_applier.environment_path = _applier.get_path_to(world)
	_applier.sun_path = _applier.get_path_to(sun)
	_applier.targets_root = _applier.get_path_to(self)


func _make_patch(parent: Node3D, where: Vector3, size: Vector2) -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	patch.mesh = plane
	patch.position = where
	parent.add_child(patch)
	return patch


func _build_props() -> void:
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	for i: int in FRONT_ROW.size():
		_add_prop(props, FRONT_ROW[i], Vector3(float(i) * SPACING, FRONT_ROW[i][3], 0.0))
	for i: int in BACK_ROW.size():
		_add_prop(props, BACK_ROW[i], Vector3(3.0 + float(i) * SPACING * 2.0, BACK_ROW[i][3], -8.0))

	# Antorcha de pared y enredadera montadas en el último muro.
	var wall_position := Vector3(3.0 + 3.0 * SPACING * 2.0, 0.0, -8.0)
	_add_prop(props, ["", "torch", {"kind": 0}, 0.0], wall_position + Vector3(-0.7, 1.9, 0.2))
	_add_prop(props, ["", "vegetation", {"kind": 2}, 0.0], wall_position + Vector3(0.7, 2.3, 0.2))

	# Más de 10 copias = un solo MultiMesh.
	var grass := DecorScatter.new()
	grass.name = "GrassScatter"
	grass.prop_scene = load(PROP_PATH % "vegetation") as PackedScene
	grass.prop_settings = {"kind": 1}
	grass.count = 220
	grass.area = Vector2(40.0, 5.0)
	grass.position = Vector3(18.0, 0.0, 5.0)
	props.add_child(grass)

	var clouds: DecorClouds = (load(PROP_PATH % "clouds") as PackedScene).instantiate() as DecorClouds
	clouds.name = "Clouds"
	clouds.count = 28
	clouds.area = Vector3(110.0, 6.0, 30.0)
	clouds.position = Vector3(18.0, 16.0, -45.0)
	props.add_child(clouds)


func _add_prop(parent: Node3D, entry: Array, where: Vector3) -> void:
	var prop: Node3D = (load(PROP_PATH % entry[1]) as PackedScene).instantiate() as Node3D
	var settings: Dictionary = entry[2]
	for property: String in settings:
		prop.set(property, settings[property])
	prop.position = where
	parent.add_child(prop)
	var title: String = entry[0]
	if title == "":
		return
	var label := Label3D.new()
	label.text = title
	label.font_size = 48
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 12
	label.position = Vector3(where.x, 0.25, where.z + 1.6)
	parent.add_child(label)


func _take_shot(path: String) -> void:
	await get_tree().create_timer(shot_wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
