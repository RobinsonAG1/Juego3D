@tool
class_name Pendulum
extends Hazard
## Péndulo: una hoja roja colgada de un brazo que oscila en el plano YZ local
## (gira alrededor del eje X). El origen del nodo está en el suelo, bajo el
## pivote; el jugador cruza la franja de la hoja avanzando en X.
##
## Ángulo: amplitude · sin(2π · t / period). Pasa por el centro dos veces por
## periodo; cerca del centro la hoja barre la franja y fuera de ella deja el
## paso libre.
##
## Piezas generadas: Visual/Mount (soporte del pivote), Visual/Pivot/Arm,
## Visual/Pivot/Blade, Shape (forma de golpe, sigue a la hoja), Sound
## (soplido al pasar por el centro) y HitSound.

## Altura del pivote sobre el suelo.
@export_range(1.0, 15.0, 0.1) var pivot_height: float = 5.5:
	set(value):
		pivot_height = value
		_rebuild()
## Distancia del pivote al centro de la hoja.
@export_range(0.5, 12.0, 0.1) var arm_length: float = 4.5:
	set(value):
		arm_length = value
		_rebuild()
## Ángulo máximo a cada lado de la vertical.
@export_range(5.0, 89.0, 1.0) var amplitude_degrees: float = 60.0:
	set(value):
		amplitude_degrees = value
		_update_pose(get_time())
## Tiempo de una oscilación completa (ida y vuelta).
@export_range(0.5, 10.0, 0.05) var period: float = 2.4:
	set(value):
		period = maxf(value, 0.1)
		_update_pose(get_time())
## Hoja: X = grosor (a lo largo del paso), Y = alto, Z = ancho (en el sentido
## de la oscilación).
@export var blade_size: Vector3 = Vector3(0.3, 1.2, 1.2):
	set(value):
		blade_size = Vector3(maxf(value.x, 0.05), maxf(value.y, 0.05), maxf(value.z, 0.05))
		_rebuild()

@export_group("Sonido")
@export var whoosh_sound: AudioStream

const ARM_RADIUS: float = 0.06
const MOUNT_SIZE: float = 0.7

var _last_angle: float = 0.0


func get_cycle_duration() -> float:
	return period


## Ángulo (radianes) en el instante "time".
func get_angle_at(time: float) -> float:
	return deg_to_rad(amplitude_degrees) * sin(TAU * time / period)


## Centro de la hoja, en coordenadas locales, en el instante "time".
func get_blade_position_at(time: float) -> Vector3:
	var basis := Basis(Vector3.RIGHT, get_angle_at(time))
	return Vector3(0.0, pivot_height, 0.0) + basis * Vector3(0.0, -arm_length, 0.0)


## Punto más bajo de la hoja (en la vertical) sobre el suelo.
func get_lowest_clearance() -> float:
	return pivot_height - arm_length - blade_size.y * 0.5


func _build() -> void:
	_ensure("Visual", Node3D)
	var mount := _ensure_mesh("Visual/Mount", _box_mesh(Vector3.ONE * MOUNT_SIZE), support_material)
	mount.position = Vector3(0.0, pivot_height, 0.0)
	var pivot := _ensure("Visual/Pivot", Node3D) as Node3D
	pivot.position = Vector3(0.0, pivot_height, 0.0)

	var arm_mesh := CylinderMesh.new()
	arm_mesh.top_radius = ARM_RADIUS
	arm_mesh.bottom_radius = ARM_RADIUS
	arm_mesh.height = arm_length
	var arm := _ensure_mesh("Visual/Pivot/Arm", arm_mesh, support_material)
	arm.position = Vector3(0.0, -arm_length * 0.5, 0.0)

	var blade := _ensure_mesh("Visual/Pivot/Blade", _box_mesh(blade_size), hazard_material)
	blade.position = Vector3(0.0, -arm_length, 0.0)

	_ensure_shape("Shape", _box_shape(blade_size))
	_ensure_sound("Sound", whoosh_sound, Vector3(0.0, pivot_height - arm_length, 0.0), -6.0)


func _update_pose(time: float) -> void:
	var angle: float = get_angle_at(time)
	var pivot: Node3D = get_node_or_null("Visual/Pivot") as Node3D
	if pivot != null:
		pivot.rotation = Vector3(angle, 0.0, 0.0)
	var shape: CollisionShape3D = get_node_or_null("Shape") as CollisionShape3D
	if shape != null:
		shape.transform = Transform3D(Basis(Vector3.RIGHT, angle), get_blade_position_at(time))


func _advance(time: float) -> void:
	_update_pose(time)
	var angle: float = get_angle_at(time)
	# Soplido cada vez que la hoja cruza la vertical.
	if signf(angle) != signf(_last_angle) and _last_angle != 0.0:
		var sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D
		if sound != null and sound.stream != null:
			sound.play()
	_last_angle = angle
