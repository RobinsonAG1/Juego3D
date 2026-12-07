extends Node3D
## Herramienta de capturas: carga un nivel y lo fotografía desde una cámara libre.
##
##   godot --path . res://levels/tests/level_shot.tscn -- --level=res://levels/level_1.tscn --pos=0,6,8 --look=10,1,0 --fov=60 --wait=1.0 --shot=C:/ruta/img.png
##
## Con --at=ParkourA coloca al jugador al principio de esa sección y la cámara
## detrás de él (ignora --pos y --look): sirve para ver el contraste del
## personaje con el escenario. --shift=5 lo adelanta esos metros.

func _ready() -> void:
	var level_path: String = "res://levels/level_1.tscn"
	var eye := Vector3(0.0, 6.0, 8.0)
	var target := Vector3(10.0, 1.0, 0.0)
	var fov: float = 60.0
	var wait: float = 1.0
	var shot: String = ""
	var at: String = ""
	var shift: float = 0.0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--level="):
			level_path = argument.trim_prefix("--level=")
		elif argument.begins_with("--pos="):
			eye = _vector(argument.trim_prefix("--pos="))
		elif argument.begins_with("--look="):
			target = _vector(argument.trim_prefix("--look="))
		elif argument.begins_with("--fov="):
			fov = float(argument.trim_prefix("--fov="))
		elif argument.begins_with("--wait="):
			wait = float(argument.trim_prefix("--wait="))
		elif argument.begins_with("--shift="):
			shift = float(argument.trim_prefix("--shift="))
		elif argument.begins_with("--at="):
			at = argument.trim_prefix("--at=")
		elif argument.begins_with("--shot="):
			shot = argument.trim_prefix("--shot=")
	add_child((load(level_path) as PackedScene).instantiate())
	await get_tree().create_timer(wait).timeout
	if at != "":
		var section: Node3D = get_child(0).get_node_or_null(at) as Node3D
		var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if section != null and player != null:
			player.set_physics_process(false)
			# A un lado del centro, por si hay un checkpoint, y la cámara en
			# tres cuartos desde fuera de la plataforma.
			player.global_position = section.global_transform * Vector3(2.8 + shift, 0.1, -0.9)
			player.global_rotation.y = section.global_rotation.y - PI * 0.5
			eye = section.global_transform * Vector3(0.4 + shift, 2.1, 4.6)
			target = section.global_transform * Vector3(4.2 + shift, 0.9, -1.6)
	var camera := Camera3D.new()
	camera.fov = fov
	camera.far = 4000.0
	add_child(camera)
	camera.global_position = eye
	camera.look_at(target, Vector3.UP)
	camera.make_current()
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	if shot != "":
		get_viewport().get_texture().get_image().save_png(shot)
	get_tree().quit()


func _vector(text: String) -> Vector3:
	var parts: PackedStringArray = text.split(",")
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
