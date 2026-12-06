extends Node3D
## Verificación de la Fase 6: Parkour B del Nivel 2.
## Comprueba datos, geometría, saltos, móviles, rieles, checkpoints y meta.

const SECTION_PATH: String = "res://levels/level_2/parkour_b.tscn"
const TEST_PATH: String = "res://levels/level_2/tests/test_parkour_b.tscn"

var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_data()
	await _test_section()
	await _test_test_scene()

	print("RESULTADO FASE 6: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------

func _test_data() -> void:
	var platforms: Array[Dictionary] = Level2Data.parkour_b_platforms()
	_check_int("Datos: plataformas", platforms.size(), 5)
	_check_dataset(platforms, "PlataformaCP2", Vector3(2, -0.25, 0), Vector3(4, 0.5, 4), "platform")
	_check_dataset(platforms, "J1", Vector3(7.5, -0.25, 0), Vector3(3, 0.5, 3), "platform")
	_check_dataset(platforms, "Isla", Vector3(22.5, -0.25, 0), Vector3(5, 0.5, 5), "platform")
	_check_dataset(platforms, "J2", Vector3(29, 0.25, 0), Vector3(4, 0.5, 4), "platform")
	_check_dataset(platforms, "META", Vector3(40, 0.25, 0), Vector3(4, 0.5, 4), "platform")

	var cp2_data := _entry(platforms, "PlataformaCP2")
	var j1_data := _entry(platforms, "J1")
	var island_data := _entry(platforms, "Isla")
	var j2_data := _entry(platforms, "J2")
	var meta_data := _entry(platforms, "META")

	_check_float("Datos: CP2 superficie", _vec(cp2_data, "position").y + _vec(cp2_data, "size").y * 0.5, 0.0)
	_check_float("Datos: J1 superficie", _vec(j1_data, "position").y + _vec(j1_data, "size").y * 0.5, 0.0)
	_check_float("Datos: Isla superficie", _vec(island_data, "position").y + _vec(island_data, "size").y * 0.5, 0.0)
	_check_float("Datos: J2 superficie", _vec(j2_data, "position").y + _vec(j2_data, "size").y * 0.5, 0.5)
	_check_float("Datos: META superficie", _vec(meta_data, "position").y + _vec(meta_data, "size").y * 0.5, 0.5)

	var goal_edge := meta_data.get("edge_material") as Material
	_check("Datos: META borde dorado", goal_edge != null, "sin material")
	if goal_edge != null:
		_check("Datos: META material de meta",
			goal_edge.resource_path.ends_with("mat_goal.tres"), goal_edge.resource_path)

	var moving: Array[Dictionary] = Level2Data.parkour_b_moving_platforms()
	_check_int("Datos: plataformas móviles", moving.size(), 2)
	_check_moving_dataset(moving, "M3", Vector3(12.5, -0.25, 0), Vector3(3, 0.5, 3),
		Vector3(4, 0, 0), 2.0, 1.0, false, 0.0)
	_check_moving_dataset(moving, "M4", Vector3(34.5, 0.25, 0), Vector3(3, 0.5, 4),
		Vector3(0, 0, 4), 1.5, 0.75, true, 0.5)

	var checkpoints: Array[Dictionary] = Level2Data.parkour_b_checkpoints()
	_check_int("Datos: checkpoints", checkpoints.size(), 2)
	var cp2 := _entry(checkpoints, "CP2")
	var cp3 := _entry(checkpoints, "CP3")
	_check_vector("Datos: CP2 posición", _vec(cp2, "position"), Vector3(2, 0, 0))
	_check_vector("Datos: CP3 posición", _vec(cp3, "position"), Vector3(22.5, 0, 0))
	_check_float("Datos: CP2 centrado en CP2 X", _vec(cp2, "position").x,
		_vec(cp2_data, "position").x)
	_check_float("Datos: CP2 centrado en CP2 Z", _vec(cp2, "position").z,
		_vec(cp2_data, "position").z)
	_check_float("Datos: CP3 centrado en la isla X", _vec(cp3, "position").x,
		_vec(island_data, "position").x)
	_check_float("Datos: CP3 centrado en la isla Z", _vec(cp3, "position").z,
		_vec(island_data, "position").z)

	var rails: Array[Dictionary] = Level2Data.parkour_b_rails()
	_check_int("Datos: rieles", rails.size(), 2)
	_check_rail_dataset(rails, "RailM3", Vector3(14.5, -1.5, 0), 4.0, 0.0)
	_check_rail_dataset(rails, "RailM4", Vector3(34.5, -1.0, 0), 4.0, 90.0)

	var goals: Array[Dictionary] = Level2Data.parkour_b_goals()
	_check_int("Datos: metas", goals.size(), 1)
	var goal := _entry(goals, "Meta")
	_check_vector("Datos: Meta posición", _vec(goal, "position"), Vector3(40, 0.5, 0))
	_check_float("Datos: Meta apoyada en META", _vec(goal, "position").y,
		_vec(meta_data, "position").y + _vec(meta_data, "size").y * 0.5)

	var jumps: Array[Dictionary] = Level2Data.parkour_b_jumps()
	_check_int("Datos: saltos obligatorios", jumps.size(), 6)
	var expected_rises: Array[float] = [0.0, 0.0, 0.0, 0.5, 0.0, 0.0]
	for i: int in mini(jumps.size(), expected_rises.size()):
		var data: Dictionary = jumps[i]
		_check_float("Datos: salto B%d hueco" % (i + 1), float(data.get("gap", 0)), 2.0)
		_check_float("Datos: salto B%d desnivel" % (i + 1), float(data.get("rise", 0)),
			expected_rises[i])

	var m3 := _entry(moving, "M3")
	var m4 := _entry(moving, "M4")

	var cp2_right: float = _right(cp2_data)
	var j1_left: float = _left(j1_data)
	var j1_right: float = _right(j1_data)
	var m3_near: float = _left(m3)
	var m3_far: float = _vec(m3, "position").x + _vec(m3, "travel").x + _vec(m3, "size").x * 0.5
	var island_left: float = _left(island_data)
	var island_right: float = _right(island_data)
	var j2_left: float = _left(j2_data)
	var j2_right: float = _right(j2_data)
	var m4_left: float = _left(m4)
	var m4_right: float = _right(m4)
	var meta_left: float = _left(meta_data)

	_check_float("Datos: hueco CP2-J1", j1_left - cp2_right, 2.0)
	_check_float("Datos: hueco J1-M3", m3_near - j1_right, 2.0)
	_check_float("Datos: hueco M3-Isla", island_left - m3_far, 2.0)
	_check_float("Datos: hueco Isla-J2", j2_left - island_right, 2.0)
	_check_float("Datos: hueco J2-M4", m4_left - j2_right, 2.0)
	_check_float("Datos: hueco M4-META", meta_left - m4_right, 2.0)
	_check_float("Datos: META termina en X=42", meta_left + _vec(meta_data, "size").x, 42.0)

	var air_time: float = 2.0 * 7.5 / 22.0
	var max_distance: float = 6.0 * air_time
	var reach_05: float = 6.0 * (7.5 + sqrt(7.5 * 7.5 - 2.0 * 22.0 * 0.5)) / 22.0
	_check_float("Datos: tiempo de salto", air_time, 0.681818)
	_check_float("Datos: alcance en llano", max_distance, 4.090909)
	_check_float("Datos: alcance con +0,5 m", reach_05, 3.6416, 0.001)
	_check_float("Datos: peor salto / alcance", 2.0 / max_distance, 0.4889)
	_check("Datos: B4 cabe con +0,5 m", 2.0 <= reach_05, "%.3f" % reach_05)
	_check("Datos: M3 pausa cubre el salto", float(m3.get("pause_time", 0)) >= air_time)
	_check("Datos: M4 pausa cubre el salto", float(m4.get("pause_time", 0)) >= air_time)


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

	_check_int("Sección: plataformas", section.platform_table.size(), 5)
	_check_int("Sección: rampas", section.ramp_table.size(), 0)
	_check_int("Sección: móviles", section.moving_platform_table.size(), 2)
	_check_int("Sección: checkpoints", section.checkpoint_table.size(), 2)
	_check_int("Sección: rieles", section.rail_table.size(), 2)
	_check_int("Sección: metas", section.goal_table.size(), 1)
	_check_int("Sección: saltos", section.jump_table.size(), 6)
	_check("Sección: saltos válidos", section.validate_jumps())

	var entry := section.get_node_or_null("Entry") as Node3D
	var exit_marker := section.get_node_or_null("Exit") as Node3D
	_check("Sección: Entry", entry != null)
	_check("Sección: Exit", exit_marker != null)
	if entry != null:
		_check_vector("Sección: Entry posición", entry.position, Vector3(0, 0.1, 0))
	if exit_marker != null:
		_check_vector("Sección: Exit posición", exit_marker.position, Vector3(42, 0.6, 0))

	var kill_zone := section.get_node_or_null("KillZone") as KillZone
	_check("Sección: KillZone", kill_zone != null)
	if kill_zone != null:
		_check_vector("Sección: KillZone posición", kill_zone.position, Vector3(21, -6, 0))
		_check_vector("Sección: KillZone tamaño", kill_zone.size, Vector3(80, 2, 40))
		_check_int("Sección: KillZone capa", kill_zone.collision_layer, 4)
		_check_int("Sección: KillZone máscara", kill_zone.collision_mask, 2)

	var generated := section.get_node_or_null("Generated") as Node3D
	_check("Sección: Generated", generated != null)
	if generated != null:
		_check_generated(generated)

	section.queue_free()
	await get_tree().process_frame


func _check_generated(generated: Node3D) -> void:
	_check_static(generated, "PlataformaCP2", Vector3(2, -0.25, 0), Vector3(4, 0.5, 4), 0.0, true)
	_check_static(generated, "J1", Vector3(7.5, -0.25, 0), Vector3(3, 0.5, 3), 0.0, true)
	_check_static(generated, "Isla", Vector3(22.5, -0.25, 0), Vector3(5, 0.5, 5), 0.0, true)
	_check_static(generated, "J2", Vector3(29, 0.25, 0), Vector3(4, 0.5, 4), 0.5, true)
	_check_static(generated, "META", Vector3(40, 0.25, 0), Vector3(4, 0.5, 4), 0.5, true, true)

	_check_moving_node(generated, "M3", Vector3(12.5, -0.25, 0), Vector3(3, 0.5, 3),
		Vector3(4, 0, 0), 2.0, 1.0, false, 0.0)
	_check_moving_node(generated, "M4", Vector3(34.5, 0.25, 0), Vector3(3, 0.5, 4),
		Vector3(0, 0, 4), 1.5, 0.75, true, 0.5)

	_check_checkpoint_node(generated, "CP2", Vector3(2, 0, 0))
	_check_checkpoint_node(generated, "CP3", Vector3(22.5, 0, 0))

	_check_rail_node(generated, "RailM3", Vector3(14.5, -1.5, 0), 0.0, -0.5)
	_check_rail_node(generated, "RailM4", Vector3(34.5, -1.0, 0), PI / 2.0, 0.0)

	_check_goal_node(generated)


func _check_static(parent: Node3D, name: String, position: Vector3, size: Vector3,
		top_y: float, orange: bool, gold: bool = false) -> void:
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
	if gold:
		_check("%s borde dorado" % name, edge_path.ends_with("mat_goal.tres"), edge_path)
	elif orange:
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
		travel: Vector3, speed: float, pause: float, centered: bool, phase: float) -> void:
	var node := parent.get_node_or_null(name) as MovingPlatform
	_check("Generado: %s" % name, node != null)
	if node == null:
		return

	var base: Vector3 = node.get("_base_position") as Vector3
	_check_vector("%s base" % name, base, position)
	_check_vector("%s tamaño" % name, node.size, size)
	_check_vector("%s travel" % name, node.travel, travel)
	_check_float("%s velocidad" % name, node.speed, speed)
	_check_float("%s pausa" % name, node.pause_time, pause)
	_check_float("%s phase" % name, node.phase, phase)
	_check("%s centered" % name, node.centered == centered)
	_check("%s smooth=false" % name, not node.smooth)
	_check_float("%s superficie" % name, base.y + node.size.y * 0.5, 0.0 if not centered else 0.5)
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


