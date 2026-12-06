@tool
class_name DecorClouds
extends DecorProp
## Banco de nubes: esferas aplastadas en un solo MultiMesh (una llamada de
## dibujo para todas). Derivan despacio desde el shader.
## Sirve de "mar de nubes" bajo un parkour o de nubes lejanas en el cielo.

const CLOUD_MATERIAL: Material = preload("res://assets/materials/decor/mat_decor_cloud.tres")
const MULTIMESH_NODE: String = "Clouds"

@export_range(1, 200) var count: int = 24
## Volumen (centrado en el nodo) donde se reparten las nubes.
@export var area: Vector3 = Vector3(40.0, 2.0, 20.0)
@export var puff_radii: Vector3 = Vector3(2.4, 0.7, 1.6)
@export var scale_range: Vector2 = Vector2(0.7, 1.5)
@export var cloud_color: Color = Color("#F2F2EE")

var _multimesh_instance: MultiMeshInstance3D


func _theme_colors() -> Dictionary:
	return {"cloud_color": "cloud"}


func rebuild() -> void:
	var key: String = "clouds|%s|%s" % [var_to_str(puff_radii), cloud_color.to_html()]
	var mesh: ArrayMesh = _mesh_cache.get(key) as ArrayMesh
	if mesh == null:
		var builder := DecorMeshBuilder.new()
		builder.blob(Transform3D.IDENTITY, puff_radii, cloud_color, DecorMeshBuilder.SURFACE_OPAQUE, null, 0.0, 6, 3)
		mesh = builder.commit()
		_mesh_cache[key] = mesh

	if _multimesh_instance == null:
		_multimesh_instance = MultiMeshInstance3D.new()
		_multimesh_instance.name = MULTIMESH_NODE
		_multimesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_multimesh_instance.material_override = CLOUD_MATERIAL
		add_child(_multimesh_instance, false, Node.INTERNAL_MODE_BACK)
	_multimesh_instance.visibility_range_end = max_view_distance

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	for i: int in count:
		var where := Vector3(
			rng.randf_range(-0.5, 0.5) * area.x, rng.randf_range(-0.5, 0.5) * area.y, rng.randf_range(-0.5, 0.5) * area.z
		)
		var puff: float = rng.randf_range(scale_range.x, scale_range.y)
		var puff_basis := Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(puff, puff * rng.randf_range(0.8, 1.1), puff))
		multimesh.set_instance_transform(i, Transform3D(puff_basis, where))
	_multimesh_instance.multimesh = multimesh
	# El shader desplaza las nubes: se amplía la caja para que no se recorten.
	_multimesh_instance.custom_aabb = AABB(-area * 0.5, area).grow(puff_radii.x * scale_range.y + 2.0)


func get_mesh() -> ArrayMesh:
	if _multimesh_instance == null or _multimesh_instance.multimesh == null:
		return null
	return _multimesh_instance.multimesh.mesh as ArrayMesh


func get_triangle_count() -> int:
	return mesh_triangles(get_mesh()) * count
