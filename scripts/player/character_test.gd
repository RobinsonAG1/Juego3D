extends Node3D
## Escena de prueba del explorador: suelo, luz, tres fondos (piedra clara,
## arenisca y basalto) para comprobar el contraste, una sombra circular y una
## cámara a 6 m por detrás y 35° por encima.
##
## Teclas: ← / → giran la cámara alrededor del personaje, F alterna la vista
## frontal y la trasera.
##   1 reposo · 2 correr (otra vez: andar) · 3 saltar · 4 caer · 5 aterrizar
##   6 checkpoint · 7 victoria · 8 fantasma (alterna) · 9 giro de doble salto
##   0 cambia de variante de color · O pone o quita el contorno
##
## La escena simula la velocidad que daría el jugador y se la pasa al modelo
## con update_visual(), igual que hará player.gd.
##
## Capturas (con ventana):
##   godot --path . res://levels/tests/character_test.tscn -- --yaw=180 --pitch=8 --distance=3 --fov=40 --state=2 --wait=0.4 --shot=C:/ruta/img.png

const CAMERA_DISTANCE: float = 6.0
const CAMERA_PITCH_DEGREES: float = 35.0
const CAMERA_TARGET: Vector3 = Vector3(0.0, 0.9, 0.0)
const ORBIT_SPEED: float = 1.8
const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const FALL_HEIGHT: float = 1.2
const SKINS: Array[String] = [
	"res://assets/player/skins/explorador_clasico.tres",
	"res://assets/player/skins/explorador_selva.tres",
	"res://assets/player/skins/explorador_polar.tres",
]
const BACKDROPS: Array[String] = [
	"res://assets/materials/mat_stone_white.tres",
	"res://assets/materials/mat_sandstone.tres",
	"res://assets/materials/mat_obsidian.tres",
]

var model: ExplorerModel
var camera: Camera3D
var shadow: MeshInstance3D
var ray: RayCast3D
## 0 = cámara detrás del personaje (como en el juego).
var yaw: float = 0.0
var distance: float = CAMERA_DISTANCE
var pitch_degrees: float = CAMERA_PITCH_DEGREES
## Estado simulado: idle, run, jump o fall.
var mode: StringName = &"idle"
var speed: float = 0.0
var vertical_speed: float = 0.0
var shot_wait: float = 0.0
var skin_index: int = 0


func _ready() -> void:
	_build_world()
	model = ExplorerModel.new()
	model.name = "Explorer"
	add_child(model)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0.0, -5.0, 0.0)
	ray.position = Vector3(0.0, 1.0, 0.0)
	model.add_child(ray)

	camera = Camera3D.new()
	camera.fov = 72.0
	camera.current = true
	add_child(camera)

	var shot: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--yaw="):
			yaw = deg_to_rad(float(argument.trim_prefix("--yaw=")))
		elif argument.begins_with("--distance="):
			distance = float(argument.trim_prefix("--distance="))
		elif argument.begins_with("--pitch="):
			pitch_degrees = float(argument.trim_prefix("--pitch="))
		elif argument.begins_with("--fov="):
			camera.fov = float(argument.trim_prefix("--fov="))
		elif argument.begins_with("--state="):
			press(int(argument.trim_prefix("--state=")))
		elif argument.begins_with("--skin="):
			set_skin(int(argument.trim_prefix("--skin=")))
		elif argument == "--outline":
			model.set_outline(true)
		elif argument.begins_with("--wait="):
			shot_wait = float(argument.trim_prefix("--wait="))
		elif argument.begins_with("--shot="):
			shot = argument.trim_prefix("--shot=")
	_place_camera()
	if shot != "":
		_take_shot(shot)


func _physics_process(delta: float) -> void:
	_simulate(delta)


## Lo que haría el jugador: mover el cuerpo y avisar al modelo.
func _simulate(delta: float) -> void:
	var on_floor: bool = true
	match mode:
		&"jump":
			vertical_speed -= GRAVITY * delta
			model.position.y += vertical_speed * delta
			on_floor = model.position.y <= 0.0
			if on_floor:
				model.position.y = 0.0
				vertical_speed = 0.0
				mode = &"idle"
		&"fall":
			# Se queda suspendido cayendo hasta pulsar otra tecla.
			on_floor = false
	model.update_visual(delta, speed, vertical_speed, on_floor)


