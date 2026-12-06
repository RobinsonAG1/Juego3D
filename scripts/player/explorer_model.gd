@tool
class_name ExplorerModel
extends Node3D
## Modelo del protagonista: un explorador de aventuras original, low-poly
## facetado, construido por código. No usa assets externos ni esqueleto.
##
## Cada pieza es una malla de caras planas hecha con prismas y troncos de
## pirámide. El origen está en los pies (Y = 0 es el suelo) y mira hacia -Z.
## Jerarquía que deja para animar:
##
##   (este nodo)
##   ├── Body            pivote en la cadera: torso, chaqueta, mochila
##   │   ├── Head        pivote en el cuello: cabeza, cara, sombrero
##   │   ├── ArmL / ArmR pivote en el hombro, mano al final
##   │   └── Pack        mochila, para que rebote al correr
##   ├── LegL / LegR     pivote en la cadera, bota al final
##
## Cambiar cualquier propiedad en el Inspector reconstruye el modelo.
##
## Animación: no hay esqueleto ni AnimationPlayer. Quien lo use llama a
## update_visual() en cada paso con la velocidad y si pisa suelo, y el modelo
## calcula la pose. Las deformaciones (estirar y aplastar) se aplican solo a
## la escala de este nodo, nunca a la colisión del jugador.

