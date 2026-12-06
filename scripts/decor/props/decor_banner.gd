@tool
class_name DecorBanner
extends DecorProp
## Banderín: mástil fino y tela que ondea con un shader (sin coste de CPU).
## La tela usa colores apagados del tema, nunca uno reservado.

@export var pole_height: float = 3.0
@export var cloth_size: Vector2 = Vector2(0.9, 1.3)
@export_range(2, 10) var cloth_columns: int = 6
@export var pole_color: Color = Color("#7A7468")
@export var cloth_color: Color = Color("#A89878")


func _theme_colors() -> Dictionary:
	return {"pole_color": "metal", "cloth_color": "cloth"}


func _build(builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	builder.cylinder(DecorMeshBuilder.xf(Vector3.ZERO), 0.04, 0.03, pole_height, 5, pole_color)
	var top: float = pole_height - 0.08
	var behind := Vector3(cloth_size.x * 0.5, top, -1.0)
	for i: int in cloth_columns:
		var x0: float = 0.03 + cloth_size.x * float(i) / float(cloth_columns)
		var x1: float = 0.03 + cloth_size.x * float(i + 1) / float(cloth_columns)
		# La tela termina en pico: el borde inferior sube hacia la punta.
		var y0: float = top - cloth_size.y * (1.0 - 0.45 * float(i) / float(cloth_columns))
		var y1: float = top - cloth_size.y * (1.0 - 0.45 * float(i + 1) / float(cloth_columns))
		builder.quad(
			Vector3(x0, y0, 0.0), Vector3(x1, y1, 0.0), Vector3(x1, top, 0.0), Vector3(x0, top, 0.0),
			behind, cloth_color, DecorMeshBuilder.SURFACE_CLOTH
		)
