@tool
class_name Level5Section
extends Level4Section
## Sección de parkour del Nivel 5.
##
## Hereda de Level4Section (construcción, validación, trampolines y elevadores
## con flecha y zumbido) y carga las tablas desde Level5Data, incluida la de
## peligros (péndulos y barredoras).
##
## Para previsualizar en el editor, activa "Regenerate" en el Inspector.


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
		_:
			push_warning("Level5Section: sección desconocida '%s'." % section_key)