func _check_checkpoint_node(parent: Node3D, name: String, position: Vector3) -> void:
	var cp := parent.get_node_or_null(name) as Level2Checkpoint
	_check("Generado: %s" % name, cp != null)
	if cp == null:
		return

	_check_vector("%s posición" % name, cp.position, position)
	_check_int("%s capa" % name, cp.collision_layer, 4)
	_check_int("%s máscara" % name, cp.collision_mask, 2)
	_check("%s one_shot" % name, cp.one_shot)
	_check("%s sonido" % name, cp.activation_sound != null)
	_check("%s luz" % name, cp.get_node_or_null("Light") != null)
	_check("%s partículas" % name, cp.get_node_or_null("Burst") != null)


func _check_rail_node(parent: Node3D, name: String, position: Vector3, yaw: float,
		expected_top: float) -> void:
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
		_check_vector("%s poste cercano escala" % name, near.scale, Vector3(1, 1, 1))
		_check("%s poste cercano malla" % name, near.get_node_or_null("Mesh") != null)
		_check_float("%s poste cercano alto" % name, rail.position.y + near.scale.y,
			expected_top)
	if far != null:
		_check_vector("%s poste lejano pos" % name, far.position, Vector3(2, 0, 0))
		_check_vector("%s poste lejano escala" % name, far.scale, Vector3(1, 1, 1))
		_check_float("%s poste lejano alto" % name, rail.position.y + far.scale.y,
			expected_top)


