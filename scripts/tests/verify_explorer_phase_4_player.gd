extends Node3D
## Explorador — Fase 4: verificación de la integración con el jugador.
##
## Un Player real sobre un suelo de prueba, movido con Input: el explorador
## sustituye a la cápsula, sigue la velocidad del jugador y reacciona al
## checkpoint, a la invulnerabilidad y a la meta final. Comprueba también que
## la colisión, la cámara y la física del salto no han cambiado.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_4.tscn --quit-after 30000

const PLAYER: String = "res://prefabs/player/player.tscn"
const FINAL_GOAL: String = "res://prefabs/world/level_goal_final.tscn"
const START: Vector3 = Vector3(0.0, 0.05, 0.0)

var _failures: int = 0
var _checks: int = 0
var _player: Player
var _model: ExplorerModel


func _ready() -> void:
	await get_tree().process_frame
	_build_floor()
	_test_scene_file()

	_player = (load(PLAYER) as PackedScene).instantiate() as Player
	_player.position = START
	add_child(_player)
	_model = _player.model
	# Como al empezar un nivel: checkpoint inicial nada más aparecer.
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, START))
	# Cae 5 cm al aparecer: se espera a que termine su pequeño aterrizaje.
	await _physics(60)

	_test_start()
	await _test_run()
	await _test_wasd()
	await _test_jump()
	await _test_checkpoint()
	await _test_ghost()
	await _test_goal()
	_release_all()

	print("RESULTADO EXPLORADOR FASE 4: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit()


func _build_floor() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)


func _test_scene_file() -> void:
	var player := (load(PLAYER) as PackedScene).instantiate() as Player
	var shape := (player.get_node("CollisionShape3D") as CollisionShape3D)
	var capsule := shape.shape as CapsuleShape3D
	_check("La colisión no cambia: cápsula 0,4 × 1,8 centrada en 0,9",
		is_equal_approx(capsule.radius, 0.4) and is_equal_approx(capsule.height, 1.8)
		and is_equal_approx(shape.position.y, 0.9))
	_check("El explorador cuelga de Visual", player.get_node_or_null("Visual/Explorer") is ExplorerModel)
	_check("Ya no están la cápsula azul ni el visor",
		player.get_node_or_null("Visual/Body") == null and player.get_node_or_null("Visual/Visor") == null)
	_check("Visual solo contiene el explorador", player.get_node("Visual").get_child_count() == 1)
	var pivot := player.get_node("CameraPivot") as Node3D
	var arm := player.get_node("CameraPivot/SpringArm3D") as SpringArm3D
	_check("La cámara no cambia: pivote a 1,5 m y brazo de 3,8 m",
		is_equal_approx(pivot.position.y, 1.5) and is_equal_approx(arm.spring_length, 3.8))
	_check("La física no cambia: 4 / 6 m/s, salto 7,5, gravedad 22",
		is_equal_approx(player.walk_speed, 4.0) and is_equal_approx(player.run_speed, 6.0)
		and is_equal_approx(player.jump_velocity, 7.5) and is_equal_approx(player.gravity, 22.0))
	_check("Sigue en el grupo player y en su capa de colisión",
		player.is_in_group("player") and player.collision_layer == 2 and player.collision_mask == 1)
	_check("El Player tiene celebrate()", player.has_method("celebrate"))
	player.free()


func _test_start() -> void:
	_check("El Player encuentra su modelo", _model != null and _model == _player.get_node("Visual/Explorer"))
	_check("El modelo está construido", _model.get_mesh_count() >= 30)
	var box: AABB = _model.get_model_aabb()
	_check("El modelo cabe en la cápsula: alto %.2f, medio ancho %.2f" % [box.end.y, box.end.x],
		box.end.y <= 1.83 and box.end.x <= 0.4 and box.end.z <= 0.4 and absf(box.position.z) <= 0.4)
	_check("Pies del modelo a la altura de los pies del jugador",
		absf(_model.global_position.y - _player.global_position.y) < 0.001)
	_check("En el suelo y en reposo", _player.is_on_floor() and _model.get_state() == &"idle")
	_check("El checkpoint inicial no dispara el saltito", _model.get_action() == &"")
	_check("Sin invulnerabilidad no parpadea", not _model.is_ghost())
	_check("El modelo no tiene colisiones", _model.find_children("*", "CollisionObject3D", true, false).is_empty())


