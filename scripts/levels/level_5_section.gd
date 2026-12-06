@tool
class_name Level5Section
extends Level4Section
## Sección de parkour del Nivel 5.
##
## Hereda de Level4Section (construcción, validación, trampolines y elevadores
## con flecha y zumbido) y carga las tablas desde Level5Data, incluida la de
## peligros (péndulos y barredoras).
##
## Las plataformas móviles toman la superficie de la sección (obsidiana) y
## conservan su borde violeta.
##
## Para previsualizar en el editor, activa "Regenerate" en el Inspector.


func build() -> void:
	super.build()
	_apply_moving_surface()


## Plataformas móviles generadas (lanzaderas y elevadores), en su orden.
func get_moving_platforms() -> Array[MovingPlatform]:
	var result: Array[MovingPlatform] = []
	var root: Node = get_node_or_null(GENERATED_NAME)
	if root == null:
		return result
	for data: Dictionary in moving_platform_table:
		var node := root.get_node_or_null(String(data.get("name", ""))) as MovingPlatform
		if node != null:
			result.append(node)
	return result


func _apply_moving_surface() -> void:
	for platform: MovingPlatform in get_moving_platforms():
		platform.surface_material = platform_material


func _apply_data() -> void:
	if not use_data_tables:
		return

	match section_key:
		"parkour_a":
			platform_table = Level5Data.parkour_a_platforms()
			ramp_table = []
			moving_platform_table = []
			crumbling_table = Level5Data.parkour_a_crumbling()
			jump_pad_table = Level5Data.parkour_a_jump_pads()
			checkpoint_table = Level5Data.parkour_a_checkpoints()
			rail_table = []
			jump_table = Level5Data.parkour_a_jumps()
			goal_table = []
			hazard_table = Level5Data.parkour_a_hazards()
		"parkour_b":
			platform_table = Level5Data.parkour_b_platforms()
			ramp_table = []
			moving_platform_table = Level5Data.parkour_b_moving_platforms()
			crumbling_table = Level5Data.parkour_b_crumbling()
			jump_pad_table = Level5Data.parkour_b_jump_pads()
			checkpoint_table = Level5Data.parkour_b_checkpoints()
			rail_table = []
			jump_table = Level5Data.parkour_b_jumps()
			goal_table = Level5Data.parkour_b_goals()
			hazard_table = Level5Data.parkour_b_hazards()
		_:
			push_warning("Level5Section: sección desconocida '%s'." % section_key)
