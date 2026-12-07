class_name DecorLevel
extends Node3D
## Base de la decoración de un nivel (scenes/decor/decor_level_N.tscn).
##
## Se instancia dentro de level_N.tscn. Espera a que el nivel haya ensamblado
## sus secciones y entonces construye la decoración anclada a los marcadores
## (Entry, Exit, SpawnPoint, ExitPoint) y a los mapas de los laberintos: no usa
## coordenadas fijas. Al final aplica el LevelTheme.
##
## Nada de lo que crea tiene colisión ni mueve geometría jugable.
## Cada nivel hereda de esta clase y rellena _build_level().

signal built

const GENERATED_NAME: String = "Generated"
const PROP_PATH: String = "res://scenes/decor/props/%s.tscn"
## Los decals de suelo son planos: van a esta altura sobre el suelo.
const FLOOR_PATCH_Y: float = 0.008
## Relieve máximo permitido en los muros de un pasillo.
const WALL_RELIEF: float = 0.15
const DIRECTIONS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

@export var level_theme: LevelTheme
@export var seed_value: int = 7
## Si se desactiva, el tema no cambia los materiales de los laberintos.
@export var theme_mazes: bool = true
@export_group("Laberintos")
## Pinta el camino correcto y los callejones con los suelos del tema.
@export var floor_patches: bool = true
## Parte de los muros con musgo encima (0 a 1).
@export_range(0.0, 1.0, 0.05) var moss_density: float = 0.35
## Parte de las caras de muro con una enredadera (0 a 1).
@export_range(0.0, 1.0, 0.05) var vine_density: float = 0.12

var level: Node3D
var _root: Node3D
var _rng := RandomNumberGenerator.new()
var _particle_materials: Dictionary = {}


## Datos de un laberinto ya generado, en coordenadas de mundo.
class MazeInfo:
	var rows: PackedStringArray
	var width: int
	var height: int
	var cell_size: float
	var wall_height: float
	var xform: Transform3D
	## Casillas del camino S→E.
	var path: Dictionary = {}
	var start := Vector2i(-1, -1)
	var goal := Vector2i(-1, -1)
	## El mismo camino, en orden de S a E.
	var route: Array[Vector2i] = []

	func in_bounds(cell: Vector2i) -> bool:
		return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height

	func is_wall(cell: Vector2i) -> bool:
		return in_bounds(cell) and rows[cell.y][cell.x] == "#"

	func is_free(cell: Vector2i) -> bool:
		return in_bounds(cell) and rows[cell.y][cell.x] != "#"

	## Centro de la casilla a ras de suelo.
	func center(cell: Vector2i) -> Vector3:
		return xform * Vector3((float(cell.x) + 0.5) * cell_size, 0.0, (float(cell.y) + 0.5) * cell_size)

	## Esquina (0,0) y tamaño del laberinto en el mundo.
	func corner() -> Vector3:
		return xform.origin

	func size() -> Vector3:
		return Vector3(float(width) * cell_size, wall_height, float(height) * cell_size)

	## Punto de la cara del muro "cell" que mira hacia "direction".
	func face(cell: Vector2i, direction: Vector2i, y: float) -> Vector3:
		return center(cell) + Vector3(float(direction.x), 0.0, float(direction.y)) * cell_size * 0.5 + Vector3(0.0, y, 0.0)


func _ready() -> void:
	# El nivel ensambla sus secciones en su propio _ready, que corre después
	# del de sus hijos: se espera a que termine.
	build.call_deferred()


## Construye (o reconstruye) toda la decoración.
func build() -> void:
	level = get_parent() as Node3D
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	if level == null:
		return
	_root = Node3D.new()
	_root.name = GENERATED_NAME
	add_child(_root)
	_rng.seed = seed_value
	_build_level()
	_apply_theme()
	built.emit()


## Cada nivel coloca aquí su decoración.
func _build_level() -> void:
	pass


# --- Estadísticas (presupuestos) ---------------------------------------------

func get_triangle_count() -> int:
	return _count_triangles(self)


func get_omni_count() -> int:
	return _count_class(self, "OmniLight3D")


