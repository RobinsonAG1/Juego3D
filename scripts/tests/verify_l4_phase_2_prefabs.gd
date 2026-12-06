extends Node3D
## Nivel 4 — Fase 2: verificación de prefabs, materiales y audio.
##
## Comprueba el trampolín (JumpPad) y Player.launch() con un Player real sobre
## un tramo igual al del diseño (P1 + T1 + hueco de 1 m + pilar de +3 m), y el
## elevador (MovingPlatform vertical). Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_2.tscn --quit-after 20000

const JUMP_PAD: String = "res://prefabs/world/jump_pad.tscn"
const MOVING: String = "res://prefabs/world/moving_platform.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"

const MATERIALS: Array[String] = [
	"res://assets/materials/mat_hedge.tres",
	"res://assets/materials/mat_hedge_low.tres",
	"res://assets/materials/mat_stone_white.tres",
	"res://assets/materials/mat_edge_lime.tres",
]
const SOUNDS: Dictionary = {
	"res://assets/audio/jump_pad.wav": 0.4,
	"res://assets/audio/elevator_loop.wav": 1.0,
}

## Tramo de prueba (coordenadas del Parkour A del diseño).
const P1_CENTER: Vector3 = Vector3(7.5, -0.25, 0.0)
const P1_SIZE: Vector3 = Vector3(4.0, 0.5, 4.0)
const PAD_POSITION: Vector3 = Vector3(8.5, 0.0, 0.0)
const P2_CENTER: Vector3 = Vector3(13.5, 0.5, 0.0)
const P2_SIZE: Vector3 = Vector3(6.0, 5.0, 4.0)
const P2_TOP: float = 3.0
const P2_MIN_X: float = 10.5
const P2_MAX_X: float = 16.5
const APEX: float = 13.0 * 13.0 / (2.0 * 22.0)

var _failures: int = 0
var _checks: int = 0
var _player: Player
var _pad: JumpPad


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_resources()
	_build_course()
	_player = (load(PLAYER) as PackedScene).instantiate() as Player
	_player.position = Vector3(0.0, 50.0, 0.0)
	add_child(_player)
	_player.set_physics_process(false)

	_test_jump_pad_static()
	await _test_launch_method()
	await _test_running_launch()
	await _test_walking_launch()
	await _test_launch_sweep()
	await _test_standing_relaunch()
	await _test_jump_spam()
	await _test_no_launch_beside_pad()
	await _test_elevator(Vector3(0.0, 1.5, 0.0), 6.0)
	await _test_elevator(Vector3(0.0, 2.0, 0.0), 7.0)

	_release_all()
	# En headless el audio no avanza: una reproducción que sigue activa al
	# salir deja el AudioStreamWAV en uso. Se detiene antes de terminar.
	(_pad.get_node("Sound") as AudioStreamPlayer3D).stop()
	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 4 FASE 2: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Recursos
# ---------------------------------------------------------------------------