func _test_run() -> void:
	Input.action_press("move_forward")
	Input.action_press("run")
	await _physics(60)
	var speed: float = Vector2(_player.velocity.x, _player.velocity.z).length()
	_check_float("Corre a 6 m/s", speed, 6.0, 0.05)
	_check("El modelo pasa a correr", _model.get_state() == &"run")
	_check_float("Inclinación de 12° corriendo", -rad_to_deg(_model.body.rotation.x), 12.0, 0.1)
	_check("Avanza hacia -Z y el Visual mira hacia allí", _player.velocity.z < -5.9
		and absf(wrapf(_player.visual.rotation.y, -PI, PI)) < 0.02)
	var swing: float = 0.0
	for i: int in 40:
		await get_tree().physics_frame
		swing = maxf(swing, absf(_model.leg_l.rotation.x))
	_check("Mueve las piernas (%.0f°)" % rad_to_deg(swing), rad_to_deg(swing) > 30.0)
	_check("El modelo no gira por su cuenta: lo orienta Visual",
		_model.rotation.is_zero_approx() and _model.position.is_zero_approx())

	Input.action_release("run")
	await _physics(40)
	_check_float("Andando: inclinación de 8°", -rad_to_deg(_model.body.rotation.x), 8.0, 0.1)

	# Giro de 90°: el Visual se orienta y el modelo sigue recto dentro de él.
	Input.action_release("move_forward")
	Input.action_press("move_right")
	await _physics(40)
	_check("Gira hacia +X (%.0f°)" % rad_to_deg(_player.visual.rotation.y),
		absf(wrapf(_player.visual.rotation.y + PI * 0.5, -PI, PI)) < 0.05
		and _model.rotation.is_zero_approx())
	Input.action_release("move_right")
	await _physics(40)
	_check("Al soltar se para y vuelve al reposo",
		_player.velocity.length() < 0.01 and _model.get_state() == &"idle"
		and absf(_model.body.rotation.x) < 0.001)


## W, A, S y D con el jugador girado, como lo dejan los niveles (mirando a
## +X) y los checkpoints. El personaje debe mirar hacia donde se mueve.
func _test_wasd() -> void:
	var keys: Dictionary = {
		"W": "move_forward", "S": "move_back", "A": "move_left", "D": "move_right",
	}
	# Dirección de cada tecla respecto a la cámara: (derecha, adelante).
	var expected: Dictionary = {
		"W": Vector2(0, 1), "S": Vector2(0, -1), "A": Vector2(-1, 0), "D": Vector2(1, 0),
	}
	for yaw_degrees: float in [0.0, -90.0, 90.0, 180.0, 37.0]:
		_player.global_rotation.y = deg_to_rad(yaw_degrees)
		_player.visual.rotation.y = 0.0
		await _physics(2)
		var forward: Vector3 = -_model.global_transform.basis.z
		var facing: Vector3 = -_player.global_transform.basis.z
		_check("Girado %.0f°: parado mira hacia donde apunta el jugador" % yaw_degrees,
			forward.dot(facing) > 0.999)
		for key: String in keys:
			Input.action_press(keys[key])
			await _physics(45)
			var velocity := Vector3(_player.velocity.x, 0.0, _player.velocity.z)
			var camera: Basis = _player.camera_pivot.global_transform.basis
			var wanted: Vector3 = (camera.x * expected[key].x - camera.z * expected[key].y).normalized()
			var model_forward: Vector3 = -_model.global_transform.basis.z
			_check("Girado %.0f°, tecla %s: se mueve hacia donde indica la cámara" % [yaw_degrees, key],
				velocity.length() > 3.9 and velocity.normalized().dot(wanted) > 0.999)
			_check("Girado %.0f°, tecla %s: el personaje mira hacia donde se mueve (%.0f° de error)" % [
				yaw_degrees, key, rad_to_deg(model_forward.angle_to(velocity.normalized()))],
				model_forward.dot(velocity.normalized()) > 0.995)
			Input.action_release(keys[key])
			await _physics(30)
	_player.global_rotation.y = 0.0
	_player.visual.rotation.y = 0.0
	await _physics(5)


func _test_jump() -> void:
	var floor_y: float = _player.global_position.y
	Input.action_press("jump")
	await _physics(2)
	Input.action_release("jump")
	var top: float = 0.0
	var frames: int = 0
	var states: Dictionary = {}
	var stretched: float = 1.0
	var squashed: float = 1.0
	var capsule := (_player.get_node("CollisionShape3D") as CollisionShape3D)
	var collision_ok: bool = true
	for i: int in 90:
		await get_tree().physics_frame
		states[_model.get_state()] = true
		top = maxf(top, _player.global_position.y - floor_y)
		if not _player.is_on_floor():
			frames += 1
		stretched = maxf(stretched, _model.scale.y)
		squashed = minf(squashed, _model.scale.y)
		if not capsule.scale.is_equal_approx(Vector3.ONE) or not _player.scale.is_equal_approx(Vector3.ONE):
			collision_ok = false
	# 1,28 m en teoría; integrando a 60 pasos por segundo sale 1,34 m.
	_check_float("El salto sigue subiendo lo mismo (1,34 m a 60 Hz)", top, 1.342, 0.01)
	_check_float("El salto sigue durando 0,68 s", frames / 60.0, 0.68, 0.05)
	_check("El modelo salta, cae y aterriza", states.has(&"jump") and states.has(&"fall")
		and states.has(&"land") and _model.get_state() == &"idle")
	_check("Se estira en el aire (%.2f) y se aplasta al caer (%.2f)" % [stretched, squashed],
		stretched > 1.05 and squashed < 0.9)
	_check("Estirar y aplastar no toca la colisión ni al jugador", collision_ok)
	_check("Tras el salto, escala 1", _model.scale.is_equal_approx(Vector3.ONE))


