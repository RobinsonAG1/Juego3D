@tool
class_name DecorGear
extends DecorProp
## Engranaje decorativo: disco con dientes (cajas) que gira despacio sobre su
## eje Z. No tiene colisión ni afecta al juego.

@export var radius: float = 1.0
@export var thickness: float = 0.25
@export_range(6, 16) var teeth: int = 10
@export var metal_color: Color = Color("#7A6A55")
## Grados por segundo (0 = quieto; negativo = sentido contrario).
@export var rotation_speed: float = 12.0


func _theme_colors() -> Dictionary:
	return {"metal_color": "metal"}


func _build(builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	var facing := Vector3(90.0, 0.0, 0.0)
	builder.cylinder(
		DecorMeshBuilder.xf(Vector3(0.0, 0.0, -thickness * 0.5), facing),
		radius, radius, thickness, 12, metal_color, DecorMeshBuilder.SURFACE_OPAQUE, true, true
	)
	builder.cylinder(
		DecorMeshBuilder.xf(Vector3(0.0, 0.0, -thickness * 0.75), facing),
		radius * 0.26, radius * 0.26, thickness * 1.5, 6, metal_color.darkened(0.2),
		DecorMeshBuilder.SURFACE_OPAQUE, true, true
	)
	for i: int in teeth:
		var angle: float = TAU * float(i) / float(teeth)
		builder.box(
			DecorMeshBuilder.xf(Vector3(cos(angle), sin(angle), 0.0) * radius * 1.1, Vector3(0.0, 0.0, rad_to_deg(angle))),
			Vector3(radius * 0.3, radius * 0.26, thickness * 0.9), metal_color.lightened(0.06)
		)


func _after_build() -> void:
	set_process(not Engine.is_editor_hint() and not is_zero_approx(rotation_speed))


func _process(delta: float) -> void:
	if _mesh_instance != null:
		_mesh_instance.rotate_z(deg_to_rad(rotation_speed) * delta)
