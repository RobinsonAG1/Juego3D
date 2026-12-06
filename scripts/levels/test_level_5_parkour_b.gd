extends Node3D
## Escena auxiliar para probar el Parkour B del Nivel 5 de forma aislada.
## El Player empieza en el centro de PlataformaCP4 (CP4).
##
## La sección genera sus colisiones en _ready: el Player se congela un paso de
## física para no chocar con colisiones aún no sincronizadas.

const LEVEL_PATH: String = "res://levels/level_5/tests/test_parkour_b.tscn"
const START_POSITION: Vector3 = Vector3(2.0, 0.1, 0.0)

@onready var player: Player = $Player


func _ready() -> void:
	player.set_physics_process(false)

	await get_tree().physics_frame

	player.global_position = START_POSITION
	player.velocity = Vector3.ZERO

	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
	player.set_physics_process(true)
