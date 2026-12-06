extends Node3D
## Nivel 5 — Fase 2: verificación de prefabs, materiales y audio.
##
## Comprueba los peligros (Pendulum, Sweeper, SpikeTrap sobre la base Hazard)
## y la meta final (FinalGoal) sobre un suelo de prueba, con un Player real:
## golpe y respawn en el checkpoint, invulnerabilidad tras reaparecer, cruces
## en la ventana segura, salto sobre la barredora y vuelta al Nivel 1.
##
## Ejecutar en headless:
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_2.tscn --quit-after 30000

const PLAYER: String = "res://prefabs/player/player.tscn"
const PENDULUM: String = "res://prefabs/world/pendulum.tscn"
const SWEEPER: String = "res://prefabs/world/sweeper.tscn"
const SPIKES: String = "res://prefabs/world/spike_trap.tscn"
const FINAL_GOAL: String = "res://prefabs/world/level_goal_final.tscn"
const LEVEL_1_PATH: String = "res://levels/level_1.tscn"

const SOUNDS: Dictionary = {
	"res://assets/audio/hazard_hit.wav": 0.4,
	"res://assets/audio/pendulum_whoosh.wav": 0.5,
	"res://assets/audio/spikes.wav": 0.3,
}

const PENDULUM_AT: Vector3 = Vector3(0, 0, 0)
const PENDULUM_B_AT: Vector3 = Vector3(0, 0, 14)
const SWEEPER_AT: Vector3 = Vector3(20, 0, 0)
const SPIKES_AT: Vector3 = Vector3(-20, 0, 0)
const SPIKES_B_AT: Vector3 = Vector3(-20, 0, 9)
const GOAL_AT: Vector3 = Vector3(0, 0, -20)
const CHECKPOINT_AT: Vector3 = Vector3(-8, 0.1, -8)

var _failures: int = 0
var _checks: int = 0
var _respawns: int = 0
var _player: Player
var _pendulum: Pendulum
var _pendulum_b: Pendulum
var _sweeper: Sweeper
var _spikes: SpikeTrap
var _spikes_b: SpikeTrap
var _goal: FinalGoal


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_test_resources()
	_build_course()
	_player = (load(PLAYER) as PackedScene).instantiate() as Player
	_player.position = CHECKPOINT_AT
	add_child(_player)
	GameManager.set_checkpoint(Transform3D(Basis.IDENTITY, CHECKPOINT_AT))
	GameManager.respawn_started.connect(func() -> void: _respawns += 1)
	for i: int in 5:
		await get_tree().physics_frame

	_test_hazard_common()
	_test_pendulum_static()
	_test_sweeper_static()
	_test_spikes_static()
	_test_goal_static()
	await _test_danger_windows()

	await _test_pendulum_hit()
	await _test_invulnerability()
	await _test_spikes_hit()
	await _test_walk_over_lowered_spikes()
	await _test_cross_pendulum()
	await _test_jump_sweeper()
	await _test_sweeper_post()
	await _test_sweeper_hit()
	await _test_final_goal()

	_release_all()
	for node: Node in find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 5 FASE 2: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Recursos y montaje
# ---------------------------------------------------------------------------

func _test_resources() -> void:
	var obsidian := load("res://assets/materials/mat_obsidian.tres") as StandardMaterial3D
	var hazard := load("res://assets/materials/mat_hazard.tres") as StandardMaterial3D
	var column := load("res://assets/materials/mat_goal_column.tres") as StandardMaterial3D
	_check("Material carga: mat_obsidian", obsidian != null)
	_check("Material carga: mat_hazard", hazard != null)
	_check("Material carga: mat_goal_column", column != null)
	_check("Obsidiana: muy oscura y brillante",
		obsidian.albedo_color.get_luminance() < 0.12 and obsidian.roughness < 0.3)
	_check("Obsidiana: tono violeta (azul > verde)", obsidian.albedo_color.b > obsidian.albedo_color.g)
	_check("Peligro: rojo emisivo",
		hazard.emission_enabled and hazard.emission_energy_multiplier >= 2.0
		and hazard.albedo_color.r > hazard.albedo_color.g + 0.6 and hazard.albedo_color.r > hazard.albedo_color.b + 0.6)
	var orange := load("res://assets/materials/mat_edge_orange.tres") as StandardMaterial3D
	_check("Rojo de peligro distinto del naranja de las fijas",
		orange.albedo_color.g - hazard.albedo_color.g > 0.2, str(orange.albedo_color))
	_check("Columna de luz: dorada, transparente y sin sombreado",
		column.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
		and column.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		and column.albedo_color.a < 0.5 and column.albedo_color.r > column.albedo_color.b)

	for path: String in SOUNDS:
		var stream := load(path) as AudioStreamWAV
		_check("Audio carga: %s" % path.get_file(), stream != null)
		if stream != null:
			_check_float("Duración %s" % path.get_file(), stream.get_length(), SOUNDS[path], 0.02)
			_check("%s no está en bucle" % path.get_file(), stream.loop_mode == AudioStreamWAV.LOOP_DISABLED)


