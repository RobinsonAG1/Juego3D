@tool
class_name DecorMural
extends DecorProp
## Mural: pictograma en relieve que enseña una mecánica sin texto.
##
## Se monta sobre un muro: el origen es el centro del dibujo en la cara del
## muro y el relieve sobresale 0,05 m hacia +Z. El dibujo cabe en ±0,35 m de
## alto: montado a 1,95 m ocupa de 1,6 a 2,3 m. Emisión 0,3 como máximo.

enum Pictogram {
	WALK_TO_DOOR,  ## Figura caminando hacia una puerta.
	JUMP_GAP,      ## Figura saltando un hueco.
	PILLAR_LIGHT,  ## Pilar que se enciende (checkpoint).
	MOVING_SHUTTLE,  ## Losa sobre raíles que va y viene de frente (lanzadera).
	MOVING_LATERAL,  ## Losa sobre raíles que va y viene de lado.
	CRUMBLING,  ## Losa agrietada que se deshace; la figura corre sin pararse.
	LEVER_GATE,  ## Figura que acciona una palanca y una reja que se abre.
	LOW_WALL,  ## Figura que salta por encima de un muro bajo.
	JUMP_PAD,  ## Trampolín que lanza a la figura hasta una repisa alta.
	SWEEPER,  ## Brazo que gira a ras de suelo; la figura lo salta.
	PENDULUM,  ## Peso que oscila; la figura espera a que pase.
	SPIKES,  ## Pinchos que suben y bajan; la figura espera.
}

const DEPTH: float = 0.04

@export var pictogram: Pictogram = Pictogram.WALK_TO_DOOR
@export_range(0.0, 0.3, 0.01) var relief_energy: float = 0.25
## Dos tonos más claro que el muro.
@export var relief_color: Color = Color("#E6E1D2")

var _builder: DecorMeshBuilder
var _color: Color


func _theme_colors() -> Dictionary:
	return {"relief_color": "trim"}


