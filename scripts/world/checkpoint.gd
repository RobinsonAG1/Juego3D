class_name Checkpoint
extends Area3D
## Punto de control. Al tocarlo, el GameManager guarda esta posición como
## punto de reaparición. El origen debe quedar a ras de suelo.
##
## Capas: 3 = triggers, máscara = 2 (jugador).

signal activated

@export var one_shot: bool = true
@export var active_material: Material
@export var inactive_material: Material

var _active: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_visual()


func _on_body_entered(body: Node3D) -> void:
	if _active and one_shot:
		return
	if not body.is_in_group("player"):
		return

	GameManager.set_checkpoint(global_transform)
	activated.emit()

	if not _active:
		_active = true
		_apply_visual()


func _apply_visual() -> void:
	var mesh_instance: MeshInstance3D = get_node_or_null("Mesh") as MeshInstance3D
	if mesh_instance == null:
		return
	mesh_instance.material_override = active_material if _active else inactive_material