func get_emitter_count() -> int:
	return _count_class(self, "GPUParticles3D")


func _count_triangles(node: Node) -> int:
	var total: int = 0
	if node is MeshInstance3D:
		total += DecorProp.mesh_triangles((node as MeshInstance3D).mesh)
	elif node is MultiMeshInstance3D:
		var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
		if multimesh != null:
			total += DecorProp.mesh_triangles(multimesh.mesh) * multimesh.instance_count
	for child: Node in node.get_children(true):
		total += _count_triangles(child)
	return total


func _count_class(node: Node, type_name: String) -> int:
	var total: int = 1 if node.is_class(type_name) else 0
	for child: Node in node.get_children(true):
		total += _count_class(child, type_name)
	return total


# --- Tema --------------------------------------------------------------------

func _apply_theme() -> void:
	if level_theme == null:
		return
	var applier: ThemeApplier = get_node_or_null("ThemeApplier") as ThemeApplier
	if applier == null:
		applier = ThemeApplier.new()
		applier.name = "ThemeApplier"
		applier.apply_on_ready = false
		add_child(applier)
	var world: Node = _find_first(level, "WorldEnvironment")
	var sun: Node = _find_first(level, "DirectionalLight3D")
	applier.environment_path = applier.get_path_to(world) if world != null else NodePath()
	applier.sun_path = applier.get_path_to(sun) if sun != null else NodePath()
	applier.targets_root = applier.get_path_to(level)
	applier.apply_to_mazes = theme_mazes
	applier.apply(level_theme)


## Primer nodo de la clase dada que no esté a punto de borrarse.
func _find_first(node: Node, type_name: String) -> Node:
	if node.is_class(type_name) and not node.is_queued_for_deletion():
		return node
	for child: Node in node.get_children():
		var found: Node = _find_first(child, type_name)
		if found != null:
			return found
	return null


# --- Laberintos --------------------------------------------------------------

## Lee el laberinto de una sección ("Maze" con MazeGenerator ya generado).
func maze_info(section: Node, maze_node: String = "Maze") -> MazeInfo:
	if section == null:
		return null
	var generator: MazeGenerator = section.get_node_or_null(maze_node) as MazeGenerator
	if generator == null:
		return null
	var generated: Node3D = generator.get_node_or_null("Generated") as Node3D
	if generated == null:
		return null
	var info := MazeInfo.new()
	for line: String in generator.maze_text.split("\n"):
		var clean: String = line.replace("\r", "")
		if clean.strip_edges() != "":
			info.rows.append(clean)
	for row: String in info.rows:
		info.width = maxi(info.width, row.length())
	for i: int in info.rows.size():
		info.rows[i] = info.rows[i].rpad(info.width, " ")
	info.height = info.rows.size()
	info.cell_size = generator.cell_size
	info.wall_height = generator.wall_height
	info.xform = generated.global_transform
	_solve(info)
	return info


## Camino S→E por búsqueda en anchura.
func _solve(info: MazeInfo) -> void:
	var start := Vector2i(-1, -1)
	var goal := Vector2i(-1, -1)
	for z: int in info.height:
		for x: int in info.width:
			if info.rows[z][x] == "S":
				start = Vector2i(x, z)
			elif info.rows[z][x] == "E":
				goal = Vector2i(x, z)
	info.start = start
	info.goal = goal
	if start.x < 0 or goal.x < 0:
		return
	var previous: Dictionary = {start: start}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == goal:
			break
		for direction: Vector2i in DIRECTIONS:
			var next: Vector2i = cell + direction
			if info.is_free(next) and not previous.has(next):
				previous[next] = cell
				queue.append(next)
	if not previous.has(goal):
		return
	var step: Vector2i = goal
	while true:
		info.path[step] = true
		info.route.push_front(step)
		if step == start:
			break
		step = previous[step]