func _build(builder: DecorMeshBuilder, _rng: RandomNumberGenerator) -> void:
	_builder = builder
	_color = DecorMeshBuilder.glow(relief_color, relief_energy)
	# Marco: dos líneas finas arriba y abajo que delimitan el mural.
	_bar(Vector2(0.0, 0.335), Vector2(1.5, 0.03))
	_bar(Vector2(0.0, -0.335), Vector2(1.5, 0.03))
	match pictogram:
		Pictogram.WALK_TO_DOOR:
			_figure(Vector2(-0.3, -0.02), 25.0, -25.0, 35.0, -35.0)
			_arrow(Vector2(0.02, 0.0))
			# Puerta: dos jambas y un dintel.
			_bar(Vector2(0.36, -0.05), Vector2(0.05, 0.46))
			_bar(Vector2(0.62, -0.05), Vector2(0.05, 0.46))
			_bar(Vector2(0.49, 0.2), Vector2(0.36, 0.05))
		Pictogram.JUMP_GAP:
			# Dos bloques con un hueco en medio y la figura en el aire.
			_bar(Vector2(-0.5, -0.25), Vector2(0.4, 0.1))
			_bar(Vector2(0.5, -0.25), Vector2(0.4, 0.1))
			_figure(Vector2(0.0, 0.02), 55.0, -45.0, 130.0, -130.0)
			for i: int in 3:
				_disc(Vector2(-0.28 + 0.07 * float(i), -0.02 + 0.05 * float(i)), 0.014)
		Pictogram.PILLAR_LIGHT:
			_figure(Vector2(-0.32, -0.02), 12.0, -12.0, 80.0, -20.0)
			# Pilar con su luz encendida y rayos.
			_bar(Vector2(0.3, -0.12), Vector2(0.1, 0.34))
			_bar(Vector2(0.3, -0.29), Vector2(0.22, 0.04))
			_disc(Vector2(0.3, 0.13), 0.06)
			for i: int in 5:
				var angle: float = deg_to_rad(-20.0 + 55.0 * float(i))
				var direction := Vector2(cos(angle), sin(angle))
				_limb(Vector2(0.3, 0.13) + direction * 0.09, rad_to_deg(angle), 0.07, 0.02)
		Pictogram.MOVING_SHUTTLE:
			# Dos raíles horizontales, la losa encima y flechas de ida y vuelta.
			_bar(Vector2(0.0, -0.2), Vector2(1.2, 0.025))
			_bar(Vector2(0.0, -0.27), Vector2(1.2, 0.025))
			_bar(Vector2(0.0, -0.1), Vector2(0.36, 0.12))
			_figure(Vector2(0.0, -0.02), 12.0, -12.0, 40.0, -40.0)
			_double_arrow(Vector2(-0.42, -0.08), 0.0)
			_double_arrow(Vector2(0.42, -0.08), 0.0)
		Pictogram.MOVING_LATERAL:
			# Vista desde arriba: raíles verticales, la losa y flechas arriba y abajo.
			_bar(Vector2(-0.07, 0.0), Vector2(0.025, 0.6))
			_bar(Vector2(0.07, 0.0), Vector2(0.025, 0.6))
			_bar(Vector2(0.0, 0.0), Vector2(0.3, 0.2))
			_double_arrow(Vector2(-0.4, 0.0), 90.0)
			_double_arrow(Vector2(0.4, 0.0), 90.0)
		Pictogram.CRUMBLING:
			# Losa partida en tres trozos que se separan, polvo que cae y una
			# figura que corre por encima con líneas de velocidad.
			_limb(Vector2(-0.62, -0.13), 0.0, 0.36, 0.09)
			_limb(Vector2(-0.2, -0.15), -7.0, 0.34, 0.09)
			_limb(Vector2(0.22, -0.13), 6.0, 0.36, 0.09)
			for i: int in 5:
				_disc(Vector2(-0.3 + 0.15 * float(i), -0.25 - 0.03 * float(i % 2)), 0.014)
			_figure(Vector2(0.05, 0.02), 50.0, -40.0, 60.0, -70.0)
			for i: int in 3:
				_bar(Vector2(-0.3, 0.2 - 0.08 * float(i)), Vector2(0.16 - 0.03 * float(i), 0.02))
		Pictogram.LEVER_GATE:
			# Figura con la mano en la palanca, flecha y reja que sube.
			_figure(Vector2(-0.58, -0.02), 12.0, -12.0, 75.0, -15.0)
			_bar(Vector2(-0.33, -0.27), Vector2(0.16, 0.05))
			_limb(Vector2(-0.33, -0.25), 115.0, 0.3, 0.035)
			_disc(Vector2(-0.33, -0.25) + Vector2(cos(deg_to_rad(115.0)), sin(deg_to_rad(115.0))) * 0.3, 0.035)
			_arrow(Vector2(-0.02, 0.0))
			_bar(Vector2(0.24, -0.02), Vector2(0.05, 0.56))
			_bar(Vector2(0.66, -0.02), Vector2(0.05, 0.56))
			_bar(Vector2(0.45, 0.23), Vector2(0.42, 0.05))
			for i: int in 3:
				_bar(Vector2(0.345 + 0.105 * float(i), 0.1), Vector2(0.03, 0.22))
			_limb(Vector2(0.45, -0.27), 90.0, 0.17, 0.025)
			_limb(Vector2(0.45, -0.1), -55.0, 0.07, 0.025)
			_limb(Vector2(0.45, -0.1), -125.0, 0.07, 0.025)
		Pictogram.LOW_WALL:
			# Suelo, un bloque bajo y la figura en el aire pasando por encima.
			_bar(Vector2(0.0, -0.29), Vector2(1.3, 0.025))
			_bar(Vector2(0.0, -0.2), Vector2(0.3, 0.15))
			_figure(Vector2(0.0, 0.03), 60.0, -50.0, 120.0, -120.0)
			for i: int in 4:
				var side: float = -1.0 if i < 2 else 1.0
				var step: float = float(i % 2)
				_disc(Vector2(side * (0.3 + 0.12 * step), -0.02 - 0.09 * step), 0.014)
			_arrow(Vector2(0.52, 0.12))
		Pictogram.JUMP_PAD:
			# Trampolín con su muelle, la figura lanzada y la repisa alta.
			_bar(Vector2(-0.3, -0.29), Vector2(0.7, 0.025))
			_bar(Vector2(-0.3, -0.19), Vector2(0.34, 0.04))
			_limb(Vector2(-0.4, -0.28), 35.0, 0.11, 0.02)
			_limb(Vector2(-0.2, -0.28), 145.0, 0.11, 0.02)
			_figure(Vector2(-0.3, 0.02), 15.0, -15.0, 160.0, -160.0)
			for side: float in [-1.0, 1.0]:
				var foot := Vector2(-0.3 + side * 0.24, -0.1)
				_limb(foot, 90.0, 0.2, 0.025)
				_limb(foot + Vector2(0.0, 0.2), -55.0, 0.07, 0.025)
				_limb(foot + Vector2(0.0, 0.2), -125.0, 0.07, 0.025)
			_bar(Vector2(0.45, -0.1), Vector2(0.4, 0.4))
			_bar(Vector2(0.45, 0.12), Vector2(0.5, 0.04))
		Pictogram.SWEEPER:
			# Suelo, eje con su brazo a ras de suelo, puntos que marcan el
			# giro y la figura en el aire por encima del brazo.
			_bar(Vector2(0.0, -0.29), Vector2(1.3, 0.025))
			_bar(Vector2(0.1, -0.2), Vector2(0.1, 0.16))
			_bar(Vector2(0.1, -0.2), Vector2(0.9, 0.045))
			_figure(Vector2(-0.22, 0.04), 60.0, -50.0, 120.0, -120.0)
			var hub := Vector2(0.1, -0.2)
			for i: int in 4:
				var angle: float = deg_to_rad(15.0 + 22.0 * float(i))
				_disc(hub + Vector2(cos(angle), sin(angle) * 0.6) * 0.5, 0.016)
			var tip: Vector2 = hub + Vector2(cos(deg_to_rad(81.0)), sin(deg_to_rad(81.0)) * 0.6) * 0.5
			_limb(tip, 215.0, 0.08, 0.025)
			_limb(tip, 130.0, 0.08, 0.025)
		Pictogram.PENDULUM:
			# Suelo, figura que espera y un peso colgado que oscila: su
			# recorrido en puntos y una flecha de ida y vuelta debajo.
			_bar(Vector2(0.0, -0.29), Vector2(1.3, 0.025))
			_figure(Vector2(-0.5, -0.07), 10.0, -10.0, 25.0, -25.0)
			var pivot := Vector2(0.25, 0.27)
			var along := Vector2(cos(deg_to_rad(-65.0)), sin(deg_to_rad(-65.0)))
			_bar(pivot, Vector2(0.26, 0.04))
			_limb(pivot, -65.0, 0.34, 0.03)
			_limb(pivot + along * 0.31, -65.0, 0.14, 0.14)
			for i: int in 4:
				var swing: float = deg_to_rad(-88.0 - 12.0 * float(i))
				_disc(pivot + Vector2(cos(swing), sin(swing)) * 0.38, 0.016)
			_double_arrow(Vector2(0.25, -0.2), 0.0)
		Pictogram.SPIKES:
			# Suelo, figura que espera, tres pinchos y una flecha que sube y baja.
			_bar(Vector2(0.0, -0.29), Vector2(1.3, 0.025))
			_figure(Vector2(-0.45, -0.07), 10.0, -10.0, 25.0, -25.0)
			for i: int in 3:
				var foot := Vector2(0.02 + 0.17 * float(i), -0.28)
				_limb(foot, 72.0, 0.27, 0.03)
				_limb(foot + Vector2(0.166, 0.0), 108.0, 0.27, 0.03)
			_double_arrow(Vector2(0.62, -0.1), 90.0)
	_builder = null


