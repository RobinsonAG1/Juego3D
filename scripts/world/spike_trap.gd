@tool
class_name SpikeTrap
extends Hazard
## Trampa de pinchos que ocupa una casilla de laberinto. El origen del nodo
## está en el suelo, en el centro de la casilla. No tiene colisión sólida: se
## pisa el suelo de debajo.
##
## Ciclo (t = 0 al empezar): abajo "down_time" → aviso "warning_time" (los
## pinchos asoman "warning_rise") → arriba "up_time". Solo daña arriba.
##
## Piezas generadas: Visual/Plate (rejilla), Visual/Edge (marco rojo),
## Visual/Spikes/Spike_i_j, Shape (forma de golpe, siempre activa; el daño lo
## decide el estado), Sound (al subir) y HitSound.

enum State { DOWN, WARNING, UP }

## Huella de la trampa (X × Z) y altura de los pinchos (Y).
@export var size: Vector3 = Vector3(3.0, 0.6, 3.0):
	set(value):
		size = Vector3(maxf(value.x, 0.5), maxf(value.y, 0.1), maxf(value.z, 0.5))
		_rebuild()
## Margen de la forma de golpe respecto a la huella, por cada lado.
@export_range(0.0, 1.0, 0.05) var hit_inset: float = 0.25:
	set(value):
		hit_inset = value
		_rebuild()
@export_range(1, 8, 1) var spikes_per_side: int = 4:
	set(value):
		spikes_per_side = value
		_rebuild()

@export_group("Ciclo")
@export_range(0.1, 10.0, 0.05) var down_time: float = 1.6
@export_range(0.0, 5.0, 0.05) var warning_time: float = 0.4
@export_range(0.1, 10.0, 0.05) var up_time: float = 1.0
## Cuánto asoman los pinchos durante el aviso.
@export_range(0.0, 0.5, 0.01) var warning_rise: float = 0.1

@export_group("Sonido")
@export var rise_sound: AudioStream

## Tiempo que tardan los pinchos en subir o bajar (solo visual).
const MOVE_TIME: float = 0.08
const PLATE_HEIGHT: float = 0.04
const EDGE_WIDTH: float = 0.1

var _last_state: State = State.DOWN


func get_cycle_duration() -> float:
	return down_time + warning_time + up_time


func get_state_at(time: float) -> State:
	var t: float = fposmod(time, get_cycle_duration())
	if t < down_time:
		return State.DOWN
	if t < down_time + warning_time:
		return State.WARNING
	return State.UP


func get_state() -> State:
	return get_state_at(get_time())


func is_dangerous_at(time: float) -> bool:
	return get_state_at(time) == State.UP


## Altura de la base de los pinchos en el instante "time" (0 = del todo
## arriba, -size.y = escondidos bajo el suelo).
func get_spike_offset_at(time: float) -> float:
	var t: float = fposmod(time, get_cycle_duration())
	var hidden: float = -size.y
	var warned: float = -size.y + warning_rise
	var warn_start: float = down_time
	var up_start: float = down_time + warning_time
	if t < MOVE_TIME:
		# Bajan al empezar el ciclo.
		return lerpf(0.0, hidden, t / MOVE_TIME)
	if t < warn_start:
		return hidden
	if t < up_start:
		return lerpf(hidden, warned, clampf((t - warn_start) / MOVE_TIME, 0.0, 1.0))
	return lerpf(warned, 0.0, clampf((t - up_start) / MOVE_TIME, 0.0, 1.0))


func _build() -> void:
	_ensure("Visual", Node3D)
	var plate := _ensure_mesh("Visual/Plate", _box_mesh(Vector3(size.x, PLATE_HEIGHT, size.z)), support_material)
	plate.position = Vector3(0.0, PLATE_HEIGHT * 0.5, 0.0)
	# Marco rojo que asoma EDGE_WIDTH alrededor de la rejilla.
	var edge := _ensure_mesh("Visual/Edge",
		_box_mesh(Vector3(size.x + EDGE_WIDTH * 2.0, PLATE_HEIGHT * 0.5, size.z + EDGE_WIDTH * 2.0)), hazard_material)
	edge.position = Vector3(0.0, PLATE_HEIGHT * 0.25, 0.0)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var spikes := _ensure("Visual/Spikes", Node3D) as Node3D
	for child: Node in spikes.get_children():
		child.free()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	var step_x: float = size.x / float(spikes_per_side)
	var step_z: float = size.z / float(spikes_per_side)
	cone.bottom_radius = minf(step_x, step_z) * 0.32
	cone.height = size.y
	for i: int in spikes_per_side:
		for j: int in spikes_per_side:
			var spike := MeshInstance3D.new()
			spike.name = "Spike_%d_%d" % [i, j]
			spike.mesh = cone
			spike.material_override = hazard_material
			spike.position = Vector3(
				-size.x * 0.5 + step_x * (float(i) + 0.5),
				size.y * 0.5,
				-size.z * 0.5 + step_z * (float(j) + 0.5))
			spikes.add_child(spike)

	var hit_size := Vector3(maxf(size.x - hit_inset * 2.0, 0.1), size.y, maxf(size.z - hit_inset * 2.0, 0.1))
	var shape := _ensure_shape("Shape", _box_shape(hit_size))
	shape.position = Vector3(0.0, size.y * 0.5, 0.0)
	_ensure_sound("Sound", rise_sound, Vector3(0.0, 0.3, 0.0), -4.0)


func _update_pose(time: float) -> void:
	var spikes: Node3D = get_node_or_null("Visual/Spikes") as Node3D
	if spikes != null:
		spikes.position = Vector3(0.0, get_spike_offset_at(time), 0.0)


func _advance(time: float) -> void:
	_update_pose(time)
	var state: State = get_state_at(time)
	if state == State.UP and _last_state != State.UP:
		var sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D
		if sound != null and sound.stream != null:
			sound.play()
	_last_state = state
