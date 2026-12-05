class_name ThirdPersonCamera
extends Node3D

## Rig de cámara en tercera persona.
##
## El nodo padre (Player) solo se mueve; el yaw vive en este nodo y el pitch
## en el SpringArm3D. El SpringArm3D aporta la colisión de cámara.
##
## Controles: ratón (capturado) o stick derecho. Esc libera el ratón,
## clic izquierdo lo vuelve a capturar.

@export_group("Entrada")
@export_range(0.0001, 0.01, 0.0001) var mouse_sensitivity: float = 0.0022
@export_range(0.1, 10.0, 0.1) var stick_sensitivity: float = 2.4
@export_range(1.0, 60.0, 1.0) var smoothing: float = 22.0

@export_group("Límites")
@export_range(-89.0, 0.0, 1.0) var min_pitch_degrees: float = -65.0
@export_range(0.0, 89.0, 1.0) var max_pitch_degrees: float = 20.0

@onready var spring_arm: SpringArm3D = $SpringArm3D

var _yaw: float = 0.0
var _pitch: float = 0.0
var _yaw_target: float = 0.0
var _pitch_target: float = 0.0


func _ready() -> void:
	_yaw = rotation.y
	_pitch = spring_arm.rotation.x
	_yaw_target = _yaw
	_pitch_target = _pitch

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Evita que el brazo colisione con el propio cuerpo del jugador.
	var body: CollisionObject3D = get_parent() as CollisionObject3D
	if body != null:
		spring_arm.add_excluded_object(body.get_rid())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	if event is InputEventMouseButton:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_yaw_target -= motion.relative.x * mouse_sensitivity
		_pitch_target -= motion.relative.y * mouse_sensitivity
		_clamp_pitch()


func _process(delta: float) -> void:
	# Stick derecho: velocidad angular constante y suavizada.
	var look: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look.length_squared() > 0.0:
		_yaw_target -= look.x * stick_sensitivity * delta
		_pitch_target -= look.y * stick_sensitivity * delta
		_clamp_pitch()

	# Suavizado independiente de los FPS.
	var weight: float = 1.0 - exp(-smoothing * delta)
	_yaw = lerp_angle(_yaw, _yaw_target, weight)
	_pitch = lerpf(_pitch, _pitch_target, weight)

	rotation.y = _yaw
	spring_arm.rotation.x = _pitch


func _clamp_pitch() -> void:
	_pitch_target = clampf(
		_pitch_target,
		deg_to_rad(min_pitch_degrees),
		deg_to_rad(max_pitch_degrees)
	)
