class_name LevelTorch
extends Node3D
## Antorcha de greybox: una luz cálida que parpadea ligeramente.
## No tiene colisión; se coloca sobre el muro o junto a una bifurcación.

@export var base_energy: float = 1.4
@export_range(0.1, 30.0, 0.1) var pulse_speed: float = 6.0
@export_range(0.0, 1.0, 0.01) var flicker_strength: float = 0.35

var _time: float = 0.0

@onready var _light: OmniLight3D = get_node_or_null("Light") as OmniLight3D


func _process(delta: float) -> void:
	_time += delta
	if _light == null:
		return
	var flicker: float = (
		sin(_time * pulse_speed) * 0.6
		+ sin(_time * pulse_speed * 2.3 + 1.7) * 0.4
	)
	_light.light_energy = maxf(base_energy + flicker * flicker_strength, 0.0)
