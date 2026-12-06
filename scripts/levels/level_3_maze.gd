@tool
class_name Level3Maze
extends MazeFeatures
## Laberintos del Nivel 3. Carga el mapa y las guías desde Level3Data según
## "maze_index" y delega la construcción en MazeFeatures.

## 0 = Laberinto 1 «La Galería de las Vagonetas», 1 = Laberinto 2 «Las Vetas Profundas».
@export_enum("Laberinto 1", "Laberinto 2") var maze_index: int = 0


func rebuild() -> void:
	_load_data()
	super.rebuild()


func _load_data() -> void:
	match maze_index:
		1:
			maze_text = Level3Data.MAZE_2_MAP
			guides = Level3Data.maze_2_guides()
		_:
			maze_text = Level3Data.MAZE_1_MAP
			guides = Level3Data.maze_1_guides()
