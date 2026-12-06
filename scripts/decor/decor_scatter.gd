@tool
class_name DecorScatter
extends Node3D
## Reparte muchas copias de un prop con un solo MultiMeshInstance3D.
##
## Regla del proyecto: más de 10 copias del mismo elemento van aquí (hierba,
## rocas pequeñas, escombros). Todas las copias son una llamada de dibujo.
## El prop se instancia una vez solo para obtener su malla.

const MULTIMESH_NODE: String = "Instances"

## Escena de un DecorProp (por ejemplo vegetation.tscn).
@export var prop_scene: PackedScene
## Propiedades que se asignan al prop antes de generar la malla.
@export var prop_settings: Dictionary = {}
@export_range(1, 2000) var count: int = 30
## Rectángulo (X, Z) centrado en el nodo donde caen las copias.
@export var area: Vector2 = Vector2(10.0, 10.0)
@export var scale_range: Vector2 = Vector2(0.8, 1.3)
@export var random_yaw: bool = true
@export var seed_value: int = 1
@export var max_view_distance: float = 0.0
@export var rebuild_now: bool = false:
	set(value):
		rebuild_now = false
		if value and is_inside_tree():
			rebuild()

var _instance: MultiMeshInstance3D
var _theme: LevelTheme


func _ready() -> void:
	add_to_group(DecorProp.GROUP)
	rebuild()


func apply_theme(level_theme: LevelTheme) -> void:
	_theme = level_theme
	rebuild()


func rebuild() -> void:
	if prop_scene == null:
		return
	var prop: DecorProp = prop_scene.instantiate() as DecorProp
	if prop == null:
		push_warning("DecorScatter: la escena no es un DecorProp.")
		return
	for property: String in prop_settings:
		prop.set(property, prop_settings[property])
	if _theme != null:
		prop.apply_theme(_theme)
	else:
		prop.rebuild()
	var mesh: ArrayMesh = prop.get_mesh()
	prop.free()

	if _instance == null:
		_instance = MultiMeshInstance3D.new()
		_instance.name = MULTIMESH_NODE
		_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_instance, false, Node.INTERNAL_MODE_BACK)
	_instance.visibility_range_end = max_view_distance

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	for i: int in count:
		var where := Vector3(rng.randf_range(-0.5, 0.5) * area.x, 0.0, rng.randf_range(-0.5, 0.5) * area.y)
		var size: float = rng.randf_range(scale_range.x, scale_range.y)
		var yaw: float = rng.randf() * TAU if random_yaw else 0.0
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3.ONE * size), where))
	_instance.multimesh = multimesh


func get_mesh() -> ArrayMesh:
	if _instance == null or _instance.multimesh == null:
		return null
	return _instance.multimesh.mesh as ArrayMesh


func get_triangle_count() -> int:
	return DecorProp.mesh_triangles(get_mesh()) * count
