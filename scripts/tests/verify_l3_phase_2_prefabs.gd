extends Node3D
## Nivel 3 — Fase 2: verificación de prefabs, materiales y audio.
##
## Comprueba la plataforma frágil (con un Player real cayendo sobre ella), la
## palanca y el rastrillo. Ejecutar en headless:
##   godot --headless --path . res://levels/_verify_l3_phase_2.tscn --quit-after 3600

const CRUMBLING: String = "res://prefabs/world/crumbling_platform.tscn"
const LEVER: String = "res://prefabs/world/lever.tscn"
const GATE: String = "res://prefabs/world/gate.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"

const MATERIALS: Array[String] = [
	"res://assets/materials/mat_edge_cyan.tres",
	"res://assets/materials/mat_quartz.tres",
	"res://assets/materials/mat_crystal.tres",
	"res://assets/materials/mat_rock_dark.tres",
	"res://assets/materials/mat_iron.tres",
	"res://assets/materials/mat_lever.tres",
	"res://assets/materials/mat_lever_active.tres",
	"res://assets/materials/mat_lever_beam.tres",
]
const SOUNDS: Dictionary = {
	"res://assets/audio/crumble.wav": 0.45,
	"res://assets/audio/lever.wav": 0.35,
	"res://assets/audio/gate_open.wav": 1.2,
}

