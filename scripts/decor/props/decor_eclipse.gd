class_name DecorEclipse
extends Node3D
## Eclipse en el cielo: un disco solar pálido, un disco lunar oscuro que lo va
## tapando y, al completarse, un anillo de luz.
##
## Los discos miran hacia +Z local y la luna se desliza por X local. Avanza
## por pasos (set_step): con "total_steps" pasos la luna queda centrada. No
## tiene colisión ni luces; los materiales ignoran la niebla para que se vea
## desde todo el nivel. Entra en el grupo "decor".

signal completed

@export var radius: float = 24.0
@export_range(1, 12) var total_steps: int = 7
## Separación inicial de la luna, en radios (2 = sin tocarse).
@export_range(0.5, 3.0, 0.05) var start_offset: float = 1.75
## Segundos que tarda la luna en avanzar un paso.
@export_range(0.0, 10.0, 0.1) var step_time: float = 2.5
## Corona del sol: crema pálido, nunca el dorado de la meta.
@export var sun_color: Color = Color("#F2E6CC")
@export var moon_color: Color = Color(0.03, 0.02, 0.06)
## Anillo final. El dorado se reserva para la meta: solo aparece al tocarla.
@export var ring_color: Color = Color("#FFE08A")

var step: int = 0
## 0 = luna apartada, 1 = eclipse total.
var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		_place_moon()

var _moon: MeshInstance3D
var _ring: MeshInstance3D
var _tween: Tween


func _ready() -> void:
	add_to_group(DecorProp.GROUP)
	_build()


## Coloca la luna en el paso dado. Con "animate" se desliza; sin él, salta.
func set_step(new_step: int, animate: bool = true) -> void:
	step = clampi(new_step, 0, total_steps)
	var target: float = float(step) / float(total_steps)
	if _tween != null:
		_tween.kill()
		_tween = null
	if animate and step_time > 0.0 and is_inside_tree():
		_tween = create_tween()
		_tween.tween_property(self, "progress", target, step_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if step >= total_steps:
			_tween.tween_callback(_show_ring.bind(true))
	else:
		progress = target
		if step >= total_steps:
			_show_ring(false)
	if step < total_steps and _ring != null:
		_ring.visible = false


func is_complete() -> bool:
	return step >= total_steps


func get_triangle_count() -> int:
	var total: int = 0
	for child: Node in get_children():
		if child is MeshInstance3D:
			total += DecorProp.mesh_triangles((child as MeshInstance3D).mesh)
	return total


func _build() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var halo := _disc("Halo", radius * 1.45, -1.0, Color(sun_color.r, sun_color.g, sun_color.b, 0.16))
	(halo.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disc("Sun", radius, 0.0, sun_color)
	_moon = _disc("Moon", radius * 1.03, 1.0, moon_color)
	# Anillo: segmentos planos alrededor de la luna.
	var builder := DecorMeshBuilder.new()
	var segments: int = 40
	var ring_radius: float = radius * 1.13
	for i: int in segments:
		var angle: float = TAU * float(i) / float(segments)
		builder.box(
			DecorMeshBuilder.xf(Vector3(cos(angle), sin(angle), 0.0) * ring_radius, Vector3(0.0, 0.0, rad_to_deg(angle) + 90.0)),
			Vector3(TAU * ring_radius / float(segments) * 1.03, radius * 0.14, 0.2), Color.WHITE
		)
	_ring = _instance("Ring", builder.commit(), 1.5, ring_color)
	_ring.visible = false
	_place_moon()


func _disc(node_name: String, disc_radius: float, z: float, color: Color) -> MeshInstance3D:
	var builder := DecorMeshBuilder.new()
	builder.cylinder(
		DecorMeshBuilder.xf(Vector3(0.0, 0.0, -0.1), Vector3(90.0, 0.0, 0.0)), disc_radius, disc_radius, 0.2, 40,
		Color.WHITE, DecorMeshBuilder.SURFACE_OPAQUE, true, true
	)
	return _instance(node_name, builder.commit(), z, color)


func _instance(node_name: String, mesh: Mesh, z: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = Vector3(0.0, 0.0, z)
	instance.material_override = _material(color)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.disable_fog = true
	return material


func _place_moon() -> void:
	if _moon != null:
		_moon.position.x = radius * start_offset * (1.0 - progress)


func _show_ring(animate: bool) -> void:
	if _ring == null:
		return
	_ring.visible = true
	_ring.scale = Vector3.ONE
	if animate and is_inside_tree():
		_ring.scale = Vector3.ONE * 0.9
		var pulse: Tween = create_tween()
		pulse.tween_property(_ring, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	completed.emit()
