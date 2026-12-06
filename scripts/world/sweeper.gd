@tool
class_name Sweeper
extends Hazard
## Barredora: un poste central sólido y un brazo rojo que gira a ras de suelo.
## El origen del nodo está en el suelo, en el eje del poste.
##
## El brazo va de "post_radius" a "arm_length" del eje, entre "arm_bottom" y
## "arm_top" de altura, y gira a "angular_speed_degrees" grados por segundo.
## Se salta: un salto pasa por encima de 0,7 m durante 0,459 s.
##
## Piezas generadas: Post (StaticBody3D en la capa 1 con su forma y su malla),
## Visual/Rotor/Arm, Visual/Cap (remate del poste), Shape (forma de golpe,
## gira con el brazo) y HitSound.

## Distancia del eje al extremo del brazo.
@export_range(0.5, 10.0, 0.05) var arm_length: float = 3.2:
	set(value):
		arm_length = value
		_rebuild()
@export_range(0.0, 2.0, 0.05) var arm_bottom: float = 0.3:
	set(value):
		arm_bottom = value
		_rebuild()
@export_range(0.1, 3.0, 0.05) var arm_top: float = 0.7:
	set(value):
		arm_top = value
		_rebuild()
## Grosor del brazo (en el sentido del giro).
@export_range(0.05, 1.0, 0.01) var arm_width: float = 0.25:
	set(value):
		arm_width = value
		_rebuild()
## Velocidad de giro. Positiva: de +X hacia -Z (giro antihorario visto desde arriba).
@export_range(-360.0, 360.0, 1.0) var angular_speed_degrees: float = 75.0:
	set(value):
		angular_speed_degrees = value
		_update_pose(get_time())
## Ángulo del brazo en t = 0, medido desde +X.
@export_range(-180.0, 180.0, 1.0) var start_angle_degrees: float = 0.0:
	set(value):
		start_angle_degrees = value
		_update_pose(get_time())

@export_group("Poste")
@export_range(0.1, 1.0, 0.05) var post_radius: float = 0.3:
	set(value):
		post_radius = value
		_rebuild()
@export_range(0.5, 4.0, 0.05) var post_height: float = 1.2:
	set(value):
		post_height = value
		_rebuild()
## Remate del poste (dorado en la ciudadela).
@export var cap_material: Material:
	set(value):
		cap_material = value
		_rebuild()


func get_cycle_duration() -> float:
	if is_zero_approx(angular_speed_degrees):
		return INF
	return 360.0 / absf(angular_speed_degrees)


## Ángulo del brazo (radianes, desde +X) en el instante "time".
func get_angle_at(time: float) -> float:
	return deg_to_rad(start_angle_degrees + angular_speed_degrees * time)


func _build() -> void:
	var post := _ensure("Post", StaticBody3D) as StaticBody3D
	post.collision_layer = 1
	post.collision_mask = 0
	var post_shape := CylinderShape3D.new()
	post_shape.radius = post_radius
	post_shape.height = post_height
	var post_collision := _ensure_shape("Post/Collision", post_shape)
	post_collision.position = Vector3(0.0, post_height * 0.5, 0.0)
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = post_radius
	post_mesh.bottom_radius = post_radius
	post_mesh.height = post_height
	var mesh := _ensure_mesh("Post/Mesh", post_mesh, support_material)
	mesh.position = Vector3(0.0, post_height * 0.5, 0.0)

	_ensure("Visual", Node3D)
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = post_radius * 0.6
	cap_mesh.bottom_radius = post_radius + 0.05
	cap_mesh.height = 0.15
	var cap := _ensure_mesh("Visual/Cap", cap_mesh, cap_material if cap_material != null else support_material)
	cap.position = Vector3(0.0, post_height + 0.075, 0.0)

	_ensure("Visual/Rotor", Node3D)
	var arm := _ensure_mesh("Visual/Rotor/Arm", _box_mesh(_arm_size()), hazard_material)
	arm.position = _arm_center()

	_ensure_shape("Shape", _box_shape(_arm_size()))


func _arm_size() -> Vector3:
	return Vector3(maxf(arm_length - post_radius, 0.1), maxf(arm_top - arm_bottom, 0.05), arm_width)


## Centro del brazo en el marco del rotor (brazo a lo largo de +X).
func _arm_center() -> Vector3:
	return Vector3((arm_length + post_radius) * 0.5, (arm_top + arm_bottom) * 0.5, 0.0)


func _update_pose(time: float) -> void:
	var basis := Basis(Vector3.UP, get_angle_at(time))
	var rotor: Node3D = get_node_or_null("Visual/Rotor") as Node3D
	if rotor != null:
		rotor.basis = basis
	var shape: CollisionShape3D = get_node_or_null("Shape") as CollisionShape3D
	if shape != null:
		shape.transform = Transform3D(basis, basis * _arm_center())
