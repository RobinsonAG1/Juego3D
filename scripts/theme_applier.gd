@tool
class_name ThemeApplier
extends Node
## Aplica un LevelTheme al nivel: WorldEnvironment, DirectionalLight3D,
## materiales de los MazeGenerator y colores de la decoración.
##
## Uso: añade este nodo a la escena del nivel, asigna "Level Theme" y las rutas
## del WorldEnvironment y del sol. En el editor, marca "Apply Now" para verlo.
## No mueve ni reconstruye geometría: solo cambia materiales y luces.

signal theme_applied(applied: LevelTheme)

@export var level_theme: LevelTheme
@export var environment_path: NodePath
@export var sun_path: NodePath
## Raíz bajo la que se buscan los MazeGenerator y la decoración.
@export var targets_root: NodePath = NodePath("..")
@export var apply_on_ready: bool = true
@export var apply_to_mazes: bool = true
@export var apply_to_decor: bool = true
## Pulsa esta casilla en el Inspector para aplicar el tema en el editor.
@export var apply_now: bool = false:
	set(value):
		apply_now = false
		if value and is_inside_tree():
			apply()


func _ready() -> void:
	if apply_on_ready and not Engine.is_editor_hint():
		apply()


## Aplica "new_theme" (o el tema ya asignado si es null).
func apply(new_theme: LevelTheme = null) -> void:
	if new_theme != null:
		level_theme = new_theme
	if level_theme == null:
		push_warning("ThemeApplier: no hay LevelTheme asignado.")
		return

	_apply_environment(get_node_or_null(environment_path) as WorldEnvironment)
	_apply_sun(get_node_or_null(sun_path) as DirectionalLight3D)

	var root: Node = get_node_or_null(targets_root)
	if root != null:
		if apply_to_mazes:
			_apply_to_mazes(root)
		if apply_to_decor:
			_apply_to_decor(root)
	theme_applied.emit(level_theme)


func _apply_environment(world: WorldEnvironment) -> void:
	if world == null:
		return
	var env: Environment = world.environment
	if env == null:
		env = Environment.new()
		world.environment = env

	var sky_material: ProceduralSkyMaterial = null
	if env.sky != null:
		sky_material = env.sky.sky_material as ProceduralSkyMaterial
	if sky_material == null:
		sky_material = ProceduralSkyMaterial.new()
		var sky := Sky.new()
		sky.sky_material = sky_material
		# El cielo no cambia durante la partida: se calcula una sola vez.
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		sky.radiance_size = Sky.RADIANCE_SIZE_64
		env.sky = sky
	sky_material.sky_top_color = level_theme.sky_top
	sky_material.sky_horizon_color = level_theme.sky_horizon
	sky_material.ground_horizon_color = level_theme.sky_horizon
	sky_material.ground_bottom_color = level_theme.sky_ground if level_theme.sky_ground.a > 0.0 else level_theme.sky_horizon.darkened(0.35)

	if level_theme.sky_enabled:
		env.background_mode = Environment.BG_SKY
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = level_theme.sky_top
	# Ambiente de color plano: más barato que derivarlo del cielo.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if level_theme.ambient_from_sky else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = level_theme.ambient_color
	env.ambient_light_energy = level_theme.ambient_energy
	env.fog_enabled = level_theme.fog_density > 0.0
	env.fog_light_color = level_theme.fog_color
	env.fog_density = level_theme.fog_density
	env.fog_sky_affect = level_theme.fog_sky_affect
	env.glow_enabled = level_theme.glow_enabled
	env.glow_intensity = level_theme.glow_intensity
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = level_theme.tonemap_exposure
	env.tonemap_white = level_theme.tonemap_white


func _apply_sun(sun: DirectionalLight3D) -> void:
	if sun == null:
		return
	sun.light_color = level_theme.sun_color
	sun.light_energy = level_theme.sun_energy
	sun.rotation_degrees = level_theme.sun_rotation
	sun.shadow_enabled = level_theme.sun_shadows


func _apply_to_mazes(node: Node) -> void:
	if node is MazeGenerator:
		_apply_to_maze(node as MazeGenerator)
	for child: Node in node.get_children():
		_apply_to_mazes(child)


## Asigna los materiales y, si el laberinto ya está generado, los cambia en
## las mallas existentes sin reconstruir nada.
func _apply_to_maze(maze: MazeGenerator) -> void:
	if level_theme.wall_material != null:
		maze.wall_material = level_theme.wall_material
	if level_theme.floor_material != null:
		maze.floor_material = level_theme.floor_material

	var generated: Node = maze.get_node_or_null("Generated")
	if generated == null:
		return
	var walls: Node = generated.get_node_or_null("Walls")
	if walls != null and level_theme.wall_material != null:
		for wall: Node in walls.get_children():
			var wall_mesh: MeshInstance3D = wall.get_node_or_null("Mesh") as MeshInstance3D
			if wall_mesh != null:
				wall_mesh.material_override = level_theme.wall_material
	var floor_mesh: MeshInstance3D = generated.get_node_or_null("Floor/Mesh") as MeshInstance3D
	if floor_mesh != null and level_theme.floor_material != null:
		floor_mesh.material_override = level_theme.floor_material


func _apply_to_decor(root: Node) -> void:
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(DecorProp.GROUP):
		if (node == root or root.is_ancestor_of(node)) and node.has_method("apply_theme"):
			node.call("apply_theme", level_theme)
