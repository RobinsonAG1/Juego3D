extends Node3D
## Explorador — Fase 3: verificación de los estados especiales.
##
## Saltito de checkpoint, celebración de la meta, giro del doble salto y
## parpadeo de invulnerabilidad. Comprueba que ninguno mueve, gira ni deja
## deformado el nodo del modelo, y las teclas 6 a 9 de la escena de prueba.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_3.tscn --quit-after 6000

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
	_test_checkpoint()
	_test_celebrate()
	_test_double_jump()
	_test_ghost()
	_test_combinations()
	await _test_scene_keys()
	_test_player_untouched()

	print("RESULTADO EXPLORADOR FASE 3: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _test_api() -> void:
	for method: String in ["play_checkpoint", "play_celebrate", "play_double_jump", "set_ghost",
			"is_ghost", "get_action"]:
		_check("Tiene %s()" % method, _model.has_method(method))
	_check("Sin pañuelo: el personaje de referencia no lo lleva",
		_model.get_node_or_null("Body/Scarf") == null)
	_check("En reposo no hay acción ni fantasma", _model.get_action() == &"" and not _model.is_ghost())
	_check_float("Saltito de checkpoint de 0,3 m", _model.checkpoint_hop_height, 0.3, 0.0001)
	_check_float("Giro del doble salto en 0,25 s", _model.double_jump_time, 0.25, 0.0001)


func _test_checkpoint() -> void:
	_model.reset_pose()
	var rest_feet: float = _feet()
	_model.play_checkpoint()
	_check("Checkpoint: acción en curso", _model.get_action() == &"checkpoint")
	var result: Dictionary = _run_action(1.2)
	_check_float("Checkpoint: saltito de 0,3 m", result["top"] - rest_feet, 0.3, 0.02)
	_check("Checkpoint: dura ≈ 0,36 s (%.2f s)" % result["duration"],
		absf(result["duration"] - _model.checkpoint_hop_time) < 0.03)
	_check("Checkpoint: levanta los brazos (%.0f°)" % rad_to_deg(result["arms"]),
		result["arms"] > deg_to_rad(120.0))
	_check("Checkpoint: los pies nunca bajan del suelo", result["lowest"] > -0.001)
	_check("Checkpoint: termina con un pequeño aterrizaje", result["landed"])
	_check("Checkpoint: el nodo no se mueve ni gira", result["node_still"])
	_check("Checkpoint: vuelve al reposo", _at_rest())


func _test_celebrate() -> void:
	_model.reset_pose()
	_model.play_celebrate()
	_check("Victoria: acción en curso", _model.get_action() == &"celebrate")
	var result: Dictionary = _run_action(3.0)
	_check_float("Victoria: saltos de 0,45 m", result["top"], 0.45, 0.03)
	_check("Victoria: tres saltos (%d)" % result["hops"], result["hops"] == 3)
	_check("Victoria: dura 1,5 s (%.2f s)" % result["duration"], absf(result["duration"] - 1.5) < 0.03)
	_check("Victoria: brazos arriba del todo (%.0f°)" % rad_to_deg(result["arms"]),
		result["arms"] > deg_to_rad(150.0))
	_check("Victoria: mantiene los brazos arriba casi todo el tiempo (%.0f %%)" % (result["arms_up"] * 100.0),
		result["arms_up"] > 0.7)
	_check("Victoria: el nodo no se mueve ni gira", result["node_still"])
	_check("Victoria: vuelve al reposo", _at_rest())

	_model.play_celebrate(1)
	result = _run_action(2.0)
	_check("Victoria: se puede pedir un solo salto", result["hops"] == 1 and absf(result["duration"] - 0.5) < 0.03)


## Avanza hasta max_time y mide el saltito de la acción.
func _run_action(max_time: float) -> Dictionary:
	var top: float = 0.0
	var lowest: float = 10.0
	var arms: float = 0.0
	var arms_up: int = 0
	var active: int = 0
	var hops: int = 0
	var rising: bool = false
	var previous: float = _feet()
	var landed: bool = false
	var node_still: bool = true
	for i: int in int(max_time / STEP):
		_model.update_visual(STEP, 0.0, 0.0, true)
		var feet: float = _feet()
		top = maxf(top, feet)
		lowest = minf(lowest, feet)
		if _model.get_action() != &"":
			active += 1
			arms = maxf(arms, _model.arm_r.rotation.z)
			if _model.arm_r.rotation.z > deg_to_rad(120.0):
				arms_up += 1
			# Cada cambio de bajar a subir es un salto nuevo.
			if feet > previous + 0.0001 and not rising:
				hops += 1
			rising = feet > previous + 0.0001
		elif _model.get_state() == &"land":
			landed = true
		previous = feet
		if not _model.position.is_zero_approx() or not _model.rotation.is_zero_approx():
			node_still = false
	return {"top": top, "lowest": lowest, "arms": arms, "hops": hops, "landed": landed,
		"duration": active * STEP, "arms_up": float(arms_up) / maxf(active, 1.0),
		"node_still": node_still}


func _test_double_jump() -> void:
	_model.reset_pose()
	# En pleno salto, como se usaría en el juego.
	for i: int in 12:
		_model.update_visual(STEP, 6.0, 5.0, false)
	_model.play_double_jump()
	_check("Doble salto: acción en curso", _model.get_action() == &"double_jump")
	var previous: float = 0.0
	var monotonic: bool = true
	var half: float = 0.0
	var steps: int = 0
	var rigid: bool = true
	var node_still: bool = true
	while _model.get_action() == &"double_jump" and steps < 120:
		_model.update_visual(STEP, 6.0, 5.0, false)
		steps += 1
		var spin: float = _model.body.rotation.y
		if _model.get_action() == &"double_jump":
			if spin < previous - 0.0001:
				monotonic = false
			previous = spin
			if steps == 8:
				half = spin
			# Las piernas giran con el cuerpo como una sola pieza.
			var expected: Vector3 = Vector3(ExplorerModel.LEG_SPREAD, _model.leg_length, 0.0) \
				.rotated(Vector3.UP, spin)
			if not _model.leg_r.position.is_equal_approx(expected) \
					or not is_equal_approx(_model.leg_r.rotation.y, spin) \
					or not is_equal_approx(_model.leg_l.rotation.y, spin):
				rigid = false
		if not _model.position.is_zero_approx() or not _model.rotation.is_zero_approx():
			node_still = false
	_check("Doble salto: dura 0,25 s (%.3f s)" % (steps * STEP), absf(steps * STEP - 0.25) < 0.02)
	_check("Doble salto: gira siempre en el mismo sentido", monotonic)
	_check("Doble salto: a mitad lleva media vuelta (%.0f°)" % rad_to_deg(half),
		absf(rad_to_deg(half) - 180.0) < 25.0)
	_check("Doble salto: completa casi la vuelta (%.0f°)" % rad_to_deg(previous), previous > deg_to_rad(340.0))
	_check("Doble salto: cuerpo y piernas giran juntos", rigid)
	_check("Doble salto: el nodo no gira (lo orienta el jugador)", node_still)
	_check("Doble salto: al acabar queda mirando al frente", is_zero_approx(_model.body.rotation.y)
		and is_zero_approx(_model.leg_l.rotation.y)
		and _model.leg_r.position.is_equal_approx(Vector3(ExplorerModel.LEG_SPREAD, _model.leg_length, 0.0)))
	_check("Doble salto: sigue en el aire con su pose de salto", _model.get_state() == &"jump"
		and _model.arm_r.rotation.z > 1.5)


func _test_ghost() -> void:
	_model.reset_pose()
	var materials: Array[StandardMaterial3D] = []
	for instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		materials.append(instance.material_override as StandardMaterial3D)
	_check("Normal: materiales opacos", _all(materials, func(m: StandardMaterial3D) -> bool:
		return m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and is_equal_approx(m.albedo_color.a, 1.0)))
	var palette: Array[Color] = _model.get_palette()

	_model.set_ghost(true)
	_check("Fantasma: activado", _model.is_ghost())
	_check("Fantasma: todos los materiales semitransparentes", _all(materials, func(m: StandardMaterial3D) -> bool:
		return m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS and m.albedo_color.a < 0.99))
	var lowest: float = 1.0
	var highest: float = 0.0
	var flips: int = 0
	var previous: float = materials[0].albedo_color.a
	var going_up: bool = true
	for i: int in 60:
		_model.update_visual(STEP, 0.0, 0.0, true)
		var alpha: float = materials[0].albedo_color.a
		lowest = minf(lowest, alpha)
		highest = maxf(highest, alpha)
		if i > 0 and (alpha > previous) != going_up:
			flips += 1
		going_up = alpha > previous
		previous = alpha
	_check("Fantasma: parpadea entre %.2f y %.2f (%.2f a %.2f)" % [_model.ghost_min_alpha,
		_model.ghost_max_alpha, lowest, highest], absf(lowest - _model.ghost_min_alpha) < 0.03
		and absf(highest - _model.ghost_max_alpha) < 0.03)
	_check("Fantasma: 8 parpadeos por segundo (%d cambios)" % flips, flips >= 14 and flips <= 18)
	_check("Fantasma: nunca desaparece del todo", lowest > 0.2)
	_check("Fantasma: todas las piezas parpadean a la vez", _all(materials, func(m: StandardMaterial3D) -> bool:
		return is_equal_approx(m.albedo_color.a, materials[0].albedo_color.a)))
	_check("Fantasma: no cambia los colores", _same_rgb(_model.get_palette(), palette))
	_check("Fantasma: no cambia la pose ni la escala", _at_rest())

	_model.rebuild()
	var rebuilt := (_model.get_node("Body/Jacket") as MeshInstance3D).material_override as StandardMaterial3D
	_check("Fantasma: se mantiene al reconstruir el modelo",
		rebuilt.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS and rebuilt.albedo_color.a < 0.99)
	_model.set_ghost(false)
	_check("Fantasma: al apagarlo vuelve a ser opaco", not _model.is_ghost()
		and rebuilt.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		and is_equal_approx(rebuilt.albedo_color.a, 1.0))
	_model.update_visual(STEP, 0.0, 0.0, true)
	_check("Fantasma: apagado no vuelve a parpadear", is_equal_approx(rebuilt.albedo_color.a, 1.0))


func _test_combinations() -> void:
	# Un checkpoint tocado en pleno salto: brazos sí, saltito extra no.
	_model.reset_pose()
	for i: int in 20:
		_model.update_visual(STEP, 6.0, 4.0, false)
	var before: float = _feet()
	_model.play_checkpoint()
	var highest: float = before
	for i: int in 12:
		_model.update_visual(STEP, 6.0, 4.0, false)
		highest = maxf(highest, _feet())
	_check("Checkpoint en el aire: no añade un salto sobre el salto", highest - before < 0.01)
	_check("Checkpoint en el aire: la acción sigue su curso", _model.get_action() == &"checkpoint")

	# Corriendo: el saltito se suma a la carrera sin romperla.
	_model.reset_pose()
	for i: int in 40:
		_model.update_visual(STEP, 6.0, 0.0, true)
	_model.play_checkpoint()
	var top: float = 0.0
	for i: int in 40:
		_model.update_visual(STEP, 6.0, 0.0, true)
		top = maxf(top, _model.body.position.y - _model.leg_length)
	_check("Checkpoint corriendo: salta y sigue corriendo (%.2f m)" % top, top > 0.28
		and _model.get_state() != &"idle" and absf(-rad_to_deg(_model.body.rotation.x) - 12.0) < 0.1)

	# Una acción nueva sustituye a la anterior.
	_model.reset_pose()
	_model.play_celebrate()
	_model.update_visual(0.2, 0.0, 0.0, true)
	_model.play_checkpoint()
	_check("Una acción nueva sustituye a la anterior", _model.get_action() == &"checkpoint")
	_model.reset_pose()
	_check("reset_pose() cancela la acción", _model.get_action() == &"" and _at_rest())

	# Las animaciones de la Fase 2 no cambian sin acciones.
	for i: int in 90:
		_model.update_visual(STEP, 6.0, 0.0, true)
	_check("Sin acciones, la carrera es la de la Fase 2",
		absf(-rad_to_deg(_model.body.rotation.x) - 12.0) < 0.05
		and _model.leg_l.position.is_equal_approx(Vector3(-ExplorerModel.LEG_SPREAD, _model.leg_length, 0.0))
		and is_zero_approx(_model.body.rotation.y))


func _test_scene_keys() -> void:
	var scene := (load(TEST_SCENE) as PackedScene).instantiate() as Node3D
	scene.position = Vector3(100.0, 0.0, 0.0)
	add_child(scene)
	await _physics(4)
	var explorer := scene.get_node("Explorer") as ExplorerModel

	scene.call("press", 6)
	await _physics(2)
	_check("Tecla 6: checkpoint", explorer.get_action() == &"checkpoint")
	await _physics(60)
	_check("Tecla 6: termina sola", explorer.get_action() == &"" and is_zero_approx(explorer.position.y))

	scene.call("press", 7)
	await _physics(20)
	_check("Tecla 7: victoria con los brazos arriba", explorer.get_action() == &"celebrate"
		and explorer.arm_r.rotation.z > 2.0)
	await _physics(100)
	_check("Tecla 7: termina sola", explorer.get_action() == &"")

	scene.call("press", 8)
	await _physics(2)
	_check("Tecla 8: fantasma activado", explorer.is_ghost())
	scene.call("press", 8)
	_check("Tecla 8 otra vez: fantasma apagado", not explorer.is_ghost())

	scene.call("press", 9)
	await _physics(5)
	_check("Tecla 9: salta y gira", explorer.get_action() == &"double_jump"
		and explorer.position.y > 0.2 and explorer.body.rotation.y > 0.5)
	await _physics(90)
	_check("Tecla 9: aterriza y queda en reposo", explorer.get_action() == &""
		and is_zero_approx(explorer.position.y) and explorer.get_state() == &"idle")
	scene.call("press", 3)
	await _physics(15)
	var height: float = explorer.position.y
	scene.call("press", 9)
	await _physics(15)
	_check("Tecla 9 en pleno salto: segundo impulso", explorer.position.y > height + 0.5)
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


## Altura de la suela más baja, en el espacio del modelo.
func _feet() -> float:
	return _model.get_model_aabb().position.y


func _at_rest() -> bool:
	return (_model.scale.is_equal_approx(Vector3.ONE) and absf(_feet()) < 0.001
		and absf(_model.arm_r.rotation.z - ExplorerModel.ARM_REST) < 0.001
		and absf(_model.leg_l.rotation.x) < 0.001 and is_zero_approx(_model.body.rotation.y))


func _all(materials: Array[StandardMaterial3D], test: Callable) -> bool:
	for material: StandardMaterial3D in materials:
		if not test.call(material):
			return false
	return true


func _same_rgb(a: Array[Color], b: Array[Color]) -> bool:
	if a.size() != b.size():
		return false
	for index: int in a.size():
		if not Color(a[index], 1.0).is_equal_approx(Color(b[index], 1.0)):
			return false
	return true


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("  OK     %s" % label)
	else:
		_failures += 1
		print("  FALLO  %s" % label)


func _check_float(label: String, value: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f)" % [label, value], absf(value - expected) <= tolerance)
