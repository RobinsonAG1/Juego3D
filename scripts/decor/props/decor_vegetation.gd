@tool
class_name DecorVegetation
extends DecorProp
## Vegetación en verde musgo desaturado (nunca verde lima).
##   BUSH  = arbusto de esferas aplastadas.
##   GRASS = mata de hierba (conos finos). Para praderas, usa DecorScatter.
##   VINE  = enredadera que cuelga por un muro: origen en la cara del muro,
##           crece hacia abajo y sobresale menos de 0,15 m hacia +Z.

enum Kind { BUSH, GRASS, VINE }

@export var kind: Kind = Kind.BUSH
@export var size: float = 1.0
## Largo de la enredadera en metros.
@export var vine_length: float = 1.4
@export var moss_color: Color = Color("#5E7A45")


func _theme_colors() -> Dictionary:
	return {"moss_color": "moss"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	match kind:
		Kind.BUSH:
			_build_bush(builder, rng)
		Kind.GRASS:
			_build_grass(builder, rng)
		Kind.VINE:
			_build_vine(builder, rng)


func _build_bush(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var offsets: Array[Vector3] = [Vector3(0.0, 0.3, 0.0), Vector3(0.42, 0.22, 0.12), Vector3(-0.34, 0.2, -0.2)]
	var scales: Array[float] = [1.0, 0.72, 0.64]
	for i: int in offsets.size():
		builder.blob(
			DecorMeshBuilder.xf(offsets[i] * size, Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(0.5, 0.36, 0.5) * size * scales[i],
			DecorMeshBuilder.shade(moss_color, rng, 0.1),
			DecorMeshBuilder.SURFACE_OPAQUE, rng, 0.12
		)


func _build_grass(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	add_grass(builder, Transform3D.IDENTITY, size, moss_color, rng)


func _build_vine(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	add_vine(builder, Transform3D.IDENTITY, vine_length, size, moss_color, rng)


## Mata de hierba en "t" (para fundirla en mallas mayores).
static func add_grass(builder: DecorMeshBuilder, t: Transform3D, grass_size: float, color: Color,
		rng: RandomNumberGenerator, blades: int = 6) -> void:
	for i: int in blades:
		var angle: float = rng.randf() * TAU
		var where := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(0.0, 0.14) * grass_size
		var turn := Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(0.0, 360.0), rng.randf_range(-18.0, 18.0))
		builder.cylinder(
			t * DecorMeshBuilder.xf(where, turn), 0.045 * grass_size, 0.0, rng.randf_range(0.3, 0.55) * grass_size, 3,
			DecorMeshBuilder.shade(color, rng, 0.12)
		)


## Enredadera que cuelga desde "t" hacia -Y y sobresale hacia +Z local.
static func add_vine(builder: DecorMeshBuilder, t: Transform3D, length: float, vine_size: float, color: Color,
		rng: RandomNumberGenerator) -> void:
	var leaves: int = maxi(3, roundi(length / 0.22))
	for i: int in leaves:
		var y: float = -length * float(i) / float(leaves - 1)
		var x: float = sin(float(i) * 1.3) * 0.12 * vine_size + rng.randf_range(-0.04, 0.04)
		var narrow: float = lerpf(1.0, 0.55, float(i) / float(leaves - 1))
		builder.blob(
			t * DecorMeshBuilder.xf(Vector3(x, y, 0.05), Vector3(0.0, 0.0, rng.randf_range(-25.0, 25.0))),
			Vector3(0.2, 0.14, 0.05) * vine_size * narrow,
			DecorMeshBuilder.shade(color, rng, 0.12),
			DecorMeshBuilder.SURFACE_OPAQUE, null, 0.0, 5, 2
		)
