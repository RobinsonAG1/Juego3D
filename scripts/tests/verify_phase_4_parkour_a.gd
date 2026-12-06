extends Node3D
## Verificación de la Fase 4: Parkour A del Nivel 2.
## Comprueba datos, geometría, móviles, rieles, checkpoint y escena de prueba.

const SECTION_PATH: String = "res://levels/level_2/parkour_a.tscn"
const TEST_PATH: String = "res://levels/level_2/tests/test_parkour_a.tscn"

const WALL_NAMES: Array[String] = [
	"ParedNorte",
	"ParedEste",
	"ParedOeste",
	"ParedSur",
	"ParedRampaSur",
	"ParedRampaOeste",
	"ParedRampaEste",
]

var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_test_scene()

	print("RESULTADO FASE 4: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level2Data.parkour_a_platforms()
	_check_int("Datos: plataformas y estructuras", platforms.size(), 14)

	_check_dataset(platforms, "Pad", Vector3(2, -0.25, 0), Vector3(4, 0.5, 4), "platform")
	_check_dataset(platforms, "P2", Vector3(16, -0.25, 0), Vector3(4, 0.5, 4), "platform")
	_check_dataset(platforms, "P3", Vector3(27, -0.25, 0), Vector3(4, 0.5, 4), "platform")
	_check_dataset(platforms, "Pasarela", Vector3(32, -0.25, 0), Vector3(6, 0.5, 3), "platform")
	_check_dataset(platforms, "Repisa", Vector3(2, -0.25, 3), Vector3(4, 0.5, 2), "platform")
	_check_dataset(platforms, "Foso", Vector3(14.5, -2.25, 0), Vector3(29, 0.5, 12), "floor")
	_check_dataset(platforms, "FosoRampa", Vector3(2, -2.25, 7.75), Vector3(4, 0.5, 3.5), "floor")

	var wall_expected: Dictionary = {
		"ParedNorte": [Vector3(14.5, -1, -6.25), Vector3(29.5, 2, 0.5)],
		"ParedEste": [Vector3(29.25, -1, 0), Vector3(0.5, 2, 12.5)],
		"ParedOeste": [Vector3(-0.25, -1, 0), Vector3(0.5, 2, 12.5)],
		"ParedSur": [Vector3(16.5, -1, 6.25), Vector3(25, 2, 0.5)],
		"ParedRampaSur": [Vector3(2, -1, 9.75), Vector3(4.5, 2, 0.5)],
		"ParedRampaOeste": [Vector3(-0.25, -1, 7.75), Vector3(0.5, 2, 4)],
		"ParedRampaEste": [Vector3(4.25, -1, 7.75), Vector3(0.5, 2, 4)],
	}
	for wall_name: String in WALL_NAMES:
		var expected: Array = wall_expected[wall_name]
		_check_dataset(platforms, wall_name, expected[0] as Vector3, expected[1] as Vector3, "wall")
		var wall := _entry(platforms, wall_name)
		if not wall.is_empty():
			_check_float("Datos: %s superficie Y=0" % wall_name,
				_vec(wall, "position").y + _vec(wall, "size").y * 0.5, 0.0)

	var ramp_table: Array[Dictionary] = Level2Data.parkour_a_ramps()
	_check_int("Datos: rampas", ramp_table.size(), 1)
	var ramp := _entry(ramp_table, "RampaFoso")
	_check("Datos: RampaFoso existe", not ramp.is_empty())
	if not ramp.is_empty():
		_check_vector("Datos: RampaFoso posición", _vec(ramp, "position"), Vector3(2, -2, 8.5))
		_check_float("Datos: RampaFoso run", float(ramp.get("run", 0)), 4.5)
		_check_float("Datos: RampaFoso rise", float(ramp.get("rise", 0)), 2.0)
		_check_float("Datos: RampaFoso ancho", float(ramp.get("width", 0)), 3.0)
		_check_float("Datos: RampaFoso yaw", float(ramp.get("yaw_degrees", 0)), 90.0)
		var run: float = float(ramp.get("run", 0))
		var rise: float = float(ramp.get("rise", 0))
		var angle: float = rad_to_deg(atan2(rise, run))
		_check("Datos: RampaFoso pendiente <= 25°", angle <= 25.0, "%.2f°" % angle)
		var low: Vector3 = _vec(ramp, "position")
		var repisa := _entry(platforms, "Repisa")
		var repisa_south: float = _vec(repisa, "position").z + _vec(repisa, "size").z * 0.5
		_check_float("Datos: RampaFoso borde alto Z", low.z - run, repisa_south)
		_check_float("Datos: RampaFoso borde alto Y", low.y + rise, 0.0)

	var moving: Array[Dictionary] = Level2Data.parkour_a_moving_platforms()
	_check_int("Datos: plataformas móviles", moving.size(), 2)
	_check_moving_dataset(moving, "M1", Vector3(7, -0.25, 0), Vector3(3, 0.5, 3),
		Vector3(4, 0, 0), 1.0, false)
	_check_moving_dataset(moving, "M2", Vector3(21.5, -0.25, 0), Vector3(3, 0.5, 4),
		Vector3(0, 0, 4), 0.75, true)

	var checkpoints: Array[Dictionary] = Level2Data.parkour_a_checkpoints()
	_check_int("Datos: checkpoints", checkpoints.size(), 1)
	var cp1 := _entry(checkpoints, "CP1")
	_check("Datos: CP1 existe", not cp1.is_empty())
	if not cp1.is_empty():
		_check_vector("Datos: CP1 posición", _vec(cp1, "position"), Vector3(27, 0, 0))
		var p3 := _entry(platforms, "P3")
		_check_float("Datos: CP1 centrado en P3 X", _vec(cp1, "position").x,
			_vec(p3, "position").x)
		_check_float("Datos: CP1 centrado en P3 Z", _vec(cp1, "position").z,
			_vec(p3, "position").z)

	var rails: Array[Dictionary] = Level2Data.parkour_a_rails()
	_check_int("Datos: rieles", rails.size(), 2)
	_check_rail_dataset(rails, "RailM1", Vector3(9, -1.95, 0), 4.0, 0.0)
	_check_rail_dataset(rails, "RailM2", Vector3(21.5, -1.95, 0), 4.0, 90.0)

	var jumps: Array[Dictionary] = Level2Data.parkour_a_jumps()
	_check_int("Datos: saltos obligatorios", jumps.size(), 5)
	var expected_gaps: Array[float] = [1.5, 1.5, 2.0, 2.0, 0.0]
	for i: int in mini(jumps.size(), expected_gaps.size()):
		var data: Dictionary = jumps[i]
		_check_float("Datos: salto %d hueco" % (i + 1), float(data.get("gap", 0)),
			expected_gaps[i])
		_check_float("Datos: salto %d desnivel" % (i + 1), float(data.get("rise", 0)),
			0.0)

	var pad := _entry(platforms, "Pad")
	var p2 := _entry(platforms, "P2")
	var p3 := _entry(platforms, "P3")
	var pasarela := _entry(platforms, "Pasarela")
	var m1 := _entry(moving, "M1")
	var m2 := _entry(moving, "M2")

	var pad_right: float = _right(pad)
	var m1_near: float = _left(m1)
	var m1_far: float = _vec(m1, "position").x + _vec(m1, "travel").x + _vec(m1, "size").x * 0.5
	var p2_left: float = _left(p2)
	var p2_right: float = _right(p2)
	var m2_left: float = _left(m2)
	var m2_right: float = _right(m2)
	var p3_left: float = _left(p3)
	var p3_right: float = _right(p3)
	var pasarela_left: float = _left(pasarela)
	var pasarela_right: float = _right(pasarela)

	_check_float("Datos: hueco Pad-M1", m1_near - pad_right, 1.5)
	_check_float("Datos: hueco M1-P2", p2_left - m1_far, 1.5)
	_check_float("Datos: hueco P2-M2", m2_left - p2_right, 2.0)
	_check_float("Datos: hueco M2-P3", p3_left - m2_right, 2.0)
	_check_float("Datos: hueco P3-Pasarela", pasarela_left - p3_right, 0.0)
	_check_float("Datos: pasarela longitud", pasarela_right - pasarela_left, 6.0)
	_check_float("Datos: pasarela termina en X=35", pasarela_right, 35.0)

	var air_time: float = 2.0 * 7.5 / 22.0
	var max_distance: float = 6.0 * air_time
	_check_float("Datos: tiempo de salto", air_time, 0.681818)
	_check_float("Datos: alcance en llano", max_distance, 4.090909)
	_check_float("Datos: peor salto / alcance", 2.0 / max_distance, 0.4889)
	_check("Datos: M1 pausa cubre el salto", float(m1.get("pause_time", 0)) >= air_time)
	_check("Datos: M2 pausa cubre el salto", float(m2.get("pause_time", 0)) >= air_time)


# ---------------------------------------------------------------------------
# Sección jugable
# ---------------------------------------------------------------------------

func _test_section() -> void:
	var packed: PackedScene = load(SECTION_PATH) as PackedScene
	var section: Level2Section = packed.instantiate() as Level2Section
	add_child(section)
	await get_tree().process_frame
	await get_tree().physics_frame

	_check("Sección: carga", section != null)
	if section == null:
		return

	_check_int("Sección: plataformas", section.platform_table.size(), 14)
	_check_int("Sección: rampas", section.ramp_table.size(), 1)
	_check_int("Sección: móviles", section.moving_platform_table.size(), 2)
	_check_int("Sección: checkpoints", section.checkpoint_table.size(), 1)
	_check_int("Sección: rieles", section.rail_table.size(), 2)
	_check_int("Sección: saltos", section.jump_table.size(), 5)
	_check("Sección: saltos válidos", section.validate_jumps())

	var entry := section.get_node_or_null("Entry") as Node3D
	var exit_marker := section.get_node_or_null("Exit") as Node3D
	_check("Sección: Entry", entry != null)
	_check("Sección: Exit", exit_marker != null)
	if entry != null:
		_check_vector("Sección: Entry posición", entry.position, Vector3(0, 0.1, 0))
	if exit_marker != null:
		_check_vector("Sección: Exit posición", exit_marker.position, Vector3(35, 0.1, 0))

	var safety := section.get_node_or_null("SafetyKillZone") as KillZone
	_check("Sección: KillZone de seguridad", safety != null)
	if safety != null:
		_check_vector("Sección: KillZone posición", safety.position, Vector3(17.5, -15, 0))
		_check_vector("Sección: KillZone tamaño", safety.size, Vector3(50, 2, 20))
		_check_int("Sección: KillZone capa", safety.collision_layer, 4)
		_check_int("Sección: KillZone máscara", safety.collision_mask, 2)

	var generated := section.get_node_or_null("Generated") as Node3D
	_check("Sección: Generated", generated != null)
	if generated != null:
		_check_generated(generated)

	section.queue_free()
	await get_tree().process_frame


func _check_generated(generated: Node3D) -> void:
	_check_static(generated, "Pad", Vector3(2, -0.25, 0), Vector3(4, 0.5, 4), 0.0, true)
	_check_static(generated, "P2", Vector3(16, -0.25, 0), Vector3(4, 0.5, 4), 0.0, true)
	_check_static(generated, "P3", Vector3(27, -0.25, 0), Vector3(4, 0.5, 4), 0.0, true)
	_check_static(generated, "Pasarela", Vector3(32, -0.25, 0), Vector3(6, 0.5, 3), 0.0, true)
	_check_static(generated, "Repisa", Vector3(2, -0.25, 3), Vector3(4, 0.5, 2), 0.0, true)
	_check_static(generated, "Foso", Vector3(14.5, -2.25, 0), Vector3(29, 0.5, 12), -2.0, false)
	_check_static(generated, "FosoRampa", Vector3(2, -2.25, 7.75), Vector3(4, 0.5, 3.5), -2.0, false)

	var wall_expected: Dictionary = {
		"ParedNorte": [Vector3(14.5, -1, -6.25), Vector3(29.5, 2, 0.5)],
		"ParedEste": [Vector3(29.25, -1, 0), Vector3(0.5, 2, 12.5)],
		"ParedOeste": [Vector3(-0.25, -1, 0), Vector3(0.5, 2, 12.5)],
		"ParedSur": [Vector3(16.5, -1, 6.25), Vector3(25, 2, 0.5)],
		"ParedRampaSur": [Vector3(2, -1, 9.75), Vector3(4.5, 2, 0.5)],
		"ParedRampaOeste": [Vector3(-0.25, -1, 7.75), Vector3(0.5, 2, 4)],
		"ParedRampaEste": [Vector3(4.25, -1, 7.75), Vector3(0.5, 2, 4)],
	}
	for wall_name: String in WALL_NAMES:
		var expected: Array = wall_expected[wall_name]
		_check_static(generated, wall_name, expected[0] as Vector3, expected[1] as Vector3,
			0.0, false)

	_check_moving_node(generated, "M1", Vector3(7, -0.25, 0), Vector3(3, 0.5, 3),
		Vector3(4, 0, 0), 1.0, false)
	_check_moving_node(generated, "M2", Vector3(21.5, -0.25, 0), Vector3(3, 0.5, 4),
		Vector3(0, 0, 4), 0.75, true)

	_check_checkpoint_node(generated)
	_check_rail_node(generated, "RailM1", Vector3(9, -1.95, 0), 0.0)
	_check_rail_node(generated, "RailM2", Vector3(21.5, -1.95, 0), PI / 2.0)
	_check_ramp_node(generated)


func _check_static(parent: Node3D, name: String, position: Vector3, size: Vector3,
		top_y: float, orange: bool) -> void:
	var node := parent.get_node_or_null(name) as LevelPlatform
	_check("Generado: %s" % name, node != null)
	if node == null:
		return

	_check_vector("%s posición" % name, node.position, position)
	_check_vector("%s tamaño" % name, node.size, size)
	_check_float("%s superficie" % name, node.position.y + node.size.y * 0.5, top_y)
	_check_int("%s capa" % name, node.collision_layer, 1)
	_check_int("%s máscara" % name, node.collision_mask, 0)

	var edge_path: String = ""
	if node.edge_material != null:
		edge_path = node.edge_material.resource_path
	if orange:
		_check("%s borde naranja" % name, edge_path.ends_with("mat_edge_orange.tres"), edge_path)
	else:
		_check("%s sin borde" % name, node.edge_material == null, edge_path)

	var collision := node.get_node_or_null("Collision") as CollisionShape3D
	var box: BoxShape3D = null
	if collision != null:
		box = collision.shape as BoxShape3D
	_check("%s colisión" % name, box != null)
	if box != null:
		_check_vector("%s caja" % name, box.size, size)


func _check_moving_node(parent: Node3D, name: String, position: Vector3, size: Vector3,
		travel: Vector3, pause: float, centered: bool) -> void:
	var node := parent.get_node_or_null(name) as MovingPlatform
	_check("Generado: %s" % name, node != null)
	if node == null:
		return

	var base: Vector3 = node.get("_base_position") as Vector3
	_check_vector("%s base" % name, base, position)
	_check_vector("%s tamaño" % name, node.size, size)
	_check_vector("%s travel" % name, node.travel, travel)
	_check_float("%s velocidad" % name, node.speed, 1.5)
	_check_float("%s pausa" % name, node.pause_time, pause)
	_check("%s centered" % name, node.centered == centered)
	_check("%s smooth=false" % name, not node.smooth)
	_check_float("%s superficie" % name, base.y + node.size.y * 0.5, 0.0)
	_check_int("%s capa" % name, node.collision_layer, 1)

	var edge_path: String = ""
	if node.edge_material != null:
		edge_path = node.edge_material.resource_path
	_check("%s borde violeta" % name, edge_path.ends_with("mat_edge_violet.tres"), edge_path)

	var near: Vector3 = node.get_offset_at_time(0.0)
	var far: Vector3 = node.get_offset_at_time(
		node.pause_time + node.get_travel_duration() + node.pause_time)
	var expected_near: Vector3 = travel * -0.5 if centered else Vector3.ZERO
	var expected_far: Vector3 = travel * 0.5 if centered else travel
	_check_vector("%s extremo cercano" % name, near, expected_near)
	_check_vector("%s extremo lejano" % name, far, expected_far)


func _check_checkpoint_node(parent: Node3D) -> void:
	var cp := parent.get_node_or_null("CP1") as Level2Checkpoint
	_check("Generado: CP1", cp != null)
	if cp == null:
		return

	_check_vector("CP1 posición", cp.position, Vector3(27, 0, 0))
	_check_int("CP1 capa", cp.collision_layer, 4)
	_check_int("CP1 máscara", cp.collision_mask, 2)
	_check("CP1 one_shot", cp.one_shot)
	_check("CP1 sonido", cp.activation_sound != null)
	_check("CP1 luz", cp.get_node_or_null("Light") != null)
	_check("CP1 partículas", cp.get_node_or_null("Burst") != null)


func _check_rail_node(parent: Node3D, name: String, position: Vector3, yaw: float) -> void:
	var rail := parent.get_node_or_null(name) as Node3D
	_check("Generado: %s" % name, rail != null)
	if rail == null:
		return

	_check_vector("%s posición" % name, rail.position, position)
	_check_float("%s giro" % name, rail.rotation.y, yaw)

	var strip := rail.get_node_or_null("Strip") as Node3D
	_check("%s tira" % name, strip != null)
	if strip != null:
		_check_vector("%s escala tira" % name, strip.scale, Vector3(4, 1, 1))
		var strip_mesh := strip.get_node_or_null("Mesh") as MeshInstance3D
		_check("%s malla tira" % name, strip_mesh != null and strip_mesh.mesh is BoxMesh)

	var near := rail.get_node_or_null("PostNear") as Node3D
	var far := rail.get_node_or_null("PostFar") as Node3D
	_check("%s poste cercano" % name, near != null)
	_check("%s poste lejano" % name, far != null)
	if near != null:
		_check_vector("%s poste cercano pos" % name, near.position, Vector3(-2, 0, 0))
		_check_vector("%s poste cercano escala" % name, near.scale, Vector3.ONE)
		_check("%s poste cercano malla" % name, near.get_node_or_null("Mesh") != null)
	if far != null:
		_check_vector("%s poste lejano pos" % name, far.position, Vector3(2, 0, 0))
		_check_vector("%s poste lejano escala" % name, far.scale, Vector3.ONE)


func _check_ramp_node(parent: Node3D) -> void:
	var ramp := parent.get_node_or_null("RampaFoso") as LevelRamp
	_check("Generado: RampaFoso", ramp != null)
	if ramp == null:
		return

	_check_vector("Rampa posición", ramp.position, Vector3(2, -2, 8.5))
	_check_float("Rampa run", ramp.run, 4.5)
	_check_float("Rampa rise", ramp.rise, 2.0)
	_check_float("Rampa ancho", ramp.width, 3.0)
	_check_float("Rampa giro", ramp.rotation.y, PI / 2.0)
	_check_float("Rampa pendiente", rad_to_deg(atan2(ramp.rise, ramp.run)), 23.96, 0.05)
	_check("Rampa colisión", ramp.get_node_or_null("Collision") != null)


# ---------------------------------------------------------------------------
# Escena de prueba
# ---------------------------------------------------------------------------

func _test_test_scene() -> void:
	var packed: PackedScene = load(TEST_PATH) as PackedScene
	var scene := packed.instantiate() as Node3D
	add_child(scene)
	await get_tree().process_frame
	await get_tree().physics_frame

	var player := scene.get_node_or_null("Player") as Player
	_check("Test: Player", player != null)
	if player != null:
		_check_float("Test: Player X", player.position.x, 2.0, 0.01)
		_check_float("Test: Player Z", player.position.z, 0.0, 0.01)
		_check("Test: Player sobre el pad al inicio",
			player.position.y >= -0.1 and player.position.y <= 0.2, str(player.position))
		_check_float("Test: Player mira al este", player.rotation.y, -PI / 2.0, 0.01)

	_check("Test: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint)
	_check("Test: KillZone de seguridad",
		scene.get_node_or_null("ParkourA/SafetyKillZone") != null)
	_check("Test: sección", scene.get_node_or_null("ParkourA") is Level2Section)

	for i: int in 20:
		await get_tree().physics_frame

	if player != null:
		_check("Test: Player sobre el pad", player.global_position.y > -0.2,
			str(player.global_position))
		_check("Test: Player no cae al foso", player.global_position.y < 0.6,
			str(player.global_position))

	scene.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _check_dataset(table: Array[Dictionary], name: String, position: Vector3,
		size: Vector3, kind: String) -> void:
	var entry := _entry(table, name)
	_check("Datos: %s existe" % name, not entry.is_empty())
	if entry.is_empty():
		return
	_check_vector("Datos: %s posición" % name, _vec(entry, "position"), position)
	_check_vector("Datos: %s tamaño" % name, _vec(entry, "size"), size)
	_check("Datos: %s tipo" % name, String(entry.get("kind", "")) == kind,
		String(entry.get("kind", "")))


func _check_moving_dataset(table: Array[Dictionary], name: String, position: Vector3,
		size: Vector3, travel: Vector3, pause: float, centered: bool) -> void:
	var entry := _entry(table, name)
	_check("Datos: %s existe" % name, not entry.is_empty())
	if entry.is_empty():
		return
	_check_vector("Datos: %s posición" % name, _vec(entry, "position"), position)
	_check_vector("Datos: %s tamaño" % name, _vec(entry, "size"), size)
	_check_vector("Datos: %s travel" % name, _vec(entry, "travel"), travel)
	_check_float("Datos: %s velocidad" % name, float(entry.get("speed", 0)), 1.5)
	_check_float("Datos: %s pausa" % name, float(entry.get("pause_time", 0)), pause)
	_check("Datos: %s centered" % name, bool(entry.get("centered", false)) == centered)
	_check("Datos: %s smooth=false" % name, not bool(entry.get("smooth", true)))


func _check_rail_dataset(table: Array[Dictionary], name: String, position: Vector3,
		length: float, yaw: float) -> void:
	var entry := _entry(table, name)
	_check("Datos: %s existe" % name, not entry.is_empty())
	if entry.is_empty():
		return
	_check_vector("Datos: %s posición" % name, _vec(entry, "position"), position)
	_check_float("Datos: %s longitud" % name, float(entry.get("length", 0)), length)
	_check_float("Datos: %s yaw" % name, float(entry.get("yaw_degrees", 0)), yaw)
	_check("Datos: %s postes" % name, bool(entry.get("posts", false)))
	_check_float("Datos: %s altura poste" % name, float(entry.get("post_height", 0)), 1.0)


func _entry(table: Array[Dictionary], name: String) -> Dictionary:
	for entry: Dictionary in table:
		if String(entry.get("name", "")) == name:
			return entry
	return {}


func _vec(data: Dictionary, key: String) -> Vector3:
	return data.get(key, Vector3.ZERO) as Vector3


func _left(entry: Dictionary) -> float:
	return _vec(entry, "position").x - _vec(entry, "size").x * 0.5


func _right(entry: Dictionary) -> float:
	return _vec(entry, "position").x + _vec(entry, "size").x * 0.5


func _check(label: String, condition: bool, detail: String = "") -> void:
	if not condition:
		_failures += 1
	print("%s: %s%s" % [
		label,
		"OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail,
	])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	_check("%s (%.4f, esperado %.4f)" % [label, actual, expected],
		absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3,
		tolerance: float = 0.01) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected],
		actual.distance_to(expected) <= tolerance, str(actual))
