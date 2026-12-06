@tool
class_name Level4Maze
extends MazeFeatures
## Laberintos del Nivel 4. Carga el mapa y las guías desde Level4Data según
## "maze_index" y delega la construcción en MazeFeatures, que levanta los
## muros bajos "=".

## 0 = Laberinto 1 «El Seto del Jardinero», 1 = Laberinto 2 «El Jardín Alto».
@export_enum("Laberinto 1", "Laberinto 2") var maze_index: int = 0


func rebuild() -> void:
	_load_data()
	super.rebuild()


func _load_data() -> void:
	cell_size = Level4Data.CELL_SIZE
	wall_height = Level4Data.WALL_HEIGHT
	floor_thickness = Level4Data.FLOOR_THICKNESS
	low_wall_height = Level4Data.LOW_WALL_HEIGHT
	match maze_index:
		1:
			maze_text = Level4Data.MAZE_2_MAP
			guides = Level4Data.maze_2_guides()
		_:
			maze_text = Level4Data.MAZE_1_MAP
			guides = Level4Data.maze_1_guides()