## Figura de palo: cabeza, torso, piernas y brazos (ángulos desde la vertical).
func _figure(hip: Vector2, leg_a: float, leg_b: float, arm_a: float, arm_b: float) -> void:
	_bar(hip + Vector2(0.0, 0.1), Vector2(0.06, 0.2))
	_disc(hip + Vector2(0.0, 0.26), 0.05)
	_limb(hip, -90.0 + leg_a, 0.2, 0.04)
	_limb(hip, -90.0 + leg_b, 0.2, 0.04)
	var shoulder: Vector2 = hip + Vector2(0.0, 0.17)
	_limb(shoulder, -90.0 + arm_a, 0.15, 0.03)
	_limb(shoulder, -90.0 + arm_b, 0.15, 0.03)


func _arrow(center: Vector2) -> void:
	_bar(center, Vector2(0.16, 0.025))
	_limb(center + Vector2(0.08, 0.0), 145.0, 0.07, 0.025)
	_limb(center + Vector2(0.08, 0.0), -145.0, 0.07, 0.025)


## Flecha de doble punta centrada en "center" (0° = horizontal).
func _double_arrow(center: Vector2, angle_degrees: float) -> void:
	var angle: float = deg_to_rad(angle_degrees)
	var along := Vector2(cos(angle), sin(angle))
	_limb(center - along * 0.11, angle_degrees, 0.22, 0.025)
	for tip: float in [-1.0, 1.0]:
		var point: Vector2 = center + along * 0.11 * tip
		var back: float = angle_degrees + (180.0 if tip > 0.0 else 0.0)
		_limb(point, back + 35.0, 0.07, 0.025)
		_limb(point, back - 35.0, 0.07, 0.025)


func _bar(center: Vector2, size: Vector2) -> void:
	_builder.box(
		DecorMeshBuilder.xf(Vector3(center.x, center.y, DEPTH * 0.5)), Vector3(size.x, size.y, DEPTH),
		_color, DecorMeshBuilder.SURFACE_EMISSIVE
	)


## Segmento que nace en "from" con el ángulo dado (0° = +X, 90° = arriba).
func _limb(from: Vector2, angle_degrees: float, length: float, thickness: float) -> void:
	var angle: float = deg_to_rad(angle_degrees)
	var center: Vector2 = from + Vector2(cos(angle), sin(angle)) * length * 0.5
	_builder.box(
		DecorMeshBuilder.xf(Vector3(center.x, center.y, DEPTH * 0.5), Vector3(0.0, 0.0, angle_degrees)),
		Vector3(length, thickness, DEPTH), _color, DecorMeshBuilder.SURFACE_EMISSIVE
	)


func _disc(center: Vector2, disc_radius: float) -> void:
	_builder.cylinder(
		DecorMeshBuilder.xf(Vector3(center.x, center.y, 0.0), Vector3(90.0, 0.0, 0.0)),
		disc_radius, disc_radius, DEPTH, 8, _color, DecorMeshBuilder.SURFACE_EMISSIVE
	)
