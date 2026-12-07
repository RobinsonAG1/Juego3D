extends Node3D
## Herramienta de capturas: carga un nivel y lo fotografía desde una cámara libre.
##
##   godot --path . res://levels/tests/level_shot.tscn -- --level=res://levels/level_1.tscn --pos=0,6,8 --look=10,1,0 --fov=60 --wait=1.0 --shot=C:/ruta/img.png

func _ready() -> void:
	var level_path: String = "res://levels/level_1.tscn"
	var eye := Vector3(0.0, 6.0, 8.0)
	var target := Vector3(10.0, 1.0, 0.0)
	var fov: float = 60.0
	var wait: float = 1.0
	var shot: String = ""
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
		elif argument.begins_with("--shot="):
			shot = argument.trim_prefix("--shot=")
	add_child((load(level_path) as PackedScene).instantiate())
	await get_tree().create_timer(wait).timeout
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
