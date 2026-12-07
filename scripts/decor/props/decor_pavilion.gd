@tool
class_name DecorPavilion
extends DecorProp
## Templete: anillo de columnas blancas con cúpula, sobre una escalinata.
##
## Landmark de un jardín. La base está en el origen.

@export var radius: float = 5.0
@export var height: float = 10.0
@export_range(5, 12) var columns: int = 8
@export var stone_color: Color = Color("#E6E0D1")
@export var dark_color: Color = Color("#9E998A")
@export var dome_color: Color = Color("#F7F5EB")


func _init() -> void:
	cast_shadows = true


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "dark_color": "stone_dark", "dome_color": "trim"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var sides: int = columns * 2
	# Escalinata de dos peldaños.
	builder.cylinder(DecorMeshBuilder.xf(Vector3.ZERO), radius * 1.3, radius * 1.3, 0.35, sides, dark_color)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, 0.35, 0.0)), radius * 1.15, radius * 1.15, 0.35, sides, stone_color)
	var shaft: float = height * 0.55
	var column_radius: float = radius * 0.09
	for i: int in columns:
		var angle: float = TAU * float(i) / float(columns)
		var where: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * radius
		var facing := Vector3(0.0, -rad_to_deg(angle), 0.0)
		builder.box(DecorMeshBuilder.xf(where + Vector3(0.0, 0.85, 0.0), facing), Vector3(column_radius * 2.8, 0.3, column_radius * 2.8), stone_color)
		builder.cylinder(DecorMeshBuilder.xf(where + Vector3(0.0, 1.0, 0.0)), column_radius, column_radius * 0.86, shaft, 8, DecorMeshBuilder.shade(stone_color, rng, 0.03), DecorMeshBuilder.SURFACE_OPAQUE, false, false)
		builder.box(DecorMeshBuilder.xf(where + Vector3(0.0, 1.0 + shaft + 0.15, 0.0), facing), Vector3(column_radius * 2.8, 0.3, column_radius * 2.8), stone_color)
	# Entablamento y cúpula.
	var top: float = 1.3 + shaft
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, top, 0.0)), radius * 1.1, radius * 1.1, height * 0.07, sides, stone_color, DecorMeshBuilder.SURFACE_OPAQUE, true, true)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, top + height * 0.07, 0.0)), radius * 1.16, radius * 1.16, height * 0.025, sides, dark_color, DecorMeshBuilder.SURFACE_OPAQUE, true, true)
	var dome_base: float = top + height * 0.095
	var dome_height: float = height - dome_base - height * 0.05
	var rings: int = 4
	for i: int in rings:
		var a0: float = PI * 0.5 * float(i) / float(rings)
		var a1: float = PI * 0.5 * float(i + 1) / float(rings)
		builder.cylinder(
			DecorMeshBuilder.xf(Vector3(0.0, dome_base + sin(a0) * dome_height, 0.0)),
			radius * cos(a0), radius * cos(a1), (sin(a1) - sin(a0)) * dome_height, sides, dome_color, DecorMeshBuilder.SURFACE_OPAQUE, false, i == rings - 1
		)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, dome_base + dome_height, 0.0)), radius * 0.06, 0.0, height * 0.05, 6, dark_color)
