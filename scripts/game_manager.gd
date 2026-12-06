extends Node

## GameManager (autoload).
##
## Guarda el checkpoint actual, gestiona el respawn con fundido y cambia de nivel.
## El autoload debe estar registrado en project.godot como "GameManager".

signal checkpoint_activated(checkpoint_position: Vector3)
signal respawn_started
signal respawn_finished

const FADE_DURATION: float = 0.3
const INVULNERABILITY_TIME: float = 1.0

var current_level_path: String = ""
var checkpoint_transform: Transform3D = Transform3D.IDENTITY
var has_checkpoint: bool = false

var _respawning: bool = false
## Paso de física en el que termina la invulnerabilidad. Se cuenta en pasos
## de juego y no en reloj real: así dura lo mismo aunque el juego vaya lento
## o rápido, y las pruebas automáticas son repetibles.
var _invulnerable_until_frame: int = 0
var _changing_level: bool = false

var _fade_rect: ColorRect
var _fade_tween: Tween
var _message_label: Label
var _message_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_ui()


## Crea una capa de UI persistente para el fundido y los mensajes.
func _create_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GameUI"
	layer.layer = 100
	add_child(layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = Color.BLACK
	_fade_rect.modulate = Color(1, 1, 1, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_message_label = Label.new()
	_message_label.name = "Message"
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.add_theme_font_size_override("font_size", 42)
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	_message_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_message_label.add_theme_constant_override("outline_size", 8)
	_message_label.modulate = Color(1, 1, 1, 0)
	_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_message_label)
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func register_level(level_path: String) -> void:
	current_level_path = level_path


func set_checkpoint(world_transform: Transform3D) -> void:
	checkpoint_transform = world_transform
	has_checkpoint = true
	checkpoint_activated.emit(world_transform.origin)


func set_initial_checkpoint(world_transform: Transform3D) -> void:
	if not has_checkpoint:
		set_checkpoint(world_transform)


func is_invulnerable() -> bool:
	return Engine.get_physics_frames() < _invulnerable_until_frame


## Punto de entrada para KillZone y cualquier peligro de caída.
func request_respawn() -> void:
	# "_respawning" ya evita respawns duplicados. La invulnerabilidad es para
	# peligros de daño, no para impedir volver a caer al vacío.
	if _respawning:
		return
	_start_respawn()


func _start_respawn() -> void:
	_respawning = true
	respawn_started.emit()

	var player: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player == null:
		_respawning = false
		return

	# Sin checkpoint registrado, reinicia el nivel en lugar de reaparecer en el
	# punto actual (que, tras una caída, estaría debajo del suelo).
	if not has_checkpoint:
		_respawning = false
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path != "":
			get_tree().reload_current_scene()
		else:
			push_warning("GameManager: no hay checkpoint registrado.")
		return

	player.set_physics_process(false)
	player.velocity = Vector3.ZERO

	await _fade_to(1.0, FADE_DURATION)

	player.global_transform = checkpoint_transform
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)

	await _fade_to(0.0, FADE_DURATION)

	_invulnerable_until_frame = Engine.get_physics_frames() 		+ roundi(INVULNERABILITY_TIME * Engine.physics_ticks_per_second)
	_respawning = false
	respawn_finished.emit()


func _fade_to(target_alpha: float, duration: float) -> void:
	if _fade_rect == null:
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "modulate:a", target_alpha, duration)
	await _fade_tween.finished


## Muestra un mensaje temporal centrado (por ejemplo, "Nivel 2 próximamente").
func show_message(text: String, duration: float = 3.0) -> void:
	if _message_label == null:
		return

	_message_label.text = text
	_message_label.modulate = Color(1, 1, 1, 1)

	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()

	_message_tween = create_tween()
	_message_tween.tween_interval(duration)
	_message_tween.tween_property(_message_label, "modulate:a", 0.0, 0.4)


## Carga el siguiente nivel o avisa si todavía no existe.
func finish_level(next_scene: String, message: String = "Nivel 2 próximamente") -> void:
	if _changing_level:
		return

	_changing_level = true

	if not ResourceLoader.exists(next_scene):
		show_message(message)
		_changing_level = false
		return

	current_level_path = next_scene
	has_checkpoint = false
	_invulnerable_until_frame = 0

	var error: Error = get_tree().change_scene_to_file(next_scene)
	if error != OK:
		_changing_level = false
		show_message("No se pudo cargar el siguiente nivel.")
		return

	await get_tree().process_frame
	_changing_level = false