## Altura para la que están pensadas las medidas por defecto.
const DESIGN_HEIGHT: float = 1.8
const HEAD_BASE_WIDTH: float = 0.165
## Apertura de los brazos en reposo, en radianes.
const ARM_REST: float = 0.052
## Separación de cada pierna respecto al eje del cuerpo.
const LEG_SPREAD: float = 0.095
## Contorno por casco invertido: dibuja las caras traseras de la malla,
## engordada a lo largo de la normal suavizada que va en el color del vértice.
const OUTLINE_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_front;
uniform vec4 outline_color : source_color = vec4(0.1, 0.08, 0.06, 1.0);
uniform float width = 0.012;
void vertex() {
	VERTEX += (COLOR.rgb * 2.0 - 1.0) * width;
}
void fragment() {
	ALBEDO = outline_color.rgb;
}
"""
const GENERATED: PackedStringArray = ["Body", "LegL", "LegR"]

@export var rebuild_now: bool = false:
	set(value):
		if value:
			rebuild()

@export_group("Aspecto")
## Variante de color. Si se asigna, sus colores sustituyen a los del grupo
## Paleta cada vez que el modelo se reconstruye.
@export var palette: ExplorerPalette
## Contorno oscuro alrededor del personaje (casco invertido). No añade mallas.
@export var outline_enabled: bool = false
@export var outline_color: Color = Color("1A1410")
@export_range(0.0, 0.05, 0.001) var outline_width: float = 0.012

@export_group("Tamaño")
## Escala global: multiplica todas las medidas (1 = 1,8 m con sombrero).
@export_range(0.25, 3.0, 0.01) var model_scale: float = 1.0
@export_range(0.4, 1.2, 0.01) var leg_length: float = 0.77
@export_range(0.3, 0.9, 0.01) var torso_height: float = 0.5
@export_range(0.25, 0.6, 0.005) var shoulder_width: float = 0.46
@export_range(0.3, 0.8, 0.01) var arm_length: float = 0.47
@export_range(0.1, 0.3, 0.005) var head_width: float = 0.2
@export_range(0.15, 0.4, 0.005) var hat_brim_radius: float = 0.3
@export_range(0.05, 0.3, 0.005) var hat_crown_height: float = 0.12
@export_range(0.0, 20.0, 0.5) var hat_tilt_degrees: float = 3.0
@export var backpack_size: Vector3 = Vector3(0.34, 0.44, 0.18)

@export_group("Paleta")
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
@export_range(0.0, 1.0, 0.05) var roughness: float = 0.9

@export_group("Animación")
## Velocidad a la que la carrera llega a su amplitud completa.
@export_range(1.0, 20.0, 0.1) var max_speed: float = 6.0
## Radianes de ciclo por metro recorrido: la zancada sigue a la velocidad.
@export_range(0.5, 5.0, 0.05) var stride_rate: float = 2.0
@export_range(0.0, 80.0, 1.0) var swing_degrees: float = 38.0
@export_range(0.0, 30.0, 0.5) var lean_degrees: float = 12.0
@export_range(0.0, 0.1, 0.005) var breath_amount: float = 0.02
@export_range(1.0, 20.0, 0.5) var look_interval: float = 6.0
@export_range(1.0, 1.3, 0.01) var jump_stretch: float = 1.08
@export_range(1.0, 1.3, 0.01) var fall_stretch: float = 1.05
@export_range(0.5, 1.0, 0.01) var land_squash: float = 0.85
@export_range(0.02, 0.3, 0.01) var land_time: float = 0.08
@export_range(0.05, 1.0, 0.01) var land_recover_time: float = 0.26

@export_group("Estados especiales")
@export_range(0.0, 1.0, 0.01) var checkpoint_hop_height: float = 0.3
@export_range(0.1, 1.0, 0.01) var checkpoint_hop_time: float = 0.36
@export_range(0.0, 1.0, 0.01) var celebrate_hop_height: float = 0.45
@export_range(0.1, 1.0, 0.01) var celebrate_hop_time: float = 0.5
@export_range(0.05, 1.0, 0.01) var double_jump_time: float = 0.25
@export_range(0.0, 1.0, 0.05) var ghost_min_alpha: float = 0.3
@export_range(0.0, 1.0, 0.05) var ghost_max_alpha: float = 0.75
## Parpadeos por segundo mientras es invulnerable.
@export_range(1.0, 20.0, 0.5) var ghost_blink_rate: float = 8.0

var body: Node3D
var pack: Node3D
var head: Node3D
var hat: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D

var _materials: Dictionary = {}
var _outline_material: ShaderMaterial
var _built_hash: int = 0

# Estado de la animación.
var _clock: float = 0.0
var _cycle: float = 0.0
var _run: float = 0.0
var _air: float = 0.0
var _rise: float = 0.0
var _land_clock: float = -1.0
var _was_on_floor: bool = true
var _look_side: float = 1.0
var _state: StringName = &"idle"
# Acción puntual en curso: checkpoint, celebrate o double_jump.
var _action: StringName = &""
var _action_clock: float = 0.0
var _action_duration: float = 0.0
var _ghost: bool = false


func _ready() -> void:
	rebuild()
	set_process(Engine.is_editor_hint())


func _process(_delta: float) -> void:
	# Solo en el editor: reconstruye cuando cambia algo en el Inspector.
	if _config_hash() != _built_hash:
		rebuild()


## Número de MeshInstance3D del modelo.
func get_mesh_count() -> int:
	return _meshes(self).size()


## Triángulos totales del modelo.
func get_triangle_count() -> int:
	var total: int = 0
	for instance: MeshInstance3D in _meshes(self):
		total += instance.mesh.get_faces().size() / 3
	return total


## Caja que envuelve todo el modelo, en el espacio local de este nodo.
func get_model_aabb() -> AABB:
	var result := AABB()
	var first: bool = true
	var inverse: Transform3D = global_transform.affine_inverse()
	for instance: MeshInstance3D in _meshes(self):
		var to_model: Transform3D = inverse * instance.global_transform
		for vertex: Vector3 in instance.mesh.get_faces():
			var point: Vector3 = to_model * vertex
			if first:
				result = AABB(point, Vector3.ZERO)
				first = false
			else:
				result = result.expand(point)
	return result


## Colores usados por los materiales del modelo (sin la transparencia).
func get_palette() -> Array[Color]:
	var colors: Array[Color] = []
	for color: Color in _materials:
		colors.append(color)
	return colors


## Calcula la pose de este paso. horizontal_speed y vertical_speed en m/s.
func update_visual(delta: float, horizontal_speed: float, vertical_speed: float,
		on_floor: bool) -> void:
	if body == null:
		return
	_clock += delta
	if on_floor and not _was_on_floor:
		play_land()
	_was_on_floor = on_floor

	var moving: bool = on_floor and horizontal_speed > 0.2
	_run = move_toward(_run, clampf(horizontal_speed / max_speed, 0.0, 1.0) if moving else 0.0,
		delta * 6.0)
	_air = move_toward(_air, 0.0 if on_floor else 1.0, delta * 9.0)
	_rise = move_toward(_rise, 1.0 if vertical_speed > 0.0 else 0.0, delta * 7.0)
	if moving:
		_cycle = fmod(_cycle + horizontal_speed * stride_rate * delta, TAU)
	if _land_clock >= 0.0:
		_land_clock += delta
		if _land_clock > land_time + land_recover_time:
			_land_clock = -1.0

	if _action != &"":
		_action_clock += delta
		if _action_clock >= _action_duration:
			# Los saltitos terminan con un pequeño aterrizaje.
			if _action != &"double_jump" and on_floor:
				play_land()
			_action = &""

	if not on_floor:
		_state = &"jump" if vertical_speed > 0.0 else &"fall"
	elif _land_clock >= 0.0:
		_state = &"land"
	else:
		_state = &"run" if moving else &"idle"
	_apply_pose()
	if _ghost:
		_apply_ghost()


## Saltito de alegría al activar un checkpoint.
func play_checkpoint() -> void:
	_start_action(&"checkpoint", checkpoint_hop_time)


## Celebración de la meta: varios saltos con los brazos arriba.
func play_celebrate(hops: int = 3) -> void:
	_start_action(&"celebrate", celebrate_hop_time * maxi(hops, 1))


## Giro completo sobre sí mismo. Preparado para un futuro doble salto.
func play_double_jump() -> void:
	_start_action(&"double_jump", double_jump_time)


## Parpadeo semitransparente mientras el jugador es invulnerable.
func set_ghost(value: bool) -> void:
	_ghost = value
	_apply_ghost()
	_apply_outline()


## Cambia de variante de color y reconstruye el modelo.
func set_palette(new_palette: ExplorerPalette) -> void:
	palette = new_palette
	rebuild()


## Activa o quita el contorno sin reconstruir el modelo.
func set_outline(value: bool) -> void:
	outline_enabled = value
	_apply_outline()


func is_ghost() -> bool:
	return _ghost


## Acción puntual en curso (checkpoint, celebrate, double_jump) o vacío.
func get_action() -> StringName:
	return _action


## Aplasta el modelo un instante y lo devuelve con un pequeño rebote.
## update_visual() lo llama solo al tocar suelo.
func play_land() -> void:
	_land_clock = 0.0


## Estado de movimiento: idle, run, jump, fall o land.
func get_state() -> StringName:
	return _state


## Vuelve a la pose de reposo y olvida el estado de la animación.
func reset_pose() -> void:
	_clock = 0.0
	_cycle = 0.0
	_run = 0.0
	_air = 0.0
	_rise = 0.0
	_land_clock = -1.0
	_was_on_floor = true
	_state = &"idle"
	_action = &""
	if body != null:
		_apply_pose()


func _apply_pose() -> void:
	var ground: float = 1.0 - _air
	var idle: float = ground * (1.0 - _run)
	var swing: float = sin(_cycle) * deg_to_rad(swing_degrees) * _run * ground

	# Acciones puntuales: saltito (solo en el suelo), brazos y giro.
	var hop: float = _action_hop()
	var lift: float = hop * ground
	var cheer: float = _action_cheer()
	var spin: float = _action_spin()

	# Piernas: zancada en el suelo; en el aire, una rodilla adelantada.
	# El saltito y el giro se aplican a los pivotes, no a este nodo, cuya
	# posición y rotación son de quien lo usa.
	var hip := Vector3(LEG_SPREAD, leg_length + lift, 0.0)
	leg_l.position = Vector3(-hip.x, hip.y, 0.0).rotated(Vector3.UP, spin) * model_scale
	leg_r.position = hip.rotated(Vector3.UP, spin) * model_scale
	leg_l.rotation = Vector3(swing + _air * lerpf(0.18, 0.45, _rise), spin, 0.0)
	leg_r.rotation = Vector3(-swing - _air * lerpf(0.18, 0.3, _rise), spin, 0.0)

	# Brazos: contrarios a las piernas; en el aire suben hacia los lados.
	var raise: float = maxf(_air * lerpf(1.9, 2.5, _rise), cheer * 2.7)
	arm_l.rotation = Vector3(-swing * 0.9, 0.0, -(ARM_REST + raise))
	arm_r.rotation = Vector3(swing * 0.9, 0.0, ARM_REST + raise)

	# Torso: se inclina con la velocidad, bota con la zancada y respira.
	body.rotation = Vector3(-deg_to_rad(lean_degrees) * _run * ground, spin, 0.0)
	body.position.y = (leg_length + lift + absf(sin(_cycle)) * 0.03 * _run * ground) * model_scale
	body.scale = Vector3(1.0, 1.0 + sin(_clock * 2.2) * breath_amount * idle, 1.0)

	# Mochila: rebota un poco por detrás del paso.
	var bounce: float = sin(_cycle * 2.0 - 0.9) * _run * ground
	pack.position.y = -bounce * 0.012 * model_scale
	pack.rotation.x = bounce * 0.035

	# Cabeza: cada cierto tiempo mira a un lado, alternando.
	var look: float = 0.0
	var phase: float = fmod(_clock, look_interval)
	var start: float = look_interval - 1.6
	if phase > start:
		look = sin((phase - start) / 1.6 * PI)
		_look_side = 1.0 if int(_clock / look_interval) % 2 == 0 else -1.0
	head.rotation.y = look * 0.45 * _look_side * idle
	head.rotation.x = deg_to_rad(lean_degrees) * 0.6 * _run * ground \
		- _air * lerpf(-0.12, 0.1, _rise) + cheer * 0.2

	# Estirar y aplastar: solo en la escala de este nodo.
	var stretch: float = lerpf(1.0, lerpf(fall_stretch, jump_stretch, _rise), _air) \
		+ 0.05 * ground * hop / maxf(celebrate_hop_height, 0.01)
	var squash: float = _land_curve()
	var tall: float = stretch * squash
	var wide: float = (1.0 - (stretch - 1.0) * 0.6) * (1.0 + (1.0 - squash) * 0.5)
	scale = Vector3(wide, tall, wide)


func _start_action(action: StringName, duration: float) -> void:
	_action = action
	_action_clock = 0.0
	_action_duration = duration


## Altura del saltito de la acción en curso, en metros.
func _action_hop() -> float:
	var t: float = 0.0
	var height: float = 0.0
	match _action:
		&"checkpoint":
			t = _action_clock / _action_duration
			height = checkpoint_hop_height
		&"celebrate":
			t = fmod(_action_clock, celebrate_hop_time) / celebrate_hop_time
			height = celebrate_hop_height
		_:
			return 0.0
	return height * 4.0 * t * (1.0 - t)


## Cuánto levanta los brazos la acción en curso, de 0 a 1.
func _action_cheer() -> float:
	match _action:
		&"checkpoint":
			return sin(PI * _action_clock / _action_duration)
		&"celebrate":
			return clampf(minf(_action_clock / 0.15, (_action_duration - _action_clock) / 0.2),
				0.0, 1.0)
	return 0.0


## Ángulo del giro del doble salto, de 0 a una vuelta.
func _action_spin() -> float:
	if _action != &"double_jump":
		return 0.0
	var t: float = clampf(_action_clock / _action_duration, 0.0, 1.0)
	return TAU * t * t * (3.0 - 2.0 * t)


func _apply_ghost() -> void:
	var blink: float = 0.5 + 0.5 * sin(_clock * TAU * ghost_blink_rate)
	var alpha: float = lerpf(ghost_min_alpha, ghost_max_alpha, blink) if _ghost else 1.0
	for material: StandardMaterial3D in _materials.values():
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if _ghost \
			else BaseMaterial3D.TRANSPARENCY_DISABLED
		# Escribir la profundidad evita que las piezas se vean unas a través de otras.
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS if _ghost \
			else BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		material.albedo_color.a = alpha


## Pone o quita la pasada de contorno en todos los materiales. Mientras el
## modelo parpadea no se dibuja: un contorno opaco taparía la transparencia.
func _apply_outline() -> void:
	var active: bool = outline_enabled and not _ghost
	if active:
		if _outline_material == null:
			var shader := Shader.new()
			shader.code = OUTLINE_SHADER
			_outline_material = ShaderMaterial.new()
			_outline_material.shader = shader
		_outline_material.set_shader_parameter("outline_color", outline_color)
		_outline_material.set_shader_parameter("width", outline_width * model_scale)
	for material: StandardMaterial3D in _materials.values():
		material.next_pass = _outline_material if active else null


## Altura relativa durante el aterrizaje: baja a land_squash y rebota.
func _land_curve() -> float:
	if _land_clock < 0.0:
		return 1.0
	if _land_clock <= land_time:
		return lerpf(1.0, land_squash, _land_clock / land_time)
	var t: float = clampf((_land_clock - land_time) / land_recover_time, 0.0, 1.0)
	return 1.0 + (land_squash - 1.0) * (1.0 - t) * (1.0 - t) * cos(t * PI * 1.5)


func rebuild() -> void:
	for child in get_children():
		if child.name in GENERATED:
			remove_child(child)
			child.queue_free()
	_materials.clear()
	if palette != null:
		palette.apply_to(self)

	_build_body()
	_build_backpack()
	_build_head()
	arm_l = _build_arm("ArmL", -1.0)
	arm_r = _build_arm("ArmR", 1.0)
	leg_l = _build_leg("LegL", -1.0)
	leg_r = _build_leg("LegR", 1.0)
	_built_hash = _config_hash()
	_apply_pose()
	if _ghost:
		_apply_ghost()
	_apply_outline()


func _build_body() -> void:
	body = _pivot(self, "Body", Vector3(0.0, leg_length, 0.0))
	var top: float = torso_height
	var waist: float = shoulder_width - 0.05
	var front: float = -0.113

	var pelvis: PackedVector3Array = _taper(Vector2(waist - 0.08, 0.17), Vector2(waist - 0.04, 0.19),
		-0.06, 0.1)
	pelvis.append_array(_box(Vector3(0.13, 0.09, 0.02), Vector3(0.0, 0.075, front)))
	_piece(body, "Pelvis", pants_color, pelvis)

	# Chaqueta: torso, hombros y cuello.
	var jacket: PackedVector3Array = _taper(Vector2(waist, 0.21), Vector2(shoulder_width, 0.23),
		0.04, top)
	jacket.append_array(_taper(Vector2(shoulder_width, 0.23), Vector2(0.2, 0.17), top, top + 0.06))
	for side: float in [-1.0, 1.0]:
		jacket.append_array(_box(Vector3(0.06, 0.05, 0.03), Vector3(side * 0.078, top + 0.045, -0.095)))
	_piece(body, "Jacket", jacket_color, jacket)

	# Solapas y bolsillos, un tono más claros para que se lean.
	var trim := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		trim.append_array(_taper(Vector2(0.03, 0.012), Vector2(0.055, 0.012), 0.17, top + 0.02,
			Vector2(side * 0.07, front - 0.006), Vector2(side * 0.095, front - 0.008)))
		trim.append_array(_box(Vector3(0.1, 0.08, 0.012), Vector3(side * 0.125, 0.2, front + 0.003)))
		trim.append_array(_box(Vector3(0.104, 0.028, 0.016), Vector3(side * 0.125, 0.235, front + 0.002)))
	_piece(body, "JacketTrim", jacket_color.lightened(0.07), trim)

	_piece(body, "Shirt", shirt_color, _taper(Vector2(0.1, 0.02), Vector2(0.17, 0.02), 0.165,
		top + 0.05, Vector2(0.0, front), Vector2(0.0, front + 0.012)))
	_piece(body, "BeltFront", boots_color, _box(Vector3(0.13, 0.045, 0.022), Vector3(0.0, 0.142, front)))
	_piece(body, "Neck", skin_color, _prism(6, Vector2(0.05, 0.055), Vector2(0.048, 0.052),
		top + 0.03, top + 0.12))


func _build_backpack() -> void:
	var top: float = torso_height
	var size: Vector3 = backpack_size
	var bottom_y: float = top - size.y + 0.02
	var centre_z: float = 0.115 + size.z * 0.5
	var back_z: float = centre_z + size.z * 0.5
	var front: float = -0.113
	pack = _pivot(body, "Pack", Vector3.ZERO)

	_piece(pack, "Backpack", backpack_color, _taper(Vector2(size.x, size.z),
		Vector2(size.x - 0.02, size.z - 0.02), bottom_y, bottom_y + size.y,
		Vector2(0.0, centre_z), Vector2(0.0, centre_z - 0.01)))

	var flap: PackedVector3Array = _box(Vector3(size.x + 0.01, size.y * 0.4, 0.02),
		Vector3(0.0, bottom_y + size.y * 0.81, back_z))
	flap.append_array(_box(Vector3(size.x + 0.01, 0.03, size.z + 0.02),
		Vector3(0.0, bottom_y + size.y + 0.005, centre_z)))
	_piece(pack, "BackpackFlap", backpack_color.lightened(0.06), flap)

	var pockets: PackedVector3Array = _box(Vector3(size.x * 0.66, size.y * 0.32, 0.045),
		Vector3(0.0, bottom_y + size.y * 0.25, back_z + 0.015))
	pockets.append_array(_box(Vector3(size.x * 0.7, size.y * 0.1, 0.055),
		Vector3(0.0, bottom_y + size.y * 0.39, back_z + 0.015)))
	for side: float in [-1.0, 1.0]:
		pockets.append_array(_box(Vector3(0.045, size.y * 0.34, size.z * 0.7),
			Vector3(side * (size.x * 0.5 + 0.02), bottom_y + size.y * 0.26, centre_z)))
	_piece(pack, "Pockets", backpack_color.darkened(0.08), pockets)

	# Rollo de manta atado encima, tumbado a lo ancho.
	var roll: PackedVector3Array = _prism(6, Vector2(0.05, 0.05), Vector2(0.05, 0.05),
		-size.x * 0.62, size.x * 0.62)
	_piece(pack, "Bedroll", backpack_color.lightened(0.12), Transform3D(
		Basis(Vector3.FORWARD, PI * 0.5),
		Vector3(0.0, bottom_y + size.y + 0.065, centre_z)) * roll)

	# Correas por delante y sobre los hombros.
	var straps := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		straps.append_array(_box(Vector3(0.04, top - 0.1, 0.012),
			Vector3(side * 0.135, top * 0.5 + 0.06, front - 0.012)))
		straps.append_array(_box(Vector3(0.04, 0.014, 0.25), Vector3(side * 0.135, top + 0.022, 0.0)))
	_piece(body, "Straps", backpack_color, straps)

	var buckles: PackedVector3Array = _box(Vector3(0.05, 0.05, 0.012), Vector3(0.0, 0.142, front - 0.014))
	for side: float in [-1.0, 1.0]:
		buckles.append_array(_box(Vector3(0.052, 0.04, 0.012),
			Vector3(side * 0.135, top * 0.72, front - 0.02)))
	_piece(body, "Buckles", buckle_color, buckles)

	var clasps: PackedVector3Array = _box(Vector3(0.035, 0.055, 0.012),
		Vector3(0.0, bottom_y + size.y * 0.63, back_z + 0.014))
	clasps.append_array(_box(Vector3(0.03, 0.035, 0.012),
		Vector3(0.0, bottom_y + size.y * 0.36, back_z + 0.045)))
	_piece(pack, "Clasps", buckle_color, clasps)


func _build_head() -> void:
	head = _pivot(body, "Head", Vector3(0.0, torso_height + 0.1, 0.0))
	# La cabeza se modela para 0,165 m de ancho y se escala entera.
	var width: float = HEAD_BASE_WIDTH
	var grow: float = head_width / HEAD_BASE_WIDTH
	var depth: float = width * 1.15
	var face: float = -depth * 0.5

	var skull: PackedVector3Array = _taper(Vector2(width * 0.66, depth * 0.68), Vector2(width, depth),
		0.0, 0.09, Vector2(0.0, -0.012), Vector2.ZERO)
	skull.append_array(_taper(Vector2(width, depth), Vector2(width * 0.96, depth * 0.96), 0.09, 0.24))
	for side: float in [-1.0, 1.0]:
		skull.append_array(_box(Vector3(0.022, 0.05, 0.03),
			Vector3(side * (width * 0.5 + 0.008), 0.125, 0.0)))
	_piece(head, "Skull", skin_color, skull, grow)

	_piece(head, "Nose", skin_color.darkened(0.07), _taper(Vector2(0.032, 0.03),
		Vector2(0.016, 0.012), 0.095, 0.152, Vector2(0.0, face - 0.012), Vector2(0.0, face - 0.003)), grow)
	_piece(head, "Mouth", skin_color.darkened(0.35), _box(Vector3(0.042, 0.008, 0.008),
		Vector3(0.0, 0.058, face * 0.86 - 0.004)), grow)

	var eyes := PackedVector3Array()
	# Pelo: nuca, patillas y cejas en una sola pieza.
	var hair: PackedVector3Array = _box(Vector3(width + 0.012, 0.17, depth * 0.42),
		Vector3(0.0, 0.155, depth * 0.33))
	for side: float in [-1.0, 1.0]:
		eyes.append_array(_box(Vector3(0.028, 0.016, 0.008), Vector3(side * 0.04, 0.145, face - 0.001)))
		hair.append_array(_box(Vector3(0.014, 0.1, depth * 0.3),
			Vector3(side * (width * 0.5 + 0.001), 0.17, 0.035)))
		hair.append_array(_box(Vector3(0.046, 0.012, 0.01), Vector3(side * 0.04, 0.17, face - 0.002)))
	_piece(head, "Eyes", eye_color, eyes, grow)
	_piece(head, "Hair", hair_color, hair, grow)

	hat = _pivot(head, "Hat", Vector3(0.0, 0.215, 0.0) * grow)
	hat.rotation_degrees = Vector3(-hat_tilt_degrees, 0.0, 0.0)
	var brim := Vector2(hat_brim_radius, hat_brim_radius * 1.1) / grow
	var crown := Vector2(width * 0.66, width * 0.78)
	_piece(hat, "Brim", hat_color, _prism(8, brim, crown * 1.15, -0.03, 0.022), grow)
	var crown_tris: PackedVector3Array = _prism(8, crown, crown * 0.84, 0.0, hat_crown_height)
	crown_tris.append_array(_prism(8, crown * 0.84, Vector2(crown.x * 0.45, crown.y * 0.7),
		hat_crown_height, hat_crown_height + 0.018))
	_piece(hat, "Crown", hat_color.lightened(0.04), crown_tris, grow)
	_piece(hat, "Band", band_color, _prism(8, crown * 1.04, crown * 1.02, 0.012, 0.045), grow)


func _build_arm(node_name: String, side: float) -> Node3D:
	var arm := _pivot(body, node_name,
		Vector3(side * (shoulder_width * 0.5 + 0.047), torso_height - 0.03, 0.0))
	arm.rotation.z = side * ARM_REST
	var sleeve: PackedVector3Array = _taper(Vector2(0.095, 0.11), Vector2(0.12, 0.14), -arm_length, 0.05)
	sleeve.append_array(_box(Vector3(0.11, 0.05, 0.125), Vector3(0.0, -arm_length, 0.0)))
	_piece(arm, "Sleeve", jacket_color, sleeve)
	var hand: PackedVector3Array = _taper(Vector2(0.035, 0.06), Vector2(0.045, 0.09),
		-arm_length - 0.19, -arm_length - 0.02)
	hand.append_array(_box(Vector3(0.025, 0.065, 0.025), Vector3(0.0, -arm_length - 0.08, -0.05)))
	_piece(arm, "Hand", skin_color, hand)
	return arm


func _build_leg(node_name: String, side: float) -> Node3D:
	var leg := _pivot(self, node_name, Vector3(side * LEG_SPREAD, leg_length, 0.0))
	_piece(leg, "Trouser", pants_color, _taper(Vector2(0.14, 0.15), Vector2(0.18, 0.2),
		-leg_length + 0.08, 0.0))
	_piece(leg, "Cuff", pants_color.darkened(0.12), _box(Vector3(0.155, 0.06, 0.165),
		Vector3(0.0, -leg_length + 0.095, 0.0)))
	var boot: PackedVector3Array = _box(Vector3(0.14, 0.05, 0.28),
		Vector3(0.0, -leg_length + 0.025, -0.05))
	boot.append_array(_taper(Vector2(0.135, 0.26), Vector2(0.125, 0.155), -leg_length + 0.05,
		-leg_length + 0.12, Vector2(0.0, -0.045), Vector2.ZERO))
	_piece(leg, "Boot", boots_color, boot)
	return leg


# --- Piezas ------------------------------------------------------------------

func _pivot(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at * model_scale
	parent.add_child(node)
	return node


## Crea una malla de caras planas a partir de una lista de triángulos.
func _piece(parent: Node3D, node_name: String, color: Color,
		triangles: PackedVector3Array, grow: float = 1.0) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for index: int in range(0, triangles.size(), 3):
		var a: Vector3 = triangles[index] * model_scale * grow
		var b: Vector3 = triangles[index + 1] * model_scale * grow
		var c: Vector3 = triangles[index + 2] * model_scale * grow
		var normal: Vector3 = (c - a).cross(b - a).normalized()
		vertices.append_array([a, b, c])
		normals.append_array([normal, normal, normal])

	# Normal suavizada de cada vértice (media de las caras que lo comparten),
	# guardada en el color: la usa el contorno para engordar sin abrir grietas.
	var sums: Dictionary = {}
	for index: int in vertices.size():
		var key := Vector3i((vertices[index] * 10000.0).round())
		sums[key] = sums.get(key, Vector3.ZERO) + normals[index]
	var colors := PackedColorArray()
	for index: int in vertices.size():
		var smooth: Vector3 = sums[Vector3i((vertices[index] * 10000.0).round())]
		smooth = smooth.normalized() if smooth.length_squared() > 1e-8 else normals[index]
		colors.append(Color(smooth.x * 0.5 + 0.5, smooth.y * 0.5 + 0.5, smooth.z * 0.5 + 0.5))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		_materials[color] = material
	return _materials[color]


## Caja centrada en [param centre].
func _box(size: Vector3, centre: Vector3) -> PackedVector3Array:
	var plan := Vector2(size.x, size.z)
	var at := Vector2(centre.x, centre.z)
	return _taper(plan, plan, centre.y - size.y * 0.5, centre.y + size.y * 0.5, at, at)


## Tronco de pirámide rectangular: base (ancho, fondo) en y0 y tapa en y1.
## c0 y c1 son los centros (x, z) de la base y de la tapa.
func _taper(bottom: Vector2, top: Vector2, y0: float, y1: float,
		c0: Vector2 = Vector2.ZERO, c1: Vector2 = Vector2.ZERO) -> PackedVector3Array:
	return _loft(_ring(4, bottom * 0.5 * sqrt(2.0), y0, c0, PI * 0.25),
		_ring(4, top * 0.5 * sqrt(2.0), y1, c1, PI * 0.25))


## Prisma de n lados con radios (x, z) distintos en la base y en la tapa.
func _prism(sides: int, bottom: Vector2, top: Vector2, y0: float, y1: float,
		c0: Vector2 = Vector2.ZERO, c1: Vector2 = Vector2.ZERO) -> PackedVector3Array:
	return _loft(_ring(sides, bottom, y0, c0, PI / sides), _ring(sides, top, y1, c1, PI / sides))


func _ring(sides: int, radii: Vector2, y: float, centre: Vector2, phase: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for index: int in sides:
		var angle: float = phase + TAU * index / sides
		points.append(Vector3(centre.x + cos(angle) * radii.x, y, centre.y + sin(angle) * radii.y))
	return points


## Une dos anillos con el mismo número de puntos y los tapa. Devuelve los
## triángulos orientados hacia fuera (la pieza debe ser convexa).
func _loft(bottom: PackedVector3Array, top: PackedVector3Array) -> PackedVector3Array:
	var count: int = bottom.size()
	var bottom_centre := Vector3.ZERO
	var top_centre := Vector3.ZERO
	for index: int in count:
		bottom_centre += bottom[index] / count
		top_centre += top[index] / count
	var centroid: Vector3 = (bottom_centre + top_centre) * 0.5

	var raw := PackedVector3Array()
	for index: int in count:
		var next: int = (index + 1) % count
		raw.append_array([bottom[index], bottom[next], top[next]])
		raw.append_array([bottom[index], top[next], top[index]])
		raw.append_array([bottom_centre, bottom[index], bottom[next]])
		raw.append_array([top_centre, top[index], top[next]])

	var triangles := PackedVector3Array()
	for index: int in range(0, raw.size(), 3):
		var a: Vector3 = raw[index]
		var b: Vector3 = raw[index + 1]
		var c: Vector3 = raw[index + 2]
		var normal: Vector3 = (c - a).cross(b - a)
		if normal.length_squared() < 1e-12:
			continue
		if normal.dot((a + b + c) / 3.0 - centroid) < 0.0:
			triangles.append_array([a, c, b])
		else:
			triangles.append_array([a, b, c])
	return triangles


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is MeshInstance3D:
			found.append(child as MeshInstance3D)
		found.append_array(_meshes(child))
	return found


func _config_hash() -> int:
	return hash([model_scale, leg_length, torso_height, shoulder_width, arm_length, head_width,
		hat_brim_radius, hat_crown_height, hat_tilt_degrees, backpack_size, hat_color, band_color,
		jacket_color, shirt_color, pants_color, boots_color, backpack_color, buckle_color,
		skin_color, hair_color, eye_color, roughness, outline_enabled, outline_color,
		outline_width, palette.get_colors() if palette != null else []])
