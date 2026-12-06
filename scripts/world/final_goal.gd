class_name FinalGoal
extends Level2Goal
## Meta final del juego (Cumbre del Nivel 5).
##
## No hay menú principal: al tocarla suena la victoria, saltan partículas,
## aparece el mensaje final y, tras "return_delay" segundos, se vuelve a
## "next_level" (el Nivel 1). El mensaje vive en el GameManager (autoload),
## así que sigue en pantalla durante el cambio de escena.
##
## Si más adelante se crea un menú, basta con cambiar "next_level".

signal completed

@export var final_message: String = "¡Has completado los 5 niveles!"
## Tiempo que el mensaje sigue en pantalla. Es mayor que "return_delay" para
## que se vea también al cargar el Nivel 1.
@export_range(0.5, 20.0, 0.1) var message_duration: float = 8.0
## Espera desde que se toca la meta hasta volver a "next_level".
@export_range(0.0, 20.0, 0.1) var return_delay: float = 6.0

@onready var _burst: GPUParticles3D = get_node_or_null("Burst") as GPUParticles3D


func _on_body_entered(body: Node3D) -> void:
	if _triggered or not body.is_in_group("player"):
		return

	_triggered = true
	if _sound != null:
		if finish_sound != null:
			_sound.stream = finish_sound
		if _sound.stream != null:
			_sound.play()
	if _burst != null:
		_burst.restart()
		_burst.emitting = true

	GameManager.show_message(final_message, message_duration)
	if body.has_method("celebrate"):
		body.call("celebrate", return_delay)
	completed.emit()

	if return_delay > 0.0:
		await get_tree().create_timer(return_delay).timeout
	if not is_inside_tree():
		return
	GameManager.finish_level(next_level, final_message)
