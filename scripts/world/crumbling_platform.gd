@tool
class_name CrumblingPlatform
extends StaticBody3D
## Plataforma frágil de cuarzo (Nivel 3).
##
## Al pisarla tiembla durante "collapse_delay" segundos, después pierde la
## colisión y se hunde. Vuelve a aparecer tras "respawn_time" segundos. Al
## reaparecer el jugador (GameManager.respawn_finished) se restaura al instante
## para que nunca encuentre un tramo roto.
##
## El origen del nodo es el centro de la caja. Solo se mueve el nodo "Visual":
## el cuerpo físico no se desplaza, así que el temblor no empuja al jugador.
##
## Estructura generada: Visual/Mesh, Visual/Edge, Collision, Sensor/Shape.

signal crumble_started
signal collapsed
signal restored

enum State { IDLE, SHAKING, COLLAPSED }

const GROUP_NAME: StringName = &"crumbling_platforms"
## Altura del sensor que detecta al jugador sobre la cara superior.
const SENSOR_HEIGHT: float = 0.3

@export var size: Vector3 = Vector3(3.0, 0.5, 3.0):
	set(value):
		size = Vector3(maxf(value.x, 0.05), maxf(value.y, 0.05), maxf(value.z, 0.05))
		_refresh()

@export var surface_material: Material:
	set(value):
		surface_material = value
		_refresh()

@export_group("Borde emisivo")
## Material del borde. Cian = plataforma frágil.
@export var edge_material: Material:
	set(value):
		edge_material = value
		_refresh()
@export_range(0.02, 0.3, 0.01) var edge_width: float = 0.08:
	set(value):
		edge_width = maxf(value, 0.01)
		_refresh()

@export_group("Tiempos")
## Segundos desde que se pisa hasta que pierde la colisión.
@export_range(0.1, 5.0, 0.05) var collapse_delay: float = 0.7
## Duración de la caída visual (la colisión ya está desactivada).
@export_range(0.05, 2.0, 0.05) var fall_time: float = 0.3
## Distancia que se hunde la malla al caer.
@export_range(0.0, 5.0, 0.1) var fall_distance: float = 1.0
## Segundos que permanece rota antes de volver.
@export_range(0.1, 20.0, 0.1) var respawn_time: float = 3.0
## Duración del fundido de reaparición.
@export_range(0.0, 2.0, 0.05) var restore_time: float = 0.3
## Amplitud del temblor de aviso.
@export_range(0.0, 0.3, 0.01) var shake_amplitude: float = 0.05
## Se restaura al instante cuando el jugador reaparece en un checkpoint.
@export var reset_on_respawn: bool = true

@export_group("Sonido")
@export var crumble_sound: AudioStream

var _state: State = State.IDLE
var _timer: float = 0.0
var _shake_time: float = 0.0
var _tween: Tween


func _ready() -> void:
	_refresh()
	if Engine.is_editor_hint():
		return

	add_to_group(GROUP_NAME)
	var sensor: Area3D = get_node_or_null("Sensor") as Area3D
	if sensor != null and not sensor.body_entered.is_connected(_on_sensor_body_entered):
		sensor.body_entered.connect(_on_sensor_body_entered)
	if reset_on_respawn and not GameManager.respawn_finished.is_connected(reset):
		GameManager.respawn_finished.connect(reset)


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	if GameManager.respawn_finished.is_connected(reset):
		GameManager.respawn_finished.disconnect(reset)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	match _state:
		State.SHAKING:
			_timer -= delta
			_shake_time += delta
			_apply_shake()
			if _timer <= 0.0:
				_collapse()
		State.COLLAPSED:
			_timer -= delta
			if _timer <= 0.0:
				if _player_on_top():
					# No reaparece dentro del jugador: lo reintenta en el
					# siguiente paso de física.
					_timer = 0.0
				else:
					_restore(true)


func get_state() -> State:
	return _state


## true mientras la plataforma tiene colisión (reposo o temblando).
func is_solid() -> bool:
	return _state != State.COLLAPSED


## Empieza el temblor. Lo llama el sensor; es público para las pruebas.
func trigger() -> void:
	if _state != State.IDLE:
		return
	_state = State.SHAKING
	_timer = collapse_delay
	_shake_time = 0.0
	_play_sound()
	crumble_started.emit()


## Vuelve al estado inicial al momento, sin fundido.
func reset() -> void:
	if _state == State.IDLE:
		return
	_restore(false)


func _on_sensor_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		trigger()


func _apply_shake() -> void:
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	var t: float = _shake_time
	visual.position = Vector3(
		sin(t * 61.0) * shake_amplitude,
		0.0,
		cos(t * 47.0) * shake_amplitude
	)


func _collapse() -> void:
	_state = State.COLLAPSED
	_timer = respawn_time
	_set_collision_enabled(false)

	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual != null:
		_kill_tween()
		visual.position = Vector3.ZERO
		_tween = create_tween()
		_tween.tween_property(visual, "position:y", -fall_distance, fall_time)
		_tween.parallel().tween_property(visual, "scale", Vector3.ONE * 0.6, fall_time)
		_tween.tween_callback(func() -> void: visual.visible = false)
	collapsed.emit()


func _restore(animated: bool) -> void:
	_state = State.IDLE
	_timer = 0.0
	_shake_time = 0.0
	_set_collision_enabled(true)

	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual != null:
		_kill_tween()
		visual.visible = true
		visual.position = Vector3.ZERO
		if animated and restore_time > 0.0:
			visual.scale = Vector3.ONE * 0.6
			_tween = create_tween()
			_tween.tween_property(visual, "scale", Vector3.ONE, restore_time)
		else:
			visual.scale = Vector3.ONE
	restored.emit()


func _set_collision_enabled(enabled: bool) -> void:
	var collision: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		collision.set_deferred("disabled", not enabled)


func _player_on_top() -> bool:
	var sensor: Area3D = get_node_or_null("Sensor") as Area3D
	if sensor == null:
		return false
	for body: Node3D in sensor.get_overlapping_bodies():
		if body.is_in_group("player"):
			return true
	return false


func _play_sound() -> void:
	var sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D
	if sound == null:
		return
	if crumble_sound != null:
		sound.stream = crumble_sound
	if sound.stream != null:
		sound.play()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _refresh() -> void:
	var mesh_instance: MeshInstance3D = get_node_or_null("Visual/Mesh") as MeshInstance3D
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

	var sensor_shape: CollisionShape3D = get_node_or_null("Sensor/Shape") as CollisionShape3D
	if sensor_shape != null:
		var sensor_box := BoxShape3D.new()
		sensor_box.size = Vector3(size.x, SENSOR_HEIGHT, size.z)
		sensor_shape.shape = sensor_box
		sensor_shape.position = Vector3(0.0, size.y * 0.5 + SENSOR_HEIGHT * 0.5, 0.0)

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
