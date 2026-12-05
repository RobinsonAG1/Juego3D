class_name LevelGoal
extends Area3D
## Meta del nivel. Al tocarla, carga "next_level" o muestra un mensaje si esa
## escena todavía no existe.
##
## Capas: 3 = triggers, máscara = 2 (jugador).

@export_file("*.tscn") var next_level: String = "res://levels/level_2.tscn"
@export var message: String = "Nivel 2 próximamente"

var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _triggered or not body.is_in_group("player"):
		return

	_triggered = true
	GameManager.finish_level(next_level, message)