var _failures: int = 0
var _checks: int = 0
var _player: Player


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_resources()
	_add_safety_floor()
	_player = (load(PLAYER) as PackedScene).instantiate() as Player
	_player.position = Vector3(0.0, 50.0, 0.0)
	add_child(_player)
	_player.set_physics_process(false)

	await _test_crumbling_static()
	await _test_crumbling_with_player()
	await _test_crumbling_reset_on_respawn()
	await _test_crumbling_waits_for_player()
	await _test_gate_static()
	await _test_lever_and_gate()

	print("RESULTADO NIVEL 3 FASE 2: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Recursos
# ---------------------------------------------------------------------------

func _test_resources() -> void:
	for path: String in MATERIALS:
		var material: StandardMaterial3D = load(path) as StandardMaterial3D
		_check("Material carga: %s" % path.get_file(), material != null)

	var cyan: StandardMaterial3D = load(MATERIALS[0]) as StandardMaterial3D
	_check("Borde cian emisivo", cyan != null and cyan.emission_enabled)
	_check(
		"Borde cian: azul > rojo",
		cyan != null and cyan.albedo_color.b > cyan.albedo_color.r + 0.3
	)
	var beam: StandardMaterial3D = load("res://assets/materials/mat_lever_beam.tres") as StandardMaterial3D
	_check(
		"Haz transparente y sin sombreado",
		beam != null
			and beam.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			and beam.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	)

	for path: String in SOUNDS:
		var stream: AudioStreamWAV = load(path) as AudioStreamWAV
		_check("Audio carga: %s" % path.get_file(), stream != null)
		if stream != null:
			_check_float("Duración %s" % path.get_file(), stream.get_length(), SOUNDS[path], 0.02)


func _add_safety_floor() -> void:
	var body := StaticBody3D.new()
	body.name = "SafetyFloor"
	body.position = Vector3(0.0, -10.25, 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200.0, 0.5, 200.0)
	shape.shape = box
	body.add_child(shape)
	add_child(body)


# ---------------------------------------------------------------------------
# Plataforma frágil
# ---------------------------------------------------------------------------

func _new_crumbling(at: Vector3) -> CrumblingPlatform:
	var platform: CrumblingPlatform = (load(CRUMBLING) as PackedScene).instantiate() as CrumblingPlatform
	platform.position = at
	add_child(platform)
	return platform


func _test_crumbling_static() -> void:
	var platform: CrumblingPlatform = _new_crumbling(Vector3(-40.0, -0.25, 0.0))
	await get_tree().process_frame

	_check("Frágil carga", platform != null)
	_check_int("Frágil: capa mundo", platform.collision_layer, 1)
	_check("Frágil: en grupo", platform.is_in_group(CrumblingPlatform.GROUP_NAME))
	_check_float("Frágil: retardo", platform.collapse_delay, 0.7, 0.001)
	_check_float("Frágil: reaparición", platform.respawn_time, 3.0, 0.001)
	_check_float("Frágil: caída", platform.fall_time, 0.3, 0.001)
	_check("Frágil: reinicia al reaparecer", platform.reset_on_respawn)
	_check("Frágil: sonido", platform.crumble_sound != null)

	var collision: CollisionShape3D = platform.get_node("Collision") as CollisionShape3D
	var box: BoxShape3D = collision.shape as BoxShape3D
	_check_vector("Frágil: colisión 3×0,5×3", box.size, Vector3(3.0, 0.5, 3.0))
	_check("Frágil: colisión activa", not collision.disabled)

	var sensor: Area3D = platform.get_node("Sensor") as Area3D
	_check_int("Sensor: capa triggers", sensor.collision_layer, 4)
	_check_int("Sensor: máscara jugador", sensor.collision_mask, 2)
	var sensor_shape: CollisionShape3D = platform.get_node("Sensor/Shape") as CollisionShape3D
	_check_vector("Sensor: tamaño", (sensor_shape.shape as BoxShape3D).size, Vector3(3.0, 0.3, 3.0))
	_check_vector("Sensor: sobre la cara superior", sensor_shape.position, Vector3(0.0, 0.4, 0.0))

	var edge: MeshInstance3D = platform.get_node_or_null("Visual/Edge") as MeshInstance3D
	_check("Frágil: borde visible", edge != null and edge.visible)
	_check(
		"Frágil: borde cian",
		edge != null and _material_path(edge.material_override).ends_with("mat_edge_cyan.tres")
	)
	var mesh: MeshInstance3D = platform.get_node("Visual/Mesh") as MeshInstance3D
	_check(
		"Frágil: superficie de cuarzo",
		_material_path(mesh.material_override).ends_with("mat_quartz.tres")
	)

	# Cambiar el tamaño reconstruye malla, colisión y sensor.
	platform.size = Vector3(4.0, 0.5, 4.0)
	_check_vector("Frágil: redimensiona colisión", (collision.shape as BoxShape3D).size, Vector3(4.0, 0.5, 4.0))
	_check_vector("Frágil: redimensiona sensor", (sensor_shape.shape as BoxShape3D).size, Vector3(4.0, 0.3, 4.0))

	platform.queue_free()
	await get_tree().process_frame


func _test_crumbling_with_player() -> void:
	var platform: CrumblingPlatform = _new_crumbling(Vector3(0.0, -0.25, 0.0))
	var times: Dictionary = {"started": -1.0, "collapsed": -1.0, "restored": -1.0}
	platform.crumble_started.connect(func() -> void: times.started = _now())
	platform.collapsed.connect(func() -> void: times.collapsed = _now())
	platform.restored.connect(func() -> void: times.restored = _now())
	await get_tree().physics_frame

	_player.global_position = Vector3(0.0, 1.0, 0.0)
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(true)

	# Cae 1 m sobre la plataforma.
	var landed: bool = await _wait_until(func() -> bool: return _player.is_on_floor(), 1.5)
	_check("Jugador aterriza sobre la frágil", landed)
	_check_float("Jugador a ras de la cara superior", _player.global_position.y, 0.0, 0.05)
	_check("Frágil: empieza a temblar al pisarla", platform.get_state() == CrumblingPlatform.State.SHAKING)

	await _wait_seconds(0.5)
	_check("Frágil: sigue sólida a los 0,5 s", platform.is_solid())
	_check("Jugador sigue de pie a los 0,5 s", _player.is_on_floor() and _player.global_position.y > -0.05)
	var visual: Node3D = platform.get_node("Visual") as Node3D
	_check("Frágil: tiembla (malla desplazada)", visual.position.length() > 0.001)

	var fell: bool = await _wait_until(func() -> bool: return times.collapsed >= 0.0, 1.0)
	_check("Frágil: se rompe", fell)
	_check_float("Frágil: retardo real", times.collapsed - times.started, 0.7, 0.05)
	await get_tree().physics_frame
	var collision: CollisionShape3D = platform.get_node("Collision") as CollisionShape3D
	_check("Frágil: colisión desactivada", collision.disabled)

	await _wait_seconds(0.5)
	_check("Jugador cae al romperse", _player.global_position.y < -0.8)
	_check("Malla hundida y oculta", not visual.visible and visual.position.y < -0.9)

	var back: bool = await _wait_until(func() -> bool: return times.restored >= 0.0, 4.0)
	_check("Frágil: reaparece", back)
	_check_float("Frágil: tiempo de reaparición", times.restored - times.collapsed, 3.0, 0.05)
	await get_tree().physics_frame
	_check("Frágil: colisión restaurada", not collision.disabled)
	_check("Frágil: vuelve a reposo", platform.get_state() == CrumblingPlatform.State.IDLE)
	_check("Malla visible al reaparecer", visual.visible)
	await _wait_seconds(0.4)
	_check_vector("Malla a escala completa", visual.scale, Vector3.ONE)

	_player.set_physics_process(false)
	platform.queue_free()
	await get_tree().process_frame


func _test_crumbling_reset_on_respawn() -> void:
	var platform: CrumblingPlatform = _new_crumbling(Vector3(20.0, -0.25, 0.0))
	await get_tree().physics_frame

	platform.trigger()
	await _wait_seconds(0.8)
	_check("Reinicio: rota antes del respawn", platform.get_state() == CrumblingPlatform.State.COLLAPSED)

	GameManager.respawn_finished.emit()
	_check("Reinicio: en reposo tras respawn_finished", platform.get_state() == CrumblingPlatform.State.IDLE)
	await get_tree().physics_frame
	var collision: CollisionShape3D = platform.get_node("Collision") as CollisionShape3D
	_check("Reinicio: colisión activa", not collision.disabled)
	var visual: Node3D = platform.get_node("Visual") as Node3D
	_check("Reinicio: malla visible y en su sitio", visual.visible and visual.position.is_zero_approx())

	# Un reset en reposo no hace nada y un trigger temblando no se duplica.
	platform.reset()
	_check("Reinicio: reset en reposo no cambia nada", platform.get_state() == CrumblingPlatform.State.IDLE)
	var starts: Array[int] = [0]
	platform.crumble_started.connect(func() -> void: starts[0] += 1)
	platform.trigger()
	platform.trigger()
	_check_int("Trigger doble cuenta una vez", starts[0], 1)

	platform.queue_free()
	await get_tree().process_frame


func _test_crumbling_waits_for_player() -> void:
	var platform: CrumblingPlatform = _new_crumbling(Vector3(-20.0, -0.25, 0.0))
	platform.respawn_time = 0.3
	await get_tree().physics_frame

	platform.trigger()
	await _wait_seconds(0.8)
	_check("Espera: rota", platform.get_state() == CrumblingPlatform.State.COLLAPSED)

	# Jugador congelado dentro del volumen del sensor.
	_player.set_physics_process(false)
	_player.global_position = Vector3(-20.0, 0.1, 0.0)
	await _wait_seconds(0.5)
	_check(
		"Espera: no reaparece dentro del jugador",
		platform.get_state() == CrumblingPlatform.State.COLLAPSED
	)

	_player.global_position = Vector3(0.0, 50.0, 0.0)
	var back: bool = await _wait_until(
		func() -> bool: return platform.get_state() == CrumblingPlatform.State.IDLE, 1.0
	)
	_check("Espera: reaparece al apartarse el jugador", back)

	platform.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Rastrillo y palanca
# ---------------------------------------------------------------------------

func _new_gate(at: Vector3, yaw_degrees: float) -> Gate:
	var gate: Gate = (load(GATE) as PackedScene).instantiate() as Gate
	gate.position = at
	gate.rotation_degrees.y = yaw_degrees
	add_child(gate)
	return gate


func _test_gate_static() -> void:
	var gate: Gate = _new_gate(Vector3(60.0, 0.0, 0.0), 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame

	_check_int("Rastrillo: capa mundo", gate.collision_layer, 1)
	_check("Rastrillo: cerrado al empezar", not gate.is_open() and not gate.is_passable())
	_check("Rastrillo: en grupo", gate.is_in_group(&"gates"))
	var shape: BoxShape3D = (gate.get_node("Collision") as CollisionShape3D).shape as BoxShape3D
	_check_vector("Rastrillo: colisión 3×2,5×0,3", shape.size, Vector3(3.0, 2.5, 0.3))
	var bars: Node3D = gate.get_node_or_null("Visual/Bars") as Node3D
	_check_int("Rastrillo: 7 barrotes + 2 travesaños", bars.get_child_count() if bars != null else 0, 9)
	_check("Rastrillo: sonido", gate.open_sound != null)
	var light: OmniLight3D = gate.get_node("Light") as OmniLight3D
	_check("Rastrillo: luz ámbar cerrado", light.light_color.is_equal_approx(gate.closed_color))

	_check("Sin rotar bloquea el paso en Z", _ray_hits(Vector3(60.0, 1.0, -3.0), Vector3(60.0, 1.0, 3.0), gate))
	_check("Sin rotar no bloquea el paso en X", not _ray_hits(Vector3(57.0, 1.0, 1.0), Vector3(63.0, 1.0, 1.0), gate))

	var rotated: Gate = _new_gate(Vector3(80.0, 0.0, 0.0), 90.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check("Con yaw 90° bloquea el paso en X", _ray_hits(Vector3(77.0, 1.0, 0.0), Vector3(83.0, 1.0, 0.0), rotated))

	# Apertura directa y cierre.
	gate.open()
	_check("Rastrillo: abierto al ordenarlo", gate.is_open())
	_check("Rastrillo: luz verde", light.light_color.is_equal_approx(gate.open_color))
	_check("Rastrillo: aún no se puede pasar", not gate.is_passable())
	await _wait_seconds(1.3)
	_check("Rastrillo: se puede pasar a los 1,3 s", gate.is_passable())
	await get_tree().physics_frame
	_check("Rastrillo abierto no bloquea", not _ray_hits(Vector3(60.0, 1.0, -3.0), Vector3(60.0, 1.0, 3.0), gate))
	var visual: Node3D = gate.get_node("Visual") as Node3D
	_check_float("Rastrillo hundido 2,6 m", visual.position.y, -2.6, 0.01)

	gate.close()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check("Rastrillo: close() lo vuelve a cerrar", not gate.is_open() and not gate.is_passable())
	_check("Rastrillo cerrado vuelve a bloquear", _ray_hits(Vector3(60.0, 1.0, -3.0), Vector3(60.0, 1.0, 3.0), gate))

	gate.queue_free()
	rotated.queue_free()
	await get_tree().process_frame


func _test_lever_and_gate() -> void:
	var gate_a: Gate = _new_gate(Vector3(100.0, 0.0, 6.0), 0.0)
	var gate_b: Gate = _new_gate(Vector3(110.0, 0.0, 6.0), 90.0)
	var lever: Lever = (load(LEVER) as PackedScene).instantiate() as Lever
	lever.position = Vector3(100.0, 0.0, 0.0)
	add_child(lever)
	lever.targets = [lever.get_path_to(gate_a)]
	lever.link_gate(gate_b)
	var count: Array[int] = [0]
	lever.activated.connect(func() -> void: count[0] += 1)
	await get_tree().physics_frame

	_check_int("Palanca: capa triggers", lever.collision_layer, 4)
	_check_int("Palanca: máscara jugador", lever.collision_mask, 2)
	_check("Palanca: en grupo", lever.is_in_group(&"levers"))
	_check("Palanca: sin activar", not lever.is_activated())
	_check_int("Palanca: dos rastrillos enlazados", lever.get_gates().size(), 2)
	var beam: MeshInstance3D = lever.get_node("Beam") as MeshInstance3D
	_check("Palanca: haz visible", beam.visible)
	var beam_mesh: CylinderMesh = beam.mesh as CylinderMesh
	_check_float(
		"Palanca: haz hasta 8 m (por encima de muros de 2,5 m)",
		beam.position.y + beam_mesh.height * 0.5,
		8.0,
		0.01
	)
	var pivot: Node3D = lever.get_node("Pivot") as Node3D
	_check_float("Palanca: maneta en reposo", pivot.rotation_degrees.z, -50.0, 0.1)
	var handle: MeshInstance3D = lever.get_node("Pivot/Handle") as MeshInstance3D
	_check("Palanca: maneta ámbar", handle.material_override == lever.idle_material)

	# El jugador real camina sobre la palanca.
	_player.global_position = Vector3(100.0, 0.5, 0.0)
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(true)
	var hit: bool = await _wait_until(func() -> bool: return lever.is_activated(), 1.0)
	_check("Palanca: se activa al tocarla", hit)
	_check("Palanca: haz oculto", not beam.visible)
	_check("Palanca: maneta verde", handle.material_override == lever.active_material)
	_check(
		"Palanca: luz verde",
		(lever.get_node("Light") as OmniLight3D).light_color.is_equal_approx(lever.active_color)
	)
	_check("Rastrillo por ruta: abierto", gate_a.is_open())
	_check("Rastrillo por código: abierto", gate_b.is_open())

	await _wait_seconds(0.3)
	_check_float("Palanca: maneta activada", pivot.rotation_degrees.z, 50.0, 0.5)

	lever.activate()
	lever._on_body_entered(_player)
	_check_int("Palanca: un solo uso", count[0], 1)

	await _wait_seconds(1.1)
	_check("Rastrillos pasables", gate_a.is_passable() and gate_b.is_passable())

	GameManager.respawn_finished.emit()
	await get_tree().physics_frame
	_check("Respawn no cierra los rastrillos", gate_a.is_passable() and gate_b.is_passable())
	_check("Respawn no reinicia la palanca", lever.is_activated() and not beam.visible)

	_player.set_physics_process(false)
	lever.queue_free()
	gate_a.queue_free()
	gate_b.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

## Tiempo de juego (pasos de física), no de reloj: así la prueba da lo mismo
## a velocidad real que con --fixed-fps, donde el juego va más rápido.
func _now() -> float:
	return float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func _wait_until(condition: Callable, timeout: float) -> bool:
	var deadline: float = _now() + timeout
	while _now() < deadline:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _ray_hits(from: Vector3, to: Vector3, target: Node) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return not result.is_empty() and result.collider == target


func _material_path(material: Material) -> String:
	return material.resource_path if material != null else ""


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % [label, "OK" if condition else "FALLO"])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f, esperado %.3f)" % [label, actual, expected], absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3) -> void:
	_check("%s (%s)" % [label, actual], actual.distance_to(expected) <= 0.01)