## Viste un laberinto con una sola malla: zócalo oscuro en la base de los
## muros, musgo y hierba encima y enredaderas en la parte alta. Todo lo que
## toca un pasillo sobresale menos de WALL_RELIEF.
func dress_maze(info: MazeInfo, node_name: String) -> MeshInstance3D:
	if info == null:
		return null
	var stone_dark: Color = _color("stone_dark", Color("#8F8A7A"))
	var moss: Color = _color("moss", Color("#5E7A45"))
	var builder := DecorMeshBuilder.new()
	var half: float = info.cell_size * 0.5
	var maze_basis: Basis = info.xform.basis
	for z: int in info.height:
		for x: int in info.width:
			var cell := Vector2i(x, z)
			if not info.is_wall(cell):
				continue
			var center: Vector3 = info.center(cell)
			for direction: Vector2i in DIRECTIONS:
				if not info.is_free(cell + direction):
					continue
				var yaw: float = rad_to_deg(atan2(float(direction.x), float(direction.y)))
				var face_xf := Transform3D(maze_basis, Vector3.ZERO) * DecorMeshBuilder.xf(Vector3.ZERO, Vector3(0.0, yaw, 0.0))
				# Zócalo: una tira fina pegada a la base del muro.
				face_xf.origin = info.face(cell, direction, 0.2)
				builder.box(
					face_xf * DecorMeshBuilder.xf(Vector3(0.0, 0.0, 0.02)),
					Vector3(info.cell_size, 0.4, 0.04), stone_dark
				)
				if _rng.randf() < vine_density:
					face_xf.origin = info.face(cell, direction, info.wall_height - 0.08)
					DecorVegetation.add_vine(
						builder, face_xf * DecorMeshBuilder.xf(Vector3(_rng.randf_range(-0.9, 0.9), 0.0, 0.0)),
						_rng.randf_range(0.5, 0.7), 1.0, moss, _rng
					)
			if _rng.randf() < moss_density:
				var top: Vector3 = center + Vector3(0.0, info.wall_height + 0.02, 0.0)
				var offset := Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(-0.5, 0.5))
				builder.blob(
					Transform3D(maze_basis, top + offset) * DecorMeshBuilder.xf(Vector3.ZERO, Vector3(0.0, _rng.randf_range(0.0, 360.0), 0.0)),
					Vector3(_rng.randf_range(0.6, half * 0.75), 0.1, _rng.randf_range(0.5, half * 0.7)),
					DecorMeshBuilder.shade(moss, _rng, 0.1), DecorMeshBuilder.SURFACE_OPAQUE, _rng, 0.15, 6, 2
				)
				for i: int in 2:
					var tuft := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
					DecorVegetation.add_grass(builder, Transform3D(maze_basis, top + tuft), 0.8, moss, _rng, 4)
	return _add_mesh(node_name, builder.commit())


## Decals planos que pintan el camino correcto (claro) y los callejones
## (oscuro) con los suelos del tema. Una malla, dos superficies.
func paint_floor(info: MazeInfo, node_name: String) -> MeshInstance3D:
	if info == null or level_theme == null or not floor_patches:
		return null
	var builder := DecorMeshBuilder.new()
	var half: float = info.cell_size * 0.5
	var used: Array[bool] = [false, false]
	for z: int in info.height:
		for x: int in info.width:
			var cell := Vector2i(x, z)
			if not info.is_free(cell):
				continue
			var surface: int = 0 if info.path.has(cell) else 1
			used[surface] = true
			var c: Vector3 = info.center(cell) + Vector3(0.0, FLOOR_PATCH_Y, 0.0)
			var ax: Vector3 = info.xform.basis.x * half
			var az: Vector3 = info.xform.basis.z * half
			builder.quad(c - ax - az, c + ax - az, c + ax + az, c - ax + az, c - Vector3.UP, Color.WHITE, surface)
	var mesh: ArrayMesh = builder.commit()
	var index: int = 0
	var materials: Array[Material] = [level_theme.floor_correct_material, level_theme.floor_deadend_material]
	for surface: int in 2:
		if used[surface]:
			mesh.surface_set_material(index, materials[surface])
			index += 1
	return _add_mesh(node_name, mesh)


