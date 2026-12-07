@tool
class_name DecorSkylight
extends DecorProp
## Claraboya: abertura alta en la roca por la que entra luz de día.
##
## Adelanto de un nivel al aire libre. Un anillo de roca, un disco de luz
## pálida y enredaderas que cuelgan del borde. El origen es el centro de la
## abertura; todo queda por debajo o alrededor de él.

@export var radius: float = 4.5
@export_range(0, 16) var vines: int = 9
@export var vine_length: float = 5.0
@export_range(0.0, 3.0, 0.05) var glow_energy: float = 1.2
@export var rock_color: Color = Color("#383A45")
## Luz de día pálida, casi blanca.
@export var light_color: Color = Color("#EDE9D6")
@export var vine_color: Color = Color("#5E7A45")


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var pieces: int = 9
	for i: int in pieces:
		var angle: float = TAU * float(i) / float(pieces)
		builder.blob(
			DecorMeshBuilder.xf(Vector3(cos(angle), 0.0, sin(angle)) * radius * 1.3, Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(radius * 0.6, radius * rng.randf_range(0.3, 0.5), radius * 0.6),
			DecorMeshBuilder.shade(rock_color, rng, 0.1), DecorMeshBuilder.SURFACE_OPAQUE, rng, 0.2
		)
	# Disco de luz, visto desde abajo.
	builder.cylinder(
		DecorMeshBuilder.xf(Vector3(0.0, 0.2, 0.0)), radius, radius, 0.1, 10,
		DecorMeshBuilder.glow(light_color, glow_energy), DecorMeshBuilder.SURFACE_EMISSIVE, true, false
	)
	for i: int in vines:
		var angle: float = TAU * float(i) / float(maxi(vines, 1)) + rng.randf_range(-0.2, 0.2)
		var where: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.92
		DecorVegetation.add_vine(
			builder, DecorMeshBuilder.xf(where, Vector3(0.0, -rad_to_deg(angle) - 90.0, 0.0), Vector3.ONE * 3.0),
			vine_length * rng.randf_range(0.5, 1.0) / 3.0, 1.0, DecorMeshBuilder.shade(vine_color, rng, 0.08), rng
		)
