@tool
class_name Level3Section
extends ParkourSection
## Sección de parkour del Nivel 3.
##
## Igual que Level2Section: hereda la construcción y la validación de
## ParkourSection y, antes de construir, carga las tablas desde Level3Data.
## Añade la tabla de plataformas frágiles.
##
## Para previsualizar en el editor, activa "Regenerate" en el Inspector.

@export_enum("parkour_a", "parkour_b") var section_key: String = "parkour_a"
## Si se desactiva, se usan las tablas escritas en la propia escena.
@export var use_data_tables: bool = true


## Carga los datos y delega la construcción en ParkourSection.
func build() -> void:
	_apply_data()
	super.build()


func _apply_data() -> void:
	if not use_data_tables:
		return

	match section_key:
		"parkour_a":
			platform_table = Level3Data.parkour_a_platforms()
			ramp_table = Level3Data.parkour_a_ramps()
			moving_platform_table = []
			crumbling_table = Level3Data.parkour_a_crumbling()
			checkpoint_table = Level3Data.parkour_a_checkpoints()
			rail_table = []
			jump_table = Level3Data.parkour_a_jumps()
			goal_table = []
		"parkour_b":
			platform_table = Level3Data.parkour_b_platforms()
			ramp_table = []
			moving_platform_table = Level3Data.parkour_b_moving_platforms()
			crumbling_table = Level3Data.parkour_b_crumbling()
			checkpoint_table = Level3Data.parkour_b_checkpoints()
			rail_table = Level3Data.parkour_b_rails()
			jump_table = Level3Data.parkour_b_jumps()
			goal_table = Level3Data.parkour_b_goals()
		_:
			push_warning("Level3Section: sección desconocida '%s'." % section_key)
