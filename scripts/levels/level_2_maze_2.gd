@tool
class_name Level2Maze2
extends Level2Maze

## Laberinto 2 del Nivel 2: mapa de descanso de 11 × 7.
##
## Usa el mismo constructor que el Laberinto 1, pero carga el mapa y las dos
## bifurcaciones desde Level2Data. No pinta contraste de suelo: el brief solo
## pide una flecha y una antorcha en cada bifurcación.


func _ready() -> void:
	maze_text = Level2Data.MAZE_2_MAP
	junctions = Level2Data.maze_2_junctions()
	paint_floor_patches = false
	super._ready()
