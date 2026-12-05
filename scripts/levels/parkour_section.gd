@tool
class_name ParkourSection
extends Node3D
## Construye una sección de parkour a partir de tablas editables.
##
## El origen de la sección es su marcador Entry (borde de despegue). Las
## plataformas son cajas centradas; las rampas usan su borde bajo como origen y
## suben hacia +X local antes de aplicar "yaw_degrees".
##
## Tablas:
##   platform_table:   name, position (centro), size, kind ("platform"/"floor")
##   ramp_table:       name, position (borde bajo), yaw_degrees, run, rise, width, thickness
##   checkpoint_table: name, position (a ras de suelo), yaw_degrees
##   jump_table:       name, gap, rise
##
## "Regenerate" reconstruye la sección en el editor.

const GENERATED_NAME := "Generated"

@export_group("Escenas")
@export var platform_scene: PackedScene = preload("res://prefabs/world/platform.tscn")
@export var ramp_scene: PackedScene = preload("res://prefabs/world/ramp.tscn")
@export var checkpoint_scene: PackedScene = preload("res://prefabs/world/checkpoint.tscn")

@export_group("Materiales")
@export var platform_material: Material = preload("res://assets/materials/mat_platform.tres")
@export var floor_material: Material = preload("res://assets/materials/mat_floor.tres")
@export var ramp_material: Material = preload("res://assets/materials/mat_ramp.tres")

@export_group("Tablas")
@export var platform_table: Array[Dictionary] = []
@export var ramp_table: Array[Dictionary] = []
@export var checkpoint_table: Array[Dictionary] = []
@export var jump_table: Array[Dictionary] = []

@export_group("Validación")
@export var run_speed: float = 6.0
@export var jump_velocity: float = 7.5
@export var gravity: float = 22.0
@export_range(0.1, 1.0, 0.01) var max_distance_ratio: float = 0.62
@export var max_rise: float = 0.6

@export var regenerate: bool = false:
	set(value):
		regenerate = false
		if value and is_inside_tree():
			build()
			validate_jumps()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	build()
	validate_jumps()


## Reconstruye toda la geometría generada.
func build() -> void:
	_clear()

	var root := Node3D.new()
	root.name = GENERATED_NAME
	add_child(root)
	_set_owner(root)

	for data: Dictionary in platform_table:
		_spawn_platform(root, data)
	for data: Dictionary in ramp_table:
		_spawn_ramp(root, data)
	for data: Dictionary in checkpoint_table:
		_spawn_checkpoint(root, data)


func _spawn_platform(parent: Node3D, data: Dictionary) -> void:
	if platform_scene == null:
		return

	var platform: LevelPlatform = platform_scene.instantiate() as LevelPlatform
	if platform == null:
		return

	platform.name = String(data.get("name", "Platform"))
	platform.size = data.get("size", Vector3.ONE) as Vector3
	platform.position = data.get("position", Vector3.ZERO) as Vector3

	var kind: String = String(data.get("kind", "platform"))
	platform.surface_material = floor_material if kind == "floor" else platform_material

	parent.add_child(platform)
	_set_owner_recursive(platform)


func _spawn_ramp(parent: Node3D, data: Dictionary) -> void:
	if ramp_scene == null:
		return

	var ramp: LevelRamp = ramp_scene.instantiate() as LevelRamp
	if ramp == null:
		return

	ramp.name = String(data.get("name", "Ramp"))
	ramp.run = float(data.get("run", 5.0))
	ramp.rise = float(data.get("rise", 0.0))
	ramp.width = float(data.get("width", 3.0))
	ramp.thickness = float(data.get("thickness", 0.4))
	ramp.surface_material = ramp_material
	ramp.rotation.y = deg_to_rad(float(data.get("yaw_degrees", 0.0)))
	ramp.position = data.get("position", Vector3.ZERO) as Vector3

	parent.add_child(ramp)
	_set_owner_recursive(ramp)


func _spawn_checkpoint(parent: Node3D, data: Dictionary) -> void:
	if checkpoint_scene == null:
		return

	var checkpoint: Checkpoint = checkpoint_scene.instantiate() as Checkpoint
	if checkpoint == null:
		return

	checkpoint.name = String(data.get("name", "Checkpoint"))
	checkpoint.position = data.get("position", Vector3.ZERO) as Vector3
	checkpoint.rotation.y = deg_to_rad(float(data.get("yaw_degrees", 0.0)))

	parent.add_child(checkpoint)
	_set_owner_recursive(checkpoint)


## Comprueba cada salto contra los límites del jugador.
func validate_jumps() -> bool:
	var max_height: float = (jump_velocity * jump_velocity) / (2.0 * gravity)
	var air_time: float = (2.0 * jump_velocity) / gravity
	var max_distance: float = run_speed * air_time
	var allowed_distance: float = max_distance * max_distance_ratio
	var ok: bool = true

	for data: Dictionary in jump_table:
		var label: String = String(data.get("name", "Salto"))
		var gap: float = float(data.get("gap", 0.0))
		var rise: float = float(data.get("rise", 0.0))

		if gap > allowed_distance + 0.001:
			push_error("%s (%s): hueco %.2f m > %.2f m permitidos (%.0f %% de %.2f m)." % [
				name, label, gap, allowed_distance, max_distance_ratio * 100.0, max_distance
			])
			ok = false

		if rise > max_rise + 0.001 or rise > max_height:
			push_error("%s (%s): subida %.2f m > máximo %.2f m (altura de salto %.2f m)." % [
				name, label, rise, minf(max_rise, max_height), max_height
			])
			ok = false

		var effective_reach: float = _reach_for_rise(rise)
		if gap > effective_reach + 0.001:
			push_error("%s (%s): salto imposible (hueco %.2f m, alcance %.2f m)." % [
				name, label, gap, effective_reach
			])
			ok = false

	if ok:
		print("ParkourSection '%s': %d saltos válidos. Hueco máx. %.2f m, alcance %.2f m." % [
			name, jump_table.size(), allowed_distance, max_distance
		])

	return ok


## Alcance horizontal al aterrizar "rise" metros más arriba.
func _reach_for_rise(rise: float) -> float:
	var discriminant: float = jump_velocity * jump_velocity - 2.0 * gravity * rise
	if discriminant < 0.0:
		return 0.0
	var landing_time: float = (jump_velocity + sqrt(discriminant)) / gravity
	return run_speed * landing_time


func _clear() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old:
		remove_child(old)
		old.queue_free()


func _set_owner(node: Node) -> void:
	if Engine.is_editor_hint() and get_tree() and get_tree().edited_scene_root:
		node.owner = get_tree().edited_scene_root


func _set_owner_recursive(node: Node) -> void:
	_set_owner(node)
	for child: Node in node.get_children():
		_set_owner_recursive(child)
