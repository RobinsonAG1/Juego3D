class_name Level2Checkpoint
extends Checkpoint
## Checkpoint del Nivel 2: añade luz, partículas y sonido al activarse.
##
## No cambia la lógica de respawn: la clase base sigue guardando el
## global_transform del nodo como punto de reaparición. El nodo debe colocarse
## en el centro de la plataforma, no en su borde.

@export var activation_sound: AudioStream
@export var light_base_energy: float = 0.6
@export var light_peak_energy: float = 3.0
@export var flash_duration: float = 0.55

var _fx_played: bool = false

@onready var _light: OmniLight3D = get_node_or_null("Light") as OmniLight3D
@onready var _burst: GPUParticles3D = get_node_or_null("Burst") as GPUParticles3D
@onready var _sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D


func _ready() -> void:
	super._ready()
	if _light != null:
		_light.light_energy = light_base_energy


func _on_body_entered(body: Node3D) -> void:
	super._on_body_entered(body)
	if _fx_played or not body.is_in_group("player"):
		return
	_fx_played = true
	_play_feedback()


func _play_feedback() -> void:
	if _sound != null:
		if activation_sound != null:
			_sound.stream = activation_sound
		if _sound.stream != null:
			_sound.play()

	if _burst != null:
		_burst.restart()
		_burst.emitting = true

	if _light != null:
		var tween: Tween = create_tween()
		tween.tween_property(_light, "light_energy", light_peak_energy, 0.08)
		tween.tween_property(_light, "light_energy", light_base_energy, flash_duration)
