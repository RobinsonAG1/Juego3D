@tool
class_name DecorFountain
extends DecorProp
## Fuente de jardín: pila ancha, columna, plato alto y un chorro de agua.
##
## La base está en el origen. El agua es un color pálido y mate; no brilla.

@export var radius: float = 1.6
@export var height: float = 2.2
@export var stone_color: Color = Color("#E6E0D1")
@export var dark_color: Color = Color("#9E998A")
@export var water_color: Color = Color("#B8D6E0")


func _init() -> void:
	cast_shadows = true


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "dark_color": "stone_dark", "water_color": "water"}


func _build(builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	# Pila: anillo exterior y lámina de agua.
	builder.cylinder(DecorMeshBuilder.xf(Vector3.ZERO), radius * 1.08, radius, 0.5, 10, stone_color)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, 0.5, 0.0)), radius * 0.86, radius * 0.86, 0.02, 10, water_color)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, -0.12, 0.0)), radius * 1.2, radius * 1.2, 0.12, 10, dark_color)
	# Columna y plato alto.
	var stem: float = height * 0.62
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, 0.5, 0.0)), radius * 0.16, radius * 0.11, stem - 0.5, 8, stone_color)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, stem, 0.0)), radius * 0.14, radius * 0.5, 0.2, 8, stone_color)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, stem + 0.2, 0.0)), radius * 0.42, radius * 0.42, 0.02, 8, water_color)
	# Chorro y cuatro hilos de agua que caen del plato.
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, stem + 0.2, 0.0)), 0.05, 0.02, height - stem - 0.2, 5, water_color)
	for i: int in 4:
		var angle: float = TAU * float(i) / 4.0 + 0.4
		builder.box(
			DecorMeshBuilder.xf(Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.5 + Vector3(0.0, (stem + 0.6) * 0.5, 0.0), Vector3(0.0, -rad_to_deg(angle), 0.0)),
			Vector3(0.03, stem - 0.4, 0.08), water_color
		)
