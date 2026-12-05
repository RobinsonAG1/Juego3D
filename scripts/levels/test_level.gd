extends Node3D

## Escena de prueba del Paso 1.
##
## Red de seguridad temporal: si el jugador cae fuera del suelo de prueba,
## vuelve al inicio. Esto NO es el respawn definitivo (irá en el GameManager
## con fundido a negro y checkpoints). Solo evita perder el prototipo.

const FALL_RESET_Y: float = -15.0

@onready var player: Player = $Player
@onready var spawn: Marker3D = $Spawn


func _physics_process(_delta: float) -> void:
	if player.global_position.y < FALL_RESET_Y:
		_respawn()


func _respawn() -> void:
	player.velocity = Vector3.ZERO
	player.global_position = spawn.global_position
