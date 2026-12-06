extends Node3D
## Escena auxiliar para probar el Parkour A del Nivel 3 de forma aislada.
## El Player empieza en el centro del Pad con el farol encendido.
##
## La sección genera sus colisiones en _ready; igual que en el Laberinto 1, el
## Player se congela un paso de física para no chocar con colisiones aún no
## sincronizadas.

const LEVEL_PATH: String = "res://levels/level_3/tests/test_parkour_a.tscn"
const LANTERN_SCENE: PackedScene = preload("res://prefabs/world/lantern.tscn")
const START_POSITION: Vector3 = Vector3(2.0, 0.1, 0.0)

@onready var player: Player = $Player


func _ready() -> void:
	player.set_physics_process(false)
	if player.get_node_or_null("Lantern") == null:
		player.add_child(LANTERN_SCENE.instantiate())

	await get_tree().physics_frame

	player.global_position = START_POSITION
	player.velocity = Vector3.ZERO

	GameManager.register_level(LEVEL_PATH)
	GameManager.set_initial_checkpoint(player.global_transform)
	player.set_physics_process(true)
