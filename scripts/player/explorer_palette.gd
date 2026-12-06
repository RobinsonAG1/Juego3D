@tool
class_name ExplorerPalette
extends Resource
## Variante de color (skin) del explorador.
##
## Se asigna a la propiedad "palette" de ExplorerModel. Al reconstruirse, el
## modelo copia estos colores a los suyos. Para crear una variante nueva,
## duplica uno de los .tres de assets/player/skins y cambia los colores.
##
## No uses colores vivos con significado en el juego: rojo (cae), naranja
## (plataforma estable), dorado (meta), lima (trampolín), verde (palanca),
## cian (checkpoint) ni violeta (se mueve).

const COLOR_PROPERTIES: PackedStringArray = [
	"hat_color", "band_color", "jacket_color", "shirt_color", "pants_color", "boots_color",
	"backpack_color", "buckle_color", "skin_color", "hair_color", "eye_color",
]

@export var display_name: String = "Clásico"
@export var hat_color: Color = Color("8A5A3C")
@export var band_color: Color = Color("553828")
@export var jacket_color: Color = Color("7A4A2E")
@export var shirt_color: Color = Color("C9B48A")
@export var pants_color: Color = Color("93805A")
@export var boots_color: Color = Color("4A3024")
@export var backpack_color: Color = Color("5C4334")
@export var buckle_color: Color = Color("9A8468")
@export var skin_color: Color = Color("E8B48F")
@export var hair_color: Color = Color("4A3226")
@export var eye_color: Color = Color("1E1712")


## Copia los colores a un objeto con las mismas propiedades (el modelo).
func apply_to(target: Object) -> void:
	for property: String in COLOR_PROPERTIES:
		target.set(property, get(property))


func get_colors() -> Array[Color]:
	var colors: Array[Color] = []
	for property: String in COLOR_PROPERTIES:
		colors.append(get(property))
	return colors