## Transformación para montar algo en la cara de un muro, mirando al pasillo.
func wall_mount(info: MazeInfo, cell: Vector2i, direction: Vector2i, y: float, along: float = 0.0) -> Transform3D:
	var yaw: float = atan2(float(direction.x), float(direction.y))
	var mount := Transform3D(info.xform.basis * Basis(Vector3.UP, yaw), info.face(cell, direction, y))
	return mount * Transform3D(Basis.IDENTITY, Vector3(along, 0.0, 0.0))


## Punto fuera del laberinto: "fraction" a lo largo del eje X, "side" -1
## (norte) o 1 (sur), "outside" metros más allá del muro exterior.
func outside_point(info: MazeInfo, fraction: float, side: int, outside: float, y: float) -> Vector3:
	var size: Vector3 = info.size()
	return info.xform * Vector3(size.x * fraction, y, -outside if side < 0 else size.z + outside)


## Muro que el jugador tiene de frente justo antes de la salida: la casilla
## que continúa su último tramo recto. Devuelve [casilla, dirección de la cara]
## o un Array vacío si no hay muro ahí.
func facing_wall_before_exit(info: MazeInfo) -> Array:
	var count: int = info.route.size()
	for back: int in range(1, mini(count - 1, 4)):
		var cell: Vector2i = info.route[count - 1 - back]
		var travel: Vector2i = cell - info.route[count - 2 - back]
		if info.is_wall(cell + travel):
			return [cell + travel, -travel]
	return []


## Islote de roca cuya cima queda en "top": apoyo para decoración que flota.
func add_islet(top: Vector3, radius: float) -> Node3D:
	var index: int = _root.get_child_count()
	return add_prop_at("rock", "Islet%d" % index, top - Vector3(0.0, radius * 1.25, 0.0), _rng.randf_range(0.0, 360.0), {
		"pieces": 1, "radii": Vector3(radius, radius * 0.78, radius), "jitter": 0.14, "seed_value": index,
	})


