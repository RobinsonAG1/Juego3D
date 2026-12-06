extends Node3D
## Explorador — Fase 1: verificación del modelo estático.
##
## Comprueba la jerarquía de pivotes, las medidas, las caras planas, el presupuesto de mallas y
## triángulos, la paleta (sin colores con significado en el juego) y que el
## modelo se reconstruye al cambiar una propiedad. También carga la escena de
## prueba y confirma que el jugador actual no ha cambiado.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_1.tscn --quit-after 3000

const TEST_SCENE: String = "res://levels/tests/character_test.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"
const MAX_MESHES: int = 45
const MAX_TRIANGLES: int = 3000
## Tonos con significado en el juego (grados) cuando el color es vivo.
const RESERVED_HUES: Dictionary = {
	"rojo": [345.0, 375.0],
	"naranja": [10.0, 40.0],
	"dorado": [40.0, 62.0],
	"lima (trampolín)": [62.0, 100.0],
	"verde (palanca)": [100.0, 150.0],
	"cian": [150.0, 205.0],
	"violeta": [250.0, 310.0],
}

var _failures: int = 0
var _checks: int = 0
var _model: ExplorerModel


func _ready() -> void:
	await get_tree().process_frame
	_model = ExplorerModel.new()
	add_child(_model)
	await get_tree().process_frame

	_test_hierarchy()
	_test_measures()
	_test_budget()
	_test_palette()
	await _test_rebuild()
	await _test_scene()
	_test_player_untouched()

	print("--- Árbol del modelo ---")
	_model.print_tree_pretty()
	print("RESULTADO EXPLORADOR FASE 1: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _test_hierarchy() -> void:
	for path: String in ["Body", "Body/Head", "Body/Head/Hat", "Body/Pack", "Body/ArmL", "Body/ArmR",
			"LegL", "LegR"]:
		_check("Pivote %s" % path, _model.get_node_or_null(path) is Node3D
			and not (_model.get_node_or_null(path) is MeshInstance3D))
	for path: String in ["Body/Pelvis", "Body/Jacket", "Body/JacketTrim", "Body/Shirt",
			"Body/BeltFront", "Body/Neck", "Body/Pack/Backpack", "Body/Pack/BackpackFlap", "Body/Pack/Pockets",
			"Body/Pack/Bedroll", "Body/Pack/Clasps", "Body/Straps", "Body/Buckles",
			"Body/Head/Skull", "Body/Head/Eyes", "Body/Head/Nose", "Body/Head/Mouth",
			"Body/Head/Hair", "Body/Head/Hat/Brim", "Body/Head/Hat/Crown", "Body/Head/Hat/Band",
			"Body/ArmL/Sleeve", "Body/ArmL/Hand", "Body/ArmR/Sleeve", "Body/ArmR/Hand",
			"LegL/Trouser", "LegL/Cuff", "LegL/Boot", "LegR/Trouser", "LegR/Cuff", "LegR/Boot"]:
		_check("Pieza %s" % path, _model.get_node_or_null(path) is MeshInstance3D)
	_check("Referencias a los pivotes", _model.body == _model.get_node("Body")
		and _model.head == _model.get_node("Body/Head")
		and _model.hat == _model.get_node("Body/Head/Hat")
		and _model.arm_l == _model.get_node("Body/ArmL")
		and _model.arm_r == _model.get_node("Body/ArmR")
		and _model.leg_l == _model.get_node("LegL")
		and _model.leg_r == _model.get_node("LegR"))
	_check_float("Hombros a la misma altura", _model.arm_l.position.y, _model.arm_r.position.y, 0.0001)
	_check("Brazos y piernas simétricos", is_equal_approx(_model.arm_l.position.x, -_model.arm_r.position.x)
		and is_equal_approx(_model.leg_l.position.x, -_model.leg_r.position.x)
		and _model.arm_l.position.x < 0.0 and _model.leg_l.position.x < 0.0)
	_check("Body y piernas pivotan en la cadera",
		is_equal_approx(_model.body.position.y, _model.leg_length)
		and is_equal_approx(_model.leg_l.position.y, _model.leg_length))


func _test_measures() -> void:
	var box: AABB = _model.get_model_aabb()
	print("  AABB: pos %s tamaño %s" % [box.position, box.size])
	_check_float("Origen en los pies (Y mínima 0)", box.position.y, 0.0, 0.005)
	_check_float("Altura total 1,8 m con sombrero", box.end.y, 1.8, 0.03)
	_check("Simétrico a izquierda y derecha", absf(box.position.x + box.end.x) < 0.002)
	_check("Cabe en la colisión actual (radio 0,4, alto 1,8)",
		box.end.y <= 1.81 and box.end.x <= 0.4 and absf(box.position.z) <= 0.4 and box.end.z <= 0.4)
	var skull: AABB = _piece_aabb("Body/Head/Skull")
	var ratio: float = skull.size.y / box.end.y
	_check("Proporciones realistas: cabeza ≈ 1/6 de la altura (%.3f)" % ratio, ratio > 0.13 and ratio < 0.19)
	var nose: AABB = _piece_aabb("Body/Head/Nose")
	var pack: AABB = _piece_aabb("Body/Pack/Backpack")
	_check("Mira a -Z: nariz delante y mochila detrás", nose.end.z < -0.1 and pack.position.z > 0.08)
	var brim: AABB = _piece_aabb("Body/Head/Hat/Brim")
	var shoulders: AABB = _piece_aabb("Body/Jacket")
	_check("Ala ancha: más que los hombros y el doble que la cabeza",
		brim.size.x > shoulders.size.x and brim.size.x > skull.size.x * 2.0)
	_check("El sombrero corona el modelo", _piece_aabb("Body/Head/Hat/Crown").end.y >= box.end.y - 0.01)
	_check("La mochila cubre la espalda", pack.size.y > 0.4 and pack.size.x > shoulders.size.x * 0.6)
	_check("El rollo va sobre la mochila", _piece_aabb("Body/Pack/Bedroll").position.y >= pack.end.y - 0.01)
	_check("Las manos llegan a medio muslo",
		_piece_aabb("Body/ArmL/Hand").position.y > 0.5 and _piece_aabb("Body/ArmL/Hand").position.y < 0.75)
	_check("Las botas pisan el suelo y apuntan adelante",
		absf(_piece_aabb("LegL/Boot").position.y) < 0.005
		and _piece_aabb("LegL/Boot").position.z < _piece_aabb("LegL/Trouser").position.z - 0.05)
	_check("Caras planas: cada triángulo con una sola normal", _flat_shaded())


func _test_budget() -> void:
	var meshes: int = _model.get_mesh_count()
	var triangles: int = _model.get_triangle_count()
	print("  Mallas: %d, triángulos: %d" % [meshes, triangles])
	_check("Como máximo %d mallas" % MAX_MESHES, meshes >= 30 and meshes <= MAX_MESHES)
	_check("Menos de %d triángulos" % MAX_TRIANGLES, triangles > 500 and triangles < MAX_TRIANGLES)
	var all_plain: bool = true
	for instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var material := instance.material_override as StandardMaterial3D
		if material == null or material.albedo_texture != null \
				or not is_equal_approx(material.roughness, 0.9):
			all_plain = false
	_check("Materiales de un color, sin texturas, rugosidad 0,9", all_plain)


func _test_palette() -> void:
	var expected: Dictionary = {
		"hat_color": "8a5a3c", "band_color": "553828", "jacket_color": "7a4a2e",
		"shirt_color": "c9b48a", "pants_color": "93805a", "boots_color": "4a3024",
		"backpack_color": "5c4334", "skin_color": "e8b48f", "hair_color": "4a3226",
	}
	for property: String in expected:
		_check("Paleta: %s = #%s" % [property, expected[property]],
			(_model.get(property) as Color).to_html(false) == expected[property])
	for color: Color in _model.get_palette():
		_check("Color #%s sin significado en el juego" % color.to_html(false), _reserved(color) == "")
	_check("Detector: el naranja de las plataformas se rechaza", _reserved(Color(1, 0.55, 0.1)) != "")
	_check("Detector: el lima de los trampolines se rechaza", _reserved(Color(0.7, 1, 0.2)) != "")
	_check("Detector: el cian de los checkpoints se rechaza", _reserved(Color(0.45, 0.85, 1)) != "")
	_check("Detector: el violeta de las móviles se rechaza", _reserved(Color(0.65, 0.35, 1)) != "")
	_check("Detector: el dorado de la meta se rechaza", _reserved(Color(1, 0.76, 0.3)) != "")
	_check("Cada pieza con su color", _color_of("Body/Head/Hat/Band") == _model.band_color
		and _color_of("Body/Jacket") == _model.jacket_color
		and _color_of("Body/Pack/Backpack") == _model.backpack_color
		and _color_of("LegL/Trouser") == _model.pants_color)
	# Contraste del sombrero y la chaqueta con las tres piedras.
	for path: String in ["mat_stone_white", "mat_sandstone", "mat_obsidian"]:
		var stone := load("res://assets/materials/%s.tres" % path) as StandardMaterial3D
		for property: String in ["hat_color", "jacket_color"]:
			var difference: float = _colour_distance(_model.get(property), stone.albedo_color)
			print("  Distancia de color %s ↔ %s: %.2f" % [property, path, difference])
			_check("%s se distingue de %s" % [property, path], difference > 0.3)


func _test_rebuild() -> void:
	var old_body: Node = _model.body
	_model.hat_color = Color("f2ead8")
	_model.model_scale = 0.5
	_model.rebuild()
	await get_tree().process_frame
	_check("Reconstruir sustituye las piezas", _model.body != old_body and is_instance_valid(_model.body))
	_check("Sin piezas duplicadas", _model.get_child_count() == 3)
	_check("El color nuevo se aplica", _color_of("Body/Head/Hat/Brim") == Color("f2ead8"))
	_check_float("La escala global cambia la altura (0,9 m)", _model.get_model_aabb().end.y, 0.9, 0.02)
	_check_float("Con otra escala sigue apoyado en el suelo", _model.get_model_aabb().position.y, 0.0, 0.012)
	_model.hat_color = Color("8a5a3c")
	_model.model_scale = 1.0
	_model.rebuild_now = true
	await get_tree().process_frame
	_check_float("La casilla Rebuild reconstruye", _model.get_model_aabb().end.y, 1.8, 0.03)
	_check("La casilla Rebuild no se queda marcada", not _model.rebuild_now)


func _test_scene() -> void:
	var scene := (load(TEST_SCENE) as PackedScene).instantiate() as Node3D
	scene.position = Vector3(100.0, 0.0, 0.0)
	add_child(scene)
	for i: int in 4:
		await get_tree().physics_frame
	await get_tree().process_frame
	var explorer := scene.get_node_or_null("Explorer") as ExplorerModel
	_check("Escena de prueba: tiene el explorador", explorer != null)
	var camera: Camera3D = scene.get("camera")
	_check("Escena de prueba: cámara, suelo y sombra", camera != null
		and scene.get_node_or_null("Floor") != null and scene.get_node_or_null("BlobShadow") != null)
	if camera != null and explorer != null:
		var offset: Vector3 = camera.global_position - (explorer.global_position + Vector3(0, 0.9, 0))
		_check_float("Cámara a 6 m", offset.length(), 6.0, 0.01)
		_check_float("Cámara 35° por encima", rad_to_deg(asin(offset.y / offset.length())), 35.0, 0.1)
		_check("Cámara detrás del personaje (+Z)", offset.z > 4.0 and absf(offset.x) < 0.01)
		var shadow: Node3D = scene.get_node("BlobShadow")
		_check("La sombra queda en el suelo, bajo el personaje",
			absf(shadow.global_position.y - 0.01) < 0.005
			and absf(shadow.global_position.x - explorer.global_position.x) < 0.01)
	scene.queue_free()


func _test_player_untouched() -> void:
	var player := (load(PLAYER) as PackedScene).instantiate()
	var shape := (player.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	_check("La colisión del Player no cambia (0,4 / 1,8)",
		is_equal_approx(shape.radius, 0.4) and is_equal_approx(shape.height, 1.8))
	_check("El Player lleva el explorador dentro de Visual (Fase 4)",
		player.get_node_or_null("Visual/Explorer") is ExplorerModel)
	player.free()


func _reserved(color: Color) -> String:
	if color.s < 0.5 or color.v < 0.6:
		return ""
	var hue: float = color.h * 360.0
	for label: String in RESERVED_HUES:
		var limits: Array = RESERVED_HUES[label]
		if (hue >= limits[0] and hue < limits[1]) or (hue + 360.0 >= limits[0] and hue + 360.0 < limits[1]):
			return label
	return ""


## Caja de una pieza en el espacio del modelo.
func _piece_aabb(path: String) -> AABB:
	var instance := _model.get_node(path) as MeshInstance3D
	var to_model: Transform3D = _model.global_transform.affine_inverse() * instance.global_transform
	var faces: PackedVector3Array = instance.mesh.get_faces()
	var box := AABB(to_model * faces[0], Vector3.ZERO)
	for vertex: Vector3 in faces:
		box = box.expand(to_model * vertex)
	return box


func _flat_shaded() -> bool:
	for instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var arrays: Array = instance.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for index: int in range(0, vertices.size(), 3):
			if not normals[index].is_equal_approx(normals[index + 1]) \
					or not normals[index].is_equal_approx(normals[index + 2]) \
					or not is_equal_approx(normals[index].length(), 1.0):
				return false
	return true


func _color_of(path: String) -> Color:
	var instance := _model.get_node(path) as MeshInstance3D
	return (instance.material_override as StandardMaterial3D).albedo_color


func _colour_distance(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("  OK     %s" % label)
	else:
		_failures += 1
		print("  FALLO  %s" % label)


func _check_float(label: String, value: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f)" % [label, value], absf(value - expected) <= tolerance)
