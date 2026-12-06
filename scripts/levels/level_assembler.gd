@tool
class_name LevelAssembler
extends Node3D
## Encadena secciones de nivel usando sus marcadores Entry/Exit.
##
## La primera sección queda fija; cada siguiente se desplaza para que su Entry
## quede "offset" metros después del Exit anterior. Por defecto el desfase es
## media casilla (1,5 m en X), el mismo que usa el Nivel 2 entre secciones.
##
## El método assemble() es idempotente: repetirlo no acumula desplazamientos.
## En el editor, activa "Assemble Now" para previsualizar el ensamblado.

## Secciones en orden de recorrido. Cada una debe tener Entry y Exit.
@export var sections: Array[NodePath] = []

## Desplazamiento desde el Exit anterior hasta la Entry siguiente.
@export var offset: Vector3 = Vector3(1.5, 0.0, 0.0)

@export var assemble_now: bool = false:
	set(value):
		assemble_now = false
		if value and is_inside_tree():
			assemble()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	assemble()


## Alinea todas las secciones en cadena. Devuelve false si falta un marcador.
func assemble() -> bool:
	var nodes: Array[Node3D] = []
	for path: NodePath in sections:
		var node := get_node_or_null(path) as Node3D
		if node == null:
			push_error("LevelAssembler: no se encontró la sección '%s'." % path)
			return false
		nodes.append(node)

	for i: int in range(1, nodes.size()):
		var previous_exit := nodes[i - 1].get_node_or_null("Exit") as Node3D
		var entry := nodes[i].get_node_or_null("Entry") as Node3D
		if previous_exit == null or entry == null:
			push_error("LevelAssembler: falta Entry/Exit en '%s'." % nodes[i].name)
			return false

		var target: Vector3 = previous_exit.global_position + offset
		nodes[i].global_position += target - entry.global_position

	return true