func _test_resources() -> void:
	for path: String in MATERIALS:
		_check("Material carga: %s" % path.get_file(), load(path) is StandardMaterial3D)

	var hedge := load(MATERIALS[0]) as StandardMaterial3D
	var hedge_low := load(MATERIALS[1]) as StandardMaterial3D
	var stone := load(MATERIALS[2]) as StandardMaterial3D
	var lime := load(MATERIALS[3]) as StandardMaterial3D
	_check("Seto: verde dominante",
		hedge.albedo_color.g > hedge.albedo_color.r and hedge.albedo_color.g > hedge.albedo_color.b)
	_check("Seto bajo más claro que el seto alto",
		hedge_low.albedo_color.get_luminance() > hedge.albedo_color.get_luminance() + 0.1)
	_check("Piedra blanca clara", stone.albedo_color.get_luminance() > 0.8)
	_check("Borde lima emisivo", lime.emission_enabled and lime.emission_energy_multiplier >= 1.5)
	_check("Borde lima: verde > azul + 0,5 y rojo < verde",
		lime.albedo_color.g > lime.albedo_color.b + 0.5 and lime.albedo_color.r < lime.albedo_color.g)
	var violet := load("res://assets/materials/mat_edge_violet.tres") as StandardMaterial3D
	_check("Lima y violeta se distinguen", lime.albedo_color.g - violet.albedo_color.g > 0.4)

	for path: String in SOUNDS:
		var stream := load(path) as AudioStreamWAV
		_check("Audio carga: %s" % path.get_file(), stream != null)
		if stream != null:
			_check_float("Duración %s" % path.get_file(), stream.get_length(), SOUNDS[path], 0.02)
	var loop := load("res://assets/audio/elevator_loop.wav") as AudioStreamWAV
	var boing := load("res://assets/audio/jump_pad.wav") as AudioStreamWAV
	_check("El zumbido del elevador está en bucle", loop.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	_check("El sonido del trampolín no está en bucle", boing.loop_mode == AudioStreamWAV.LOOP_DISABLED)


func _build_course() -> void:
	_box("SafetyFloor", Vector3(0.0, -10.25, 0.0), Vector3(200.0, 0.5, 200.0))
	_box("P1", P1_CENTER, P1_SIZE)
	_box("P2", P2_CENTER, P2_SIZE)
	_pad = (load(JUMP_PAD) as PackedScene).instantiate() as JumpPad
	_pad.position = PAD_POSITION
	add_child(_pad)


func _box(node_name: String, center: Vector3, box_size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


# ---------------------------------------------------------------------------
# Trampolín: estático
# ---------------------------------------------------------------------------

func _test_jump_pad_static() -> void:
	_check_float("Trampolín: lanza a 13 m/s", _pad.launch_velocity, 13.0)
	_check_float("Trampolín: vértice teórico 3,84 m", APEX, 3.84, 0.01)
	_check("Trampolín: huella 2 × 0,1 × 2", _pad.size == Vector3(2.0, 0.1, 2.0))
	_check("Trampolín: área en la capa 4 con máscara 2",
		_pad.collision_layer == 4 and _pad.collision_mask == 2 and _pad.monitoring)
	_check("Trampolín: en el grupo jump_pads", _pad.is_in_group(JumpPad.GROUP_NAME))
	var shape := _pad.get_node("Shape") as CollisionShape3D
	var box := shape.shape as BoxShape3D
	_check("Trampolín: sensor 2 × 0,5 × 2 sobre la cara superior",
		box.size.is_equal_approx(Vector3(2.0, 0.5, 2.0)) and is_equal_approx(shape.position.y, 0.25))
	var plate := _pad.get_node("Visual/Plate") as MeshInstance3D
	_check_float("Trampolín: la placa asoma 2 cm",
		plate.position.y + (plate.mesh as BoxMesh).size.y * 0.5, 0.02)
	var edge := _pad.get_node_or_null("Visual/Edge") as MeshInstance3D
	_check("Trampolín: borde lima generado",
		edge != null and edge.visible and edge.material_override.resource_path.ends_with("mat_edge_lime.tres"))
	_check("Trampolín: superficie de seto bajo",
		plate.material_override.resource_path.ends_with("mat_hedge_low.tres"))
	_check("Trampolín: sonido asignado", (_pad.get_node("Sound") as AudioStreamPlayer3D).stream != null)
	var solid: Array[Node] = _pad.find_children("*", "CollisionObject3D", true, false)
	_check("Trampolín: sin colisión sólida propia", solid.is_empty())

	_pad.size = Vector3(3.0, 0.1, 2.5)
	box = shape.shape as BoxShape3D
	_check("Trampolín: cambiar size reconstruye el sensor",
		box.size.is_equal_approx(Vector3(3.0, 0.5, 2.5)))
	_pad.size = Vector3(2.0, 0.1, 2.0)


# ---------------------------------------------------------------------------
# Player.launch()
# ---------------------------------------------------------------------------

func _test_launch_method() -> void:
	await _place(Vector3(6.0, 0.1, 0.0))
	_check("launch(): el jugador está de pie en P1", _player.is_on_floor())
	_check("launch(): sin bloqueo antes de lanzar", not _player.is_launch_locked())
	_player.launch(10.0)
	_check_float("launch(): fija la velocidad vertical", _player.velocity.y, 10.0)
	_check("launch(): activa el bloqueo de salto", _player.is_launch_locked())
	await _wait_seconds(0.2)
	_check("launch(): el bloqueo dura menos de 0,2 s", not _player.is_launch_locked())
	_check("launch(): el jugador está en el aire", not _player.is_on_floor())
	await _wait_seconds(1.5)
	_check("launch(): vuelve a aterrizar", _player.is_on_floor())


# ---------------------------------------------------------------------------
# Trampolín con un Player real
# ---------------------------------------------------------------------------

func _test_running_launch() -> void:
	var result: Dictionary = await _cross_pad(Vector3(5.8, 0.1, 0.0), true)
	_check("Corriendo: el trampolín lanza una vez", result.launches == 1, str(result.launches))
	_check("Corriendo: se lanza en el borde cercano (X ≤ 7,6)", float(result.launch_x) <= 7.6,
		"%.2f" % float(result.launch_x))
	_check_float("Corriendo: vértice a 3,84 m", float(result.apex), APEX, 0.12)
	_check("Corriendo: aterriza sobre P2 (Y = 3)", bool(result.on_p2), str(result.landing))
	_check("Corriendo: aterriza dentro de los 6 m de fondo (a %.2f m del borde)" % (float(result.landing.x) - P2_MIN_X),
		float(result.landing.x) >= P2_MIN_X and float(result.landing.x) <= P2_MAX_X, str(result.landing))


func _test_walking_launch() -> void:
	var result: Dictionary = await _cross_pad(Vector3(5.8, 0.1, 0.0), false)
	_check("Andando: el trampolín lanza una vez", result.launches == 1, str(result.launches))
	_check("Andando: aterriza sobre P2 (Y = 3)", bool(result.on_p2), str(result.landing))
	_check("Andando: supera la cara de P2 con margen ≥ 0,4 m (%.2f m)" % (float(result.landing.x) - P2_MIN_X),
		float(result.landing.x) >= P2_MIN_X + 0.4, str(result.landing))


## Barrido de puntos de lanzamiento sobre todo el trampolín, corriendo y
## andando, con la entrada mantenida. Desde los puntos más cercanos a P2 la
## cápsula roza la cara del pilar al subir (a 1 m aún no ha llegado a Y = 3),
## resbala hacia arriba y el control en el aire la mete sobre P2.
func _test_launch_sweep() -> void:
	# El trampolín se desactiva antes de colocar al jugador: si no, lo lanzaría
	# durante la colocación y launch_body() lo relanzaría ya en el aire.
	_pad.set_physics_process(false)
	var deepest: float = 0.0
	for running: bool in [true, false]:
		var speed: float = _player.run_speed if running else _player.walk_speed
		var mode: String = "corriendo" if running else "andando"
		for x0: float in [7.6, 8.0, 8.5, 9.0, 9.4]:
			await _place(Vector3(x0, 0.1, 0.0))
			_press_world(Vector3.RIGHT)
			if running:
				Input.action_press("run")
			_player.velocity = Vector3(speed, 0.0, 0.0)
			await get_tree().physics_frame
			var launch_x: float = _player.global_position.x
			_pad.launch_body(_player)
			var landing: Vector3 = await _wait_landing(3.0)
			_release_all()
			var depth: float = landing.x - P2_MIN_X
			deepest = maxf(deepest, depth)
			_check("Barrido %s desde X = %.2f: aterriza sobre P2 a %.2f m del borde" % [mode, launch_x, depth],
				absf(landing.y - P2_TOP) < 0.1 and landing.x >= P2_MIN_X and landing.x <= P2_MAX_X,
				str(landing))
			await _wait_seconds(0.2)
	_check("Barrido: el aterrizaje más profundo (%.2f m) deja margen en los 6 m de P2" % deepest,
		deepest <= P2_SIZE.x - 1.0)
	_pad.set_physics_process(true)


func _test_standing_relaunch() -> void:
	var before: int = _pad.get_launch_count()
	await _place(PAD_POSITION + Vector3(0.0, 0.1, 0.0))
	var min_y: float = INF
	for i: int in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		min_y = minf(min_y, _player.global_position.y)
	var launches: int = _pad.get_launch_count() - before
	_check("Parado: se relanza una y otra vez (%d veces en 3 s)" % launches, launches >= 2, str(launches))
	_check("Parado: vuelve a caer sobre el trampolín",
		Vector2(_player.global_position.x - PAD_POSITION.x, _player.global_position.z).length() < 0.2
		and min_y > -0.1, str(_player.global_position))
	_player.set_physics_process(false)
	await get_tree().physics_frame


## Un salto pulsado justo después del lanzamiento no recorta la altura.
func _test_jump_spam() -> void:
	await _place(Vector3(6.0, 0.1, 0.0))
	var launched: Array[bool] = [false]
	var on_launch := func(_body: Node3D) -> void: launched[0] = true
	_pad.launched.connect(on_launch)
	await _place(PAD_POSITION + Vector3(0.0, 0.1, 0.0))
	var apex: float = _player.global_position.y
	var pressed_frames: int = 0
	for frame: int in int(2.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if launched[0] and pressed_frames < 20:
			if pressed_frames % 2 == 0:
				Input.action_press("jump")
			else:
				Input.action_release("jump")
			pressed_frames += 1
		apex = maxf(apex, _player.global_position.y)
		if launched[0] and pressed_frames >= 20 and _player.velocity.y < 0.0:
			break
	_pad.launched.disconnect(on_launch)
	_release_all()
	_check("Salto pulsado tras el lanzamiento: vértice %.2f m (sin recorte)" % apex,
		absf(apex - APEX) < 0.12, "%.2f" % apex)
	_player.set_physics_process(false)
	await get_tree().physics_frame


func _test_no_launch_beside_pad() -> void:
	var before: int = _pad.get_launch_count()
	await _place(Vector3(PAD_POSITION.x - 1.25, 0.1, 0.0))
	await _wait_seconds(0.5)
	var overlapping: bool = _pad.get_overlapping_bodies().has(_player)
	_check("Al lado: la cápsula toca el sensor pero los pies están fuera", overlapping and not _pad.is_over_pad(_player))
	_check("Al lado: no lanza", _pad.get_launch_count() == before and _player.is_on_floor())


# ---------------------------------------------------------------------------
# Elevador (MovingPlatform vertical)
# ---------------------------------------------------------------------------

func _test_elevator(travel: Vector3, expected_cycle: float) -> void:
	var elevator := (load(MOVING) as PackedScene).instantiate() as MovingPlatform
	elevator.name = "Elevator"
	elevator.size = Vector3(3.0, 0.5, 3.0)
	elevator.travel = travel
	elevator.speed = 1.0
	elevator.pause_time = 1.5
	elevator.phase = 0.0
	elevator.centered = false
	elevator.smooth = false
	elevator.position = Vector3(30.0, 2.75, 0.0)
	add_child(elevator)
	var label: String = "Elevador +%.1f m" % travel.y
	_check_float("%s: ciclo" % label, elevator.get_cycle_duration(), expected_cycle)
	_check("%s: borde violeta" % label,
		(elevator.edge_material as Resource).resource_path.ends_with("mat_edge_violet.tres"))

	await _place(Vector3(30.0, 3.1, 0.0))
	var started: int = Engine.get_physics_frames()
	var bottom_ok: bool = true
	var top_y: float = -INF
	var lost_floor: int = 0
	var top_ok: bool = false
	for frame: int in int((expected_cycle * 0.5 + 0.6) * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var t: float = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
		var feet: float = _player.global_position.y
		top_y = maxf(top_y, feet)
		if t < 1.3 and absf(feet - 3.0) > 0.05:
			bottom_ok = false
		if t > 0.5 and not _player.is_on_floor():
			lost_floor += 1
		var top_pause_start: float = 1.5 + travel.y / 1.0
		if t > top_pause_start + 0.2 and t < top_pause_start + 1.3:
			top_ok = absf(feet - (3.0 + travel.y)) < 0.06
	_check("%s: espera abajo en la pausa inicial" % label, bottom_ok)
	_check("%s: sube al jugador hasta Y = %.1f" % [label, 3.0 + travel.y],
		absf(top_y - (3.0 + travel.y)) < 0.08, "%.2f" % top_y)
	_check("%s: el jugador sigue arriba durante la pausa" % label, top_ok)
	_check("%s: el jugador no pierde el suelo al subir" % label, lost_floor <= 2, str(lost_floor))
	_check("%s: el jugador no se desplaza en horizontal" % label,
		Vector2(_player.global_position.x - 30.0, _player.global_position.z).length() < 0.05,
		str(_player.global_position))

	_player.set_physics_process(false)
	elevator.queue_free()
	await get_tree().physics_frame


# ---------------------------------------------------------------------------
# Bot y utilidades
# ---------------------------------------------------------------------------

## Corre o anda hacia +X sobre P1 y cruza el trampolín. Devuelve los datos del
## lanzamiento y del aterrizaje.
func _cross_pad(start: Vector3, running: bool) -> Dictionary:
	await _place(start)
	var before: int = _pad.get_launch_count()
	var launch_x: Array[float] = [INF]
	var on_launch := func(body: Node3D) -> void:
		if launch_x[0] == INF:
			launch_x[0] = body.global_position.x
	_pad.launched.connect(on_launch)
	_press_world(Vector3.RIGHT)
	if running:
		Input.action_press("run")
	var apex: float = -INF
	var landing: Vector3 = Vector3.INF
	for frame: int in int(4.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		apex = maxf(apex, _player.global_position.y)
		if launch_x[0] != INF and _player.is_on_floor() and _player.global_position.y > 1.0:
			landing = _player.global_position
			break
		if _player.global_position.y < -1.0:
			landing = _player.global_position
			break
	_release_all()
	_pad.launched.disconnect(on_launch)
	await _wait_seconds(0.3)
	return {
		"launches": _pad.get_launch_count() - before,
		"launch_x": launch_x[0],
		"apex": apex,
		"landing": landing,
		"on_p2": landing != Vector3.INF and absf(landing.y - P2_TOP) < 0.1 and _player.is_on_floor(),
	}


func _wait_landing(max_seconds: float) -> Vector3:
	var left_floor: bool = false
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if not _player.is_on_floor():
			left_floor = true
		elif left_floor:
			return _player.global_position
	return _player.global_position


func _press_world(world_dir: Vector3) -> void:
	var basis: Basis = _player.camera_pivot.global_transform.basis
	var options: Dictionary = {
		"move_forward": -basis.z,
		"move_back": basis.z,
		"move_right": basis.x,
		"move_left": -basis.x,
	}
	var best_action: String = ""
	var best_dot: float = -INF
	for action: String in options:
		var dir: Vector3 = options[action]
		dir.y = 0.0
		var dot: float = dir.normalized().dot(world_dir)
		if dot > best_dot:
			best_dot = dot
			best_action = action
	Input.action_press(best_action)


func _place(position: Vector3) -> void:
	_release_all()
	_player.set_physics_process(false)
	await get_tree().physics_frame
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(true)
	for i: int in 10:
		await get_tree().physics_frame


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


func _wait_seconds(seconds: float) -> void:
	for i: int in int(ceil(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s%s" % [
		label,
		"OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail,
	])


func _check_float(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	_check("%s (%.4f, esperado %.4f)" % [label, actual, expected],
		absf(actual - expected) <= tolerance)
