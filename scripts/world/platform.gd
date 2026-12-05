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

@export_group("Borde emisivo")
## Material del borde. Si se deja vacío, la plataforma no genera borde.
@export var edge_material: Material:
	set(value):
		edge_material = value
		_refresh()
@export_range(0.02, 0.3, 0.01) var edge_width: float = 0.08:
	set(value):
		edge_width = maxf(value, 0.01)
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

	_refresh_edge()


## Crea un borde fino y emisivo alrededor de la cara superior. No tiene colisión.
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
