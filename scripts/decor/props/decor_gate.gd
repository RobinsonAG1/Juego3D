@tool
class_name DecorGate
extends DecorProp
## Portón monumental del templo: silueta lejana (landmark) del nivel.
##
## Dos pilonos, dintel, cornisa y el símbolo del sol y la luna sobre la
## puerta. El vano deja ver un resplandor: el adelanto del nivel siguiente.
## El frente mira a +Z y el origen está en el centro de la base.

@export var width: float = 26.0
@export var height: float = 34.0
@export var depth: float = 6.0
@export var door_width: float = 9.0
@export var door_height: float = 20.0
@export var stone_color: Color = Color("#CFC8B4")
@export var dark_color: Color = Color("#8F8A7A")
@export var relief_color: Color = Color("#E6E1D2")
## Resplandor del vano: color del nivel siguiente, desaturado.
@export var glow_color: Color = Color("#E8C9A0")
@export_range(0.0, 2.0, 0.05) var glow_energy: float = 0.9


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "dark_color": "stone_dark", "relief_color": "trim"}


func _build(builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	var pylon_width: float = (width - door_width) * 0.5
	for side: float in [-1.0, 1.0]:
		var x: float = side * (door_width + pylon_width) * 0.5
		builder.box(DecorMeshBuilder.xf(Vector3(x, height * 0.5, 0.0)), Vector3(pylon_width, height, depth), stone_color)
		# Zócalo oscuro que asienta el pilono.
		builder.box(
			DecorMeshBuilder.xf(Vector3(x, height * 0.04, 0.0)),
			Vector3(pylon_width + 0.8, height * 0.08, depth + 0.8), dark_color
		)
	var lintel_height: float = height - door_height
	builder.box(
		DecorMeshBuilder.xf(Vector3(0.0, door_height + lintel_height * 0.5, 0.0)),
		Vector3(door_width, lintel_height, depth), stone_color.darkened(0.04)
	)
	builder.box(
		DecorMeshBuilder.xf(Vector3(0.0, height + height * 0.02, 0.0)),
		Vector3(width + 2.0, height * 0.04, depth + 1.6), dark_color
	)
	# Resplandor al fondo del vano.
	builder.box(
		DecorMeshBuilder.xf(Vector3(0.0, door_height * 0.5, -depth * 0.5 + 0.3)),
		Vector3(door_width, door_height, 0.2),
		DecorMeshBuilder.glow(glow_color, glow_energy), DecorMeshBuilder.SURFACE_EMISSIVE
	)

	# Símbolo del templo sobre la puerta: sol con rayos y disco lunar.
	var symbol_y: float = door_height + lintel_height * 0.5
	var radius: float = minf(lintel_height * 0.26, door_width * 0.16)
	var face: float = depth * 0.5
	var relief: Color = DecorMeshBuilder.glow(relief_color, 0.25)
	var emissive: int = DecorMeshBuilder.SURFACE_EMISSIVE
	var sun_center := Vector3(-door_width * 0.24, symbol_y, face)
	_disc(builder, sun_center, radius * 0.62, relief, emissive)
	for i: int in 8:
		var angle: float = TAU * float(i) / 8.0
		builder.box(
			DecorMeshBuilder.xf(
				sun_center + Vector3(cos(angle), sin(angle), 0.0) * radius * 1.1 + Vector3(0.0, 0.0, 0.1),
				Vector3(0.0, 0.0, rad_to_deg(angle))
			),
			Vector3(radius * 0.5, radius * 0.2, 0.2), relief, emissive
		)
	var moon_center := Vector3(door_width * 0.24, symbol_y, face)
	_disc(builder, moon_center, radius, relief, emissive)
	_disc(builder, moon_center + Vector3(radius * 0.42, radius * 0.2, 0.06), radius * 0.8, stone_color.darkened(0.04), DecorMeshBuilder.SURFACE_OPAQUE)


func _disc(builder: DecorMeshBuilder, center: Vector3, disc_radius: float, color: Color, surface: int) -> void:
	builder.cylinder(DecorMeshBuilder.xf(center, Vector3(90.0, 0.0, 0.0)), disc_radius, disc_radius, 0.25, 12, color, surface)