## Elige una variante de color por su posición en SKINS.
func set_skin(index: int) -> void:
	skin_index = posmod(index, SKINS.size())
	model.set_palette(load(SKINS[skin_index]) as ExplorerPalette)


## Teclas 0 a 9.
func press(key: int) -> void:
	match key:
		0:
			set_skin(skin_index + 1)
		1:
			_set_mode(&"idle", 0.0, 0.0, 0.0)
		2:
			var next: float = WALK_SPEED if mode == &"run" and is_equal_approx(speed, RUN_SPEED) 				else RUN_SPEED
			_set_mode(&"run", next, 0.0, 0.0)
		3:
			_set_mode(&"jump", speed, JUMP_VELOCITY, model.position.y)
		4:
			_set_mode(&"fall", 0.0, -8.0, FALL_HEIGHT)
		5:
			_set_mode(&"idle", 0.0, 0.0, 0.0)
			model.play_land()
		6:
			model.play_checkpoint()
		7:
			_set_mode(&"idle", 0.0, 0.0, 0.0)
			model.play_celebrate()
		8:
			model.set_ghost(not model.is_ghost())
		9:
			# Como en el juego: un segundo impulso en pleno salto.
			if mode != &"jump":
				_set_mode(&"jump", speed, JUMP_VELOCITY, model.position.y)
			else:
				vertical_speed = JUMP_VELOCITY
			model.play_double_jump()


func _set_mode(new_mode: StringName, new_speed: float, new_vertical: float, height: float) -> void:
	mode = new_mode
	speed = new_speed
	vertical_speed = new_vertical
	model.position.y = height


func _process(delta: float) -> void:
	yaw += Input.get_axis("ui_left", "ui_right") * ORBIT_SPEED * delta
	_place_camera()
	if ray.is_colliding():
		shadow.global_position = ray.get_collision_point() + Vector3(0.0, 0.01, 0.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F:
		yaw = PI if is_zero_approx(wrapf(yaw, -PI, PI)) else 0.0
	elif event.keycode == KEY_O:
		model.set_outline(not model.outline_enabled)
	elif event.keycode >= KEY_0 and event.keycode <= KEY_9:
		press(event.keycode - KEY_0)


func _place_camera() -> void:
	var pitch: float = deg_to_rad(pitch_degrees)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	# La cámara sigue al personaje también cuando salta.
	var target: Vector3 = CAMERA_TARGET + model.position
	camera.position = target + offset
	camera.look_at(target)


func _build_world() -> void:
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.55, 0.68, 0.82)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.8, 0.84, 0.9)
	environment.environment.ambient_light_energy = 0.55
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(18.0, 1.0, 18.0)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child(floor_body)

	# Tres franjas de suelo y tres muros de fondo: uno por tipo de piedra.
	for index: int in BACKDROPS.size():
		var material: Material = load(BACKDROPS[index])
		var x: float = (index - 1) * 6.0
		var slab := MeshInstance3D.new()
		var slab_mesh := BoxMesh.new()
		slab_mesh.size = Vector3(6.0, 1.0, 18.0)
		slab.mesh = slab_mesh
		slab.material_override = material
		slab.position = Vector3(x, -0.5, 0.0)
		add_child(slab)
		for z: float in [-5.0, 5.0]:
			var wall := MeshInstance3D.new()
			var wall_mesh := BoxMesh.new()
			wall_mesh.size = Vector3(6.0, 3.0, 0.6)
			wall.mesh = wall_mesh
			wall.material_override = material
			wall.position = Vector3(x, 1.5, z)
			add_child(wall)

	shadow = MeshInstance3D.new()
	shadow.name = "BlobShadow"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.32
	disc.bottom_radius = 0.32
	disc.height = 0.004
	disc.radial_segments = 20
	shadow.mesh = disc
	var shadow_material := StandardMaterial3D.new()
	shadow_material.albedo_color = Color(0.0, 0.0, 0.0, 0.35)
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = shadow_material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)


func _take_shot(path: String) -> void:
	if shot_wait > 0.0:
		await get_tree().create_timer(shot_wait).timeout
	for i: int in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
