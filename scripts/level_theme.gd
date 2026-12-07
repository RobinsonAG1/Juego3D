@tool
class_name LevelTheme
extends Resource
## Tema visual de un nivel: cielo, sol, ambiente, niebla y materiales.
##
## Un recurso por nivel en res://themes/theme_level_N.tres. ThemeApplier lo
## lee y configura el WorldEnvironment, la DirectionalLight3D, los
## MazeGenerator y la decoración. Cambiar el aspecto de un nivel es editar su
## .tres en el Inspector: no hay que tocar código.

## Claves de la paleta que usan los props del kit de decoración.
const PALETTE_KEYS: Array[String] = [
	"stone", "stone_dark", "trim", "moss", "crystal", "metal", "flame", "cloud", "cloth",
]

@export var display_name: String = ""
## Nombre → Color. Los props leen de aquí sus colores (ver PALETTE_KEYS).
@export var palette: Dictionary = {}

@export_group("Cielo")
## Si se desactiva, el fondo es un color liso (sky_top): cuevas e interiores.
@export var sky_enabled: bool = true
@export var sky_top: Color = Color("#7FB2D8")
@export var sky_horizon: Color = Color("#DCE9EE")
## Color del cielo por debajo del horizonte. Con alfa 0 se deriva de sky_horizon.
@export var sky_ground: Color = Color(0.0, 0.0, 0.0, 0.0)

@export_group("Sol")
@export var sun_color: Color = Color("#FFF1D6")
@export var sun_energy: float = 1.1
## Rotación de la luz direccional en grados.
@export var sun_rotation: Vector3 = Vector3(-50.0, -30.0, 0.0)
@export var sun_shadows: bool = true

@export_group("Ambiente")
@export var ambient_color: Color = Color("#BFD9E6")
@export var ambient_energy: float = 0.6
## Si se activa, la luz ambiental sale del cielo en vez de ambient_color.
@export var ambient_from_sky: bool = false
@export var fog_color: Color = Color("#CFE0E6")
## 0 desactiva la niebla.
@export var fog_density: float = 0.004
## Cuánto tapa la niebla el cielo (1 = del todo, 0 = nada).
@export_range(0.0, 1.0, 0.05) var fog_sky_affect: float = 1.0
@export var glow_enabled: bool = false
@export var glow_intensity: float = 0.6
@export var tonemap_exposure: float = 1.0
## Punto blanco del tonemap fílmico: cuanto mayor, menos se queman las
## superficies claras al sol.
@export var tonemap_white: float = 3.0

@export_group("Materiales")
@export var wall_material: Material
@export var floor_material: Material
## Suelo del camino correcto (algo más claro).
@export var floor_correct_material: Material
## Suelo de los callejones (más oscuro).
@export var floor_deadend_material: Material
## Nombre → Material para acentos propios del nivel (lava, bronce, musgo...).
@export var accent_materials: Dictionary = {}


func get_color(key: String, fallback: Color = Color.WHITE) -> Color:
	var value: Variant = palette.get(key)
	if value is Color:
		return value
	return fallback


func get_accent(key: String) -> Material:
	return accent_materials.get(key) as Material
