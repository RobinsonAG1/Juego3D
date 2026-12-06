@tool
class_name Gate
extends StaticBody3D
## Rastrillo de barrotes (Nivel 3). Bloquea un pasillo hasta que una palanca
## lo abre; entonces se hunde en el suelo y deja de colisionar.
##
## El origen del nodo está a ras de suelo, en el centro del hueco.
## Sin rotar, el rastrillo ocupa el eje X (ancho) y bloquea el paso en Z
## (pasillo norte-sur). Con yaw = 90° bloquea un pasillo este-oeste.
##
## Estructura: Visual/Bars (generado), Collision, Light, Sound.

signal opened

## Ancho (X), alto (Y) y grosor (Z) del rastrillo.
@export var size: Vector3 = Vector3(3.0, 2.5, 0.3):
	set(value):
		size = Vector3(maxf(value.x, 0.1), maxf(value.y, 0.1), maxf(value.z, 0.05))
		_refresh()
@export_range(2, 20, 1) var bar_count: int = 7:
	set(value):
		bar_count = maxi(value, 2)
		_refresh()
@export var bar_material: Material:
	set(value):
		bar_material = value
		_refresh()

@export_group("Apertura")
## Distancia que se hunde al abrirse.
@export_range(0.0, 5.0, 0.1) var open_depth: float = 2.6
## Segundos que tarda en abrirse. La colisión se quita al terminar.
@export_range(0.05, 5.0, 0.05) var open_time: float = 1.2
@export var start_open: bool = false

@export_group("Indicador")
@export var closed_color: Color = Color(1.0, 0.6, 0.1)
@export var open_color: Color = Color(0.3, 1.0, 0.4)

@export_group("Sonido")
@export var open_sound: AudioStream

var _open: bool = false
var _passable: bool = false
var _tween: Tween


func _ready() -> void:
	_refresh()
	if Engine.is_editor_hint():
		return
	add_to_group(&"gates")
	if start_open:
		_set_open_instant()
	else:
		_apply_indicator()


## true en cuanto se ordena la apertura.
func is_open() -> bool:
	return _open


## true cuando la colisión ya está desactivada y se puede pasar.
func is_passable() -> bool:
	return _passable


func open() -> void:
	if _open:
		return
	_open = true
	_apply_indicator()
	_play_sound()
	opened.emit()

	var visual: Node3D = get_node_or_null("Visual") as Node3D
	_kill_tween()
	if visual == null or open_time <= 0.0:
		_finish_open()
		return
	_tween = create_tween()
	_tween.tween_property(visual, "position:y", -open_depth, open_time)
	_tween.tween_callback(_finish_open)


## Vuelve a cerrarlo al instante (útil para pruebas y reinicios).
func close() -> void:
	_kill_tween()
	_open = false
	_passable = false
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual != null:
		visual.position = Vector3.ZERO
		visual.visible = true
	_set_collision_enabled(true)
	_apply_indicator()


func _finish_open() -> void:
	_passable = true
	_set_collision_enabled(false)
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual != null and open_depth >= size.y:
		visual.visible = false


func _set_open_instant() -> void:
	_open = true
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual != null:
		visual.position.y = -open_depth
	_finish_open()
	_apply_indicator()


func _set_collision_enabled(enabled: bool) -> void:
	var collision: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		collision.set_deferred("disabled", not enabled)


func _apply_indicator() -> void:
	var light: OmniLight3D = get_node_or_null("Light") as OmniLight3D
	if light != null:
		light.light_color = open_color if _open else closed_color


func _play_sound() -> void:
	var sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D
	if sound == null:
		return
	if open_sound != null:
		sound.stream = open_sound
	if sound.stream != null:
		sound.play()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _refresh() -> void:
	var collision: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		collision.shape = box_shape
		collision.position = Vector3(0.0, size.y * 0.5, 0.0)

	var light: OmniLight3D = get_node_or_null("Light") as OmniLight3D
	if light != null:
		light.position = Vector3(0.0, size.y + 0.3, 0.0)

	_build_bars()


func _build_bars() -> void:
	var visual: Node3D = get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	var bars: Node3D = visual.get_node_or_null("Bars") as Node3D
	if bars == null:
		bars = Node3D.new()
		bars.name = "Bars"
		visual.add_child(bars)
	for child: Node in bars.get_children():
		bars.remove_child(child)
		child.queue_free()

	var bar_width: float = 0.12
	var spacing: float = (size.x - bar_width) / float(bar_count - 1)
	for i: int in bar_count:
		var bar := MeshInstance3D.new()
		bar.name = "Bar%d" % i
		var mesh := BoxMesh.new()
		mesh.size = Vector3(bar_width, size.y, bar_width)
		bar.mesh = mesh
		bar.material_override = bar_material
		bar.position = Vector3(-size.x * 0.5 + bar_width * 0.5 + spacing * i, size.y * 0.5, 0.0)
		bars.add_child(bar)

	for j: int in 2:
		var cross := MeshInstance3D.new()
		cross.name = "Cross%d" % j
		var cross_mesh := BoxMesh.new()
		cross_mesh.size = Vector3(size.x, 0.12, minf(size.z, 0.16))
		cross.mesh = cross_mesh
		cross.material_override = bar_material
		cross.position = Vector3(0.0, 0.4 if j == 0 else size.y - 0.3, 0.0)
		bars.add_child(cross)
