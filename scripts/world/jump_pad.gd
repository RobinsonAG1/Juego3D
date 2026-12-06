@tool
class_name JumpPad
extends Area3D
## Trampolín de hojas (Niveles 4 y 5).
##
## Lanza al jugador hacia arriba a "launch_velocity" y conserva su velocidad
## horizontal. Con 13 m/s el vértice queda a 3,84 m y permite subir 3 m.
##
## El origen del nodo está en la cara superior de la plataforma que lo
## sostiene, en el centro del trampolín. No tiene colisión sólida: se pisa la
## plataforma de debajo y la placa visual solo asoma 2 cm.
##
## Se dispara en cuanto el jugador está en el suelo con los pies dentro de la
## huella ("size" X × Z). Así funciona igual si llega andando que si vuelve a
## caer encima: desde parado se relanza una y otra vez.
##
## Estructura generada: Visual/Plate, Visual/Edge, Shape. Área en la capa 4
## con máscara 2 (jugador), como el resto de sensores.

signal launched(body: Node3D)

const GROUP_NAME: StringName = &"jump_pads"
## Altura del sensor sobre la cara superior.
const SENSOR_HEIGHT: float = 0.5
## Cuánto asoma la placa por encima de la plataforma que la sostiene.
const PLATE_RISE: float = 0.02
## Tolerancia vertical de los pies respecto al origen del trampolín.
const FEET_TOLERANCE: float = 0.15

## Huella del trampolín. Y es el grosor de la placa visual.
@export var size: Vector3 = Vector3(2.0, 0.1, 2.0):
	set(value):
		size = Vector3(maxf(value.x, 0.1), maxf(value.y, 0.02), maxf(value.z, 0.1))
		_refresh()

## Velocidad vertical que recibe el jugador.
@export_range(1.0, 40.0, 0.1) var launch_velocity: float = 13.0
## Tiempo mínimo entre dos lanzamientos del mismo trampolín.
@export_range(0.0, 2.0, 0.05) var cooldown: float = 0.25

@export var surface_material: Material:
	set(value):
		surface_material = value
		_refresh()

@export_group("Borde emisivo")
## Material del borde. Verde lima = trampolín.
@export var edge_material: Material:
	set(value):
		edge_material = value
		_refresh()
@export_range(0.02, 0.3, 0.01) var edge_width: float = 0.1:
	set(value):
		edge_width = maxf(value, 0.01)
		_refresh()

@export_group("Sonido")
@export var launch_sound: AudioStream

var _cooldown_left: float = 0.0
var _launch_count: int = 0
var _tween: Tween


func _ready() -> void:
	_refresh()
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP_NAME)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _cooldown_left > 0.0:
		return

	for body: Node3D in get_overlapping_bodies():
		if _can_launch(body):
			launch_body(body)
			return


## Número de lanzamientos desde que se creó (útil para pruebas).
func get_launch_count() -> int:
	return _launch_count


## true si los pies (origen) de "body" están sobre la huella del trampolín.
func is_over_pad(body: Node3D) -> bool:
	var local: Vector3 = to_local(body.global_position)
	return (
		absf(local.x) <= size.x * 0.5
		and absf(local.z) <= size.z * 0.5
		and local.y >= -FEET_TOLERANCE
		and local.y <= SENSOR_HEIGHT
	)


## Lanza un cuerpo con método launch(). Público para pruebas y scripts.
func launch_body(body: Node3D) -> void:
	if not body.has_method("launch"):
		return
	body.call("launch", launch_velocity)
	_cooldown_left = cooldown
	_launch_count += 1
	_play_sound()
	_squash()
	launched.emit(body)


func _can_launch(body: Node3D) -> bool:
	if not body.is_in_group("player") or not body.has_method("launch"):
		return false
	var character: CharacterBody3D = body as CharacterBody3D
	if character == null or not character.is_on_floor():
		return false
	return is_over_pad(body)


func _play_sound() -> void:
	var sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D
	if sound == null:
		return
	if launch_sound != null:
		sound.stream = launch_sound
	if sound.stream != null:
		sound.play()


## Rebote visual de la placa: se hunde y vuelve.
func _squash() -> void:
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visual.scale = Vector3(1.08, 0.4, 1.08)
	_tween = create_tween()
	_tween.tween_property(visual, "scale", Vector3.ONE, 0.25) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	var plate: MeshInstance3D = get_node_or_null("Visual/Plate") as MeshInstance3D
	if plate != null:
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		plate.mesh = box_mesh
		plate.material_override = surface_material
		plate.position = Vector3(0.0, PLATE_RISE - size.y * 0.5, 0.0)

	var shape: CollisionShape3D = get_node_or_null("Shape") as CollisionShape3D
	if shape != null:
		var box := BoxShape3D.new()
		box.size = Vector3(size.x, SENSOR_HEIGHT, size.z)
		shape.shape = box
		shape.position = Vector3(0.0, SENSOR_HEIGHT * 0.5, 0.0)

	_refresh_edge()


func _refresh_edge() -> void:
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	var edge: MeshInstance3D = visual.get_node_or_null("Edge") as MeshInstance3D
	if edge_material == null:
		if edge != null:
			edge.visible = false
		return

	if edge == null:
		edge = MeshInstance3D.new()
		edge.name = "Edge"
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(edge)

	edge.visible = true
	var edge_height: float = size.y * 0.5
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(size.x + edge_width * 2.0, edge_height, size.z + edge_width * 2.0)
	edge.mesh = box_mesh
	edge.material_override = edge_material
	# El borde queda 1 cm por debajo de la placa: se ve como un marco.
	edge.position = Vector3(0.0, PLATE_RISE - 0.01 - edge_height * 0.5, 0.0)
