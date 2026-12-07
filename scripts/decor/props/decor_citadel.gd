@tool
class_name DecorCitadel
extends DecorProp
## Silueta lejana de una ciudadela oscura con un eclipse encima.
##
## Adelanto de un nivel posterior: tres torres almenadas, una muralla y, en lo
## alto, un disco oscuro rodeado de una corona pálida. Se mira desde -Z... es
## decir, la cara con el eclipse da a +Z. La base está en el origen.

@export var width: float = 34.0
@export var height: float = 26.0
@export var wall_color: Color = Color("#33333F")
## Corona del eclipse: crema pálido, nunca el dorado de la meta.
@export var corona_color: Color = Color("#F2E6CC")
@export_range(0.0, 2.0, 0.05) var corona_energy: float = 0.8
## Si se desactiva, no dibuja el eclipse (cuando el nivel ya tiene el suyo).
@export var eclipse: bool = true
## Ventanas pálidas encendidas en cada torre (en la cara +Z).
@export_range(0, 8) var windows: int = 0


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var towers: Array = [[-0.36, 0.62, 0.16], [0.0, 1.0, 0.2], [0.36, 0.72, 0.16]]
	builder.box(DecorMeshBuilder.xf(Vector3(0.0, height * 0.16, 0.0)), Vector3(width, height * 0.32, width * 0.12), wall_color)
	for tower: Array in towers:
		var tower_height: float = height * float(tower[1])
		var size: float = width * float(tower[2])
		var x: float = width * float(tower[0])
		builder.box(DecorMeshBuilder.xf(Vector3(x, tower_height * 0.5, 0.0)), Vector3(size, tower_height, size), DecorMeshBuilder.shade(wall_color, rng, 0.05))
		# Almenas.
		for i: int in 3:
			builder.box(
				DecorMeshBuilder.xf(Vector3(x + (float(i) - 1.0) * size * 0.36, tower_height + size * 0.1, 0.0)),
				Vector3(size * 0.22, size * 0.2, size), wall_color
			)
		for i: int in windows:
			builder.box(
				DecorMeshBuilder.xf(Vector3(x + rng.randf_range(-0.3, 0.3) * size, tower_height * rng.randf_range(0.4, 0.92), size * 0.5 + 0.05)),
				Vector3(size * 0.07, size * 0.2, 0.1), DecorMeshBuilder.glow(corona_color, corona_energy * 0.6), DecorMeshBuilder.SURFACE_EMISSIVE
			)
	if not eclipse:
		return
	# Eclipse: disco oscuro y corona de segmentos pálidos.
	var center := Vector3(0.0, height * 1.35, 0.0)
	var disc: float = height * 0.2
	builder.cylinder(
		DecorMeshBuilder.xf(center - Vector3(0.0, 0.0, 0.15), Vector3(90.0, 0.0, 0.0)), disc, disc, 0.3, 16,
		wall_color.darkened(0.4), DecorMeshBuilder.SURFACE_OPAQUE, true, true
	)
	var glow: Color = DecorMeshBuilder.glow(corona_color, corona_energy)
	var segments: int = 16
	var ring: float = disc * 1.12
	for i: int in segments:
		var angle: float = TAU * (float(i) + 0.5) / float(segments)
		builder.box(
			DecorMeshBuilder.xf(center + Vector3(cos(angle), sin(angle), 0.0) * ring, Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0)),
			Vector3(TAU * ring / float(segments) * 1.04, disc * 0.16, 0.2), glow, DecorMeshBuilder.SURFACE_EMISSIVE
		)
