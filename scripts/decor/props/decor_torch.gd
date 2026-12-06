@tool
class_name DecorTorch
extends DecorProp
## Antorcha de pared o brasero de pie, con llama amarillo pálido.
##
## La antorcha de pared tiene el origen en la cara del muro y sobresale
## 0,15 m como máximo hacia +Z. La luz es una OmniLight sin sombras; apágala
## ("Light Enabled") en las que no hagan falta: el límite es 12 por nivel.

enum Kind { WALL_TORCH, BRAZIER }

const LIGHT_NODE: String = "Light"

@export var kind: Kind = Kind.WALL_TORCH
@export var metal_color: Color = Color("#7A7468")
## Amarillo pálido; nunca naranja saturado (es el color de las plataformas).
@export var flame_color: Color = Color(1.0, 0.85, 0.5)
@export_range(0.0, 4.0, 0.1) var flame_energy: float = 2.0
@export_group("Luz")
@export var light_enabled: bool = true
@export_range(0.0, 1.2, 0.05) var light_energy: float = 1.2
@export_range(1.0, 4.0, 0.1) var light_range: float = 4.0


func _theme_colors() -> Dictionary:
	return {"metal_color": "metal", "flame_color": "flame"}


func _build(builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	var flame: Color = DecorMeshBuilder.glow(flame_color, flame_energy)
	var emissive: int = DecorMeshBuilder.SURFACE_EMISSIVE
	if kind == Kind.WALL_TORCH:
		builder.box(DecorMeshBuilder.xf(Vector3(0.0, 0.0, 0.03)), Vector3(0.08, 0.3, 0.06), metal_color)
		builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, 0.02, 0.085)), 0.035, 0.06, 0.12, 6, metal_color)
		builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, 0.14, 0.085)), 0.05, 0.0, 0.17, 5, flame, emissive)
	else:
		builder.cylinder(DecorMeshBuilder.xf(Vector3.ZERO), 0.2, 0.09, 0.7, 6, metal_color)
		builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, 0.7, 0.0)), 0.16, 0.36, 0.26, 8, metal_color.darkened(0.12))
		builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, 0.94, 0.0)), 0.24, 0.0, 0.5, 6, flame, emissive)
		builder.cylinder(DecorMeshBuilder.xf(Vector3(0.08, 0.94, 0.05)), 0.12, 0.0, 0.3, 5, flame, emissive)


func _after_build() -> void:
	var light: OmniLight3D = get_node_or_null(LIGHT_NODE) as OmniLight3D
	if not light_enabled:
		if light != null:
			remove_child(light)
			light.queue_free()
		return
	if light == null:
		light = OmniLight3D.new()
		light.name = LIGHT_NODE
		add_child(light, false, Node.INTERNAL_MODE_BACK)
	light.shadow_enabled = false
	light.light_color = flame_color
	light.light_energy = light_energy
	light.omni_range = light_range
	light.position = Vector3(0.0, 0.25, 0.2) if kind == Kind.WALL_TORCH else Vector3(0.0, 1.3, 0.0)


func get_light() -> OmniLight3D:
	return get_node_or_null(LIGHT_NODE) as OmniLight3D
