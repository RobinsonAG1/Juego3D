@tool
class_name DecorArch
extends DecorProp
## Arco: dos columnas y un semicírculo de dovelas (cajas).
## Nunca se coloca sobre un pasillo: va fuera de los muros o tras la meta.

## Hueco libre entre las columnas.
@export var inner_width: float = 3.0
@export_range(2.0, 6.0, 0.1) var column_height: float = 3.0
@export var column_radius: float = 0.3
@export_range(5, 11) var segments: int = 7
## Arco roto: faltan las dovelas centrales.
@export var broken: bool = false
@export var stone_color: Color = Color("#CFC8B4")
@export var dark_color: Color = Color("#8F8A7A")


func _init() -> void:
	# Pieza grande: su sombra la asienta en el suelo.
	cast_shadows = true


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "dark_color": "stone_dark"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var arc_radius: float = inner_width * 0.5 + column_radius
	for side: float in [-1.0, 1.0]:
		DecorColumn.add_column(
			builder, DecorMeshBuilder.xf(Vector3(side * arc_radius, 0.0, 0.0)),
			column_height, column_radius, 8, false, 1.0, stone_color, dark_color
		)
	var segment_length: float = 2.0 * arc_radius * tan(PI / float(2 * segments)) * 1.08
	var middle: int = segments / 2
	for i: int in segments:
		if broken and absi(i - middle) <= 0:
			continue
		var angle: float = PI * (float(i) + 0.5) / float(segments)
		var where := Vector3(cos(angle) * arc_radius, column_height + sin(angle) * arc_radius, 0.0)
		builder.box(
			DecorMeshBuilder.xf(where, Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0)),
			Vector3(segment_length, 0.45, column_radius * 1.8),
			DecorMeshBuilder.shade(stone_color, rng, 0.06)
		)
