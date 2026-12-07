@tool
class_name DecorAqueduct
extends DecorProp
## Acueducto roto: silueta lejana (landmark) que cruza el horizonte.
##
## Una hilera de pilares con arcos y un canal encima. Los vanos de
## "missing_bays" se han derrumbado: falta el arco y los pilares vecinos
## quedan mochos. Corre a lo largo de X local, centrado en el origen, con la
## base en Y = 0.

@export_range(3, 20) var bays: int = 9
## Luz de cada arco.
@export var span: float = 14.0
@export var pier_width: float = 3.5
@export var height: float = 22.0
@export var depth: float = 4.0
## Vanos derrumbados (índices desde 0).
@export var missing_bays: PackedInt32Array = PackedInt32Array([3, 6])
@export var stone_color: Color = Color("#B89B72")
@export var dark_color: Color = Color("#7E6A4C")


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "dark_color": "stone_dark"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var step: float = span + pier_width
	var total: float = step * float(bays) + pier_width
	var deck: float = height * 0.1
	var spring: float = height - deck - span * 0.5
	var x0: float = -total * 0.5 + pier_width * 0.5
	for i: int in bays + 1:
		var broken: bool = missing_bays.has(i) or missing_bays.has(i - 1)
		var pier_height: float = height - deck
		if broken:
			pier_height *= rng.randf_range(0.55, 0.8)
		var x: float = x0 + step * float(i)
		builder.box(DecorMeshBuilder.xf(Vector3(x, pier_height * 0.5, 0.0)), Vector3(pier_width, pier_height, depth), DecorMeshBuilder.shade(stone_color, rng, 0.05))
		builder.box(DecorMeshBuilder.xf(Vector3(x, height * 0.03, 0.0)), Vector3(pier_width + 1.0, height * 0.06, depth + 1.0), dark_color)
	for i: int in bays:
		if missing_bays.has(i):
			continue
		var center_x: float = x0 + step * (float(i) + 0.5)
		# Canal sobre el vano y los dos medios pilares que lo flanquean.
		builder.box(
			DecorMeshBuilder.xf(Vector3(center_x, height - deck * 0.5, 0.0)),
			Vector3(step + 0.02, deck, depth + 0.6), dark_color
		)
		var radius: float = span * 0.5 + 0.6
		var segments: int = 6
		var length: float = 2.0 * radius * tan(PI / float(2 * segments)) * 1.06
		for j: int in segments:
			var angle: float = PI * (float(j) + 0.5) / float(segments)
			builder.box(
				DecorMeshBuilder.xf(
					Vector3(center_x + cos(angle) * radius, spring + sin(angle) * radius, 0.0),
					Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0)
				),
				Vector3(length, 1.3, depth * 0.9), stone_color
			)