func _build_course() -> void:
	_box("Floor", Vector3(0, -0.25, 0), Vector3(80, 0.5, 80))
	_pendulum = _add(PENDULUM, PENDULUM_AT) as Pendulum
	_pendulum_b = _add(PENDULUM, PENDULUM_B_AT) as Pendulum
	_pendulum_b.time_offset = 0.6
	_sweeper = _add(SWEEPER, SWEEPER_AT) as Sweeper
	_spikes = _add(SPIKES, SPIKES_AT) as SpikeTrap
	_spikes_b = _add(SPIKES, SPIKES_B_AT) as SpikeTrap
	_spikes_b.time_offset = 1.3
	_goal = _add(FINAL_GOAL, GOAL_AT) as FinalGoal


func _add(path: String, at: Vector3) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	add_child(node)
	return node


func _box(node_name: String, center: Vector3, box_size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


# ---------------------------------------------------------------------------
# Comprobaciones estáticas
# ---------------------------------------------------------------------------

func _test_hazard_common() -> void:
	var hazard_material := load("res://assets/materials/mat_hazard.tres")
	var hit_sound := load("res://assets/audio/hazard_hit.wav")
	var hazards: Array[Hazard] = [_pendulum, _sweeper, _spikes]
	for hazard: Hazard in hazards:
		var label: String = String(hazard.name)
		_check("%s: hereda de Hazard (Area3D)" % label, hazard is Hazard and hazard is Area3D)
		_check("%s: capa de triggers (4) / máscara del jugador (2), monitoriza y no es monitorizable" % label,
			hazard.collision_layer == 4 and hazard.collision_mask == 2 and hazard.monitoring and not hazard.monitorable)
		_check("%s: grupo hazards" % label, hazard.is_in_group(Hazard.GROUP_NAME))
		_check("%s: material rojo de peligro" % label, hazard.hazard_material == hazard_material)
		var shape := hazard.get_node_or_null("Shape") as CollisionShape3D
		_check("%s: forma de golpe generada" % label, shape != null and shape.shape != null)
		var sound := hazard.get_node_or_null("HitSound") as AudioStreamPlayer3D
		_check("%s: sonido de golpe" % label, sound != null and sound.stream == hit_sound)
		_check("%s: sin golpes al empezar" % label, hazard.get_hit_count() == 0)
		_check("%s: las piezas generadas no se guardan en la escena" % label,
			shape != null and shape.owner == null)


func _test_pendulum_static() -> void:
	var p := _pendulum
	_check_float("Péndulo: periodo 2,4 s", p.get_cycle_duration(), 2.4)
	_check_float("Péndulo: vertical en t = 0", p.get_angle_at(0.0), 0.0)
	_check_float("Péndulo: 60° a un cuarto de periodo", rad_to_deg(p.get_angle_at(0.6)), 60.0, 0.01)
	_check_float("Péndulo: -60° a tres cuartos", rad_to_deg(p.get_angle_at(1.8)), -60.0, 0.01)
	_check_float("Péndulo: hoja 0,4 m sobre el suelo en la vertical", p.get_lowest_clearance(), 0.4)
	_check_vector("Péndulo: centro de la hoja a 1 m en la vertical", p.get_blade_position_at(0.0), Vector3(0, 1.0, 0))
	_check_float("Péndulo: a 60° la hoja se aparta 3,9 m",
		absf(p.get_blade_position_at(0.6).z), 4.5 * sin(deg_to_rad(60.0)), 0.001)
	_check("Péndulo: oscila en el plano YZ (no se mueve en X)",
		is_zero_approx(p.get_blade_position_at(0.6).x) and is_zero_approx(p.get_blade_position_at(1.3).x))
	var blade := p.get_node_or_null("Visual/Pivot/Blade") as MeshInstance3D
	_check("Péndulo: hoja roja 0,3 × 1,2 × 1,2",
		blade != null and (blade.mesh as BoxMesh).size == Vector3(0.3, 1.2, 1.2)
		and blade.material_override == p.hazard_material)
	_check("Péndulo: brazo y soporte", p.get_node_or_null("Visual/Pivot/Arm") != null
		and p.get_node_or_null("Visual/Mount") != null)
	_check("Péndulo: soplido", (p.get_node("Sound") as AudioStreamPlayer3D).stream != null)

	p.set_time(0.45)
	var shape := p.get_node("Shape") as CollisionShape3D
	var pivot := p.get_node("Visual/Pivot") as Node3D
	_check_vector("Péndulo: la forma de golpe sigue a la hoja", shape.position, p.get_blade_position_at(0.45))
	_check_float("Péndulo: el pivote visual gira lo mismo", pivot.rotation.x, p.get_angle_at(0.45))
	_check_float("Péndulo B (desfase 0,6 s): a 60° cuando A pasa por el centro",
		rad_to_deg(_pendulum_b.get_angle_at(0.0 + _pendulum_b.time_offset)), 60.0, 0.01)
	_check_float("Péndulos desfasados 0,25 periodos", _pendulum_b.time_offset / p.period, 0.25)


func _test_sweeper_static() -> void:
	var s := _sweeper
	_check_float("Barredora: una vuelta cada 4,8 s", s.get_cycle_duration(), 4.8)
	var shape := s.get_node("Shape") as CollisionShape3D
	var box := shape.shape as BoxShape3D
	_check_vector("Barredora: brazo 2,9 × 0,4 × 0,25 (de 0,3 a 3,2 m del eje)", box.size, Vector3(2.9, 0.4, 0.25))
	s.set_time(0.0)
	_check_vector("Barredora: brazo de 0,3 a 0,7 m de altura", shape.position, Vector3(1.75, 0.5, 0))
	s.set_time(1.2)
	_check_float("Barredora: 90° en 1,2 s", rad_to_deg(s.get_angle_at(1.2)), 90.0, 0.01)
	_check_vector("Barredora: la forma gira con el brazo", shape.position, Vector3(0, 0.5, -1.75))
	var post := s.get_node_or_null("Post") as StaticBody3D
	_check("Barredora: poste sólido en la capa 1, r = 0,3",
		post != null and post.collision_layer == 1
		and is_equal_approx(((post.get_node("Collision") as CollisionShape3D).shape as CylinderShape3D).radius, 0.3))
	var arm := s.get_node_or_null("Visual/Rotor/Arm") as MeshInstance3D
	_check("Barredora: brazo rojo y remate dorado",
		arm != null and arm.material_override == s.hazard_material
		and (s.get_node("Visual/Cap") as MeshInstance3D).material_override == load("res://assets/materials/mat_goal.tres"))
	var jump: float = 7.5
	var gravity: float = 22.0
	var disc: float = sqrt(jump * jump - 2.0 * gravity * s.arm_top)
	_check_float("Barredora: un salto pasa por encima de 0,7 m durante 0,459 s", 2.0 * disc / gravity, 0.459, 0.001)


func _test_spikes_static() -> void:
	var t := _spikes
	_check_float("Pinchos: ciclo 3,0 s (1,6 + 0,4 + 1,0)", t.get_cycle_duration(), 3.0)
	_check("Pinchos: estados abajo → aviso → arriba",
		t.get_state_at(0.5) == SpikeTrap.State.DOWN and t.get_state_at(1.8) == SpikeTrap.State.WARNING
		and t.get_state_at(2.5) == SpikeTrap.State.UP and t.get_state_at(3.1) == SpikeTrap.State.DOWN)
	_check("Pinchos: solo dañan arriba",
		not t.is_dangerous_at(0.5) and not t.is_dangerous_at(1.8) and t.is_dangerous_at(2.5))
	_check_float("Pinchos: escondidos abajo", t.get_spike_offset_at(1.0), -0.6)
	_check_float("Pinchos: asoman 0,1 m en el aviso", t.get_spike_offset_at(1.9) + 0.6, 0.1)
	_check_float("Pinchos: del todo arriba", t.get_spike_offset_at(2.5), 0.0)
	var spikes := t.get_node_or_null("Visual/Spikes") as Node3D
	_check_int("Pinchos: 4 × 4 púas", spikes.get_child_count() if spikes != null else 0, 16)
	var shape := t.get_node("Shape") as CollisionShape3D
	_check_vector("Pinchos: forma de golpe 2,5 × 0,6 × 2,5", (shape.shape as BoxShape3D).size, Vector3(2.5, 0.6, 2.5))
	_check("Pinchos: sin colisión sólida", t.find_children("*", "StaticBody3D", true, false).is_empty())
	_check("Pinchos B (desfase 1,3 s): arriba cuando A está abajo",
		_spikes_b.get_state_at(1.0 + _spikes_b.time_offset) == SpikeTrap.State.UP
		and t.get_state_at(1.0) == SpikeTrap.State.DOWN)


func _test_goal_static() -> void:
	_check("Meta final: hereda de Level2Goal", _goal is FinalGoal and _goal is Level2Goal)
	_check("Meta final: vuelve al Nivel 1", _goal.next_level == LEVEL_1_PATH)
	_check("Meta final: mensaje «¡Has completado los 5 niveles!»",
		_goal.final_message == "¡Has completado los 5 niveles!")
	_check("Meta final: el mensaje dura más que la espera (se ve al cargar el Nivel 1)",
		_goal.message_duration > _goal.return_delay and is_equal_approx(_goal.return_delay, 6.0))
	_check("Meta final: capa de triggers (4) / máscara del jugador (2)", _goal.collision_layer == 4 and _goal.collision_mask == 2)
	var column := _goal.get_node_or_null("LightColumn") as MeshInstance3D
	_check("Meta final: columna de luz dorada de 40 m sin sombra",
		column != null and is_equal_approx((column.mesh as CylinderMesh).height, 40.0)
		and column.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var burst := _goal.get_node_or_null("Burst") as GPUParticles3D
	_check("Meta final: partículas en reposo", burst != null and burst.one_shot and not burst.emitting)
	_check("Meta final: sonido de victoria",
		(_goal.get_node("Sound") as AudioStreamPlayer3D).stream == load("res://assets/audio/victory_chime.wav"))


# ---------------------------------------------------------------------------
# Ventanas de peligro medidas con una cápsula del tamaño del jugador
# ---------------------------------------------------------------------------

func _test_danger_windows() -> void:
	var stats: Dictionary = await _sample_danger(_pendulum, PENDULUM_AT + Vector3(0, 0.9, 0), 5.0)
	_check("Péndulo: dos pasadas por periodo en el centro (%d en 5 s)" % int(stats.passes), int(stats.passes) >= 4)
	_check("Péndulo: cada pasada daña %.2f s (≤ 0,25)" % float(stats.max_danger), float(stats.max_danger) <= 0.25)
	_check("Péndulo: ventana segura %.2f s (≥ 0,9)" % float(stats.min_safe), float(stats.min_safe) >= 0.9)
	stats = await _sample_danger(_pendulum, PENDULUM_AT + Vector3(0.6, 0.9, 0), 2.5)
	_check_int("Péndulo: a 0,6 m de la franja nunca daña", int(stats.danger_frames), 0)
	stats = await _sample_danger(_pendulum, PENDULUM_AT + Vector3(0, 0.9, 4.5), 2.5)
	_check_int("Péndulo: a 4,5 m del centro, fuera del arco, nunca daña", int(stats.danger_frames), 0)

	stats = await _sample_danger(_sweeper, SWEEPER_AT + Vector3(0, 0.9, 2.0), 10.0)
	_check("Barredora: pasa una vez por vuelta a r = 2 m (%d en 10 s)" % int(stats.passes), int(stats.passes) == 2)
	_check("Barredora: a r = 2 m daña %.2f s por pasada (≤ 0,42)" % float(stats.max_danger),
		float(stats.max_danger) <= 0.42)
	_check("Barredora: ventana segura %.2f s (≥ 0,9)" % float(stats.min_safe), float(stats.min_safe) >= 0.9)
	stats = await _sample_danger(_sweeper, SWEEPER_AT + Vector3(0, 0.76 + 0.9, 2.0), 5.0)
	_check_int("Barredora: con los pies a 0,76 m pasa por debajo", int(stats.danger_frames), 0)
	stats = await _sample_danger(_sweeper, SWEEPER_AT + Vector3(3.7, 0.9, 0), 5.0)
	_check_int("Barredora: a 3,7 m del eje no alcanza", int(stats.danger_frames), 0)

	stats = await _sample_danger(_spikes, SPIKES_AT + Vector3(0, 0.9, 0), 9.0)
	_check("Pinchos: dañan %.2f s por ciclo (1,0)" % float(stats.max_danger), absf(float(stats.max_danger) - 1.0) < 0.05)
	_check("Pinchos: ventana segura %.2f s (≥ 0,9)" % float(stats.min_safe), float(stats.min_safe) >= 1.9)
	stats = await _sample_danger(_spikes, SPIKES_AT + Vector3(3.0, 0.9, 0), 3.5)
	_check_int("Pinchos: en la casilla de al lado nunca dañan", int(stats.danger_frames), 0)


## Cuenta, paso a paso, si una cápsula de jugador en "center" solapa el
## peligro mientras daña. Devuelve la pasada más larga, el hueco seguro más
## corto entre pasadas y el número de pasadas completas.
func _sample_danger(hazard: Hazard, center: Vector3, seconds: float) -> Dictionary:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 4
	query.transform = Transform3D(Basis.IDENTITY, center)
	var space := get_world_3d().direct_space_state
	var runs: Array = []
	var current: int = -1
	var length: int = 0
	var danger_frames: int = 0
	for frame: int in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var danger: bool = false
		if hazard.is_dangerous():
			for hit: Dictionary in space.intersect_shape(query, 8):
				if hit.collider == hazard:
					danger = true
		danger_frames += 1 if danger else 0
		var value: int = 1 if danger else 0
		if value == current:
			length += 1
		else:
			if current != -1:
				runs.append([current, length])
			current = value
			length = 1
	# La primera y la última racha están cortadas: no cuentan.
	var max_danger: float = 0.0
	var min_safe: float = INF
	var passes: int = 0
	for i: int in range(1, runs.size()):
		var seconds_run: float = float(runs[i][1]) / Engine.physics_ticks_per_second
		if int(runs[i][0]) == 1:
			passes += 1
			max_danger = maxf(max_danger, seconds_run)
		else:
			min_safe = minf(min_safe, seconds_run)
	return {"max_danger": max_danger, "min_safe": min_safe, "passes": passes, "danger_frames": danger_frames}


# ---------------------------------------------------------------------------
# Con un Player real
# ---------------------------------------------------------------------------

## Parado bajo el péndulo: le golpea y reaparece en el checkpoint, una vez.
func _test_pendulum_hit() -> void:
	_pendulum.set_time(0.6)
	_respawns = 0
	var before: int = _pendulum.get_hit_count()
	await _place(PENDULUM_AT + Vector3(0, 0.1, 0))
	var hit: bool = await _wait_until(func() -> bool: return _respawns > 0, 2.0)
	var done: bool = await _wait_respawn()
	for i: int in 20:
		await get_tree().physics_frame
	_check("Péndulo: golpea al jugador parado en la franja", hit and _pendulum.get_hit_count() == before + 1)
	_check("Péndulo: reaparece en el checkpoint, de pie",
		done and _player.global_position.distance_to(CHECKPOINT_AT) < 0.15 and _player.is_on_floor(),
		str(_player.global_position))
	_check_int("Péndulo: un solo respawn aunque siga dentro durante el fundido", _respawns, 1)


## Justo tras reaparecer, el jugador es invulnerable: los pinchos arriba no
## le golpean.
func _test_invulnerability() -> void:
	_check("Tras reaparecer: invulnerable", GameManager.is_invulnerable())
	_spikes.set_time(2.05)
	var before: int = _spikes.get_hit_count()
	_respawns = 0
	await _place(SPIKES_AT + Vector3(0, 0.1, 0), 4)
	var still_invulnerable: bool = GameManager.is_invulnerable()
	_check("Invulnerable sobre los pinchos arriba: no hay golpe ni respawn",
		still_invulnerable and _spikes.is_dangerous() and _spikes.get_overlapping_bodies().has(_player)
		and _spikes.get_hit_count() == before and _respawns == 0,
		"invulnerable %s, peligro %s, golpes %d" % [still_invulnerable, _spikes.is_dangerous(), _spikes.get_hit_count() - before])
	await _place(CHECKPOINT_AT)
	await _wait_vulnerable()


## Parado sobre los pinchos: no daña abajo ni en el aviso; daña al subir.
func _test_spikes_hit() -> void:
	_respawns = 0
	_spikes.set_time(0.0)
	await _place(SPIKES_AT + Vector3(0, 0.1, 0))
	var hit_time: Array[float] = [-1.0]
	var on_hit := func(_body: Node3D) -> void: hit_time[0] = _spikes.get_time()
	_spikes.hit.connect(on_hit)
	await _wait_until(func() -> bool: return _respawns > 0, 3.0)
	_spikes.hit.disconnect(on_hit)
	_check("Pinchos: parado, el golpe llega al subir (t = %.2f s, arriba desde 2,0)" % hit_time[0],
		hit_time[0] >= 2.0 and hit_time[0] < 2.1)
	var done: bool = await _wait_respawn()
	_check("Pinchos: reaparece en el checkpoint", done and _player.global_position.distance_to(CHECKPOINT_AT) < 0.15)
	await _wait_vulnerable()


## Andando, la casilla se cruza entera mientras los pinchos están abajo.
func _test_walk_over_lowered_spikes() -> void:
	_respawns = 0
	var before: int = _spikes.get_hit_count()
	await _place(SPIKES_AT + Vector3(-4, 0.1, 0))
	_spikes.set_time(0.0)
	var started: int = Engine.get_physics_frames()
	var crossed: float = -1.0
	_press_world(Vector3.RIGHT)
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if crossed < 0.0 and _player.global_position.x > SPIKES_AT.x + 1.65:
			crossed = float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
		if _player.global_position.x > SPIKES_AT.x + 4.0:
			break
	_release_all()
	_check("Pinchos: andando cruza la casilla en %.2f s, antes de que suban (1,6 s)" % crossed,
		crossed > 0.0 and crossed < 1.6 and _spikes.get_hit_count() == before and _respawns == 0)


## Corriendo, la franja del péndulo se cruza justo después de una pasada.
func _test_cross_pendulum() -> void:
	_respawns = 0
	var before: int = _pendulum.get_hit_count()
	await _place(PENDULUM_AT + Vector3(-3, 0.1, 0))
	var center_pass := func() -> bool:
		var time: float = _pendulum.get_time()
		return signf(_pendulum.get_angle_at(time)) != signf(_pendulum.get_angle_at(time - 1.0 / 60.0))
	var passed: bool = await _wait_until(center_pass, 3.0)
	_press_world(Vector3.RIGHT)
	Input.action_press("run")
	var ok: bool = await _wait_until(func() -> bool: return _player.global_position.x > PENDULUM_AT.x + 3.0, 2.0)
	_release_all()
	for i: int in 20:
		await get_tree().physics_frame
	_check("Péndulo: corriendo tras una pasada cruza la franja sin golpe",
		passed and ok and _pendulum.get_hit_count() == before and _respawns == 0, str(_player.global_position))


## Parado a 2 m del eje, salta el brazo cuando llega.
func _test_jump_sweeper() -> void:
	_respawns = 0
	var before: int = _sweeper.get_hit_count()
	var stand: Vector3 = SWEEPER_AT + Vector3(0, 0.1, 2.0)
	# El jugador está en la dirección +Z: el brazo apunta allí a -90°.
	var target: float = -90.0
	_sweeper.set_time((target - 200.0) / _sweeper.angular_speed_degrees)
	await _place(stand)
	var jumped: bool = false
	var jump_held: bool = false
	var min_feet: float = INF
	var max_feet: float = -INF
	for frame: int in int(4.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var arm: float = rad_to_deg(_sweeper.get_angle_at(_sweeper.get_time()))
		var remaining: float = fposmod(target - arm, 360.0)
		if not jumped and _player.is_on_floor() and remaining <= 27.0:
			Input.action_press("jump")
			jump_held = true
			jumped = true
		if jumped and remaining < 20.0 or remaining > 340.0:
			min_feet = minf(min_feet, _player.global_position.y)
			max_feet = maxf(max_feet, _player.global_position.y)
		if jumped and remaining > 300.0 and remaining < 330.0 and _player.is_on_floor():
			break
	_release_all()
	for i: int in 10:
		await get_tree().physics_frame
	_check("Barredora: saltando el brazo no hay golpe (pies entre %.2f y %.2f m al pasar)" % [min_feet, max_feet],
		jumped and _sweeper.get_hit_count() == before and _respawns == 0)
	_check("Barredora: vuelve a caer en el mismo sitio, de pie",
		_player.is_on_floor() and Vector2(_player.global_position.x - stand.x, _player.global_position.z - stand.z).length() < 0.2,
		str(_player.global_position))


## El poste es sólido: andando hacia él, el jugador se detiene.
func _test_sweeper_post() -> void:
	_respawns = 0
	var before: int = _sweeper.get_hit_count()
	# El brazo apunta a +X; el jugador llega por -X con 2,4 s de margen.
	_sweeper.set_time(0.0)
	await _place(SWEEPER_AT + Vector3(-2.5, 0.1, 0), 2)
	_press_world(Vector3.RIGHT)
	await _wait_seconds(1.0)
	_release_all()
	var x: float = _player.global_position.x - SWEEPER_AT.x
	_check("Barredora: el poste detiene al jugador a %.2f m del eje (0,7)" % -x,
		x > -0.75 and x < -0.65 and _sweeper.get_hit_count() == before and _respawns == 0, str(_player.global_position))
	await _place(SWEEPER_AT + Vector3(0, 0.1, 2.0), 2)


## Sin saltar, el brazo golpea y el jugador reaparece.
func _test_sweeper_hit() -> void:
	await _wait_vulnerable()
	_respawns = 0
	var before: int = _sweeper.get_hit_count()
	var hit: bool = await _wait_until(func() -> bool: return _respawns > 0, 5.5)
	var done: bool = await _wait_respawn()
	_check("Barredora: parado, el brazo le golpea y reaparece en el checkpoint",
		hit and done and _sweeper.get_hit_count() == before + 1
		and _player.global_position.distance_to(CHECKPOINT_AT) < 0.15)


## La meta final muestra el mensaje y, a los 6 s, carga el Nivel 1.
func _test_final_goal() -> void:
	_begin_scene_watch()
	var completed: Array[bool] = [false]
	var burst_started: Array[bool] = [false]
	var burst := _goal.get_node("Burst") as GPUParticles3D
	_goal.completed.connect(func() -> void:
		completed[0] = true
		burst_started[0] = burst.emitting)
	var level_before: String = GameManager.current_level_path
	await _place(GOAL_AT + Vector3(0, 0.1, 0))
	var label := GameManager.get("_message_label") as Label
	_check("Meta final: al tocarla emite completed y muestra el mensaje",
		completed[0] and label != null and label.text == "¡Has completado los 5 niveles!" and label.modulate.a > 0.5,
		label.text if label != null else "")
	# En headless las partículas de un disparo se apagan enseguida: se mira
	# el estado en el instante en que se toca la meta.
	_check("Meta final: lanza las partículas", burst_started[0])
	await _wait_seconds(4.0)
	_check("Meta final: a los 4 s aún no ha cambiado de nivel",
		GameManager.current_level_path == level_before and get_tree().current_scene.name == "PlaceholderScene")
	var loaded: Node = await _await_scene(LEVEL_1_PATH, 600)
	_check("Meta final: vuelve al Nivel 1", loaded != null)
	_check("Meta final: el mensaje sigue en pantalla al cargar el Nivel 1",
		label != null and label.text == "¡Has completado los 5 niveles!" and label.modulate.a > 0.5)
	_check("Meta final: el GameManager registra el Nivel 1", GameManager.current_level_path == LEVEL_1_PATH)
	await _discard_loaded_scene(loaded)


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _place(position: Vector3, settle_frames: int = 10) -> void:
	_release_all()
	_player.set_physics_process(false)
	await get_tree().physics_frame
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_player.set_physics_process(true)
	for i: int in settle_frames:
		await get_tree().physics_frame


func _wait_until(condition: Callable, max_seconds: float) -> bool:
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if condition.call():
			return true
	return false


func _wait_respawn(max_seconds: float = 5.0) -> bool:
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if finished[0]:
			break
	GameManager.respawn_finished.disconnect(on_finished)
	await get_tree().physics_frame
	return finished[0]


## La invulnerabilidad se mide en tiempo real (milisegundos del sistema).
## Con --fixed-fps los pasos van más rápido que el reloj, así que se espera
## comprobando el reloj real, con un tope de 3 s reales.
func _wait_vulnerable() -> void:
	var deadline: int = Time.get_ticks_msec() + 3000
	while GameManager.is_invulnerable() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	for i: int in int(ceil(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


func _press_world(world_dir: Vector3) -> void:
	var basis: Basis = _player.camera_pivot.global_transform.basis
	var options: Dictionary = {
		"move_forward": -basis.z,
		"move_back": basis.z,
		"move_right": basis.x,
		"move_left": -basis.x,
	}
	var best_action: String = ""
	var best_dot: float = -INF
	for action: String in options:
		var dir: Vector3 = options[action]
		dir.y = 0.0
		var dot: float = dir.normalized().dot(world_dir)
		if dot > best_dot:
			best_dot = dot
			best_action = action
	Input.action_press(best_action)


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s%s" % [label, "OK" if condition else "FALLO",
		"" if condition or detail == "" else " (%s)" % detail])


func _check_int(label: String, actual: int, expected: int) -> void:
	_check("%s (%d, esperado %d)" % [label, actual, expected], actual == expected)


func _check_float(label: String, actual: float, expected: float, tolerance: float = 0.001) -> void:
	_check("%s (%.4f, esperado %.4f)" % [label, actual, expected], absf(actual - expected) <= tolerance)


func _check_vector(label: String, actual: Vector3, expected: Vector3, tolerance: float = 0.01) -> void:
	_check("%s (%s, esperado %s)" % [label, actual, expected], actual.distance_to(expected) <= tolerance, str(actual))


# ---------------------------------------------------------------------------
# Cambio de escena de la meta final
# ---------------------------------------------------------------------------

## Un nodo vacío hace de escena actual: change_scene_to_file libera ese nodo
## en lugar de la prueba.
func _begin_scene_watch() -> void:
	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder


## Espera a que la escena actual pase a ser "expected_path" y la devuelve
## (o null si no llega). El nodo vacío puede estar ya liberado.
func _await_scene(expected_path: String, max_frames: int = 240) -> Node:
	var loaded: Node = null
	for i: int in max_frames:
		await get_tree().process_frame
		var current: Node = get_tree().current_scene
		if current != null and current.scene_file_path == expected_path:
			loaded = current
			break
	for i: int in 40:
		await get_tree().physics_frame
	return loaded


## Libera la escena cargada por la meta y devuelve el control a la prueba.
func _discard_loaded_scene(loaded: Node) -> void:
	if loaded != null and is_instance_valid(loaded):
		loaded.queue_free()
	var placeholder: Node = get_tree().root.get_node_or_null("PlaceholderScene")
	if placeholder != null:
		placeholder.queue_free()
	get_tree().current_scene = self
	await get_tree().process_frame
	await get_tree().process_frame
