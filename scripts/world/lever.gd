class_name Lever
extends Area3D
## Palanca de laberinto (Nivel 3). Se activa al tocarla (no hay acción
## "interactuar" en el InputMap) y abre los rastrillos enlazados.
##
## Mientras está sin activar proyecta un haz de luz alto, visible por encima de
## los muros, que sirve de guía sin texto. Es de un solo uso y no se reinicia
## al reaparecer el jugador.
##
## El origen está a ras de suelo. Capas: 3 = triggers, máscara = 2 (jugador).
## Estructura: Base, Pivot/Handle, Pivot/Knob, Light, Beam, Collision, Sound.

signal activated

## Rastrillos que abre esta palanca (rutas relativas a la palanca).
@export var targets: Array[NodePath] = []
@export var idle_material: Material
@export var active_material: Material
@export var activation_sound: AudioStream
## Ángulo de la maneta en reposo (negativo) y activada (positivo).
@export_range(0.0, 90.0, 1.0) var handle_angle: float = 50.0
@export_range(0.05, 2.0, 0.05) var throw_time: float = 0.25
@export var idle_color: Color = Color(1.0, 0.65, 0.1)
@export var active_color: Color = Color(0.3, 1.0, 0.4)

var _activated: bool = false
var _linked: Array[Gate] = []


func _ready() -> void:
	add_to_group(&"levers")
	body_entered.connect(_on_body_entered)
	var pivot: Node3D = get_node_or_null("Pivot") as Node3D
	if pivot != null:
		pivot.rotation_degrees.z = -handle_angle
	_apply_visual()


func is_activated() -> bool:
	return _activated


## Enlaza un rastrillo desde código (por ejemplo, desde el constructor del
## laberinto), además de los de "targets".
func link_gate(gate: Gate) -> void:
	if gate != null and not _linked.has(gate):
		_linked.append(gate)


## Todos los rastrillos enlazados, por ruta o por código.
func get_gates() -> Array[Gate]:
	var gates: Array[Gate] = []
	for path: NodePath in targets:
		var gate: Gate = get_node_or_null(path) as Gate
		if gate != null and not gates.has(gate):
			gates.append(gate)
	for gate: Gate in _linked:
		if is_instance_valid(gate) and not gates.has(gate):
			gates.append(gate)
	return gates


func activate() -> void:
	if _activated:
		return
	_activated = true
	_apply_visual()
	_play_sound()

	var pivot: Node3D = get_node_or_null("Pivot") as Node3D
	if pivot != null:
		var tween: Tween = create_tween()
		tween.tween_property(pivot, "rotation_degrees:z", handle_angle, throw_time)

	for gate: Gate in get_gates():
		gate.open()
	activated.emit()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		activate()


func _apply_visual() -> void:
	var material: Material = active_material if _activated else idle_material
	for path: String in ["Pivot/Handle", "Pivot/Knob"]:
		var mesh_instance: MeshInstance3D = get_node_or_null(path) as MeshInstance3D
		if mesh_instance != null and material != null:
			mesh_instance.material_override = material

	var light: OmniLight3D = get_node_or_null("Light") as OmniLight3D
	if light != null:
		light.light_color = active_color if _activated else idle_color

	var beam: Node3D = get_node_or_null("Beam") as Node3D
	if beam != null:
		beam.visible = not _activated


func _play_sound() -> void:
	var sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D
	if sound == null:
		return
	if activation_sound != null:
		sound.stream = activation_sound
	if sound.stream != null:
		sound.play()
