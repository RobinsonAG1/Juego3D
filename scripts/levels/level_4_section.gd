@tool
class_name Level4Section
extends ParkourSection
## Sección de parkour del Nivel 4.
##
## Igual que Level3Section: hereda la construcción y la validación de
## ParkourSection y, antes de construir, carga las tablas desde Level4Data.
## Añade los trampolines y decora los elevadores (móviles con "elevator": true)
## con una flecha violeta hacia arriba y un zumbido en bucle.
##
## Para previsualizar en el editor, activa "Regenerate" en el Inspector.

const ELEVATOR_ARROW_SCENE: PackedScene = preload("res://prefabs/world/floor_arrow.tscn")
const ELEVATOR_ARROW_MATERIAL: Material = preload("res://assets/materials/mat_edge_violet.tres")
const ELEVATOR_SOUND: AudioStream = preload("res://assets/audio/elevator_loop.wav")

@export_enum("parkour_a", "parkour_b") var section_key: String = "parkour_a"
## Si se desactiva, se usan las tablas escritas en la propia escena.
@export var use_data_tables: bool = true


## Carga los datos, delega la construcción en ParkourSection y decora los
## elevadores.
func build() -> void:
	_apply_data()
	super.build()
	_decorate_elevators()


## Elevadores generados (móviles marcados con "elevator").
func get_elevators() -> Array[MovingPlatform]:
	var result: Array[MovingPlatform] = []
	var root: Node = get_node_or_null(GENERATED_NAME)
	if root == null:
		return result
	for data: Dictionary in moving_platform_table:
		if bool(data.get("elevator", false)):
			var node := root.get_node_or_null(String(data.get("name", ""))) as MovingPlatform
			if node != null:
				result.append(node)
	return result


func _apply_data() -> void:
	if not use_data_tables:
		return

	match section_key:
		"parkour_a":
			platform_table = Level4Data.parkour_a_platforms()
			ramp_table = Level4Data.parkour_a_ramps()
			moving_platform_table = Level4Data.parkour_a_moving_platforms()
			crumbling_table = []
			jump_pad_table = Level4Data.parkour_a_jump_pads()
			checkpoint_table = Level4Data.parkour_a_checkpoints()
			rail_table = []
			jump_table = Level4Data.parkour_a_jumps()
			goal_table = []
		"parkour_b":
			platform_table = Level4Data.parkour_b_platforms()
			ramp_table = []
			moving_platform_table = Level4Data.parkour_b_moving_platforms()
			crumbling_table = []
			jump_pad_table = Level4Data.parkour_b_jump_pads()
			checkpoint_table = Level4Data.parkour_b_checkpoints()
			rail_table = []
			jump_table = Level4Data.parkour_b_jumps()
			goal_table = Level4Data.parkour_b_goals()
		_:
			push_warning("Level4Section: sección desconocida '%s'." % section_key)


## Flecha hacia arriba en la cara oeste (la que mira al jugador que llega) y
## zumbido en bucle que se oye solo de cerca.
func _decorate_elevators() -> void:
	for elevator: MovingPlatform in get_elevators():
		var arrow := ELEVATOR_ARROW_SCENE.instantiate() as Node3D
		arrow.name = "ArrowUp"
		# La flecha apunta a +X en el plano XZ: girada 90° sobre Z apunta a +Y
		# y queda en el plano YZ, pegada a la cara oeste.
		arrow.rotation = Vector3(0.0, 0.0, PI / 2.0)
		arrow.position = Vector3(-elevator.size.x * 0.5 - 0.03, 0.0, 0.0)
		for child: Node in arrow.get_children():
			if child is MeshInstance3D:
				(child as MeshInstance3D).material_override = ELEVATOR_ARROW_MATERIAL
		elevator.add_child(arrow)
		_set_owner_recursive(arrow)

		var hum := AudioStreamPlayer3D.new()
		hum.name = "Hum"
		hum.stream = ELEVATOR_SOUND
		hum.volume_db = -14.0
		hum.unit_size = 2.0
		hum.max_distance = 10.0
		hum.autoplay = not Engine.is_editor_hint()
		elevator.add_child(hum)
		_set_owner(hum)

