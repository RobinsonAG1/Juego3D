@tool
class_name DecorCrystal
extends DecorProp
## Grupo de cristales: prismas hexagonales con punta, de brillo suave.
## El color lo da el tema; nunca cian (es el color de los checkpoints).

@export_range(1, 7) var count: int = 4
@export var height: float = 1.2
@export var radius: float = 0.16
@export_range(0.0, 35.0, 1.0) var max_tilt: float = 20.0
@export_range(0.0, 2.0, 0.05) var glow_energy: float = 0.5
@export var crystal_color: Color = Color("#D6E4F2")


func _theme_colors() -> Dictionary:
	return {"crystal_color": "crystal"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	for i: int in count:
		var prism_height: float = height * (1.0 if i == 0 else rng.randf_range(0.4, 0.8))
		var prism_radius: float = radius * (1.0 if i == 0 else rng.randf_range(0.55, 0.9))
		var where := Vector3.ZERO
		var turn := Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
		if i > 0:
			var angle: float = TAU * float(i) / float(count - 1) + rng.randf_range(-0.4, 0.4)
			where = Vector3(cos(angle), 0.0, sin(angle)) * radius * 1.5
			# Se inclinan hacia fuera: el giro en Z negativo empuja la punta a +X.
			turn =Vector3(sin(angle) * max_tilt, 0.0, -cos(angle) * max_tilt) * rng.randf_range(0.5, 1.0)
		var color: Color = DecorMeshBuilder.glow(DecorMeshBuilder.shade(crystal_color, rng, 0.06), glow_energy)
		var t: Transform3D = DecorMeshBuilder.xf(where, turn)
		var body: float = prism_height * 0.72
		builder.cylinder(t, prism_radius, prism_radius, body, 6, color, DecorMeshBuilder.SURFACE_EMISSIVE, false, false)
		builder.cylinder(
			t * DecorMeshBuilder.xf(Vector3(0.0, body, 0.0)),
			prism_radius, 0.0, prism_height - body, 6, color, DecorMeshBuilder.SURFACE_EMISSIVE
		)
