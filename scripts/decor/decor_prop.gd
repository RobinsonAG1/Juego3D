@tool
class_name DecorProp
extends Node3D
## Base de los props de decoración.
##
## Cada prop genera UNA malla con color por vértice (DecorMeshBuilder) y la
## guarda en una caché compartida: dos props con los mismos parámetros usan la
## misma malla. No tienen colisión y entran en el grupo "decor".
##
## En el editor, cambia los valores en el Inspector y marca "Rebuild Now".

const GROUP: StringName = &"decor"
const MESH_NODE: String = "Mesh"
## Propiedades que no cambian la malla y por eso no entran en la clave de caché.
const NON_MESH_PROPERTIES: Array[String] = ["cast_shadows", "max_view_distance", "rebuild_now", "use_theme"]

static var _mesh_cache: Dictionary = {}

@export_group("Decoración")
## Semilla de las variaciones (misma semilla = misma forma).
@export var seed_value: int = 1
## Los props pequeños no proyectan sombra: ahorra el pase de sombras.
@export var cast_shadows: bool = false
## Distancia a la que deja de dibujarse (0 = siempre visible).
@export var max_view_distance: float = 0.0
## Si se desactiva, el prop conserva sus colores aunque cambie el tema
## (por ejemplo, para asomar el nivel siguiente con su propia paleta).
@export var use_theme: bool = true
@export var rebuild_now: bool = false:
	set(value):
		rebuild_now = false
		if value and is_inside_tree():
			rebuild()

var _mesh_instance: MeshInstance3D


func _ready() -> void:
	add_to_group(GROUP)
	rebuild()


## Regenera la malla (o la toma de la caché).
func rebuild() -> void:
	var key: String = "%s|%s" % [(get_script() as Script).resource_path, _signature()]
	var mesh: ArrayMesh = _mesh_cache.get(key) as ArrayMesh
	if mesh == null:
		var builder := DecorMeshBuilder.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		_build(builder, rng)
		mesh = builder.commit()
		_mesh_cache[key] = mesh

	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		_mesh_instance.name = MESH_NODE
		add_child(_mesh_instance, false, Node.INTERNAL_MODE_BACK)
	_mesh_instance.mesh = mesh
	_mesh_instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	_mesh_instance.visibility_range_end = max_view_distance
	_after_build()


## Toma de la paleta del tema los colores que declara _theme_colors().
func apply_theme(level_theme: LevelTheme) -> void:
	if level_theme == null or not use_theme:
		return
	var colors: Dictionary = _theme_colors()
	for property: String in colors:
		set(property, level_theme.get_color(colors[property], get(property)))
	rebuild()


func get_mesh() -> ArrayMesh:
	return _mesh_instance.mesh as ArrayMesh if _mesh_instance != null else null


func get_mesh_instance() -> MeshInstance3D:
	return _mesh_instance


func get_triangle_count() -> int:
	return mesh_triangles(get_mesh())


static func mesh_triangles(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total: int = 0
	for surface: int in mesh.get_surface_count():
		total += mesh.surface_get_array_len(surface) / 3
	return total


# --- Para las subclases ------------------------------------------------------

## Añade las formas del prop al builder.
func _build(_builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	pass


## Propiedad de color → clave de la paleta del tema.
func _theme_colors() -> Dictionary:
	return {}


## Luces u otros nodos que acompañan a la malla.
func _after_build() -> void:
	pass


## Clave de caché: todas las propiedades exportadas que afectan a la malla.
func _signature() -> String:
	var parts := PackedStringArray()
	for property: Dictionary in get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var property_name: String = property["name"]
		if NON_MESH_PROPERTIES.has(property_name):
			continue
		parts.append("%s=%s" % [property_name, var_to_str(get(property_name))])
	return ";".join(parts)
