extends Node3D
## Explorador — Fase 2: verificación de las animaciones por código.
##
## Llama a update_visual() paso a paso, como hará el jugador, y mide la pose:
## reposo (respiración y giro de cabeza), carrera (zancada proporcional a la
## velocidad, inclinación, rebote de la mochila), salto, caída y aterrizaje.
## También prueba las teclas 1 a 5 de la escena de prueba.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_2.tscn --quit-after 6000

const TEST_SCENE: String = "res://levels/tests/character_test.tscn"
const PLAYER: String = "res://prefabs/player/player.tscn"
const STEP: float = 1.0 / 60.0

var _failures: int = 0
var _checks: int = 0
var _model: ExplorerModel


func _ready() -> void:
	await get_tree().process_frame
	_model = ExplorerModel.new()
	add_child(_model)
	await get_tree().process_frame

	_test_api()
	_test_idle()
	_test_run()
	_test_jump_and_fall()
	_test_land()
	_test_recovery()
	_test_robustness()
	await _test_scene_keys()
	_test_player_untouched()

	print("RESULTADO EXPLORADOR FASE 2: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _test_api() -> void:
	_check("Tiene update_visual(delta, horizontal, vertical, on_floor)",
		_model.has_method("update_visual"))
	for method: Dictionary in _model.get_method_list():
		if method["name"] == "update_visual":
			_check("update_visual recibe 4 argumentos", (method["args"] as Array).size() == 4)
	_check("Tiene play_land(), get_state() y reset_pose()", _model.has_method("play_land")
		and _model.has_method("get_state") and _model.has_method("reset_pose"))
	_check("Sin esqueleto ni AnimationPlayer",
		_model.find_children("*", "Skeleton3D", true, false).is_empty()
		and _model.find_children("*", "AnimationPlayer", true, false).is_empty()
		and _model.find_children("*", "AnimationTree", true, false).is_empty())
	_check("Sin colisiones propias",
		_model.find_children("*", "CollisionObject3D", true, false).is_empty()
		and _model.find_children("*", "CollisionShape3D", true, false).is_empty())
	_check("Pivote de la mochila", _model.pack == _model.get_node_or_null("Body/Pack"))
	_check("Parámetros del juego: velocidad máxima 6 m/s", is_equal_approx(_model.max_speed, 6.0))


func _test_idle() -> void:
	_model.reset_pose()
	var breath_min: float = 10.0
	var breath_max: float = 0.0
	var look_max: float = 0.0
	var look_min: float = 0.0
	var limb_max: float = 0.0
	var scale_ok: bool = true
	var first_look: float = -1.0
	var look_back: bool = false
	for i: int in int(13.0 / STEP):
		_model.update_visual(STEP, 0.0, 0.0, true)
		breath_min = minf(breath_min, _model.body.scale.y)
		breath_max = maxf(breath_max, _model.body.scale.y)
		look_max = maxf(look_max, _model.head.rotation.y)
		look_min = minf(look_min, _model.head.rotation.y)
		if first_look < 0.0 and absf(_model.head.rotation.y) > 0.2:
			first_look = i * STEP
		if first_look >= 0.0 and i * STEP < 6.5 and i * STEP > first_look + 0.5 \
				and absf(_model.head.rotation.y) < 0.01:
			look_back = true
		limb_max = maxf(limb_max, maxf(absf(_model.leg_l.rotation.x), absf(_model.arm_l.rotation.x)))
		if not _model.scale.is_equal_approx(Vector3.ONE):
			scale_ok = false
	_check("Reposo: estado idle", _model.get_state() == &"idle")
	_check("Reposo: respira ±2 %% (%.3f a %.3f)" % [breath_min, breath_max],
		absf(breath_min - 0.98) < 0.002 and absf(breath_max - 1.02) < 0.002)
	_check("Reposo: la respiración no cambia el ancho",
		is_equal_approx(_model.body.scale.x, 1.0) and is_equal_approx(_model.body.scale.z, 1.0))
	_check("Reposo: brazos y piernas quietos", limb_max < 0.001)
	_check("Reposo: sin estirar ni aplastar", scale_ok)
	_check("Reposo: gira la cabeza hacia los 6 s (%.2f s)" % first_look, first_look > 4.0 and first_look < 6.0)
	_check("Reposo: la cabeza vuelve al frente", look_back)
	_check("Reposo: alterna el lado al que mira (%.2f / %.2f)" % [look_min, look_max],
		look_max > 0.3 and look_min < -0.3)
	_check("Reposo: torso derecho", absf(_model.body.rotation.x) < 0.001)


func _test_run() -> void:
	var fast: Dictionary = _measure_run(6.0)
	var slow: Dictionary = _measure_run(3.0)
	var walk: Dictionary = _measure_run(4.0)
	_check("Carrera: estado run", fast["state"] == &"run")
	_check_float("Carrera: inclinación de 12° a 6 m/s", fast["lean"], 12.0, 0.05)
	_check_float("Andar: inclinación de 8° a 4 m/s", walk["lean"], 8.0, 0.05)
	_check_float("Carrera: zancada de 38° a 6 m/s", fast["swing"], 38.0, 0.5)
	_check("Andar: zancada más corta (%.1f°)" % walk["swing"], walk["swing"] < fast["swing"] - 8.0
		and walk["swing"] > 15.0)
	_check("Carrera: las piernas van opuestas", fast["legs_opposed"])
	_check("Carrera: cada brazo va contrario a su pierna", fast["arms_opposed"])
	_check_float("Carrera: pasos por segundo a 6 m/s", fast["steps"], 6.0 * _model.stride_rate / PI, 0.25)
	_check_float("Frecuencia proporcional a la velocidad (6 / 3 m/s)", fast["steps"] / slow["steps"], 2.0, 0.12)
	_check("Carrera: el torso bota con el paso (%.3f m)" % fast["bob"], fast["bob"] > 0.02 and fast["bob"] < 0.04)
	_check("Carrera: la mochila rebota ligeramente (%.3f m)" % fast["pack"],
		fast["pack"] > 0.015 and fast["pack"] < 0.04)
	_check("Carrera: sin respiración ni giro de cabeza", fast["no_idle"])
	_check("Carrera: sin estirar ni aplastar", fast["scale_ok"])


## Corre 3 s a una velocidad y mide el último segundo y medio.
func _measure_run(speed: float) -> Dictionary:
	_model.reset_pose()
	var swing: float = 0.0
	var crossings: int = 0
	var previous: float = 0.0
	var bob_min: float = 10.0
	var bob_max: float = -10.0
	var pack_min: float = 10.0
	var pack_max: float = -10.0
	var legs_opposed: bool = true
	var arms_opposed: bool = true
	var no_idle: bool = true
	var scale_ok: bool = true
	var measured: float = 2.0
	for i: int in int(3.5 / STEP):
		_model.update_visual(STEP, speed, 0.0, true)
		if i * STEP < 1.5:
			previous = _model.leg_l.rotation.x
			continue
		var leg: float = _model.leg_l.rotation.x
		swing = maxf(swing, absf(leg))
		if (leg > 0.0) != (previous > 0.0):
			crossings += 1
		previous = leg
		bob_min = minf(bob_min, _model.body.position.y)
		bob_max = maxf(bob_max, _model.body.position.y)
		pack_min = minf(pack_min, _model.pack.position.y)
		pack_max = maxf(pack_max, _model.pack.position.y)
		if not is_equal_approx(leg, -_model.leg_r.rotation.x):
			legs_opposed = false
		if absf(leg) > 0.05 and (signf(_model.arm_l.rotation.x) == signf(leg)
				or signf(_model.arm_r.rotation.x) == signf(_model.leg_r.rotation.x)):
			arms_opposed = false
		if not is_equal_approx(_model.body.scale.y, 1.0) or absf(_model.head.rotation.y) > 0.001:
			no_idle = false
		if not _model.scale.is_equal_approx(Vector3.ONE):
			scale_ok = false
	return {
		"state": _model.get_state(),
		"lean": -rad_to_deg(_model.body.rotation.x),
		"swing": rad_to_deg(swing),
		"steps": crossings / measured,
		"bob": bob_max - bob_min,
		"pack": pack_max - pack_min,
		"legs_opposed": legs_opposed,
		"arms_opposed": arms_opposed,
		"no_idle": no_idle,
		"scale_ok": scale_ok,
	}


func _test_jump_and_fall() -> void:
	_model.reset_pose()
	for i: int in 30:
		_model.update_visual(STEP, 6.0, 0.0, true)
	# Subida: velocidad vertical positiva.
	for i: int in 18:
		_model.update_visual(STEP, 6.0, 7.5 - i * STEP * 22.0, false)
	_check("Salto: estado jump", _model.get_state() == &"jump")
	_check_float("Salto: se estira en Y", _model.scale.y, _model.jump_stretch, 0.005)
	_check("Salto: se estrecha en X y Z (%.3f)" % _model.scale.x,
		_model.scale.x < 0.97 and is_equal_approx(_model.scale.x, _model.scale.z))
	_check("Salto: brazos arriba (%.0f°)" % rad_to_deg(_model.arm_r.rotation.z),
		_model.arm_r.rotation.z > deg_to_rad(120.0) and _model.arm_l.rotation.z < -deg_to_rad(120.0))
	_check("Salto: las manos quedan por encima de los hombros", _hand_height() > _shoulder_height())
	_check("Salto: deja la zancada y la inclinación",
		absf(_model.body.rotation.x) < 0.001 and _model.leg_l.rotation.x > 0.3)
	var rise_arms: float = _model.arm_r.rotation.z
	# Caída: velocidad vertical negativa.
	for i: int in 30:
		_model.update_visual(STEP, 6.0, -2.0 - i * STEP * 22.0, false)
	_check("Caída: estado fall", _model.get_state() == &"fall")
	_check_float("Caída: estirado en Y", _model.scale.y, _model.fall_stretch, 0.005)
	_check("Caída: menos estirado que en la subida", _model.fall_stretch < _model.jump_stretch)
	_check("Caída: brazos hacia arriba, algo más bajos (%.0f°)" % rad_to_deg(_model.arm_r.rotation.z),
		_model.arm_r.rotation.z > deg_to_rad(95.0) and _model.arm_r.rotation.z < rise_arms)
	_check("Caída: las manos siguen por encima de los hombros", _hand_height() > _shoulder_height())
	_check("En el aire el nodo no se mueve ni gira",
		_model.position.is_zero_approx() and _model.rotation.is_zero_approx())


func _test_land() -> void:
	# Viene cayendo del test anterior: tocar suelo dispara el aterrizaje solo.
	var lowest: float = 10.0
	var lowest_at: float = 0.0
	var highest: float = 0.0
	var widest: float = 0.0
	var states: Dictionary = {}
	for i: int in 60:
		_model.update_visual(STEP, 0.0, 0.0, true)
		states[_model.get_state()] = true
		# Se compara con la altura sin la parte de caída, que se va a la vez.
		if _model.scale.y < lowest:
			lowest = _model.scale.y
			lowest_at = (i + 1) * STEP
		if i * STEP > 0.15:
			highest = maxf(highest, _model.scale.y)
		widest = maxf(widest, _model.scale.x)
	_check("Aterrizaje: se dispara solo al tocar suelo", states.has(&"land"))
	_check("Aterrizaje: se aplasta hasta ≈ %.2f (%.3f)" % [_model.land_squash, lowest],
		lowest < _model.land_squash + 0.05 and lowest > _model.land_squash - 0.01)
	_check("Aterrizaje: el mínimo llega a los ≈ 0,08 s (%.3f s)" % lowest_at,
		lowest_at > 0.05 and lowest_at < 0.14)
	_check("Aterrizaje: se ensancha al aplastarse (%.3f)" % widest, widest > 1.04)
	_check("Aterrizaje: rebote por encima de 1 (%.3f)" % highest, highest > 1.005 and highest < 1.06)
	_check("Aterrizaje: termina en reposo a escala 1",
		_model.get_state() == &"idle" and _model.scale.is_equal_approx(Vector3.ONE))

	_model.reset_pose()
	_model.play_land()
	_model.update_visual(_model.land_time, 0.0, 0.0, true)
	_check_float("play_land(): a los 0,08 s está en el mínimo", _model.scale.y, _model.land_squash, 0.001)
	_check("play_land(): estado land", _model.get_state() == &"land")
	var feet: float = _model.get_model_aabb().position.y
	_check("Aplastado sigue con los pies en el suelo", absf(feet) < 0.001)


func _test_recovery() -> void:
	_model.reset_pose()
	for i: int in 60:
		_model.update_visual(STEP, 6.0, 0.0, true)
	for i: int in 30:
		_model.update_visual(STEP, 6.0, -5.0, false)
	for i: int in 90:
		_model.update_visual(STEP, 0.0, 0.0, true)
	_check("Vuelve al reposo: piernas y brazos rectos", absf(_model.leg_l.rotation.x) < 0.001
		and absf(_model.leg_r.rotation.x) < 0.001 and absf(_model.arm_l.rotation.x) < 0.001
		and is_equal_approx(_model.arm_r.rotation.z, ExplorerModel.ARM_REST))
	_check("Vuelve al reposo: torso derecho y mochila en su sitio",
		absf(_model.body.rotation.x) < 0.001 and absf(_model.pack.position.y) < 0.0001)
	_check("Vuelve al reposo: escala 1", _model.scale.is_equal_approx(Vector3.ONE))
	_check_float("Vuelve al reposo: altura 1,8 m", _model.get_model_aabb().end.y, 1.8, 0.03)

	# La transición de parado a correr no da saltos bruscos.
	_model.reset_pose()
	var biggest: float = 0.0
	var previous: float = 0.0
	for i: int in 60:
		_model.update_visual(STEP, 6.0, 0.0, true)
		biggest = maxf(biggest, absf(_model.body.rotation.x - previous))
		previous = _model.body.rotation.x
	_check("Transición suave al arrancar (%.2f° por paso)" % rad_to_deg(biggest), rad_to_deg(biggest) < 1.5)


func _test_robustness() -> void:
	_model.reset_pose()
	_model.update_visual(0.0, 0.0, 0.0, true)
	_model.update_visual(STEP, 100.0, 0.0, true)
	for i: int in 60:
		_model.update_visual(STEP, 100.0, 0.0, true)
	_check_float("Velocidad por encima del máximo: inclinación acotada",
		-rad_to_deg(_model.body.rotation.x), 12.0, 0.05)
	# Deslizarse despacio sobre el suelo no se cuenta como correr.
	_model.reset_pose()
	for i: int in 30:
		_model.update_visual(STEP, 0.1, 0.0, true)
	_check("Por debajo de 0,2 m/s sigue en reposo", _model.get_state() == &"idle"
		and absf(_model.leg_l.rotation.x) < 0.001)
	# Reconstruir a mitad de una animación no rompe nada.
	for i: int in 20:
		_model.update_visual(STEP, 6.0, 3.0, false)
	_model.model_scale = 0.5
	_model.rebuild()
	_model.update_visual(STEP, 6.0, 3.0, false)
	_check("Reconstruir en el aire mantiene la pose", _model.arm_r.rotation.z > 1.0
		and _model.get_state() == &"jump")
	_check_float("A media escala el torso pivota a media altura",
		_model.body.position.y, _model.leg_length * 0.5, 0.001)
	_model.model_scale = 1.0
	_model.rebuild()
	_model.reset_pose()
	_check("reset_pose() deja la pose de reposo", _model.scale.is_equal_approx(Vector3.ONE)
		and absf(_model.arm_l.rotation.x) < 0.001 and _model.get_state() == &"idle")


func _test_scene_keys() -> void:
	var scene := (load(TEST_SCENE) as PackedScene).instantiate() as Node3D
	scene.position = Vector3(100.0, 0.0, 0.0)
	add_child(scene)
	for i: int in 4:
		await get_tree().physics_frame
	var explorer := scene.get_node("Explorer") as ExplorerModel
	_check("Escena: arranca en reposo", explorer.get_state() == &"idle")

	scene.call("press", 2)
	await _physics(60)
	_check("Tecla 2: corre a 6 m/s", explorer.get_state() == &"run"
		and absf(-rad_to_deg(explorer.body.rotation.x) - 12.0) < 0.1)
	scene.call("press", 2)
	await _physics(60)
	_check("Tecla 2 otra vez: anda a 4 m/s", absf(-rad_to_deg(explorer.body.rotation.x) - 8.0) < 0.1)

	scene.call("press", 3)
	await _physics(6)
	_check("Tecla 3: salta", explorer.get_state() == &"jump" and explorer.position.y > 0.3)
	var top: float = 0.0
	var saw_fall: bool = false
	var saw_land: bool = false
	for i: int in 70:
		await get_tree().physics_frame
		top = maxf(top, explorer.position.y)
		saw_fall = saw_fall or explorer.get_state() == &"fall"
		saw_land = saw_land or explorer.get_state() == &"land"
	_check_float("Tecla 3: altura del salto del juego (7,5² / 2·22)", top, 7.5 * 7.5 / 44.0, 0.08)
	_check("Tecla 3: sube, cae y aterriza solo", saw_fall and saw_land
		and is_zero_approx(explorer.position.y))

	scene.call("press", 4)
	await _physics(40)
	_check("Tecla 4: se queda cayendo", explorer.get_state() == &"fall" and explorer.position.y > 1.0)
	scene.call("press", 5)
	await _physics(3)
	_check("Tecla 5: aterriza", explorer.get_state() == &"land" and explorer.scale.y < 0.95
		and is_zero_approx(explorer.position.y))
	scene.call("press", 1)
	await _physics(60)
	_check("Tecla 1: reposo", explorer.get_state() == &"idle" and explorer.scale.is_equal_approx(Vector3.ONE))
	var shadow: Node3D = scene.get_node("BlobShadow")
	_check("La sombra sigue en el suelo", absf(shadow.global_position.y - 0.01) < 0.005)
	scene.queue_free()


func _test_player_untouched() -> void:
	var player := (load(PLAYER) as PackedScene).instantiate()
	var shape := (player.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	_check("La colisión del Player no cambia (0,4 / 1,8)",
		is_equal_approx(shape.radius, 0.4) and is_equal_approx(shape.height, 1.8))
	_check("El Player lleva el explorador dentro de Visual (Fase 4)",
		player.get_node_or_null("Visual/Explorer") is ExplorerModel)
	player.free()


func _physics(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame


## Altura de la mano derecha en el espacio del modelo.
func _hand_height() -> float:
	var hand := _model.get_node("Body/ArmR/Hand") as MeshInstance3D
	return _model.to_local(hand.global_transform * hand.mesh.get_aabb().get_center()).y


func _shoulder_height() -> float:
	return _model.to_local(_model.arm_r.global_position).y


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("  OK     %s" % label)
	else:
		_failures += 1
		print("  FALLO  %s" % label)


func _check_float(label: String, value: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f)" % [label, value], absf(value - expected) <= tolerance)
