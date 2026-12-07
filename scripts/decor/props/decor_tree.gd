@tool
class_name DecorTree
extends DecorProp
## Árbol de jardín: tronco y copa de tres masas redondeadas.
##
## La base del tronco está en el origen. Con "blossoms" mayor que cero la
## copa lleva flores pálidas.

@export var height: float = 5.0
@export var canopy_radius: float = 1.7
@export_range(0, 24) var blossoms: int = 0
@export var trunk_color: Color = Color("#705C47")
@export var leaf_color: Color = Color("#548047")
@export var blossom_color: Color = Color("#F2CCD1")


func _theme_colors() -> Dictionary:
	return {"trunk_color": "wood", "leaf_color": "leaf", "blossom_color": "petal"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var trunk: float = height * 0.5
	builder.cylinder(DecorMeshBuilder.xf(Vector3.ZERO, Vector3(0.0, rng.randf_range(0.0, 60.0), 0.0)), 0.24, 0.14, trunk + 0.4, 6, trunk_color)
	var centers: Array[Vector3] = []
	for i: int in 3:
		var angle: float = TAU * float(i) / 3.0 + rng.randf_range(-0.4, 0.4)
		var spread: float = canopy_radius * (0.0 if i == 0 else 0.55)
		var center := Vector3(cos(angle) * spread, trunk + canopy_radius * (0.75 if i == 0 else rng.randf_range(0.35, 0.6)), sin(angle) * spread)
		var size: float = canopy_radius * (1.0 if i == 0 else rng.randf_range(0.65, 0.8))
		centers.append(center)
		builder.blob(
			DecorMeshBuilder.xf(center, Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)), Vector3(size, size * 0.8, size),
			DecorMeshBuilder.shade(leaf_color, rng, 0.08), DecorMeshBuilder.SURFACE_OPAQUE, rng, 0.16
		)
	for i: int in blossoms:
		var center: Vector3 = centers[i % centers.size()]
		var direction := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.1, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		builder.box(
			DecorMeshBuilder.xf(center + direction * canopy_radius * 0.82, Vector3(rng.randf_range(0.0, 90.0), rng.randf_range(0.0, 90.0), 0.0)),
			Vector3.ONE * rng.randf_range(0.16, 0.26), DecorMeshBuilder.shade(blossom_color, rng, 0.04)
		)
