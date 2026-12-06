class_name Player
extends CharacterBody3D

## Jugador de plataformas 3D.
##
## Movimiento relativo a la cámara + salto con "coyote time" y "jump buffer".
## El origen del nodo está a los pies del personaje.
##
## El aspecto es el explorador (ExplorerModel) que cuelga de "Visual". Este
## script solo le pasa la velocidad en cada paso y le avisa del checkpoint,
## de la meta y de la invulnerabilidad: la colisión no depende de él.
##
## Valores por defecto (validados para el Nivel 1):
##   Velocidad al correr ....... 6.0 m/s
##   Altura de salto ........... 1.28 m
##   Tiempo en el aire ......... 0.68 s
##   Alcance horizontal ........ 4.09 m a velocidad de carrera
##   Distancia de diseño (62 %)  2.54 m

@export_group("Movimiento")
@export_range(0.0, 20.0, 0.1) var walk_speed: float = 4.0
@export_range(0.0, 20.0, 0.1) var run_speed: float = 6.0
@export_range(0.1, 80.0, 0.1) var acceleration: float = 20.0
@export_range(0.1, 80.0, 0.1) var deceleration: float = 28.0
@export_range(0.0, 1.0, 0.05) var air_control: float = 0.65
@export_range(0.1, 30.0, 0.1) var turn_speed: float = 14.0

@export_group("Salto")
@export_range(0.0, 20.0, 0.1) var jump_velocity: float = 7.5
@export_range(0.0, 80.0, 0.1) var gravity: float = 22.0
@export_range(0.0, 0.5, 0.01) var coyote_time: float = 0.12
@export_range(0.0, 0.5, 0.01) var jump_buffer_time: float = 0.10
@export_range(1.0, 100.0, 0.5) var max_fall_speed: float = 25.0
## Tras un lanzamiento (trampolín) no se puede saltar durante este tiempo, para
## que un salto pulsado justo después no sustituya el impulso por uno menor.
@export_range(0.0, 0.5, 0.01) var launch_lock_time: float = 0.15

@onready var camera_pivot: Node3D = $CameraPivot
## Tras aparecer en un nivel se ignoran los checkpoints durante este tiempo,
## para que el checkpoint inicial no dispare el saltito de alegría.
const CHECKPOINT_CHEER_DELAY: float = 0.5

@onready var visual: Node3D = $Visual
@onready var model: ExplorerModel = get_node_or_null("Visual/Explorer") as ExplorerModel

var _age: float = 0.0

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _launch_lock_timer: float = 0.0


func _ready() -> void:
	floor_snap_length = 0.3
	GameManager.checkpoint_activated.connect(_on_checkpoint_activated)


func _physics_process(delta: float) -> void:
	_update_jump_timers(delta)
	_apply_gravity(delta)
	_try_jump()
	_move_horizontally(delta)
	_face_movement(delta)
	move_and_slide()
	_update_model(delta)


## Impulso vertical externo (trampolín). Conserva la velocidad horizontal.
## Anula el coyote time y el jump buffer, y bloquea el salto durante
## "launch_lock_time": en el paso siguiente el jugador aún cuenta como en el
## suelo y un salto pulsado entonces recortaría el impulso.
func launch(vertical_velocity: float) -> void:
	velocity.y = vertical_velocity
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_launch_lock_timer = launch_lock_time


## true durante el bloqueo de salto que sigue a launch().
func is_launch_locked() -> bool:
	return _launch_lock_timer > 0.0


## Celebración de la meta final: salta con los brazos arriba durante
## "duration" segundos. La llama la meta al tocarla.
func celebrate(duration: float = 1.5) -> void:
	if model != null:
		model.play_celebrate(maxi(roundi(duration / model.celebrate_hop_time), 1))


## Pasa al modelo lo que acaba de ocurrir en este paso de física.
func _update_model(delta: float) -> void:
	_age += delta
	if model == null:
		return
	model.update_visual(delta, Vector2(velocity.x, velocity.z).length(), velocity.y, is_on_floor())
	var invulnerable: bool = GameManager.is_invulnerable()
	if model.is_ghost() != invulnerable:
		model.set_ghost(invulnerable)


func _on_checkpoint_activated(_checkpoint_position: Vector3) -> void:
	if model != null and _age >= CHECKPOINT_CHEER_DELAY:
		model.play_checkpoint()


func _update_jump_timers(delta: float) -> void:
	if _launch_lock_timer > 0.0:
		_launch_lock_timer = maxf(_launch_lock_timer - delta, 0.0)
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		return

	# Coyote time: margen para saltar justo después de dejar una superficie.
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	# Jump buffer: si el jugador pulsa un poco antes de aterrizar, se recuerda.
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _apply_gravity(delta: float) -> void:
	# Recién lanzado aún cuenta como en el suelo: la gravedad ya actúa.
	if is_on_floor() and _launch_lock_timer <= 0.0:
		return

	velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)


func _try_jump() -> void:
	if _launch_lock_timer > 0.0:
		return
	if _jump_buffer_timer <= 0.0 or _coyote_timer <= 0.0:
		return

	velocity.y = jump_velocity
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0


func _move_horizontally(delta: float) -> void:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	# La base de la cámara define "adelante" en el plano horizontal.
	var cam_basis: Basis = camera_pivot.global_transform.basis
	var direction: Vector3 = cam_basis.x * input.x + cam_basis.z * input.y
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		direction = direction.normalized()

	var target_speed: float = run_speed if Input.is_action_pressed("run") else walk_speed
	var target_velocity: Vector3 = direction * target_speed
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var control: float = 1.0 if is_on_floor() else air_control

	if direction.length_squared() > 0.0001:
		horizontal = horizontal.move_toward(target_velocity, acceleration * control * delta)
	elif is_on_floor():
		# En el aire sin input se conserva el impulso (clave para saltos largos).
		horizontal = horizontal.move_toward(Vector3.ZERO, deceleration * delta)

	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _face_movement(delta: float) -> void:
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if horizontal.length_squared() < 0.04:
		return

	# El modelo mira hacia -Z, así que invertimos X y Z para orientarlo.
	# La velocidad está en coordenadas del mundo y "visual" gira dentro del
	# jugador: se resta el giro del propio jugador, que los niveles y los
	# checkpoints dejan orientado (por ejemplo, mirando a +X).
	var target_yaw: float = atan2(-horizontal.x, -horizontal.z) - global_rotation.y
	var weight: float = 1.0 - exp(-turn_speed * delta)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, weight)