func _test_checkpoint() -> void:
	var before: Vector3 = _player.global_position
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, before))
	await _physics(2)
	_check("Un checkpoint nuevo dispara el saltito", _model.get_action() == &"checkpoint")
	var lifted: float = 0.0
	var moved: bool = false
	for i: int in 40:
		await get_tree().physics_frame
		lifted = maxf(lifted, _model.body.position.y - _model.leg_length)
		if not _player.global_position.is_equal_approx(before) or not _player.is_on_floor():
			moved = true
	_check_float("El saltito es de 0,3 m", lifted, 0.3, 0.02)
	_check("El saltito es solo visual: el jugador no se mueve ni deja el suelo", not moved)
	_check("El saltito termina solo", _model.get_action() == &"")

	# Un jugador recién aparecido ignora el checkpoint inicial.
	var fresh := (load(PLAYER) as PackedScene).instantiate() as Player
	fresh.position = Vector3(30.0, 0.05, 30.0)
	add_child(fresh)
	fresh.remove_from_group("player")
	await _physics(5)
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, before))
	await _physics(2)
	_check("Recién aparecido: sin saltito en el checkpoint inicial", fresh.model.get_action() == &"")
	await _physics(40)
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, before))
	await _physics(2)
	_check("Pasado medio segundo: ya reacciona", fresh.model.get_action() == &"checkpoint")
	fresh.queue_free()
	await _physics(45)


func _test_ghost() -> void:
	GameManager.request_respawn()
	await GameManager.respawn_finished
	await _physics(2)
	_check("Tras reaparecer el jugador es invulnerable", GameManager.is_invulnerable())
	_check("El modelo parpadea durante la invulnerabilidad", _model.is_ghost())
	var material := (_model.get_node("Body/Jacket") as MeshInstance3D).material_override as StandardMaterial3D
	_check("Parpadeo semitransparente", material.albedo_color.a < 0.99)
	_check("Reaparece en el checkpoint", _player.global_position.distance_to(GameManager.checkpoint_transform.origin) < 0.2)
	# La invulnerabilidad dura 1 s de juego: 60 pasos de física.
	var guard: int = 0
	while GameManager.is_invulnerable() and guard < 600:
		await get_tree().physics_frame
		guard += 1
	_check("La invulnerabilidad dura 1 s de juego (%d pasos más los 2 ya dados)" % guard,
		guard >= 55 and guard <= 60)
	await _physics(2)
	_check("Al acabar la invulnerabilidad deja de parpadear",
		not _model.is_ghost() and is_equal_approx(material.albedo_color.a, 1.0))


func _test_goal() -> void:
	var goal := (load(FINAL_GOAL) as PackedScene).instantiate() as FinalGoal
	# Sin escena de destino la meta solo muestra el mensaje y la prueba sigue.
	goal.next_level = "res://levels/no_existe.tscn"
	goal.position = _player.global_position + Vector3(0.0, 0.0, -6.0)
	add_child(goal)
	await _physics(5)
	_check("Antes de la meta no celebra", _model.get_action() == &"")
	var completed: Array[bool] = [false]
	goal.completed.connect(func() -> void: completed[0] = true)
	Input.action_press("move_forward")
	Input.action_press("run")
	var guard: int = 0
	while not completed[0] and guard < 240:
		await get_tree().physics_frame
		guard += 1
	Input.action_release("move_forward")
	Input.action_release("run")
	_check("Llega a la meta final", completed[0])
	await _physics(3)
	_check("Al tocar la meta el explorador celebra", _model.get_action() == &"celebrate")
	var arms: float = 0.0
	var frames: int = 0
	guard = 0
	while _model.get_action() == &"celebrate" and guard < 1200:
		await get_tree().physics_frame
		guard += 1
		frames += 1
		arms = maxf(arms, _model.arm_r.rotation.z)
	_check("Celebra con los brazos arriba (%.0f°)" % rad_to_deg(arms), arms > deg_to_rad(150.0))
	_check_float("Celebra durante la espera de la meta (6 s)", frames / 60.0, goal.return_delay, 0.2)
	await _physics(40)
	_check("Después vuelve al reposo", _model.get_state() == &"idle"
		and _model.scale.is_equal_approx(Vector3.ONE))
	goal.queue_free()


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


func _physics(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("  OK     %s" % label)
	else:
		_failures += 1
		print("  FALLO  %s" % label)


func _check_float(label: String, value: float, expected: float, tolerance: float) -> void:
	_check("%s (%.3f)" % [label, value], absf(value - expected) <= tolerance)
