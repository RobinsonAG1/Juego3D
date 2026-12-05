@tool
class_name LevelRamp
extends StaticBody3D
## Rampa de greybox configurable.
##
## El origen está en el borde bajo, centrado en el ancho. La rampa sube hacia
## +X local: "run" es el avance horizontal y "rise" la altura ganada.
## Para orientarla en el nivel, gira el nodo en Y; no toques rotation.z.

@export var run: float = 5.0:
	set(value):
		run = maxf(value, 0.1)
		_refresh()

@export var rise: float = 2.0:
	set(value):
		rise = maxf(value, 0.0)
		_refresh()

@export var width: float = 3.0:
	set(value):
		width = maxf(value, 0.1)
		_refresh()

@export var thickness: float = 0.4:
	set(value):
		thickness = maxf(value, 0.05)
		_refresh()

@export var surface_material: Material:
	set(value):
		surface_material = value
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	var length: float = sqrt(run * run + rise * rise)
	var angle: float = atan2(rise, run)
	rotation.z = angle

	var mesh_instance: MeshInstance3D = get_node_or_null("Mesh") as MeshInstance3D
	if mesh_instance != null:
		var box_mesh := BoxMesh.new()
		box_mesh.size = Vector3(length, thickness, width)
		mesh_instance.mesh = box_mesh
		# La cara superior de la caja pasa por el origen y por (run, rise).
		mesh_instance.position = Vector3(length * 0.5, -thickness * 0.5, 0.0)
		mesh_instance.material_override = surface_material

	var collision: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D
	if collision != null:
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(length, thickness, width)
		collision.shape = box_shape
		collision.position = Vector3(length * 0.5, -thickness * 0.5, 0.0)
