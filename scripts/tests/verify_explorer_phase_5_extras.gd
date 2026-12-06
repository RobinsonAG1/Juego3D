extends Node3D
## Explorador — Fase 5: verificación de los extras.
##
## Variantes de color mediante el recurso ExplorerPalette (tres .tres) y
## contorno opcional por casco invertido. Comprueba que por defecto el juego
## se ve igual que tras la Fase 4: sin variante asignada y sin contorno.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_5.tscn --quit-after 6000

const TEST_SCENE: String = "res://levels/tests/character_test.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"
const SKINS: Dictionary = {
	"Clásico": "res://assets/player/skins/explorador_clasico.tres",
	"Selva": "res://assets/player/skins/explorador_selva.tres",
	"Polar": "res://assets/player/skins/explorador_polar.tres",
}
const STONES: Array[String] = ["mat_stone_white", "mat_sandstone", "mat_obsidian"]
const RESERVED_HUES: Dictionary = {
	"rojo": [345.0, 375.0],
	"naranja": [10.0, 40.0],
	"dorado": [40.0, 62.0],
	"lima (trampolín)": [62.0, 100.0],
	"verde (palanca)": [100.0, 150.0],
	"cian": [150.0, 205.0],
	"violeta": [250.0, 310.0],
}
const STEP: float = 1.0 / 60.0

var _failures: int = 0
var _checks: int = 0
var _model: ExplorerModel


