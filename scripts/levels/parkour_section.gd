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
##   platform_table:         name, position (centro), size, kind
##                           ("platform"/"floor"/"wall")
##   ramp_table:             name, position (borde bajo), yaw_degrees, run, rise, width, thickness
##   moving_platform_table:  name, position (centro), size, travel, speed, pause_time,
##                           phase, centered, smooth
##   crumbling_table:        name, position (centro), size y, opcionales,
##                           collapse_delay y respawn_time (plataformas frágiles)
##   checkpoint_table:       name, position (a ras de suelo), yaw_degrees
##   rail_table:             name, position (centro de la tira), length, yaw_degrees,
##                           posts, post_height
##   goal_table:             name, position (a ras de suelo), yaw_degrees
##   jump_pad_table:         name, position (centro, a ras de la cara superior de su
##                           plataforma) y, opcionales, size y launch_velocity
##   jump_table:             name, gap, rise y, opcional, launch_velocity (salto
##                           con trampolín: se valida con esa velocidad vertical
##                           y sin el límite de subida "max_rise")
##   hazard_table:           name, kind ("pendulum"/"sweeper"/"spikes"), position
##                           (a ras de la cara superior de su plataforma) y,
##                           opcionales, yaw_degrees y time_offset (peligros que
##                           devuelven al último checkpoint)
##
## Las plataformas aceptan "edge_material" opcional; si falta, conservan el
## borde de su escena.
##
## "Regenerate" reconstruye la sección en el editor.

const GENERATED_NAME := "Generated"

@export_group("Escenas")
@export var platform_scene: PackedScene = preload("res://prefabs/world/platform.tscn")
@export var floor_scene: PackedScene = preload("res://prefabs/world/platform.tscn")
@export var ramp_scene: PackedScene = preload("res://prefabs/world/ramp.tscn")
@export var checkpoint_scene: PackedScene = preload("res://prefabs/world/checkpoint.tscn")
@export var moving_platform_scene: PackedScene = preload("res://prefabs/world/moving_platform.tscn")
@export var crumbling_platform_scene: PackedScene = preload("res://prefabs/world/crumbling_platform.tscn")
@export var jump_pad_scene: PackedScene = preload("res://prefabs/world/jump_pad.tscn")
@export var rail_scene: PackedScene = preload("res://prefabs/world/rail.tscn")
@export var rail_post_scene: PackedScene = preload("res://prefabs/world/rail_post.tscn")
@export var goal_scene: PackedScene
@export var pendulum_scene: PackedScene = preload("res://prefabs/world/pendulum.tscn")
@export var sweeper_scene: PackedScene = preload("res://prefabs/world/sweeper.tscn")
@export var spike_trap_scene: PackedScene = preload("res://prefabs/world/spike_trap.tscn")

@export_group("Materiales")
@export var platform_material: Material = preload("res://assets/materials/mat_platform.tres")
@export var floor_material: Material = preload("res://assets/materials/mat_floor.tres")
@export var ramp_material: Material = preload("res://assets/materials/mat_ramp.tres")

@export_group("Tablas")
@export var platform_table: Array[Dictionary] = []
@export var ramp_table: Array[Dictionary] = []
@export var moving_platform_table: Array[Dictionary] = []
@export var crumbling_table: Array[Dictionary] = []
@export var jump_pad_table: Array[Dictionary] = []
@export var checkpoint_table: Array[Dictionary] = []
@export var rail_table: Array[Dictionary] = []
@export var goal_table: Array[Dictionary] = []
@export var jump_table: Array[Dictionary] = []
@export var hazard_table: Array[Dictionary] = []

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
	for data: Dictionary in moving_platform_table:
		_spawn_moving_platform(root, data)
	for data: Dictionary in crumbling_table:
		_spawn_crumbling_platform(root, data)
	for data: Dictionary in jump_pad_table:
		_spawn_jump_pad(root, data)
	for data: Dictionary in checkpoint_table:
		_spawn_checkpoint(root, data)
	for data: Dictionary in rail_table:
		_spawn_rail(root, data)
	for data: Dictionary in goal_table:
		_spawn_goal(root, data)
	for data: Dictionary in hazard_table:
		_spawn_hazard(root, data)


