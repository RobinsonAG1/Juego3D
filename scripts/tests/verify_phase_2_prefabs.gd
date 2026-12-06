extends Node3D

const PLATFORM_L2: String = "res://prefabs/world/platform_l2.tscn"
const PLATFORM_L1: String = "res://prefabs/world/platform.tscn"
const MOVING_PLATFORM: String = "res://prefabs/world/moving_platform.tscn"
const TORCH: String = "res://prefabs/world/torch.tscn"
const RAIL: String = "res://prefabs/world/rail.tscn"
const RAIL_POST: String = "res://prefabs/world/rail_post.tscn"
const CHECKPOINT: String = "res://prefabs/world/checkpoint_l2.tscn"
const GOAL: String = "res://prefabs/world/level_goal_l2.tscn"

var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	await _test_platform(PLATFORM_L2, true)
	await _test_platform(PLATFORM_L1, false)
	_test_moving_math()
	await _test_moving_runtime()
	_test_torch_and_rails()
	await _test_checkpoint()
	await _test_goal()

	print("RESULTADO FASE 2: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _test_platform(path: String, expect_edge: bool) -> void:
	var scene: PackedScene = load(path) as PackedScene
	var platform: LevelPlatform = scene.instantiate() as LevelPlatform
	add_child(platform)
	await get_tree().process_frame

	_check("Plataforma carga", platform != null, Vector3.ZERO)
	var collision: CollisionShape3D = platform.get_node_or_null("Collision") as CollisionShape3D
	var shape: BoxShape3D = collision.shape as BoxShape3D if collision != null else null
	_check(
		"Colisión de plataforma",
		shape != null and shape.size.is_equal_approx(Vector3(3.0, 0.5, 3.0)),
		shape.size if shape != null else Vector3.ZERO
	)
	_check_int("Capa de plataforma", platform.collision_layer, 1)

	var edge: MeshInstance3D = platform.get_node_or_null("Edge") as MeshInstance3D
	if expect_edge:
		_check("Borde existe", edge != null, Vector3.ZERO)
		_check("Borde visible", edge != null and edge.visible, Vector3.ZERO)
		_check(
			"Borde naranja",
			edge != null and _material_path(edge.material_override).ends_with("mat_edge_orange.tres"),
			Vector3.ZERO
		)
	else:
		_check("Level 1 sin borde generado", edge == null, Vector3.ZERO)

	platform.queue_free()
	await get_tree().process_frame


func _test_moving_math() -> void:
	var scene: PackedScene = load(MOVING_PLATFORM) as PackedScene
	var platform: MovingPlatform = scene.instantiate() as MovingPlatform
	add_child(platform)

	var leg: float = platform.get_travel_duration()
	var cycle: float = platform.get_cycle_duration()
	_check_float("Móvil: tramo", leg, 4.0 / 1.5, 0.001)
	_check_float("Móvil: ciclo", cycle, 2.0 * (4.0 / 1.5 + 1.0), 0.001)

	_check_vector("Móvil: inicio", platform.get_offset_at_time(0.0), Vector3.ZERO)
	_check_vector("Móvil: pausa inicial", platform.get_offset_at_time(0.9), Vector3.ZERO)
	_check_vector("Móvil: mitad ida", platform.get_offset_at_time(1.0 + leg * 0.5), Vector3(2, 0, 0))
	_check_vector("Móvil: fin ida", platform.get_offset_at_time(1.0 + leg), Vector3(4, 0, 0))
	_check_vector("Móvil: pausa final", platform.get_offset_at_time(1.0 + leg + 0.5), Vector3(4, 0, 0))
	_check_vector(
		"Móvil: mitad vuelta",
		platform.get_offset_at_time(1.0 + leg + 1.0 + leg * 0.5),
		Vector3(2, 0, 0)
	)
	_check_vector("Móvil: phase 0.5", platform.get_offset_at_time(cycle * 0.5), Vector3(4, 0, 0))

	platform.centered = true
	platform.pause_time = 0.0
	var centered_leg: float = platform.get_travel_duration()
	_check_vector("Móvil: centrado inicio", platform.get_offset_at_time(0.0), Vector3(-2, 0, 0))
	_check_vector("Móvil: centrado fin", platform.get_offset_at_time(centered_leg), Vector3(2, 0, 0))
	_check_vector(
		"Móvil: centrado medio",
		platform.get_offset_at_time(centered_leg * 1.5),
		Vector3.ZERO
	)

	platform.centered = false
	platform.pause_time = 1.0
	platform.smooth = true
	_check_vector(
		"Móvil: smooth 25 %",
		platform.get_offset_at_time(1.0 + leg * 0.25),
		Vector3(4.0 * 0.15625, 0, 0)
	)
	platform.smooth = false
	_check_vector(
		"Móvil: lineal 25 %",
		platform.get_offset_at_time(1.0 + leg * 0.25),
		Vector3(1, 0, 0)
	)

	var edge: MeshInstance3D = platform.get_node_or_null("Edge") as MeshInstance3D
	_check(
		"Borde violeta",
		edge != null and _material_path(edge.material_override).ends_with("mat_edge_violet.tres"),
		Vector3.ZERO
	)

	platform.queue_free()


func _test_moving_runtime() -> void:
	var scene: PackedScene = load(MOVING_PLATFORM) as PackedScene
	var platform: MovingPlatform = scene.instantiate() as MovingPlatform
	platform.position = Vector3(10.0, -0.25, 0.0)
	add_child(platform)
	await get_tree().process_frame

	var start_x: float = platform.position.x
	await get_tree().create_timer(0.3).timeout
	_check_float("Móvil: quieto durante pausa", platform.position.x, start_x, 0.05)

	await get_tree().create_timer(1.4).timeout
	_check(
		"Móvil: avanza tras la pausa",
		platform.position.x > start_x + 0.2,
		platform.position
	)

	platform.queue_free()
	await get_tree().process_frame


func _test_torch_and_rails() -> void:
	var torch: LevelTorch = (load(TORCH) as PackedScene).instantiate() as LevelTorch
	add_child(torch)
	var light: OmniLight3D = torch.get_node_or_null("Light") as OmniLight3D
	_check("Antorcha con luz", light != null, Vector3.ZERO)
	_check("Antorcha encendida", light != null and light.light_energy > 0.0, Vector3.ZERO)
	torch.queue_free()

	var rail: Node3D = (load(RAIL) as PackedScene).instantiate() as Node3D
	add_child(rail)
	var rail_mesh: MeshInstance3D = rail.get_node_or_null("Mesh") as MeshInstance3D
	_check("Carril con malla", rail_mesh != null, Vector3.ZERO)
	_check(
		"Carril violeta",
		rail_mesh != null and _material_path(rail_mesh.material_override).ends_with("mat_edge_violet.tres"),
		Vector3.ZERO
	)
	rail.queue_free()

	var post: Node3D = (load(RAIL_POST) as PackedScene).instantiate() as Node3D
	add_child(post)
	var post_mesh: MeshInstance3D = post.get_node_or_null("Mesh") as MeshInstance3D
	_check("Poste con malla", post_mesh != null, Vector3.ZERO)
	_check(
		"Poste de 1 m",
		post_mesh != null
			and post_mesh.mesh is BoxMesh
			and (post_mesh.mesh as BoxMesh).size.is_equal_approx(Vector3(0.08, 1.0, 0.08)),
		Vector3.ZERO
	)
	post.queue_free()


func _test_checkpoint() -> void:
	var checkpoint: Level2Checkpoint = (load(CHECKPOINT) as PackedScene).instantiate() as Level2Checkpoint
	add_child(checkpoint)
	await get_tree().process_frame

	_check("CP: sonido asignado", checkpoint.activation_sound != null, Vector3.ZERO)
	_check("CP: material inactivo", checkpoint.inactive_material != null, Vector3.ZERO)
	_check("CP: material activo", checkpoint.active_material != null, Vector3.ZERO)
	var burst: GPUParticles3D = checkpoint.get_node_or_null("Burst") as GPUParticles3D
	var sound: AudioStreamPlayer3D = checkpoint.get_node_or_null("Sound") as AudioStreamPlayer3D
	_check("CP: partículas", burst != null, Vector3.ZERO)
	_check("CP: reproductor", sound != null and sound.stream != null, Vector3.ZERO)

	var body := Node3D.new()
	body.add_to_group("player")
	add_child(body)
	checkpoint._on_body_entered(body)
	_check("CP: partículas emitiendo", burst != null and burst.emitting, Vector3.ZERO)
	await get_tree().process_frame

	_check("CP: activado", checkpoint._fx_played, Vector3.ZERO)
	_check(
		"CP: material activo aplicado",
		(checkpoint.get_node("Mesh") as MeshInstance3D).material_override == checkpoint.active_material,
		Vector3.ZERO
	)
	_check("CP: checkpoint guardado", GameManager.has_checkpoint, Vector3.ZERO)

	body.queue_free()
	checkpoint.queue_free()
	await get_tree().process_frame


func _test_goal() -> void:
	var goal: Level2Goal = (load(GOAL) as PackedScene).instantiate() as Level2Goal
	add_child(goal)
	await get_tree().process_frame

	_check("Meta: nivel 3", goal.next_level == "res://levels/level_3.tscn", Vector3.ZERO)
	_check("Meta: mensaje", goal.message == "Nivel 3 próximamente", Vector3.ZERO)
	_check("Meta: sonido", goal.finish_sound != null, Vector3.ZERO)
	var sound: AudioStreamPlayer3D = goal.get_node_or_null("Sound") as AudioStreamPlayer3D
	_check("Meta: reproductor", sound != null and sound.stream != null, Vector3.ZERO)

	var body := Node3D.new()
	body.add_to_group("player")
	add_child(body)

	# El Nivel 3 ya existe: la meta lo carga (antes mostraba el mensaje).
	_check("Meta: el Nivel 3 existe", ResourceLoader.exists(goal.next_level), Vector3.ZERO)
	var loaded: Node = await _expect_scene_change(
		func() -> void: goal._on_body_entered(body), goal.next_level)
	_check("Meta: carga el Nivel 3", loaded != null, Vector3.ZERO)
	_check(
		"Meta: el GameManager registra el Nivel 3",
		GameManager.current_level_path == goal.next_level,
		Vector3.ZERO
	)
	await _discard_loaded_scene(loaded)

	body.queue_free()
	goal.queue_free()


func _material_path(material: Material) -> String:
	return material.resource_path if material != null else ""


func _check(label: String, condition: bool, position: Vector3) -> void:
	if not condition:
		_failures += 1
	print("%s: %s%s" % [
		label,
		"OK" if condition else "FALLO",
		"" if condition else " (pos=%s)" % position
	])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected, Vector3.ZERO)


