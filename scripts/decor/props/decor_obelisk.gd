@tool
class_name DecorObelisk
extends DecorProp
## Obelisco de obsidiana: fuste de cuatro caras que se estrecha, punta en
## pirámide y, en una cara (+Z), una ranura pálida con el emblema del eclipse.
## La base está en el origen.

@export var height: float = 10.0
@export var width: float = 1.4
@export var stone_color: Color = Color("#231F30")
@export var dark_color: Color = Color("#2B2638")
## Ranura y emblema: pálidos, nunca el dorado de la meta.
@export var rune_color: Color = Color("#DBD1F2")
@export_range(0.0, 1.0, 0.05) var rune_energy: float = 0.5
@export var broken: bool = false


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "dark_color": "stone_dark", "rune_color": "crystal"}


func _build(builder: DecorMeshBuilder, rng: RandomNumberGenerator) -> void:
	var shaft: float = height * (0.55 if broken else 0.88)
	var top_width: float = width * (0.78 if broken else 0.6)
	# Zócalo.
	builder.box(DecorMeshBuilder.xf(Vector3(0.0, width * 0.15, 0.0)), Vector3(width * 1.5, width * 0.3, width * 1.5), dark_color)
	# Fuste de cuatro caras (cilindro de 4 lados girado 45°).
	var turn := Vector3(0.0, 45.0, 0.0)
	var r_bottom: float = width * 0.5 * sqrt(2.0)
	var r_top: float = top_width * 0.5 * sqrt(2.0)
	builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, width * 0.3, 0.0), turn), r_bottom, r_top, shaft, 4, DecorMeshBuilder.shade(stone_color, rng, 0.04))
	if broken:
		# Punta partida: una cuña torcida.
		builder.cylinder(
			DecorMeshBuilder.xf(Vector3(0.0, width * 0.3 + shaft, 0.0), Vector3(8.0, 45.0, -6.0)),
			r_top, r_top * 0.35, height * 0.06, 4, dark_color
		)
	else:
		builder.cylinder(DecorMeshBuilder.xf(Vector3(0.0, width * 0.3 + shaft, 0.0), turn), r_top, 0.0, height * 0.12, 4, dark_color)
	# Ranura vertical y emblema (un aro) en la cara +Z.
	var glow: Color = DecorMeshBuilder.glow(rune_color, rune_energy)
	var face_z: float = (width + top_width) * 0.25 + 0.03
	var mid: float = width * 0.3 + shaft * 0.5
	builder.box(DecorMeshBuilder.xf(Vector3(0.0, mid - shaft * 0.12, face_z)), Vector3(width * 0.07, shaft * 0.42, 0.06), glow, DecorMeshBuilder.SURFACE_EMISSIVE)
	var ring_center := Vector3(0.0, mid + shaft * 0.22, face_z - 0.02)
	var ring: float = width * 0.2
	for i: int in 8:
		var angle: float = TAU * float(i) / 8.0
		builder.box(
			DecorMeshBuilder.xf(ring_center + Vector3(cos(angle), sin(angle), 0.0) * ring, Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0)),
			Vector3(TAU * ring / 8.0 * 1.05, width * 0.06, 0.06), glow, DecorMeshBuilder.SURFACE_EMISSIVE
		)