## Peligros generados por "hazard_table", en su orden.
func get_hazards() -> Array[Hazard]:
	var result: Array[Hazard] = []
	var root: Node = get_node_or_null(GENERATED_NAME)
	if root == null:
		return result
	for data: Dictionary in hazard_table:
		var node := root.get_node_or_null(String(data.get("name", ""))) as Hazard
		if node != null:
			result.append(node)
	return result


func _spawn_platform(parent: Node3D, data: Dictionary) -> void:
	var kind: String = String(data.get("kind", "platform"))
	var use_floor: bool = kind == "floor" or kind == "wall"
	var scene: PackedScene = floor_scene if use_floor else platform_scene
	if scene == null:
		return

	var platform: LevelPlatform = scene.instantiate() as LevelPlatform
	if platform == null:
		return

	platform.name = String(data.get("name", "Platform"))
	platform.size = data.get("size", Vector3.ONE) as Vector3
	platform.position = data.get("position", Vector3.ZERO) as Vector3
	platform.surface_material = floor_material if use_floor else platform_material
	var custom_edge := data.get("edge_material") as Material
	if custom_edge != null:
		platform.edge_material = custom_edge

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


func _spawn_moving_platform(parent: Node3D, data: Dictionary) -> void:
	if moving_platform_scene == null:
		return

	var platform: MovingPlatform = moving_platform_scene.instantiate() as MovingPlatform
	if platform == null:
		return

	platform.name = String(data.get("name", "MovingPlatform"))
	platform.size = data.get("size", Vector3.ONE) as Vector3
	platform.position = data.get("position", Vector3.ZERO) as Vector3
	platform.travel = data.get("travel", Vector3.ZERO) as Vector3
	platform.speed = float(data.get("speed", 1.5))
	platform.pause_time = float(data.get("pause_time", 1.0))
	platform.phase = float(data.get("phase", 0.0))
	platform.centered = bool(data.get("centered", false))
	platform.smooth = bool(data.get("smooth", false))
	platform.active = bool(data.get("active", true))

	parent.add_child(platform)
	_set_owner_recursive(platform)


## Plataforma frágil: conserva los materiales y tiempos de su escena salvo
## que la tabla indique "collapse_delay" o "respawn_time".
func _spawn_crumbling_platform(parent: Node3D, data: Dictionary) -> void:
	if crumbling_platform_scene == null:
		return

	var platform: CrumblingPlatform = crumbling_platform_scene.instantiate() as CrumblingPlatform
	if platform == null:
		return

	platform.name = String(data.get("name", "Crumbling"))
	platform.size = data.get("size", Vector3(3.0, 0.5, 3.0)) as Vector3
	platform.position = data.get("position", Vector3.ZERO) as Vector3
	if data.has("collapse_delay"):
		platform.collapse_delay = float(data.collapse_delay)
	if data.has("respawn_time"):
		platform.respawn_time = float(data.respawn_time)

	parent.add_child(platform)
	_set_owner_recursive(platform)


## Trampolín: conserva materiales, sonido y velocidad de su escena salvo que
## la tabla indique "size" o "launch_velocity".
func _spawn_jump_pad(parent: Node3D, data: Dictionary) -> void:
	if jump_pad_scene == null:
		return

	var pad: JumpPad = jump_pad_scene.instantiate() as JumpPad
	if pad == null:
		return

	pad.name = String(data.get("name", "JumpPad"))
	pad.position = data.get("position", Vector3.ZERO) as Vector3
	if data.has("size"):
		pad.size = data.size as Vector3
	if data.has("launch_velocity"):
		pad.launch_velocity = float(data.launch_velocity)

	parent.add_child(pad)
	_set_owner_recursive(pad)