## Fondo liso bajo un banco de nubes o bruma: cierra los huecos entre nubes
## para que no se vea lo que hay debajo (las zonas de caída). Una caja plana
## del color de las nubes, con su mismo brillo propio. "center" es su centro.
func add_void_bed(node_name: String, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var builder := DecorMeshBuilder.new()
	# El color va en el material: el de vértice se queda en blanco.
	builder.box(DecorMeshBuilder.xf(center), size, Color.WHITE)
	var bed: MeshInstance3D = _add_mesh(node_name, builder.commit())
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.18
	bed.material_override = material
	return bed


## Planta de un foso de parkour: {"area": Rect2 del suelo con margen,
## "floor_top": altura del suelo, "blocked": zonas a "clearance" metros o menos
## de plataformas (fijas, frágiles, móviles con su recorrido, trampolines) y
## rampas}. En coordenadas locales de la sección. Vacío si no hay foso.
func pit_layout(section: Node3D, clearance: float = 3.0) -> Dictionary:
	var floor_rect := Rect2()
	var floor_top: float = 0.0
	var blocked: Array[Rect2] = []
	for table: String in ["platform_table", "crumbling_table", "jump_pad_table", "moving_platform_table"]:
		var entries: Variant = section.get(table)
		if entries == null:
			continue
		for entry: Dictionary in entries:
			var center: Vector3 = entry["position"]
			var size: Vector3 = entry.get("size", Vector3(3.0, 0.5, 3.0))
			var travel: Vector3 = entry.get("travel", Vector3.ZERO)
			var rect := Rect2(center.x - size.x * 0.5, center.z - size.z * 0.5, size.x, size.z)
			rect = rect.expand(rect.position + Vector2(travel.x, travel.z)).expand(rect.end + Vector2(travel.x, travel.z))
			if bool(entry.get("centered", false)):
				rect = rect.expand(rect.position - Vector2(travel.x, travel.z)).expand(rect.end - Vector2(travel.x, travel.z))
			match String(entry.get("kind", "platform")):
				"floor":
					floor_rect = rect
					floor_top = center.y + size.y * 0.5
				"wall":
					pass
				_:
					blocked.append(rect.grow(clearance))
	var ramps: Variant = section.get("ramp_table")
	if ramps != null:
		for entry: Dictionary in ramps:
			var origin: Vector3 = entry["position"]
			var forward: Vector3 = Basis(Vector3.UP, deg_to_rad(float(entry.get("yaw_degrees", 0.0)))) * Vector3.RIGHT
			var end: Vector3 = origin + forward * float(entry["run"])
			var ramp := Rect2(Vector2(minf(origin.x, end.x), minf(origin.z, end.z)), Vector2(absf(end.x - origin.x), absf(end.z - origin.z)))
			blocked.append(ramp.grow(float(entry.get("width", 3.0)) * 0.5 + 0.6))
	if floor_rect.size == Vector2.ZERO:
		return {}
	return {"area": floor_rect.grow(-0.5), "floor_top": floor_top, "blocked": blocked}


## Punto al azar de "area" fuera de las zonas bloqueadas, o (INF, INF).
func free_spot(area: Rect2, blocked: Array) -> Vector2:
	for attempt: int in 16:
		var spot := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		var free: bool = true
		for rect: Rect2 in blocked:
			if rect.has_point(spot):
				free = false
				break
		if free:
			return spot
	return Vector2(INF, INF)


# --- Piezas ------------------------------------------------------------------

func _color(key: String, fallback: Color) -> Color:
	return level_theme.get_color(key, fallback) if level_theme != null else fallback


## Añade una malla propia (sin colisión, grupo "decor").
func _add_mesh(node_name: String, mesh: Mesh, cast_shadow: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	instance.add_to_group(DecorProp.GROUP)
	_root.add_child(instance)
	return instance


## Instancia un prop del kit en una transformación de mundo.
func add_prop(scene_name: String, node_name: String, where: Transform3D, settings: Dictionary = {}) -> Node3D:
	var prop: Node3D = (load(PROP_PATH % scene_name) as PackedScene).instantiate() as Node3D
	prop.name = node_name
	for property: String in settings:
		prop.set(property, settings[property])
	_root.add_child(prop)
	prop.global_transform = where
	return prop


## Atajo: posición de mundo y giro en grados sobre Y.
func add_prop_at(scene_name: String, node_name: String, where: Vector3, yaw_degrees: float = 0.0, settings: Dictionary = {}) -> Node3D:
	return add_prop(scene_name, node_name, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), where), settings)


## Emisor de partículas ligero: quads pequeños sin iluminación.
func add_particles(node_name: String, center: Vector3, extents: Vector3, amount: int, color: Color,
		particle_size: float, lifetime: float, drift: Vector3, spread_speed: float = 0.1) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.fixed_fps = 30
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = extents
	process.gravity = drift
	process.direction = Vector3(1.0, 0.2, 0.3)
	process.spread = 180.0
	process.initial_velocity_min = spread_speed * 0.5
	process.initial_velocity_max = spread_speed
	process.scale_min = 0.6
	process.scale_max = 1.2
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(particle_size, particle_size)
	quad.material = _particle_material(color)
	particles.draw_pass_1 = quad
	var reach: Vector3 = extents + Vector3.ONE * (drift.length() * lifetime * lifetime * 0.5 + spread_speed * lifetime + 1.0)
	particles.visibility_aabb = AABB(-reach, reach * 2.0)
	particles.add_to_group(DecorProp.GROUP)
	_root.add_child(particles)
	particles.global_position = center
	return particles


func _particle_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if _particle_materials.has(key):
		return _particle_materials[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	_particle_materials[key] = material
	return material


## Reproductor de audio listo, con el stream vacío (ver docs/arte/audio_list.md).
func add_audio(node_name: String, bus: StringName, volume_db: float = 0.0) -> AudioStreamPlayer:
	var audio: Node = get_node_or_null("Audio")
	if audio == null:
		audio = Node.new()
		audio.name = "Audio"
		add_child(audio)
	var player: AudioStreamPlayer = audio.get_node_or_null(node_name) as AudioStreamPlayer
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = node_name
		audio.add_child(player)
	player.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	player.volume_db = volume_db
	if player.stream != null and not player.playing:
		player.play()
	return player
