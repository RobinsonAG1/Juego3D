@tool
class_name DecorRock
extends DecorProp
## Roca: esferas de pocos polígonos deformadas y de escala irregular.

@export_range(1, 4) var pieces: int = 2
@export var radii: Vector3 = Vector3(0.6, 0.4, 0.5)
@export_range(0.0, 0.35, 0.01) var jitter: float = 0.2
@export var rock_color: Color = Color("#8F8A7A")


func _theme_colors() -> Dictionary:
	return {"rock_color": "stone_dark"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	for i: int in pieces:
		var factor: float = 1.0 if i == 0 else rng.randf_range(0.35, 0.6)
		var where := Vector3.ZERO
		if i > 0:
			var angle: float = rng.randf() * TAU
			where = Vector3(cos(angle) * radii.x, 0.0, sin(angle) * radii.z) * 1.05
		where.y = radii.y * factor * 0.6
		builder.blob(
			DecorMeshBuilder.xf(where, Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(0.0, 360.0), 0.0)),
			radii * factor, DecorMeshBuilder.shade(rock_color, rng, 0.1),
			DecorMeshBuilder.SURFACE_OPAQUE, rng, jitter
		)
