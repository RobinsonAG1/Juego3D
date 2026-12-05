class_name LevelBeacon
extends Node3D
## Faro de referencia visual. Gira lentamente y hace pulsar su luz.
## Se puede instanciar sobre la salida de un laberinto o junto a la meta.

@export var spin_speed: float = 0.6
@export var pulse_speed: float = 2.0
@export var base_energy: float = 1.8

@onready var light: OmniLight3D = get_node_or_null("Light") as OmniLight3D


func _process(delta: float) -> void:
	rotate_y(spin_speed * delta)
	if light != null:
		var pulse: float = sin(Time.get_ticks_msec() * 0.001 * pulse_speed) * 0.4
		light.light_energy = base_energy + pulse