## Crea una tira emisiva y, opcionalmente, un poste en cada extremo.
## El grupo gira con "yaw_degrees"; la tira se estira en su X local.
func _spawn_rail(parent: Node3D, data: Dictionary) -> void:
	if rail_scene == null:
		return

	var length: float = maxf(float(data.get("length", 1.0)), 0.1)
	var group := Node3D.new()
	group.name = String(data.get("name", "Rail"))
	group.position = data.get("position", Vector3.ZERO) as Vector3
	group.rotation.y = deg_to_rad(float(data.get("yaw_degrees", 0.0)))
	parent.add_child(group)

	var strip: Node3D = rail_scene.instantiate() as Node3D
	if strip != null:
		strip.name = "Strip"
		strip.scale = Vector3(length, 1.0, 1.0)
		group.add_child(strip)

	if bool(data.get("posts", true)) and rail_post_scene != null:
		var post_height: float = maxf(float(data.get("post_height", 1.0)), 0.1)
		for side: float in [-1.0, 1.0]:
			var post: Node3D = rail_post_scene.instantiate() as Node3D
			if post == null:
				continue
			post.name = "PostNear" if side < 0.0 else "PostFar"
			post.position = Vector3(side * length * 0.5, 0.0, 0.0)
			post.scale = Vector3(1.0, post_height, 1.0)
			group.add_child(post)

	_set_owner_recursive(group)


## Coloca una meta (LevelGoal) sobre la plataforma correspondiente.
func _spawn_goal(parent: Node3D, data: Dictionary) -> void:
	if goal_scene == null:
		return

	var goal: Node3D = goal_scene.instantiate() as Node3D
	if goal == null:
		return

	goal.name = String(data.get("name", "Goal"))
	goal.position = data.get("position", Vector3.ZERO) as Vector3
	goal.rotation.y = deg_to_rad(float(data.get("yaw_degrees", 0.0)))

	parent.add_child(goal)
	_set_owner_recursive(goal)


## Peligro (péndulo, barredora o pinchos): conserva los parámetros, materiales
## y sonidos de su escena; la tabla solo lo coloca, lo gira y lo desfasa.
func _spawn_hazard(parent: Node3D, data: Dictionary) -> void:
	var scene: PackedScene = null
	match String(data.get("kind", "")):
		"pendulum":
			scene = pendulum_scene
		"sweeper":
			scene = sweeper_scene
		"spikes":
			scene = spike_trap_scene
		_:
			push_warning("%s: peligro de tipo desconocido '%s'." % [name, data.get("kind", "")])
	if scene == null:
		return

	var hazard: Hazard = scene.instantiate() as Hazard
	if hazard == null:
		return

	hazard.name = String(data.get("name", "Hazard"))
	hazard.position = data.get("position", Vector3.ZERO) as Vector3
	hazard.rotation.y = deg_to_rad(float(data.get("yaw_degrees", 0.0)))
	hazard.time_offset = float(data.get("time_offset", 0.0))

	parent.add_child(hazard)
	_set_owner(hazard)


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

		if data.has("launch_velocity"):
			if not _validate_launch(label, gap, rise, float(data.launch_velocity)):
				ok = false
			continue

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
func _reach_for_rise(rise: float, vertical_velocity: float = -1.0) -> float:
	var v: float = jump_velocity if vertical_velocity < 0.0 else vertical_velocity
	var discriminant: float = v * v - 2.0 * gravity * rise
	if discriminant < 0.0:
		return 0.0
	var landing_time: float = (v + sqrt(discriminant)) / gravity
	return run_speed * landing_time


## Salto con trampolín: el vértice debe superar la subida y el hueco debe
## quedar dentro del alcance al aterrizar a esa altura.
func _validate_launch(label: String, gap: float, rise: float, vertical_velocity: float) -> bool:
	var apex: float = (vertical_velocity * vertical_velocity) / (2.0 * gravity)
	var ok: bool = true
	if rise >= apex:
		push_error("%s (%s): subida %.2f m ≥ vértice del trampolín %.2f m." % [name, label, rise, apex])
		ok = false
	var reach: float = _reach_for_rise(rise, vertical_velocity)
	if gap > reach + 0.001:
		push_error("%s (%s): salto con trampolín imposible (hueco %.2f m, alcance %.2f m)." % [
			name, label, gap, reach
		])
		ok = false
	return ok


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
