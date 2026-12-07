@tool
class_name DecorMineCart
extends DecorProp
## Vagoneta de mina sobre un tramo de vía, cargada de cuarzo.
##
## La vía corre a lo largo de X local, centrada en el origen, apoyada en
## Y = 0. La vagoneta queda desplazada "cart_offset" metros sobre la vía.

@export var track_length: float = 5.0
@export var cart_offset: float = 0.6
## Cristales de la carga (0 = vagoneta vacía).
@export_range(0, 6) var load_crystals: int = 4
@export_range(0.0, 2.0, 0.05) var glow_energy: float = 0.5
@export var wood_color: Color = Color("#54453A")
@export var metal_color: Color = Color("#42454F")
@export var crystal_color: Color = Color("#D6E4F2")


func _theme_colors() -> Dictionary:
	return {"wood_color": "wood", "metal_color": "metal", "crystal_color": "crystal"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	# Vía: dos raíles y sus traviesas.
	for side: float in [-1.0, 1.0]:
		builder.box(DecorMeshBuilder.xf(Vector3(0.0, 0.11, side * 0.4)), Vector3(track_length, 0.08, 0.07), metal_color)
	var sleepers: int = maxi(2, roundi(track_length / 0.7))
	for i: int in sleepers:
		var x: float = lerpf(-track_length * 0.5 + 0.2, track_length * 0.5 - 0.2, float(i) / float(sleepers - 1))
		builder.box(
			DecorMeshBuilder.xf(Vector3(x, 0.035, 0.0), Vector3(0.0, rng.randf_range(-4.0, 4.0), 0.0)),
			Vector3(0.16, 0.07, 1.15), DecorMeshBuilder.shade(wood_color, rng, 0.08)
		)
	# Vagoneta: caja abierta con aros de hierro y cuatro ruedas.
	var cart: Transform3D = DecorMeshBuilder.xf(Vector3(cart_offset, 0.0, 0.0))
	builder.box(cart * DecorMeshBuilder.xf(Vector3(0.0, 0.42, 0.0)), Vector3(1.3, 0.08, 0.86), wood_color)
	for side: float in [-1.0, 1.0]:
		builder.box(cart * DecorMeshBuilder.xf(Vector3(0.0, 0.72, side * 0.4)), Vector3(1.3, 0.56, 0.06), DecorMeshBuilder.shade(wood_color, rng, 0.06))
		builder.box(cart * DecorMeshBuilder.xf(Vector3(side * 0.62, 0.72, 0.0)), Vector3(0.06, 0.56, 0.86), DecorMeshBuilder.shade(wood_color, rng, 0.06))
		builder.box(cart * DecorMeshBuilder.xf(Vector3(side * 0.4, 0.72, 0.0)), Vector3(0.05, 0.6, 0.9), metal_color)
		for end: float in [-1.0, 1.0]:
			builder.cylinder(
				cart * DecorMeshBuilder.xf(Vector3(end * 0.42, 0.27, side * 0.4 - 0.03), Vector3(90.0, 0.0, 0.0)),
				0.17, 0.17, 0.06, 8, metal_color, DecorMeshBuilder.SURFACE_OPAQUE, true, true
			)
	# Carga de cuarzo.
	for i: int in load_crystals:
		var color: Color = DecorMeshBuilder.glow(DecorMeshBuilder.shade(crystal_color, rng, 0.06), glow_energy)
		var where := Vector3(rng.randf_range(-0.4, 0.4), 0.82, rng.randf_range(-0.22, 0.22))
		var tilt := Vector3(rng.randf_range(-25.0, 25.0), rng.randf_range(0.0, 360.0), rng.randf_range(-25.0, 25.0))
		var size: float = rng.randf_range(0.28, 0.5)
		var t: Transform3D = cart * DecorMeshBuilder.xf(where, tilt)
		builder.cylinder(t, 0.09, 0.09, size * 0.7, 6, color, DecorMeshBuilder.SURFACE_EMISSIVE, false, false)
		builder.cylinder(t * DecorMeshBuilder.xf(Vector3(0.0, size * 0.7, 0.0)), 0.09, 0.0, size * 0.3, 6, color, DecorMeshBuilder.SURFACE_EMISSIVE)