func _check_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f, esperado %.3f)" % [label, actual, expected], absf(actual - expected) <= tolerance, Vector3.ZERO)


func _check_vector(label: String, actual: Vector3, expected: Vector3) -> void:
	_check("%s (%s)" % [label, actual], actual.distance_to(expected) <= 0.01, actual)


## Con el Nivel 3 creado, la meta cambia de escena. Para que la prueba
## sobreviva, se pone un nodo vacío como escena actual: change_scene_to_file
## libera ese nodo en lugar de la prueba. Devuelve la escena cargada (o null).
func _expect_scene_change(trigger: Callable, expected_path: String) -> Node:
	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder
	trigger.call()
	var loaded: Node = null
	for i: int in 240:
		await get_tree().process_frame
		var current: Node = get_tree().current_scene
		if current != null and current != placeholder and current.scene_file_path == expected_path:
			loaded = current
			break
	for i: int in 5:
		await get_tree().physics_frame
	return loaded


## Libera la escena cargada por la meta y devuelve el control a la prueba.
func _discard_loaded_scene(loaded: Node) -> void:
	if loaded != null and is_instance_valid(loaded):
		loaded.queue_free()
	var placeholder: Node = get_tree().root.get_node_or_null("PlaceholderScene")
	if placeholder != null:
		placeholder.queue_free()
	get_tree().current_scene = self
	await get_tree().process_frame
	await get_tree().process_frame
