@tool
class_name DecorReliefWall
extends DecorProp
## Muro con relieve: soporte de los murales y del símbolo del templo
## (sol con rayos y disco lunar). El relieve mira a +Z y brilla muy poco.

enum Symbol { NONE, SUN, MOON, BOTH }

@export var width: float = 3.0
@export var height: float = 2.5
@export var depth: float = 0.4
@export var symbol: Symbol = Symbol.BOTH
## Altura del centro del símbolo (los murales van entre 1,6 y 2,3 m).
@export var symbol_height: float = 1.75
@export var symbol_radius: float = 0.26
## Emisión del relieve: 0,3 como máximo.
@export_range(0.0, 0.3, 0.01) var relief_energy: float = 0.25
@export var stone_color: Color = Color("#CFC8B4")
## Dos tonos más claro que el muro.
@export var relief_color: Color = Color("#E6E1D2")


func _init() -> void:
	# Pieza grande: su sombra la asienta en el suelo.
	cast_shadows = true


func _theme_colors() -> Dictionary:
	return {"stone_color": "stone", "relief_color": "trim"}


func _build(builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	builder.box(DecorMeshBuilder.xf(Vector3(0.0, height * 0.5, 0.0)), Vector3(width, height, depth), stone_color)
	var face: float = depth * 0.5
	match symbol:
		Symbol.SUN:
			_add_sun(builder, Vector3(0.0, symbol_height, face))
		Symbol.MOON:
			_add_moon(builder, Vector3(0.0, symbol_height, face))
		Symbol.BOTH:
			_add_sun(builder, Vector3(-width * 0.22, symbol_height, face))
			_add_moon(builder, Vector3(width * 0.22, symbol_height, face))


func _add_sun(builder: DecorMeshBuilder, center: Vector3) -> void:
	var color: Color = DecorMeshBuilder.glow(relief_color, relief_energy)
	_add_disc(builder, center, symbol_radius * 0.62, 0.04, color, DecorMeshBuilder.SURFACE_EMISSIVE)
	for i: int in 8:
		var angle: float = TAU * float(i) / 8.0
		var where: Vector3 = center + Vector3(cos(angle), sin(angle), 0.0) * symbol_radius * 1.1 + Vector3(0.0, 0.0, 0.015)
		builder.box(
			DecorMeshBuilder.xf(where, Vector3(0.0, 0.0, rad_to_deg(angle))),
			Vector3(symbol_radius * 0.5, symbol_radius * 0.2, 0.03),
			color, DecorMeshBuilder.SURFACE_EMISSIVE
		)


## Luna creciente: un disco claro y otro del color del muro que lo muerde.
func _add_moon(builder: DecorMeshBuilder, center: Vector3) -> void:
	var color: Color = DecorMeshBuilder.glow(relief_color, relief_energy)
	_add_disc(builder, center, symbol_radius, 0.035, color, DecorMeshBuilder.SURFACE_EMISSIVE)
	var bite: Vector3 = center + Vector3(symbol_radius * 0.42, symbol_radius * 0.2, 0.0)
	_add_disc(builder, bite, symbol_radius * 0.8, 0.05, stone_color, DecorMeshBuilder.SURFACE_OPAQUE)


func _add_disc(builder: DecorMeshBuilder, center: Vector3, disc_radius: float, thickness: float, color: Color, surface: int) -> void:
	# Girado 90° en X: el eje del cilindro apunta a +Z.
	builder.cylinder(DecorMeshBuilder.xf(center, Vector3(90.0, 0.0, 0.0)), disc_radius, disc_radius, thickness, 10, color, surface)
