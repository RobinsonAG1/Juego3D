@tool
class_name Hazard
extends Area3D
## Base de los peligros del Nivel 5 (péndulo, barredora y pinchos).
##
## Mientras is_dangerous() es cierto, el jugador que solape el área pide un
## respawn al GameManager, que lo devuelve al último checkpoint. Durante el
## segundo de invulnerabilidad que sigue a un respawn no golpea, y tras un
## golpe espera "hit_cooldown" antes de volver a contar otro (el jugador sigue
## dentro mientras dura el fundido).
##
## Cada peligro tiene su propio reloj: avanza en _physics_process y empieza en
## "time_offset" segundos. Las subclases solo definen la forma (_build), la
## pose en un instante (_update_pose) y cuándo dañan (is_dangerous_at).
##
## Las piezas se generan en código (sin dueño, no se guardan en la escena).
## Área en la capa de triggers (collision_layer = 4) con máscara 2 (jugador),
## como el resto de sensores.

signal hit(body: Node3D)

const GROUP_NAME: StringName = &"hazards"

## Desfase del reloj del peligro, en segundos. Sirve para desfasar dos
## péndulos o dos trampas de pinchos de un mismo tramo.
@export var time_offset: float = 0.0:
	set(value):
		time_offset = value
		_update_pose(get_time())

## Material rojo de las partes que dañan.
@export var hazard_material: Material:
	set(value):
		hazard_material = value
		_rebuild()
## Material de los soportes (no dañan).
@export var support_material: Material:
	set(value):
		support_material = value
		_rebuild()

@export_group("Golpe")
@export var hit_sound: AudioStream
## Tiempo mínimo entre dos golpes del mismo peligro.
@export_range(0.0, 3.0, 0.05) var hit_cooldown: float = 1.0

var _elapsed: float = 0.0
var _cooldown_left: float = 0.0
var _hit_count: int = 0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = false
	_rebuild()
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP_NAME)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_elapsed += delta
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_advance(get_time())

	if not is_dangerous():
		return
	for body: Node3D in get_overlapping_bodies():
		if _can_hit(body):
			_hit(body)
			return


## Tiempo del reloj del peligro (incluye "time_offset").
func get_time() -> float:
	return _elapsed + time_offset


## Coloca el reloj en "time" (para pruebas y para sincronizar peligros).
func set_time(time: float) -> void:
	_elapsed = time - time_offset
	_update_pose(get_time())


## Duración de un ciclo completo del peligro.
func get_cycle_duration() -> float:
	return 1.0


## true si en el instante "time" del reloj el peligro daña.
func is_dangerous_at(_time: float) -> bool:
	return true


func is_dangerous() -> bool:
	return is_dangerous_at(get_time())


## Golpes que han provocado un respawn (útil para pruebas).
func get_hit_count() -> int:
	return _hit_count


func _can_hit(body: Node3D) -> bool:
	if not body.is_in_group("player"):
		return false
	if _cooldown_left > 0.0:
		return false
	return not GameManager.is_invulnerable()


func _hit(body: Node3D) -> void:
	_cooldown_left = hit_cooldown
	_hit_count += 1
	var sound: AudioStreamPlayer3D = get_node_or_null("HitSound") as AudioStreamPlayer3D
	if sound != null and sound.stream != null:
		sound.global_position = body.global_position
		sound.play()
	hit.emit(body)
	GameManager.request_respawn()


## Avanza la pose un paso de física. Por defecto solo la recoloca; las
## subclases lo amplían para sonidos que dependen del paso anterior.
func _advance(time: float) -> void:
	_update_pose(time)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	_build()
	_ensure_sound("HitSound", hit_sound, Vector3.ZERO, -2.0)
	_update_pose(get_time())


## Crea o actualiza las piezas. Lo implementa cada peligro.
func _build() -> void:
	pass


## Coloca las piezas móviles y la forma de golpe en el instante "time".
func _update_pose(_time: float) -> void:
	pass


# ---------------------------------------------------------------------------
# Utilidades para las subclases
# ---------------------------------------------------------------------------

## Devuelve el hijo "path" (relativo a este nodo) y lo crea si no existe.
func _ensure(path: String, type: Variant) -> Node:
	var node: Node = get_node_or_null(path)
	if node != null:
		return node
	var parent: Node = self
	var slash: int = path.rfind("/")
	if slash >= 0:
		parent = get_node(path.substr(0, slash))
	node = type.new()
	node.name = path.substr(slash + 1)
	parent.add_child(node)
	return node


func _ensure_mesh(path: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := _ensure(path, MeshInstance3D) as MeshInstance3D
	instance.mesh = mesh
	instance.material_override = material
	return instance


func _ensure_shape(path: String, shape: Shape3D) -> CollisionShape3D:
	var collision := _ensure(path, CollisionShape3D) as CollisionShape3D
	collision.shape = shape
	return collision


func _ensure_sound(path: String, stream: AudioStream, at: Vector3, volume: float) -> AudioStreamPlayer3D:
	var sound := _ensure(path, AudioStreamPlayer3D) as AudioStreamPlayer3D
	sound.stream = stream
	sound.position = at
	sound.volume_db = volume
	sound.unit_size = 4.0
	sound.max_distance = 20.0
	return sound


static func _box_mesh(box_size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	return mesh


static func _box_shape(box_size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = box_size
	return shape