func _check_goal_node(parent: Node3D) -> void:
	var goal := parent.get_node_or_null("Meta") as Level2Goal
	_check("Generado: Meta", goal != null)
	if goal == null:
		return

	_check_vector("Meta posición", goal.position, Vector3(40, 0.5, 0))
	_check_int("Meta capa", goal.collision_layer, 4)
	_check_int("Meta máscara", goal.collision_mask, 2)
	_check("Meta nivel siguiente", goal.next_level.ends_with("level_3.tscn"), goal.next_level)
	_check("Meta mensaje", goal.message == "Nivel 3 próximamente", goal.message)
	_check("Meta sonido", goal.finish_sound != null)
	_check("Meta portal", goal.get_node_or_null("Portal") != null)
	_check("Meta luz", goal.get_node_or_null("Light") != null)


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
		_check("Test: Player sobre CP2 al inicio",
			player.position.y >= -0.1 and player.position.y <= 0.2, str(player.position))
		_check_float("Test: Player mira al este", player.rotation.y, -PI / 2.0, 0.01)

	_check("Test: nivel registrado", GameManager.current_level_path == TEST_PATH)
	_check("Test: checkpoint inicial", GameManager.has_checkpoint)
	_check("Test: sección", scene.get_node_or_null("ParkourB") is Level2Section)

	var kill_zone := scene.get_node_or_null("ParkourB/KillZone") as KillZone
	_check("Test: KillZone", kill_zone != null)
	if kill_zone != null:
		_check_vector("Test: KillZone posición", kill_zone.position, Vector3(21, -6, 0))
		_check_vector("Test: KillZone tamaño", kill_zone.size, Vector3(80, 2, 40))

	for i: int in 20:
		await get_tree().physics_frame

	if player != null:
		_check("Test: Player sigue sobre CP2", player.global_position.y > -0.2,
			str(player.global_position))
		_check("Test: Player no cae al vacío", player.global_position.y < 0.6,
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
		size: Vector3, travel: Vector3, speed: float, pause: float, centered: bool,
		phase: float) -> void:
	var entry := _entry(table, name)
	_check("Datos: %s existe" % name, not entry.is_empty())
	if entry.is_empty():
		return
	_check_vector("Datos: %s posición" % name, _vec(entry, "position"), position)
	_check_vector("Datos: %s tamaño" % name, _vec(entry, "size"), size)
	_check_vector("Datos: %s travel" % name, _vec(entry, "travel"), travel)
	_check_float("Datos: %s velocidad" % name, float(entry.get("speed", 0)), speed)
	_check_float("Datos: %s pausa" % name, float(entry.get("pause_time", 0)), pause)
	_check_float("Datos: %s phase" % name, float(entry.get("phase", 0)), phase)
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
