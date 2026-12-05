@tool
class_name MovingPlatform
extends AnimatableBody3D
## Plataforma móvil de greybox con pausas en los extremos.
##
## El origen del nodo es el centro de la caja.
## - centered = false: el nodo está en el extremo inicial y viaja hacia "travel".
## - centered = true: el nodo está en el centro y oscila ±travel/2.
##
## "phase" (0..1) desplaza el ciclo completo. phase = 0 empieza en la pausa
## del extremo inicial; phase = 0.5 empieza en la pausa del extremo lejano.
##
## Con "smooth" activo la velocidad pico es 1.5x la media. Para las laterales
## conviene dejarlo desactivado: la deriva máxima es más predecible.

@export var size: Vector3 = Vector3(3.0, 0.5, 3.0):
	set(value):
		size = Vector3(maxf(value.x, 0.05), maxf(value.y, 0.05), maxf(value.z, 0.05))
		_refresh()

@export_group("Movimiento")
## Desplazamiento total desde el extremo inicial (o ±travel/2 si centered).
@export var travel: Vector3 = Vector3(4.0, 0.0, 0.0)
## Velocidad media del tramo, en m/s.
@export_range(0.05, 20.0, 0.05) var speed: float = 1.5
## Tiempo detenido en cada extremo, en segundos.
@export_range(0.0, 5.0, 0.05) var pause_time: float = 1.0
## Fracción del ciclo (0..1) en la que arranca la animación.
@export_range(0.0, 1.0, 0.01) var phase: float = 0.0
@export var centered: bool = false
@export var smooth: bool = false
@export var active: bool = true

@export_group("Materiales")
@export var surface_material: Material:
	set(value):
		surface_material = value
		_refresh()

@export_group("Borde emisivo")
## Material del borde. Violeta = plataforma móvil.
@export var edge_material: Material:
	set(value):
		edge_material = value
		_refresh()
@export_range(0.02, 0.3, 0.01) var edge_width: float = 0.08:
	set(value):
		edge_width = maxf(value, 0.01)
		_refresh()

var _elapsed: float = 0.0
var _base_position: Vector3 = Vector3.ZERO
var _captured: bool = false


func _ready() -> void:
	_refresh()
	_base_position = position
	_captured = true
	_elapsed = 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not _captured or not active:
		return

	_elapsed += delta
	var cycle: float = get_cycle_duration()
	position = _base_position + get_offset_at_time(_elapsed + phase * cycle)


## Duración de un tramo (sin contar las pausas).
func get_travel_duration() -> float:
	return travel.length() / maxf(speed, 0.001)


## Duración del ciclo completo: ida + pausa + vuelta + pausa.
func get_cycle_duration() -> float:
	return 2.0 * (get_travel_duration() + maxf(pause_time, 0.0))


## Desplazamiento local para un instante del ciclo. Es público para poder
## validar la cinemática en las pruebas sin depender de frames reales.
func get_offset_at_time(time: float) -> Vector3:
	var distance: float = travel.length()
	if distance < 0.0001:
		return Vector3.ZERO

	var leg: float = get_travel_duration()
	var wait: float = maxf(pause_time, 0.0)
	var cycle: float = 2.0 * (leg + wait)
	var t: float = fposmod(time, cycle)
	var progress: float = 0.0

	if t < wait:
		progress = 0.0
	elif t < wait + leg:
		progress = _ease((t - wait) / leg)
	elif t < wait + leg + wait:
		progress = 1.0
	else:
		progress = 1.0 - _ease((t - wait - leg - wait) / leg)

	var offset: Vector3 = travel.normalized() * distance * progress
	if centered:
		offset -= travel * 0.5
	return offset


func _ease(value: float) -> float:
	var x: float = clampf(value, 0.0, 1.0)
	if not smooth:
		return x
	return x * x * (3.0 - 2.0 * x)


func _refresh() -> void:
	var mesh_instance: MeshInstance3D = get_node_or_null("Mesh") as MeshInstance3D
	if mesh_instance != null:
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		mesh_instance.mesh = box_mesh
		mesh_instance.material_override = surface_material

	var collision: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		collision.shape = box_shape

	_refresh_edge()


func _refresh_edge() -> void:
	var edge: MeshInstance3D = get_node_or_null("Edge") as MeshInstance3D
	if edge_material == null:
		if edge != null:
			edge.visible = false
		return

	if edge == null:
		edge = MeshInstance3D.new()
		edge.name = "Edge"
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(edge)

	edge.visible = true
	var edge_height: float = minf(0.06, size.y * 0.25)
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(
		size.x + edge_width * 2.0,
		edge_height,
		size.z + edge_width * 2.0
	)
	edge.mesh = box_mesh
	edge.material_override = edge_material
	edge.position = Vector3(0.0, size.y * 0.5 - edge_height * 0.5, 0.0)
