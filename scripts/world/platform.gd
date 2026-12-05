@tool
class_name LevelPlatform
extends StaticBody3D
## Plataforma de greybox configurable.
##
## El origen del nodo está en el centro de la caja. Cambiar "size" en el
## Inspector reconstruye malla y colisión al instante, también en el editor.

@export var size: Vector3 = Vector3(3.0, 0.5, 3.0):
	set(value):
		size = Vector3(maxf(value.x, 0.05), maxf(value.y, 0.05), maxf(value.z, 0.05))
		_refresh()

@export var surface_material: Material:
	set(value):
		surface_material = value
		_refresh()


func _ready() -> void:
	_refresh()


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
