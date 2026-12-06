@tool
class_name DecorStalactite
extends DecorProp
## Estalactitas: conos invertidos que cuelgan del origen (el techo).

@export_range(1, 6) var count: int = 3
@export var length: float = 3.0
@export var radius: float = 0.35
@export var rock_color: Color = Color("#4A4756")


func _theme_colors() -> Dictionary:
	return {"rock_color": "stone_dark"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	for i: int in count:
		var factor: float = 1.0 if i == 0 else rng.randf_range(0.35, 0.75)
		var where := Vector3.ZERO
		if i > 0:
			var angle: float = TAU * float(i) / float(count - 1) + rng.randf_range(-0.5, 0.5)
			where = Vector3(cos(angle), 0.0, sin(angle)) * radius * rng.randf_range(1.2, 1.8)
		# Girado 180° en X: la base queda arriba y la punta hacia abajo.
		builder.cylinder(
			DecorMeshBuilder.xf(where, Vector3(180.0, rng.randf_range(0.0, 360.0), 0.0)),
			radius * factor, 0.0, length * factor, 6, DecorMeshBuilder.shade(rock_color, rng, 0.1)
		)
