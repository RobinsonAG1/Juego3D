@tool
class_name DecorColumn
extends DecorProp
## Columna de piedra: base, fuste y capitel. La versión rota pierde el
## capitel y deja escombros alrededor.

@export_range(3.0, 6.0, 0.1) var height: float = 4.0
@export var radius: float = 0.35
@export_range(5, 12) var sides: int = 8
@export var broken: bool = false
## Parte del fuste que queda en pie cuando está rota.
@export_range(0.2, 0.9, 0.05) var broken_fraction: float = 0.55
@export_range(0, 8) var rubble_count: int = 4
@export var stone_color: Color = Color("#CFC8B4")
@export var dark_color: Color = Color("#8F8A7A")


func _init() -> void:
	# Pieza grande: su sombra la asienta en el suelo.
	cast_shadows = true


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "dark_color": "stone_dark"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	add_column(builder, Transform3D.IDENTITY, height, radius, sides, broken, broken_fraction, stone_color, dark_color)
	if not broken:
		return
	for i: int in rubble_count:
		var angle: float = rng.randf() * TAU
		var distance: float = rng.randf_range(radius * 2.0, radius * 4.0)
		var size: float = rng.randf_range(0.18, 0.42)
		var where := Vector3(cos(angle) * distance, size * 0.35, sin(angle) * distance)
		var turn := Vector3(rng.randf_range(-20.0, 20.0), rng.randf_range(0.0, 360.0), rng.randf_range(-20.0, 20.0))
		builder.box(
			DecorMeshBuilder.xf(where, turn),
			Vector3(size, size * 0.7, size * 0.85),
			DecorMeshBuilder.shade(stone_color, rng)
		)


## Columna reutilizable (también la usa el arco).
static func add_column(builder: DecorMeshBuilder, t: Transform3D, column_height: float, column_radius: float,
		column_sides: int, is_broken: bool, fraction: float, stone: Color, dark: Color) -> void:
	var base_height: float = 0.3
	var capital_height: float = 0.3
	var shaft: float = column_height - base_height - capital_height
	if is_broken:
		shaft *= fraction
	builder.box(
		t * DecorMeshBuilder.xf(Vector3(0.0, base_height * 0.5, 0.0)),
		Vector3(column_radius * 2.8, base_height, column_radius * 2.8),
		dark
	)
	builder.cylinder(
		t * DecorMeshBuilder.xf(Vector3(0.0, base_height, 0.0)),
		column_radius, column_radius * 0.88, shaft, column_sides, stone,
		DecorMeshBuilder.SURFACE_OPAQUE, false, is_broken
	)
	if not is_broken:
		builder.box(
			t * DecorMeshBuilder.xf(Vector3(0.0, column_height - capital_height * 0.5, 0.0)),
			Vector3(column_radius * 2.6, capital_height, column_radius * 2.6),
			stone.lightened(0.08)
		)
