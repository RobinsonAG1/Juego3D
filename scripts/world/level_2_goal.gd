class_name Level2Goal
extends LevelGoal
## Meta del Nivel 2: portal dorado con sonido de victoria.
##
## Reproduce el sonido, espera un instante corto y delega en GameManager.
## Si level_3.tscn no existe, el mensaje aparece igualmente.

@export var finish_sound: AudioStream
@export_range(0.0, 2.0, 0.05) var finish_delay: float = 0.4

@onready var _sound: AudioStreamPlayer3D = get_node_or_null("Sound") as AudioStreamPlayer3D


func _on_body_entered(body: Node3D) -> void:
	if _triggered or not body.is_in_group("player"):
		return

	_triggered = true
	if _sound != null:
		if finish_sound != null:
			_sound.stream = finish_sound
		if _sound.stream != null:
			_sound.play()

	if finish_delay > 0.0:
		await get_tree().create_timer(finish_delay).timeout

	GameManager.finish_level(next_level, message)