func _ready() -> void:
	await get_tree().process_frame
	_model = ExplorerModel.new()
	add_child(_model)
	await get_tree().process_frame

	_test_defaults()
	_test_skin_files()
	await _test_apply_skin()
	_test_outline()
	_test_outline_with_ghost()
	await _test_scene_keys()
	_test_player()

	print("RESULTADO EXPLORADOR FASE 5: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _test_defaults() -> void:
	_check("Por defecto: sin variante asignada", _model.palette == null)
	_check("Por defecto: contorno apagado", not _model.outline_enabled)
	_check("Por defecto: ningún material tiene segunda pasada", _passes() == 0)
	_check("Tiene set_palette() y set_outline()", _model.has_method("set_palette")
		and _model.has_method("set_outline"))


func _test_skin_files() -> void:
	var seen: Dictionary = {}
	for label: String in SKINS:
		var skin := load(SKINS[label]) as ExplorerPalette
		_check("%s: es un ExplorerPalette" % label, skin != null)
		if skin == null:
			continue
		_check("%s: nombre visible" % label, skin.display_name == label)
		_check("%s: 11 colores" % label, skin.get_colors().size() == 11)
		var clean: bool = true
		for color: Color in skin.get_colors():
			if _reserved(color) != "" or not is_equal_approx(color.a, 1.0):
				clean = false
				print("    color reservado o transparente: #%s (%s)" % [color.to_html(false), _reserved(color)])
		_check("%s: ningún color con significado en el juego" % label, clean)
		for stone: String in STONES:
			var albedo: Color = (load("res://assets/materials/%s.tres" % stone) as StandardMaterial3D).albedo_color
			var hat: float = _distance(skin.hat_color, albedo)
			var jacket: float = _distance(skin.jacket_color, albedo)
			_check("%s: sombrero y chaqueta se distinguen de %s (%.2f / %.2f)" % [label, stone, hat, jacket],
				hat > 0.3 and jacket > 0.3)
		_check("%s: el sombrero se distingue de la chaqueta" % label,
			_distance(skin.hat_color, skin.jacket_color) > 0.08)
		var signature: String = skin.jacket_color.to_html(false) + skin.hat_color.to_html(false)
		_check("%s: distinta de las demás" % label, not seen.has(signature))
		seen[signature] = true

	var classic := load(SKINS["Clásico"]) as ExplorerPalette
	var same: bool = true
	for property: String in ExplorerPalette.COLOR_PROPERTIES:
		if not (classic.get(property) as Color).is_equal_approx(_model.get(property)):
			same = false
	_check("Clásico coincide con los colores por defecto del modelo", same)
	var fresh := ExplorerPalette.new()
	_check("Una paleta nueva nace con los colores clásicos",
		fresh.jacket_color.is_equal_approx(classic.jacket_color) and fresh.hat_color.is_equal_approx(classic.hat_color))


func _test_apply_skin() -> void:
	var meshes: int = _model.get_mesh_count()
	var triangles: int = _model.get_triangle_count()
	var box: AABB = _model.get_model_aabb()
	for label: String in ["Selva", "Polar", "Clásico"]:
		var skin := load(SKINS[label]) as ExplorerPalette
		_model.set_palette(skin)
		await get_tree().process_frame
		_check("%s: se aplica a chaqueta, sombrero, pantalón y mochila" % label,
			_color_of("Body/Jacket").is_equal_approx(skin.jacket_color)
			and _color_of("Body/Head/Hat/Brim").is_equal_approx(skin.hat_color)
			and _color_of("LegL/Trouser").is_equal_approx(skin.pants_color)
			and _color_of("Body/Pack/Backpack").is_equal_approx(skin.backpack_color)
			and _color_of("Body/Head/Skull").is_equal_approx(skin.skin_color))
		_check("%s: el Inspector muestra sus colores" % label,
			_model.jacket_color.is_equal_approx(skin.jacket_color))
		_check("%s: misma forma (mallas, triángulos y medidas)" % label,
			_model.get_mesh_count() == meshes and _model.get_triangle_count() == triangles
			and _model.get_model_aabb().size.is_equal_approx(box.size))
		_check("%s: sin piezas duplicadas" % label, _model.get_child_count() == 3)

	# Cambiar de variante a mitad de una animación no la corta.
	for i: int in 30:
		_model.update_visual(STEP, 6.0, 0.0, true)
	_model.set_palette(load(SKINS["Selva"]) as ExplorerPalette)
	_model.update_visual(STEP, 6.0, 0.0, true)
	_check("Cambiar de variante corriendo mantiene la carrera", _model.get_state() == &"run"
		and -rad_to_deg(_model.body.rotation.x) > 5.0)

	# Sin variante, los colores se pueden editar uno a uno.
	_model.set_palette(null)
	_model.jacket_color = Color("5a5a5a")
	_model.rebuild()
	_check("Sin variante: se respeta un color cambiado a mano",
		_color_of("Body/Jacket").is_equal_approx(Color("5a5a5a")))
	_model.set_palette(load(SKINS["Clásico"]) as ExplorerPalette)
	_check("Volver a Clásico restaura el color", _color_of("Body/Jacket").is_equal_approx(Color("7a4a2e")))
	_model.set_palette(null)
	_model.reset_pose()


func _test_outline() -> void:
	var meshes: int = _model.get_mesh_count()
	var triangles: int = _model.get_triangle_count()
	var materials: int = _model.get_palette().size()
	_model.set_outline(true)
	_check("Contorno: activado", _model.outline_enabled)
	_check("Contorno: todos los materiales con segunda pasada (%d)" % _passes(), _passes() == materials)
	var jacket := (_model.get_node("Body/Jacket") as MeshInstance3D).material_override as StandardMaterial3D
	var outline := jacket.next_pass as ShaderMaterial
	_check("Contorno: es un shader", outline != null and outline.shader != null)
	if outline != null:
		_check("Contorno: casco invertido (caras traseras, sin luz)",
			outline.shader.code.contains("cull_front") and outline.shader.code.contains("unshaded"))
		_check("Contorno: color y grosor desde el Inspector",
			(outline.get_shader_parameter("outline_color") as Color).is_equal_approx(_model.outline_color)
			and is_equal_approx(outline.get_shader_parameter("width"), _model.outline_width))
	_check("Contorno: no añade mallas ni triángulos",
		_model.get_mesh_count() == meshes and _model.get_triangle_count() == triangles)
	_check("Contorno: no cambia los colores", _color_of("Body/Jacket").is_equal_approx(_model.jacket_color))
	_check("Contorno: color oscuro, sin significado en el juego",
		_model.outline_color.v < 0.2 and _reserved(_model.outline_color) == "")
	_check("Normales suavizadas guardadas en cada vértice", _smooth_normals_ok())

	_model.rebuild()
	_check("Contorno: se mantiene al reconstruir", _passes() == _model.get_palette().size())
	_model.model_scale = 0.5
	_model.rebuild()
	var scaled := ((_model.get_node("Body/Jacket") as MeshInstance3D).material_override as StandardMaterial3D).next_pass as ShaderMaterial
	_check_float("Contorno: el grosor sigue a la escala del modelo",
		scaled.get_shader_parameter("width"), _model.outline_width * 0.5, 0.00001)
	_model.model_scale = 1.0
	_model.rebuild()
	_model.set_outline(false)
	_check("Contorno: al apagarlo desaparece la segunda pasada", _passes() == 0)


func _test_outline_with_ghost() -> void:
	_model.set_outline(true)
	_model.set_ghost(true)
	_check("Parpadeando no se dibuja el contorno", _passes() == 0 and _model.outline_enabled)
	_model.update_visual(STEP, 0.0, 0.0, true)
	_check("Parpadeando sigue sin contorno tras un paso", _passes() == 0)
	_model.set_ghost(false)
	_check("Al acabar el parpadeo vuelve el contorno", _passes() == _model.get_palette().size())
	_model.set_outline(false)


func _test_scene_keys() -> void:
	var scene := (load(TEST_SCENE) as PackedScene).instantiate() as Node3D
	scene.position = Vector3(100.0, 0.0, 0.0)
	add_child(scene)
	for i: int in 4:
		await get_tree().physics_frame
	var explorer := scene.get_node("Explorer") as ExplorerModel
	_check("Escena: arranca con el aspecto por defecto", explorer.palette == null and not explorer.outline_enabled)
	var names: Array[String] = []
	for i: int in 3:
		scene.call("press", 0)
		await get_tree().physics_frame
		names.append(explorer.palette.display_name)
	_check("Tecla 0: recorre Selva, Polar y Clásico (%s)" % ", ".join(names),
		", ".join(names) == "Selva, Polar, Clásico")
	scene.call("press", 2)
	for i: int in 30:
		await get_tree().physics_frame
	scene.call("press", 0)
	await get_tree().physics_frame
	_check("Tecla 0 corriendo: cambia de color sin dejar de correr",
		explorer.palette.display_name == "Selva" and explorer.get_state() == &"run")
	var key := InputEventKey.new()
	key.keycode = KEY_O
	key.pressed = true
	scene.call("_unhandled_key_input", key)
	_check("Tecla O: pone el contorno", explorer.outline_enabled)
	scene.call("_unhandled_key_input", key)
	_check("Tecla O otra vez: lo quita", not explorer.outline_enabled)
	scene.queue_free()


func _test_player() -> void:
	var player := (load(PLAYER) as PackedScene).instantiate() as Player
	var explorer := player.get_node("Visual/Explorer") as ExplorerModel
	_check("En el juego: sin variante y sin contorno, como tras la Fase 4",
		explorer.palette == null and not explorer.outline_enabled)
	_check("En el juego: colores clásicos", explorer.jacket_color.is_equal_approx(Color("7a4a2e"))
		and explorer.hat_color.is_equal_approx(Color("8a5a3c")))
	var shape := (player.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	_check("La colisión del Player no cambia (0,4 / 1,8)",
		is_equal_approx(shape.radius, 0.4) and is_equal_approx(shape.height, 1.8))
	player.free()


## Materiales del modelo que tienen segunda pasada.
func _passes() -> int:
	var seen: Dictionary = {}
	for instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var material := instance.material_override as StandardMaterial3D
		if material.next_pass != null:
			seen[material] = true
	return seen.size()


## Cada vértice lleva en el color una dirección unitaria, la misma para los
## vértices que comparten posición. En las caras visibles apunta hacia fuera;
## solo se aparta de la normal en las tapas ocultas donde dos partes de una
## pieza se tocan, que quedan dentro del modelo.
func _smooth_normals_ok() -> bool:
	for instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var arrays: Array = instance.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if arrays[Mesh.ARRAY_COLOR] == null:
			return false
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if colors.size() != vertices.size():
			return false
		var by_position: Dictionary = {}
		var outward: int = 0
		for index: int in vertices.size():
			var smooth := Vector3(colors[index].r, colors[index].g, colors[index].b) * 2.0 - Vector3.ONE
			# El color se guarda con 8 bits por canal: se admite ese redondeo.
			if absf(smooth.length() - 1.0) > 0.03:
				return false
			if smooth.dot(normals[index]) > 0.2:
				outward += 1
			var key := Vector3i((vertices[index] * 10000.0).round())
			# Excepción: dos tapas ocultas, una contra otra, se anulan y cada
			# una conserva su propia normal. Quedan dentro del modelo.
			if by_position.has(key) and (by_position[key] as Vector3).distance_to(smooth) > 0.03 					and (by_position[key] as Vector3).dot(smooth) > -0.9:
				return false
			by_position[key] = smooth
		# La gran mayoría de los vértices son de caras visibles.
		if outward < vertices.size() * 0.75:
			return false
	return true


func _reserved(color: Color) -> String:
	if color.s < 0.5 or color.v < 0.6:
		return ""
	var hue: float = color.h * 360.0
	for label: String in RESERVED_HUES:
		var limits: Array = RESERVED_HUES[label]
		if (hue >= limits[0] and hue < limits[1]) or (hue + 360.0 >= limits[0] and hue + 360.0 < limits[1]):
			return label
	return ""


func _color_of(path: String) -> Color:
	var instance := _model.get_node(path) as MeshInstance3D
	var color: Color = (instance.material_override as StandardMaterial3D).albedo_color
	return Color(color, 1.0)


func _distance(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("  OK     %s" % label)
	else:
		_failures += 1
		print("  FALLO  %s" % label)


func _check_float(label: String, value: float, expected: float, tolerance: float) -> void:
	_check("%s (%.5f)" % [label, value], absf(value - expected) <= tolerance)
