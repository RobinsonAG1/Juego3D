@tool
class_name KillZone
extends Area3D
## Zona de caída. Al entrar el jugador, pide al GameManager un respawn.
##
## Capas: 3 = triggers, máscara = 2 (jugador). El origen del nodo es el centro
## de la caja; colócala por debajo del suelo jugable.

@export var size: Vector3 = Vector3(40.0, 2.0, 40.0):
	set(value):
		size = Vector3(maxf(value.x, 0.1), maxf(value.y, 0.1), maxf(value.z, 0.1))
		_refresh()


func _ready() -> void:
	_refresh()
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		GameManager.request_respawn()


func _refresh() -> void:
	var collision: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		collision.shape = box_shape

	var mesh_instance: MeshInstance3D = get_node_or_null("Mesh") as MeshInstance3D
	if mesh_instance != null:
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		mesh_instance.mesh = box_mesh
