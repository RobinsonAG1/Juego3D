@tool
class_name DecorRift
extends DecorProp
## Grieta con resplandor: adelanto de un nivel subterráneo.
##
## Un montículo de roca oscura partido por una fisura en zigzag que brilla.
## El resplandor es granate oscuro (nunca el rojo vivo de las plataformas
## que caen) y se coloca lejos, detrás de la meta. La fisura mira a +Z.

@export var width: float = 16.0
@export var height: float = 6.0
@export var rock_color: Color = Color("#2B2A33")
## Granate oscuro: valor por debajo de 0,6 para no parecer un peligro.
@export var glow_color: Color = Color("#8C3A28")
@export_range(0.0, 3.0, 0.05) var glow_energy: float = 1.4


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	for i: int in 4:
		var offset: float = (float(i) - 1.5) / 1.5
		builder.blob(
			DecorMeshBuilder.xf(Vector3(offset * width * 0.36, height * 0.2, -1.2), Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)),
			Vector3(width * 0.26, height * rng.randf_range(0.45, 0.7), width * 0.2),
			DecorMeshBuilder.shade(rock_color, rng, 0.12), DecorMeshBuilder.SURFACE_OPAQUE, rng, 0.2
		)
	# Fisura: tramos en zigzag que suben por el frente del montículo.
	var glow: Color = DecorMeshBuilder.glow(glow_color, glow_energy)
	var point := Vector3(-width * 0.05, 0.0, width * 0.2 - 1.1)
	var steps: int = 6
	for i: int in steps:
		var lean: float = (22.0 if i % 2 == 0 else -26.0) + rng.randf_range(-6.0, 6.0)
		var length: float = height * 0.9 / float(steps) * 1.15
		var direction: Vector3 = Basis(Vector3.FORWARD, deg_to_rad(lean)) * Vector3.UP
		var center: Vector3 = point + direction * length * 0.5
		builder.box(
			DecorMeshBuilder.xf(center, Vector3(0.0, 0.0, -lean)),
			Vector3(lerpf(0.9, 0.25, float(i) / float(steps)), length, 0.3),
			glow, DecorMeshBuilder.SURFACE_EMISSIVE
		)
		point += direction * length
