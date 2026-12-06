extends Node3D
## Nivel 5 — Fase 8: checklist final.
##
## Comprueba los seis criterios de aceptación de docs/level_5/diseno.md §10
## sobre el nivel ensamblado (level_5.tscn), con un Player real donde se
## puede, y la cadena completa de niveles (1 → 2 → 3 → 4 → 5 → 1):
## 1. Saltos: ninguno obligatorio supera el 61,1 % ni sube más de 0,6 m sin
##    trampolín (tablas, piezas medidas y los dos saltos de 2,5 m reales).
## 2. Peligros: ventana segura ≥ 0,9 s (medida con una cápsula y con el
##    cruce simulado) y su hitbox no alcanza checkpoints ni aterrizajes.
## 3. Golpes: cada peligro devuelve al checkpoint de su tramo, restaura las
##    frágiles y no golpea dos veces; la invulnerabilidad protege 1 s.
## 4. La palanca es obligatoria aun saltando muros bajos.
## 5. El Laberinto 2 solo se cruza por el camino largo, pasando los dos
##    pinchos: el muro de (8,9) cierra el atajo de W3 (ajuste tras la prueba
##    manual; el diseño original permitía evitarlos saltando W3).
## 6. La meta del Nivel 4 carga el Nivel 5 y la Cumbre vuelve al Nivel 1.
##
## Ejecutar en headless (con --fixed-fps 60 va más rápido que el tiempo real):
##   godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_8.tscn --quit-after 90000

const LEVEL_1_PATH: String = "res://levels/level_1.tscn"
const LEVEL_2_PATH: String = "res://levels/level_2.tscn"
const LEVEL_3_PATH: String = "res://levels/level_3.tscn"
const LEVEL_4_PATH: String = "res://levels/level_4.tscn"
const LEVEL_5_PATH: String = "res://levels/level_5.tscn"
const FINAL_MESSAGE: String = "¡Has completado los 5 niveles!"
const START := Vector2i(1, 1)
const MAZE_2_ENTRY_CELL := Vector2i(0, 1)

## Salto normal más largo permitido: 2,5 m de 4,0909 m de alcance corriendo
## (0,61111, el «61,1 %» del diseño).
const MAX_GAP_RATIO: float = 0.61112
const MAX_RISE: float = 0.6
const MIN_SAFE_WINDOW: float = 0.9
## Ventana mínima para salir desde parado con el modelo del bot (con sus
## márgenes). Es más corta que la ventana física: los pinchos rápidos del
## Laberinto 2 piden elegir el momento.
const MIN_LAUNCH_WINDOW: float = 0.4
const SHORTCUT_WALL := Vector2i(8, 9)

const RUN_SPEED: float = 6.0
const JUMP_VELOCITY: float = 7.5
const GRAVITY: float = 22.0
const ACCELERATION: float = 20.0
const DECELERATION: float = 28.0
const PLAYER_HEIGHT: float = 1.8
const PLAYER_RADIUS: float = 0.4
const LANE: float = 0.9
const TAKEOFF_MARGIN: float = 0.35
const JUMP_LOOKAHEAD: float = 1.1

var _failures: int = 0
var _checks: int = 0
var _respawns: int = 0
var _player_physics: Dictionary = {}


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	_read_player_physics()
	_test_jump_tables()
	_test_maze_rules()

	var level := (load(LEVEL_5_PATH) as PackedScene).instantiate() as Node3D
	add_child(level)
	for i: int in 40:
		await get_tree().physics_frame
	var player := level.get_node("Player") as Player
	GameManager.respawn_started.connect(func() -> void: _respawns += 1)

	_test_measured_jumps(level)
	_test_hazard_sections(level)
	_test_launch_windows(level)
	await _test_hazard_reach_and_windows(level)
	await _test_lever_required(level, player)
	await _test_parkour_a_hits(level, player)
	await _test_maze_2_long_route(level, player)
	await _test_spike_hits(level, player)
	await _test_parkour_b_hits(level, player)
	await _test_summit(level, player)

	_release_all()
	level.queue_free()
	await get_tree().create_timer(0.3).timeout
	await _test_level_4_goal()
	await _test_level_chain()

	await get_tree().create_timer(0.3).timeout
	print("RESULTADO NIVEL 5 FASE 8: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# Criterio 1 — saltos ≤ 61,1 % del alcance y subidas ≤ 0,6 m sin trampolín
# ---------------------------------------------------------------------------

func _read_player_physics() -> void:
	var probe := (load("res://prefabs/player/player.tscn") as PackedScene).instantiate() as Player
	_player_physics = {
		"jump": probe.jump_velocity,
		"gravity": probe.gravity,
		"run": probe.run_speed,
		"walk": probe.walk_speed,
	}
	probe.free()
	_check_float("Física: salto 7,5 m/s", _player_physics.jump, JUMP_VELOCITY)
	_check_float("Física: gravedad 22", _player_physics.gravity, GRAVITY)
	_check_float("Física: correr 6 m/s", _player_physics.run, RUN_SPEED)
	_check_float("Física: andar 4 m/s", _player_physics.walk, 4.0)


func _flat_reach() -> float:
	return float(_player_physics.run) * 2.0 * float(_player_physics.jump) / float(_player_physics.gravity)


func _test_jump_tables() -> void:
	var reach: float = _flat_reach()
	_check_float("C1: alcance corriendo en llano 4,09 m", reach, 4.0909, 0.001)
	var tables: Dictionary = {
		"Parkour A": Level5Data.parkour_a_jumps(),
		"Parkour B": Level5Data.parkour_b_jumps(),
	}
	var normal: int = 0
	var pads: int = 0
	var worst: float = 0.0
	var worst_names: Array[String] = []
	for table_name: String in tables:
		for jump: Dictionary in tables[table_name]:
			var gap: float = float(jump.gap)
			var rise: float = float(jump.rise)
			if jump.has("launch_velocity"):
				pads += 1
				var v: float = float(jump.launch_velocity)
				var apex: float = v * v / (2.0 * float(_player_physics.gravity))
				var t: float = _air_time_to(rise, v)
				_check("C1 %s %s: vértice %.2f m > %.1f m; a +%.1f m llega a %.2f m corriendo y %.2f m andando" % [
					table_name, String(jump.name), apex, rise, rise, float(_player_physics.run) * t,
					float(_player_physics.walk) * t],
					apex > rise and float(_player_physics.walk) * t > gap + PLAYER_RADIUS)
				continue
			normal += 1
			var ratio: float = gap / reach
			var t_rise: float = _air_time_to(rise, float(_player_physics.jump))
			if ratio > worst + 0.0001:
				worst = ratio
				worst_names.clear()
			if absf(ratio - worst) <= 0.0001:
				worst_names.append(String(jump.name).get_slice(" ", 0))
			_check("C1 %s %s: %.1f m = %.1f %% del alcance, subida %.1f m" % [
				table_name, String(jump.name), gap, ratio * 100.0, rise],
				ratio <= MAX_GAP_RATIO and rise <= MAX_RISE and gap < float(_player_physics.run) * t_rise)
	_check_int("C1: saltos sin trampolín revisados (A1-A5, A7, B1-B10, B12)", normal, 17)
	_check_int("C1: saltos con trampolín aparte (A6, B11)", pads, 2)
	_check("C1: el peor salto es el 61,1 %% del alcance, en A1 y B9 (%s)" % ", ".join(worst_names),
		absf(worst - 2.5 / _flat_reach()) < 0.0001 and ", ".join(worst_names) == "A1, B9", "%.4f" % worst)


## Los muros bajos (0,8 m) son atajos: ningún recorrido andando los pisa.
func _test_maze_rules() -> void:
	var mazes: Dictionary = {
		"Laberinto 1": [Level5Data.MAZE_1_MAP, 93, 45],
		"Laberinto 2": [Level5Data.MAZE_2_MAP, 33, 33],
	}
	_check("C1: los muros bajos (%.1f m) superan los 0,6 m: no pueden ser obligatorios" % Level5Data.LOW_WALL_HEIGHT,
		Level5Data.LOW_WALL_HEIGHT > MAX_RISE)
	for maze_name: String in mazes:
		var rows: PackedStringArray = Level2Data.parse_map(String(mazes[maze_name][0]))
		var walking: Array[Vector2i] = Level5Data.route(rows, false)
		var jumping: Array[Vector2i] = Level5Data.route(rows, true)
		_check("C1 %s: se resuelve sin saltar muros bajos" % maze_name, not walking.is_empty())
		_check("C1 %s: el recorrido andando no pisa ningún muro bajo" % maze_name,
			not walking.any(func(c: Vector2i) -> bool: return rows[c.y][c.x] == Level5Data.LOW_WALL_SYMBOL))
		_check_int("C1 %s: recorrido andando (pasos)" % maze_name, walking.size() - 1, int(mazes[maze_name][1]))
		_check_int("C1 %s: recorrido saltando muros (pasos)" % maze_name, jumping.size() - 1, int(mazes[maze_name][2]))


## Mide los huecos y desniveles entre las piezas ya construidas, en el orden
## del recorrido. Las móviles cuentan en sus dos paradas.
func _test_measured_jumps(level: Node3D) -> void:
	var reach: float = _flat_reach()
	var a := level.get_node("ParkourA") as Node3D
	var b := level.get_node("ParkourB") as Node3D
	var routes: Array = [
		[a, [["PlataformaCP1"], ["P1"], ["P2"], ["C1"], ["C2"], ["P3", "T1"], ["Bastion"], ["Pasarela"]]],
		[b, [["PlataformaCP4"], ["M8", 0.0], ["M8", 1.0], ["J1"], ["J2"], ["Rellano"], ["E3", 0.0], ["E3", 1.0],
			["Isla"], ["C3"], ["C4"], ["C5"], ["J3", "T2"], ["Puerta"], ["CUMBRE"]]],
	]
	var worst: float = 0.0
	var measured: int = 0
	for entry: Array in routes:
		var section: Node3D = entry[0]
		var pieces: Array = entry[1]
		for i: int in range(pieces.size() - 1):
			var from: Array = pieces[i]
			var to: Array = pieces[i + 1]
			if String(from[0]) == String(to[0]):
				continue  # viaje sobre la móvil, no es un salto
			var from_box: AABB = _piece_box(section, from)
			var to_box: AABB = _piece_box(section, to)
			var gap: float = to_box.position.x - from_box.end.x
			var rise: float = to_box.end.y - from_box.end.y
			var with_pad: bool = from.size() > 1 and from[1] is String
			measured += 1
			if with_pad:
				_check("C1 medido %s → %s: hueco %.1f m y subida %.1f m con trampolín" % [
					from[0], to[0], gap, rise], gap <= 1.0 + 0.001 and rise <= 3.0 + 0.001)
				continue
			worst = maxf(worst, gap / reach)
			_check("C1 medido %s → %s: hueco %.2f m (%.1f %%), subida %.2f m" % [
				from[0], to[0], gap, gap / reach * 100.0, rise],
				gap / reach <= MAX_GAP_RATIO and rise <= MAX_RISE + 0.001 and gap >= -0.001)
	_check_int("C1: saltos medidos entre piezas construidas", measured, 19)
	_check("C1: el hueco más largo construido es de 2,5 m (61,1 %)", absf(worst - 2.5 / _flat_reach()) < 0.0001,
		"%.4f" % worst)


## Caja (en el mundo) de una pieza del recorrido. Para las móviles, ["M8", 0]
## es la parada inicial y ["M8", 1] la final.
func _piece_box(section: Node3D, piece: Array) -> AABB:
	var node := section.get_node("Generated/%s" % String(piece[0])) as Node3D
	var size: Vector3 = node.get("size") as Vector3
	var center: Vector3 = node.global_position
	if node is MovingPlatform:
		var base: Vector3 = (node.get_parent() as Node3D).to_global(node.get("_base_position") as Vector3)
		center = base + (node as MovingPlatform).travel * float(piece[1])
	return AABB(center - size * 0.5, size)


func _air_time_to(rise: float, v: float) -> float:
	var g: float = float(_player_physics.gravity)
	var disc: float = v * v - 2.0 * g * rise
	if disc < 0.0:
		return 0.0
	return (v + sqrt(disc)) / g


# ---------------------------------------------------------------------------
# Criterio 2 — ventanas seguras y alcance de los peligros
# ---------------------------------------------------------------------------

## Cada peligro tiene un checkpoint antes, en su tramo, sin otro en medio.
func _test_hazard_sections(level: Node3D) -> void:
	var expected: Dictionary = _expected_checkpoints(level)
	for hazard: Hazard in expected:
		var cp := expected[hazard] as Node3D
		var section: Node = _section_of(hazard)
		var before: bool = cp.global_position.x < hazard.global_position.x
		var between: bool = false
		for other: Node in level.find_children("CP*", "", true, false):
			if other is Checkpoint and other != cp:
				var x: float = (other as Node3D).global_position.x
				if x > cp.global_position.x and x < hazard.global_position.x:
					between = true
		_check("C3: %s está en el tramo de %s (antes y sin otro checkpoint en medio)" % [_hazard_name(hazard), cp.name],
			before and not between and section != null and section.is_ancestor_of(cp))


func _expected_checkpoints(level: Node3D) -> Dictionary:
	var pa := level.get_node("ParkourA/Generated") as Node3D
	var pb := level.get_node("ParkourB/Generated") as Node3D
	var maze_2 := level.get_node("Maze2") as Level5Maze
	var cp3 := maze_2.get_checkpoints()[0] as Node3D
	var expected: Dictionary = {
		pa.get_node("Barredora"): pa.get_node("CP1"),
		pa.get_node("Pendulo"): pa.get_node("CP1"),
		pb.get_node("Barredora"): pb.get_node("CP4"),
		pb.get_node("Pendulo1"): pb.get_node("CP6"),
		pb.get_node("Pendulo2"): pb.get_node("CP6"),
	}
	for trap: SpikeTrap in maze_2.get_spike_traps():
		expected[trap] = cp3
	_check_int("C2: siete peligros en el nivel", expected.size(), 7)
	return expected


## Ventanas para empezar el cruce desde el punto de espera, con el mismo
## modelo que usa el bot (carril Z = 0,9 y márgenes de 0,2-0,25 m).
func _test_launch_windows(level: Node3D) -> void:
	var a := level.get_node("ParkourA") as Node3D
	var b := level.get_node("ParkourB") as Node3D
	var sweeper_a := a.get_node("Generated/Barredora") as Sweeper
	var sweeper_b := b.get_node("Generated/Barredora") as Sweeper
	var pendulum_a: Array[Pendulum] = [a.get_node("Generated/Pendulo") as Pendulum]
	var p1: Array[Pendulum] = [b.get_node("Generated/Pendulo1") as Pendulum]
	var p2: Array[Pendulum] = [b.get_node("Generated/Pendulo2") as Pendulum]
	var both: Array[Pendulum] = [p1[0], p2[0]]
	var cases: Array = [
		["Barredora A desde P1", sweeper_a.get_cycle_duration(), func(s: float) -> bool:
			return _sweeper_safe(sweeper_a, a, 7.0, [9.5 - TAKEOFF_MARGIN, 17.5 - TAKEOFF_MARGIN], s)],
		["Barredora B desde J1", sweeper_b.get_cycle_duration(), func(s: float) -> bool:
			return _sweeper_safe(sweeper_b, b, 16.5, [19.0 - TAKEOFF_MARGIN, 27.0 - TAKEOFF_MARGIN], s)],
		["Péndulo A desde el Bastión", pendulum_a[0].get_cycle_duration(), func(s: float) -> bool:
			return _pendulums_safe(pendulum_a, a, 38.0, s)],
		["Pendulo1 desde CP6", p1[0].get_cycle_duration(), func(s: float) -> bool:
			return _pendulums_safe(p1, b, 69.5, s)],
		["Pendulo2 desde entre los dos", p2[0].get_cycle_duration(), func(s: float) -> bool:
			return _pendulums_safe(p2, b, 73.5, s)],
		["Los dos péndulos de una carrera", p1[0].get_cycle_duration(), func(s: float) -> bool:
			return _pendulums_safe(both, b, 69.5, s)],
	]
	for trap: SpikeTrap in (level.get_node("Maze2") as Level5Maze).get_spike_traps():
		cases.append(["Pinchos %s desde la casilla anterior" % trap.name, trap.get_cycle_duration(),
			func(s: float) -> bool: return _spike_safe(trap, s)])
	for case: Array in cases:
		var window: Dictionary = _launch_window(float(case[1]), case[2] as Callable)
		_check("C2 %s: se puede salir %.2f s de cada ciclo de %.1f s (%.0f %%; la más larga seguida %.2f s)" % [
			String(case[0]), float(window.total), float(case[1]), 100.0 * float(window.total) / float(case[1]),
			float(window.longest)],
			float(window.total) >= MIN_LAUNCH_WINDOW and float(window.total) < 0.9 * float(case[1]))


## Muestra un ciclo en 480 instantes: segundos seguros en total y la racha
## seguida más larga (el ciclo es circular).
func _launch_window(cycle: float, safe_at: Callable) -> Dictionary:
	var samples: int = 480
	var safe: Array[bool] = []
	var total: int = 0
	for i: int in samples:
		var ok: bool = safe_at.call(cycle * i / samples)
		safe.append(ok)
		total += 1 if ok else 0
	var longest: int = 0
	if total == samples:
		longest = samples
	else:
		var run: int = 0
		for i: int in samples * 2:
			if safe[i % samples]:
				run += 1
				longest = maxi(longest, mini(run, samples))
			else:
				run = 0
	return {"total": cycle * total / samples, "longest": cycle * longest / samples}


## Muestrea 12 s de física a la vez:
## - Ventana física: una cápsula de jugador quieta en el paso de cada peligro
##   (centro del pasillo, y el carril del bot) cuenta cuánto dura cada pasada
##   y el hueco seguro entre pasadas.
## - Alcance: ninguna forma de golpe toca un checkpoint, una zona de
##   aterrizaje o espera, ni las casillas vecinas de los pinchos.
func _test_hazard_reach_and_windows(level: Node3D) -> void:
	var a := level.get_node("ParkourA") as Node3D
	var b := level.get_node("ParkourB") as Node3D
	var maze_2 := level.get_node("Maze2") as Level5Maze
	var probes: Array = []
	for sweeper: Sweeper in [a.get_node("Generated/Barredora"), b.get_node("Generated/Barredora")]:
		probes.append(["%s: carril a r = 2 m" % _hazard_name(sweeper), sweeper,
			sweeper.global_position + Vector3(-1.8, 0.9, LANE)])
		probes.append(["%s: carril a r = 2 m, al otro lado" % _hazard_name(sweeper), sweeper,
			sweeper.global_position + Vector3(1.8, 0.9, LANE)])
	for pendulum: Pendulum in [a.get_node("Generated/Pendulo"), b.get_node("Generated/Pendulo1"),
			b.get_node("Generated/Pendulo2")]:
		probes.append(["%s: centro del paso" % _hazard_name(pendulum), pendulum,
			pendulum.global_position + Vector3(0, 0.9, 0)])
		probes.append(["%s: carril Z = 0,9" % _hazard_name(pendulum), pendulum,
			pendulum.global_position + Vector3(0, 0.9, LANE)])
	for trap: SpikeTrap in maze_2.get_spike_traps():
		probes.append(["%s: centro de la casilla" % _hazard_name(trap), trap, trap.global_position + Vector3(0, 0.9, 0)])

	var zones: Array = _safe_zones(level)
	var capsule := CapsuleShape3D.new()
	capsule.radius = PLAYER_RADIUS
	capsule.height = PLAYER_HEIGHT
	var space := get_world_3d().direct_space_state
	var runs: Array = []
	for probe: Array in probes:
		runs.append({"runs": [], "current": -1, "length": 0})
	var reached: Dictionary = {}
	for frame: int in int(12.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		for i: int in probes.size():
			var hazard := probes[i][1] as Hazard
			var danger: bool = false
			if hazard.is_dangerous():
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = capsule
				query.collide_with_areas = true
				query.collide_with_bodies = false
				query.collision_mask = 4
				query.transform = Transform3D(Basis.IDENTITY, probes[i][2] as Vector3)
				for hit: Dictionary in space.intersect_shape(query, 16):
					if hit.collider == hazard:
						danger = true
			var state: Dictionary = runs[i]
			var value: int = 1 if danger else 0
			if value == int(state.current):
				state.length = int(state.length) + 1
			else:
				if int(state.current) != -1:
					(state.runs as Array).append([int(state.current), int(state.length)])
				state.current = value
				state.length = 1
		for zone: Array in zones:
			var query := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = (zone[1] as AABB).size
			query.shape = box
			query.collide_with_areas = true
			query.collide_with_bodies = false
			query.collision_mask = 4
			query.transform = Transform3D(Basis.IDENTITY, (zone[1] as AABB).get_center())
			for hit: Dictionary in space.intersect_shape(query, 32):
				if hit.collider is Hazard:
					reached["%s ← %s" % [String(zone[0]), _hazard_name(hit.collider as Hazard)]] = true

	for i: int in probes.size():
		var hazard := probes[i][1] as Hazard
		var stats: Dictionary = _run_stats(runs[i].runs as Array)
		var label: String = String(probes[i][0])
		if hazard is SpikeTrap:
			var trap := hazard as SpikeTrap
			_check("C2 %s: arriba %.2f s y sin pinchos %.2f s por ciclo de %.1f s (ventana ≥ 0,9 s)" % [
				label, float(stats.max_danger), float(stats.min_safe), trap.get_cycle_duration()],
				absf(float(stats.max_danger) - trap.up_time) < 0.05 and float(stats.min_safe) >= MIN_SAFE_WINDOW)
		elif label.ends_with("carril Z = 0,9"):
			# Fuera del centro las dos pasadas no son simétricas: al menos una
			# de las dos ventanas de cada periodo pasa de 0,9 s.
			_check("C2 %s: pasadas de %.2f s, ventanas de %.2f a %.2f s (la mayor ≥ 0,9 s)" % [
				label, float(stats.max_danger), float(stats.min_safe), float(stats.max_safe)],
				int(stats.passes) >= 4 and float(stats.max_safe) >= MIN_SAFE_WINDOW)
		else:
			_check("C2 %s: %d pasadas de ≤ %.2f s, ventana segura mínima %.2f s (≥ 0,9)" % [
				label, int(stats.passes), float(stats.max_danger), float(stats.min_safe)],
				int(stats.passes) >= 2 and float(stats.min_safe) >= MIN_SAFE_WINDOW)

	_check("C2: %d zonas revisadas (7 checkpoints, aterrizajes, esperas y vecinas de los pinchos)" % zones.size(),
		zones.size() >= 30)
	_check("C2: ninguna forma de golpe alcanza un checkpoint ni una zona de aterrizaje o espera",
		reached.is_empty(), ", ".join(PackedStringArray(reached.keys())))


func _run_stats(all_runs: Array) -> Dictionary:
	# La primera y la última racha están cortadas: no cuentan.
	var max_danger: float = 0.0
	var min_safe: float = INF
	var max_safe: float = 0.0
	var passes: int = 0
	for i: int in range(1, all_runs.size()):
		var seconds: float = float(all_runs[i][1]) / Engine.physics_ticks_per_second
		if int(all_runs[i][0]) == 1:
			passes += 1
			max_danger = maxf(max_danger, seconds)
		else:
			min_safe = minf(min_safe, seconds)
			max_safe = maxf(max_safe, seconds)
	return {"max_danger": max_danger, "min_safe": min_safe, "max_safe": max_safe, "passes": passes}


## Zonas (cajas del cuerpo del jugador, 1,8 m de alto) donde se aterriza,
## se espera o se reaparece:
## - Los 7 puntos de reaparición (spawn y CP1-CP6), con el radio del trigger
##   más el del jugador.
## - Todas las piezas de los parkours salvo la plataforma de cada barredora
##   (la barredora es el obstáculo de esa plataforma); del Bastión y la
##   Puerta, la franja de aterrizaje del trampolín hasta el peor aterrizaje
##   corriendo (5,20 m tras el borde lejano del trampolín).
## - El recorrido completo de las dos móviles.
## - En el Laberinto 2, el centro (±0,5 m) de las casillas vecinas de cada
##   pincho, donde se espera para cruzar.
func _safe_zones(level: Node3D) -> Array:
	var zones: Array = []
	var points: Array[Node3D] = [level.get_node("Maze1/Maze/Generated/SpawnPoint") as Node3D]
	for node: Node in level.find_children("CP*", "", true, false):
		if node is Checkpoint:
			points.append(node as Node3D)
	for point: Node3D in points:
		var reach: float = 1.1 + PLAYER_RADIUS
		zones.append(["Punto %s" % point.name, AABB(point.global_position + Vector3(-reach, 0.05, -reach),
			Vector3(reach * 2.0, PLAYER_HEIGHT, reach * 2.0))])

	var run_landing: float = float(_player_physics.run) * _air_time_to(3.0, Level5Data.JUMP_PAD_VELOCITY)
	var sections: Dictionary = {
		"ParkourA": [Level5Data.parkour_a_platforms(), Level5Data.parkour_a_crumbling(), ["P2"],
			{"Bastion": ["T1", Level5Data.parkour_a_jump_pads()]}],
		"ParkourB": [Level5Data.parkour_b_platforms(), Level5Data.parkour_b_crumbling(), ["J2"],
			{"Puerta": ["T2", Level5Data.parkour_b_jump_pads()]}],
	}
	for section_name: String in sections:
		var section := level.get_node(section_name) as Node3D
		var data: Array = sections[section_name]
		var pieces: Array[Dictionary] = []
		pieces.append_array(data[0] as Array)
		pieces.append_array(data[1] as Array)
		var skip: Array = data[2]
		var landings: Dictionary = data[3]
		for piece: Dictionary in pieces:
			var piece_name: String = String(piece.name)
			if skip.has(piece_name):
				continue
			var center: Vector3 = section.to_global(piece.position as Vector3)
			var size: Vector3 = piece.size as Vector3
			var top: float = center.y + size.y * 0.5
			var min_x: float = center.x - size.x * 0.5
			var max_x: float = center.x + size.x * 0.5
			if landings.has(piece_name):
				var pad: Dictionary = (landings[piece_name][1] as Array)[0]
				var pad_far: float = section.to_global(pad.position as Vector3).x + float((pad.size as Vector3).x) * 0.5
				max_x = pad_far + run_landing + PLAYER_RADIUS
				piece_name = "%s (aterrizaje de %s hasta X = %.2f)" % [piece_name, String(landings[piece_name][0]), max_x]
			zones.append([piece_name, AABB(Vector3(min_x, top + 0.05, center.z - size.z * 0.5),
				Vector3(max_x - min_x, PLAYER_HEIGHT, size.z))])
	for moving: Dictionary in Level5Data.parkour_b_moving_platforms():
		var section_b := level.get_node("ParkourB") as Node3D
		var start: Vector3 = section_b.to_global(moving.position as Vector3)
		var size: Vector3 = moving.size as Vector3
		var travel: Vector3 = moving.travel as Vector3
		var box := AABB(start - size * 0.5, size).merge(AABB(start + travel - size * 0.5, size))
		zones.append(["%s (todo su recorrido)" % String(moving.name),
			AABB(Vector3(box.position.x, box.position.y + size.y + 0.05, box.position.z),
				Vector3(box.size.x, box.size.y - size.y + PLAYER_HEIGHT, box.size.z))])

	var maze_2 := level.get_node("Maze2") as Level5Maze
	var rows: PackedStringArray = maze_2.get_rows()
	for trap: SpikeTrap in maze_2.get_spike_traps():
		var cell: Vector2i = trap.get_meta("cell") as Vector2i
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var neighbor: Vector2i = cell + offset
			if not Level5Data.is_walkable(rows, neighbor, true, true):
				continue
			var center: Vector3 = maze_2.to_global(maze_2.cell_to_local(neighbor))
			var half: float = 0.5 + PLAYER_RADIUS
			zones.append(["Casilla %s junto a %s" % [neighbor, trap.name],
				AABB(Vector3(center.x - half, maze_2.global_position.y + 0.05, center.z - half),
					Vector3(half * 2.0, PLAYER_HEIGHT, half * 2.0))])
	return zones


# ---------------------------------------------------------------------------
# Criterio 4 — la palanca es obligatoria aun saltando muros bajos
# ---------------------------------------------------------------------------

func _test_lever_required(level: Node3D, player: Player) -> void:
	var maze := level.get_node("Maze1") as Level5Maze
	var rows: PackedStringArray = maze.get_rows()
	var start: Vector2i = Level2Data.find_cell(rows, "S")
	var goal: Vector2i = Level2Data.find_cell(rows, "E")
	var gate_cell: Vector2i = Level2Data.find_cell(rows, Level5Data.GATE_SYMBOL)
	var lever_cell: Vector2i = Level2Data.find_cell(rows, Level5Data.LEVER_SYMBOL)
	_check("C4: sin la palanca la E es inalcanzable andando",
		Level5Data.find_path(rows, start, goal, false, false).is_empty())
	_check("C4: sin la palanca la E es inalcanzable aun saltando muros bajos",
		Level5Data.find_path(rows, start, goal, false, true).is_empty())
	var expert: Array[Vector2i] = Level5Data.route(rows, true)
	_check("C4: el recorrido saltando muros pasa por la palanca antes que por el rastrillo",
		expert.has(lever_cell) and expert.has(gate_cell) and expert.find(lever_cell) < expert.find(gate_cell))
	_check("C4: los muros del laberinto (%.1f m) superan el vértice del salto (%.2f m)" % [
		Level5Data.WALL_HEIGHT, JUMP_VELOCITY * JUMP_VELOCITY / (2.0 * GRAVITY)],
		Level5Data.WALL_HEIGHT > JUMP_VELOCITY * JUMP_VELOCITY / (2.0 * GRAVITY) + 0.5)

	# Con el rastrillo cerrado, el jugador no lo cruza ni empujando y saltando.
	var gate: Gate = maze.get_gates()[0]
	var near: Vector2i = Vector2i(-1, -1)
	for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var cell: Vector2i = gate_cell + offset
		if Level5Data.is_walkable(rows, cell, false, true) \
				and not Level5Data.find_path(rows, start, cell, false, true).is_empty():
			near = cell
	_check("C4: hay una casilla junto al rastrillo alcanzable sin la palanca %s" % near, near.x >= 0)
	if near.x >= 0:
		var near_world: Vector3 = maze.to_global(maze.cell_to_local(near))
		var gate_world: Vector3 = maze.to_global(maze.cell_to_local(gate_cell))
		var dir: Vector3 = (gate_world - near_world).normalized()
		await _place(player, near_world + Vector3(0, 0.1, 0))
		_press_world(player, dir)
		Input.action_press("run")
		var furthest: float = -INF
		for frame: int in int(2.5 * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			if frame % 30 == 0:
				Input.action_press("jump")
			else:
				Input.action_release("jump")
			furthest = maxf(furthest, (player.global_position - gate_world).dot(dir))
		_release_all()
		_check("C4: empujando y saltando contra el rastrillo cerrado no lo cruza (se queda a %.2f m)" % -furthest,
			furthest < -0.2 and not gate.is_passable() and not maze.is_unlocked())

	# Recorrido experto real: salta los muros bajos, pero tiene que pasar por
	# la palanca para salir.
	await _place(player, maze.to_global(maze.cell_to_local(start)) + Vector3(0, 0.1, 0))
	var lever_time: Array[float] = [-1.0]
	var crossed: Array[int] = [0]
	var no_traps: Array[SpikeTrap] = []
	var top_y: Array[float] = [-INF]
	var start_frame: int = Engine.get_physics_frames()
	var ok: bool = await _walk_maze(player, maze, expert, true, no_traps, lever_time, start_frame, "Laberinto 1 saltando",
		crossed, top_y)
	_check("C4: saltando muros bajos (cima %.2f m) llega a la E en %d pasos" % [
		top_y[0] - maze.global_position.y, expert.size() - 1],
		ok and absf(top_y[0] - maze.global_position.y - Level5Data.LOW_WALL_HEIGHT) < 0.05
		and _flat_distance(player.global_position, (maze.get_node("Exit") as Node3D).global_position) < 0.8)
	_check("C4: la palanca abre el rastrillo por el camino (a los %.1f s)" % lever_time[0],
		lever_time[0] > 0.0 and gate.is_passable())
	_print_time("Laberinto 1 saltando muros", start_frame)


# ---------------------------------------------------------------------------
# Criterio 3 — golpes: checkpoint del tramo, frágiles e invulnerabilidad
# ---------------------------------------------------------------------------

func _test_parkour_a_hits(level: Node3D, player: Player) -> void:
	var a := level.get_node("ParkourA") as Node3D
	var pa := a.get_node("Generated") as Node3D
	var cp1 := pa.get_node("CP1") as Node3D
	var cp2 := pa.get_node("CP2") as Node3D
	var sweeper := pa.get_node("Barredora") as Sweeper
	var pendulum := pa.get_node("Pendulo") as Pendulum
	await _activate(player, cp1)

	# Criterio 1 con un Player real: A1 (2,5 m) desde CP1.
	await _walk_to(player, 2, a.global_position.z + LANE)
	var a1: Dictionary = await _run_jumps(player, [a.global_position.x + 4.0 - TAKEOFF_MARGIN],
		func(_p: Vector3) -> bool: return _on_piece(player, pa.get_node("P1") as Node3D), 3.0)
	_check("C1 real: A1 (2,5 m) de CP1 a P1 corriendo (aterriza en X local %.2f)" % (
		float(a1.landing_x) - a.global_position.x), bool(a1.ok), str(a1))

	var crumbles: Array = [pa.get_node("C1"), pa.get_node("C2")]
	await _hazard_hit(player, sweeper, sweeper.global_position + Vector3(-1.8, 0.1, LANE), cp1, [])
	await _hazard_hit(player, pendulum, pendulum.global_position + Vector3(0, 0.1, 0), cp1, crumbles)
	await _activate(player, cp2)


func _test_spike_hits(level: Node3D, player: Player) -> void:
	var maze := level.get_node("Maze2") as Level5Maze
	var cp3 := maze.get_checkpoints()[0] as Node3D
	var traps: Array[SpikeTrap] = maze.get_spike_traps()
	for trap: SpikeTrap in traps:
		await _hazard_hit(player, trap, trap.global_position + Vector3(0, 0.1, 0), cp3, [])
	await _test_invulnerability(player, traps[traps.size() - 1], cp3)


## Tras un respawn, el jugador puesto sobre unos pinchos en alto no recibe
## golpe mientras dura la invulnerabilidad; después, un único golpe.
func _test_invulnerability(player: Player, trap: SpikeTrap, checkpoint: Node3D) -> void:
	await _wait_vulnerable()
	await _place(player, checkpoint.global_position + Vector3(0, 0.1, 0))
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	GameManager.respawn_finished.connect(on_finished)
	GameManager.request_respawn()
	for frame: int in int(3.0 * Engine.physics_ticks_per_second):
		if finished[0]:
			break
		await get_tree().physics_frame
	GameManager.respawn_finished.disconnect(on_finished)
	_check("Invulnerabilidad: empieza tras el respawn", finished[0] and GameManager.is_invulnerable())

	# Adelanta el reloj del pincho al principio de su fase en alto.
	var now: float = trap.get_time()
	var up_start: float = trap.down_time + trap.warning_time
	var shift: float = fposmod(up_start - fposmod(now, trap.get_cycle_duration()), trap.get_cycle_duration())
	trap.set_time(now + shift + 0.02)
	var before: int = trap.get_hit_count()
	var respawns_before: int = _respawns
	await _place(player, trap.global_position + Vector3(0, 0.1, 0))
	var protected_frames: int = 0
	while GameManager.is_invulnerable():
		if trap.is_dangerous() and trap.overlaps_body(player):
			protected_frames += 1
		await get_tree().physics_frame
	_check("Invulnerabilidad: sobre los pinchos en alto %d pasos sin golpe" % protected_frames,
		protected_frames > 0 and trap.get_hit_count() == before and _respawns == respawns_before)

	finished[0] = false
	var on_started := func() -> void: _release_all()
	GameManager.respawn_started.connect(on_started)
	GameManager.respawn_finished.connect(on_finished)
	for frame: int in int(5.0 * Engine.physics_ticks_per_second):
		if finished[0]:
			break
		await get_tree().physics_frame
	GameManager.respawn_started.disconnect(on_started)
	GameManager.respawn_finished.disconnect(on_finished)
	await _wait_seconds(0.3)
	_check("Invulnerabilidad: al acabar, los pinchos golpean una sola vez y vuelve a %s" % checkpoint.name,
		finished[0] and trap.get_hit_count() - before == 1 and _respawns - respawns_before == 1
		and player.global_position.distance_to(checkpoint.global_position) < 0.3, str(player.global_position))


func _test_parkour_b_hits(level: Node3D, player: Player) -> void:
	var b := level.get_node("ParkourB") as Node3D
	var pb := b.get_node("Generated") as Node3D
	var cp4 := pb.get_node("CP4") as Node3D
	var cp5 := pb.get_node("CP5") as Node3D
	var cp6 := pb.get_node("CP6") as Node3D
	await _activate(player, cp4)
	var sweeper := pb.get_node("Barredora") as Sweeper
	await _hazard_hit(player, sweeper, sweeper.global_position + Vector3(-1.8, 0.1, LANE), cp4, [])

	# Criterio 1 con un Player real: C3, C4, C5 (B9, 2,5 m desde frágil) y el
	# trampolín T2 hasta la Puerta, donde se activa CP6.
	await _activate(player, cp5)
	await _walk_to(player, 2, b.global_position.z + LANE)
	var x: float = b.global_position.x
	var jump: Dictionary = await _run_jumps(player, [x + 43.0 - TAKEOFF_MARGIN, x + 48.0 - TAKEOFF_MARGIN,
		x + 53.0 - TAKEOFF_MARGIN, x + 58.5 - TAKEOFF_MARGIN],
		func(p: Vector3) -> bool: return p.y > b.global_position.y + 5.9, 8.0, true)
	_check("C1 real: C3, C4, B9 (2,5 m desde frágil) a C5 y T2 lo suben a la Puerta", bool(jump.ok), str(jump))
	await _settle()
	_check("C3: CP6 activado al aterrizar en la Puerta",
		GameManager.checkpoint_transform.origin.distance_to(cp6.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))

	var crumbles: Array = [pb.get_node("C3"), pb.get_node("C4"), pb.get_node("C5")]
	for pendulum_name: String in ["Pendulo1", "Pendulo2"]:
		var pendulum := pb.get_node(pendulum_name) as Pendulum
		await _hazard_hit(player, pendulum, pendulum.global_position + Vector3(0, 0.1, 0), cp6, crumbles)


## Activa un checkpoint poniendo al jugador encima.
func _activate(player: Player, checkpoint: Node3D) -> void:
	await _wait_vulnerable()
	await _place(player, checkpoint.global_position + Vector3(0, 0.1, 0))
	_check("C3: %s activado" % checkpoint.name,
		GameManager.checkpoint_transform.origin.distance_to(checkpoint.global_position) < 0.6,
		str(GameManager.checkpoint_transform.origin))


## Pone al jugador quieto en el paso de "hazard" hasta que le golpea.
## Comprueba: un solo golpe (aunque siga dentro durante el fundido), ningún
## otro peligro, un respawn, el checkpoint del tramo y, si se dan frágiles
## (se hacen temblar justo antes), que estaban rotas al empezar el respawn y
## enteras al acabar.
func _hazard_hit(player: Player, hazard: Hazard, at: Vector3, checkpoint: Node3D, crumbles: Array) -> void:
	await _wait_vulnerable()
	var hazards: Array[Node] = get_tree().get_nodes_in_group(Hazard.GROUP_NAME)
	var before: Dictionary = {}
	for other: Node in hazards:
		before[other] = (other as Hazard).get_hit_count()
	var respawns_before: int = _respawns
	var state: Dictionary = {"finished": false, "broken": 0}
	var on_started := func() -> void:
		_release_all()
		var broken: int = 0
		for crumble: CrumblingPlatform in crumbles:
			if crumble.get_state() != CrumblingPlatform.State.IDLE:
				broken += 1
		state["broken"] = broken
	var on_finished := func() -> void: state["finished"] = true
	GameManager.respawn_started.connect(on_started)
	GameManager.respawn_finished.connect(on_finished)
	for crumble: CrumblingPlatform in crumbles:
		crumble.reset()
		crumble.trigger()
	await _place(player, at)
	for frame: int in int(8.0 * Engine.physics_ticks_per_second):
		if bool(state.finished):
			break
		await get_tree().physics_frame
	GameManager.respawn_started.disconnect(on_started)
	GameManager.respawn_finished.disconnect(on_finished)
	await _wait_seconds(0.3)

	var label: String = _hazard_name(hazard)
	var others: int = 0
	for other: Node in hazards:
		if other != hazard:
			others += (other as Hazard).get_hit_count() - int(before[other])
	_check("C3 %s: golpea una sola vez y ningún otro peligro" % label,
		bool(state.finished) and hazard.get_hit_count() - int(before[hazard]) == 1 and others == 0,
		"golpes %d, otros %d" % [hazard.get_hit_count() - int(before[hazard]), others])
	_check_int("C3 %s: un único respawn" % label, _respawns - respawns_before, 1)
	_check("C3 %s: reaparece en %s" % [label, checkpoint.name],
		player.global_position.distance_to(checkpoint.global_position) < 0.3, str(player.global_position))
	if not crumbles.is_empty():
		var whole: bool = crumbles.all(func(c: CrumblingPlatform) -> bool:
			return c.get_state() == CrumblingPlatform.State.IDLE and c.is_solid())
		_check("C3 %s: las frágiles (%d rotas al golpear) vuelven enteras" % [label, int(state.broken)],
			int(state.broken) == crumbles.size() and whole)


func _section_of(hazard: Hazard) -> Node:
	var section: Node = hazard.get_parent()
	while section != null and not (section is Level5Section or section is Level5Maze):
		section = section.get_parent()
	return section


func _hazard_name(hazard: Hazard) -> String:
	var section: Node = _section_of(hazard)
	return "%s/%s" % [section.name if section != null else "?", hazard.name]


# ---------------------------------------------------------------------------
# Criterio 5 — el Laberinto 2 solo por el camino largo (los dos pinchos)
# ---------------------------------------------------------------------------

func _test_maze_2_long_route(level: Node3D, player: Player) -> void:
	var maze := level.get_node("Maze2") as Level5Maze
	var rows: PackedStringArray = maze.get_rows()
	var traps: Array[SpikeTrap] = maze.get_spike_traps()
	var spike_cells: Array[Vector2i] = []
	for trap: SpikeTrap in traps:
		spike_cells.append(trap.get_meta("cell") as Vector2i)
	var hazards: Array[Node] = get_tree().get_nodes_in_group(Hazard.GROUP_NAME)
	var entry: Vector3 = maze.to_global(maze.cell_to_local(MAZE_2_ENTRY_CELL))
	var exit_marker := maze.get_node("Exit") as Node3D

	var walking: Array[Vector2i] = Level5Data.route(rows, false)
	_check("C5: saltando W3 no hay atajo (el recorrido más corto es el mismo)", Level5Data.route(rows, true) == walking)
	var blocked := PackedStringArray()
	for row: String in rows:
		blocked.append(row.replace(Level5Data.SPIKE_SYMBOL, "#"))
	_check("C5: sin pisar pinchos la E es inalcanzable, ni andando ni saltando W3",
		Level5Data.route(blocked, false).is_empty() and Level5Data.route(blocked, true).is_empty())

	# Camino largo con un Player real, cronometrando los pinchos rápidos.
	var label: String = "Laberinto 2 andando"
	var route: Array[Vector2i] = [MAZE_2_ENTRY_CELL]
	route.append_array(walking)
	var on_spikes: int = route.filter(func(c: Vector2i) -> bool: return spike_cells.has(c)).size()
	await _wait_vulnerable()
	await _place(player, entry + Vector3(0, 0.1, 0))
	_check("C3: CP3 activado en la entrada del Laberinto 2",
		GameManager.checkpoint_transform.origin.distance_to(maze.get_checkpoints()[0].global_position) < 0.6)
	var hits_before: int = _hits(hazards)
	var respawns_before: int = _respawns
	var crossed: Array[int] = [0]
	var lever_time: Array[float] = [-1.0]
	var top_y: Array[float] = [-INF]
	var start_frame: int = Engine.get_physics_frames()
	var ok: bool = await _walk_maze(player, maze, route, false, traps, lever_time, start_frame, label, crossed, top_y)
	var seconds: float = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second
	_check_int("C5 %s: el recorrido pisa los dos pinchos" % label, on_spikes, 2)
	_check("C5 %s: cruza los dos pinchos cronometrándolos y llega a la E en %d pasos y %.1f s" % [
		label, route.size() - 1, seconds],
		ok and crossed[0] == 2 and _flat_distance(player.global_position, exit_marker.global_position) < 0.8)
	_check("C5 %s: ningún golpe ni respawn" % label, _hits(hazards) == hits_before and _respawns == respawns_before,
		"golpes %d, respawns %d" % [_hits(hazards) - hits_before, _respawns - respawns_before])

	# Atajo cerrado: salta W3, baja a (7,9) y el muro de (8,9) le corta el paso.
	var shortcut: Array[Vector2i] = [Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7), Vector2i(6, 7), Vector2i(7, 7),
		Vector2i(7, 8), Vector2i(7, 9)]
	await _wait_vulnerable()
	await _place(player, maze.to_global(maze.cell_to_local(shortcut[0])) + Vector3(0, 0.1, 0))
	top_y[0] = -INF
	var no_traps: Array[SpikeTrap] = []
	ok = await _walk_maze(player, maze, shortcut, true, no_traps, lever_time, start_frame, "Laberinto 2 atajo", crossed,
		top_y)
	_check("C5: salta W3 (cima %.2f m) y llega a (7,9)" % (top_y[0] - maze.global_position.y),
		ok and absf(top_y[0] - maze.global_position.y - Level5Data.LOW_WALL_HEIGHT) < 0.05)
	var low_walls: Array[Vector2i] = [Vector2i(4, 7)]
	var passed: bool = await _move_straight(maze, player, Vector2i(11, 9), false, low_walls, top_y)
	var face_x: float = maze.to_global(maze.cell_to_local(SHORTCUT_WALL)).x - Level5Data.CELL_SIZE * 0.5
	_check("C5: el muro de (8,9) le corta el paso a la E (se queda a %.2f m de su cara)" % (face_x - player.global_position.x),
		not passed and player.global_position.x < face_x - PLAYER_RADIUS + 0.05)


# ---------------------------------------------------------------------------
# Criterio 6 — Cumbre → Nivel 1; Nivel 4 → Nivel 5; cadena de niveles
# ---------------------------------------------------------------------------

func _test_summit(level: Node3D, player: Player) -> void:
	var goal := level.get_node("ParkourB/Generated/Meta") as FinalGoal
	_check("C6: la meta de la Cumbre vuelve al Nivel 1 con «%s»" % FINAL_MESSAGE,
		goal.next_level == LEVEL_1_PATH and goal.final_message == FINAL_MESSAGE)
	var completed: Array[bool] = [false]
	goal.completed.connect(func() -> void: completed[0] = true)
	await _wait_vulnerable()
	_begin_scene_watch()
	await _place(player, goal.global_position + Vector3(0, 0.1, 0))
	_check("C6: el jugador completa el nivel al tocar la meta", completed[0])
	var label := GameManager.get("_message_label") as Label
	_check("C6: muestra «%s»" % FINAL_MESSAGE,
		label != null and label.text == FINAL_MESSAGE and label.modulate.a > 0.5, label.text if label != null else "")
	var loaded: Node = await _await_scene(LEVEL_1_PATH, 10.0)
	_check("C6: a los %.0f s vuelve al Nivel 1" % goal.return_delay, loaded != null)
	_check("C6: el GameManager registra el Nivel 1", GameManager.current_level_path == LEVEL_1_PATH,
		GameManager.current_level_path)
	_check("C6: el mensaje final sigue en pantalla al cargar el Nivel 1",
		label != null and label.text == FINAL_MESSAGE and label.modulate.a > 0.5)
	await _discard_loaded_scene(loaded)


func _test_level_4_goal() -> void:
	var level_4 := (load(LEVEL_4_PATH) as PackedScene).instantiate() as Node3D
	add_child(level_4)
	for i: int in 40:
		await get_tree().physics_frame
	var goal_4 := level_4.get_node("ParkourB/Generated/Meta") as Level2Goal
	_check("C6: la meta del Nivel 4 apunta al Nivel 5, que existe",
		goal_4.next_level == LEVEL_5_PATH and ResourceLoader.exists(LEVEL_5_PATH))
	_begin_scene_watch()
	await _place(level_4.get_node("Player") as Player, goal_4.global_position + Vector3(0, 0.1, 0))
	var loaded: Node = await _await_scene(LEVEL_5_PATH, 4.0)
	_check("C6: la meta del Nivel 4 carga el Nivel 5", loaded != null)
	if loaded != null:
		var player_5 := loaded.get_node("Player") as Player
		_check("C6: el Nivel 5 arranca con el Player en la S, en el suelo y sin farol",
			player_5.global_position.distance_to(Vector3.ZERO) < 0.1 and player_5.is_on_floor()
			and player_5.get_node_or_null("Lantern") == null, str(player_5.global_position))
		_check("C6: el GameManager registra el Nivel 5 con su checkpoint inicial",
			GameManager.current_level_path == LEVEL_5_PATH and GameManager.has_checkpoint
			and GameManager.checkpoint_transform.origin.distance_to(Vector3(0, 0.1, 0)) < 0.05)
	await _discard_loaded_scene(loaded)
	if is_instance_valid(level_4):
		level_4.queue_free()
	await get_tree().process_frame


## Cadena completa de metas: 1 → 2 → 3 → 4 → 5 → 1, y cada escena existe.
func _test_level_chain() -> void:
	var chain: Array[String] = [LEVEL_1_PATH, LEVEL_2_PATH, LEVEL_3_PATH, LEVEL_4_PATH, LEVEL_5_PATH]
	for i: int in chain.size():
		var path: String = chain[i]
		var expected: String = chain[(i + 1) % chain.size()]
		_check("Cadena: %s existe" % path.get_file(), ResourceLoader.exists(path))
		var level := (load(path) as PackedScene).instantiate() as Node3D
		add_child(level)
		for frame: int in 10:
			await get_tree().physics_frame
		var targets: Array[String] = []
		for node: Node in level.find_children("*", "", true, false):
			var next: Variant = node.get("next_level")
			if next != null and String(next) != "":
				targets.append(String(next))
		_check("Cadena: la meta de %s lleva a %s (%s)" % [path.get_file(), expected.get_file(), ", ".join(targets)],
			targets.size() == 1 and targets[0] == expected)
		level.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame


# ---------------------------------------------------------------------------
# Laberintos (mismo bot que en la Fase 7)
# ---------------------------------------------------------------------------

func _walk_maze(player: Player, maze: Level5Maze, route: Array[Vector2i], jump_walls: bool,
		traps: Array[SpikeTrap], lever_time: Array[float], start_frame: int, label: String,
		crossed: Array[int], top_y: Array[float]) -> bool:
	if route.is_empty():
		_check("%s: hay recorrido" % label, false)
		return false
	var spikes: Dictionary = {}
	for trap: SpikeTrap in traps:
		spikes[trap.get_meta("cell") as Vector2i] = trap
	var stops: Array[Vector2i] = []
	for i: int in range(1, route.size() - 1):
		if spikes.has(route[i + 1]) or route[i] - route[i - 1] != route[i + 1] - route[i]:
			stops.append(route[i])
	stops.append(route[route.size() - 1])

	var low_walls: Array[Vector2i] = []
	for wall: StaticBody3D in maze.get_low_walls():
		low_walls.append(wall.get_meta("cell") as Vector2i)
	var floor_y: float = maze.global_position.y
	for stop: Vector2i in stops:
		if not await _move_straight(maze, player, stop, jump_walls, low_walls, top_y):
			print("  %s: atascado yendo a %s (%s)" % [label, stop, player.global_position])
			return false
		if lever_time[0] < 0.0 and maze.is_unlocked():
			lever_time[0] = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second
		var index: int = route.find(stop)
		if index >= 0 and index + 1 < route.size() and spikes.has(route[index + 1]):
			var trap: SpikeTrap = spikes[route[index + 1]]
			var waited: float = await _wait_safe(func() -> bool: return _spike_safe(trap), 4.0)
			if waited < 0.0:
				return false
			crossed[0] += 1
	if not jump_walls:
		_check("%s: nunca se sube a un muro bajo" % label, top_y[0] - floor_y < 0.2)
	print("  %s: %d tramos rectos, %d pasos" % [label, stops.size(), route.size() - 1])
	return true


func _move_straight(maze: Level5Maze, player: Player, cell: Vector2i, jump_walls: bool,
		low_walls: Array[Vector2i], top_y: Array[float]) -> bool:
	var target: Vector3 = maze.to_global(maze.cell_to_local(cell))
	var floor_y: float = maze.global_position.y
	var delta: Vector3 = target - player.global_position
	delta.y = 0.0
	if delta.length() < 0.3:
		return true
	var dir: Vector3 = Vector3(signf(delta.x), 0, 0) if absf(delta.x) > absf(delta.z) else Vector3(0, 0, signf(delta.z))
	_press_world(player, dir)
	Input.action_press("run")
	var ok: bool = false
	var jump_held: bool = false
	var jump_wait: int = 0
	for frame: int in int(12.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		jump_wait = maxi(jump_wait - 1, 0)
		if player.is_on_floor():
			top_y[0] = maxf(top_y[0], player.global_position.y)
		if jump_walls and jump_wait == 0 and player.is_on_floor() and player.global_position.y < floor_y + 0.4:
			var ahead: Vector2i = _cell_at(maze, player.global_position + dir * JUMP_LOOKAHEAD)
			if low_walls.has(ahead):
				Input.action_press("jump")
				jump_held = true
				jump_wait = 15
		var remaining: float = (target - player.global_position).dot(dir)
		if player.is_on_floor() and remaining <= _stop_distance(player) + 0.05:
			ok = true
			break
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame
		if player.is_on_floor():
			top_y[0] = maxf(top_y[0], player.global_position.y)
	for attempt: int in 2:
		var back: Vector3 = target - player.global_position
		back.y = 0.0
		if not ok or back.length() < 0.3:
			break
		_press_world(player, back.normalized())
		for frame: int in int(2.0 * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			var rest: float = (target - player.global_position).dot(back.normalized())
			if rest <= _stop_distance(player) + 0.02:
				break
		_release_all()
		for i: int in 20:
			await get_tree().physics_frame
	return ok and _flat_distance(target, player.global_position) < 0.8


func _cell_at(maze: Level5Maze, world: Vector3) -> Vector2i:
	var local: Vector3 = maze.to_local(world)
	return START + Vector2i(roundi(local.x / Level5Data.CELL_SIZE), roundi(local.z / Level5Data.CELL_SIZE))


## Desde parado en la casilla anterior (a 3 m del centro del pincho), los
## pinchos no estarán arriba mientras la cápsula pisa su zona de golpe.
## "shift" adelanta el reloj (para medir ventanas).
func _spike_safe(trap: SpikeTrap, shift: float = 0.0) -> bool:
	var dt: float = 1.0 / 60.0
	var distance: float = 0.0
	var v: float = 0.0
	var now: float = trap.get_time() + shift
	var reach: float = 1.25 + PLAYER_RADIUS + 0.3
	for step: int in 120:
		var t: float = step * dt
		v = minf(v + ACCELERATION * dt, RUN_SPEED)
		distance += v * dt
		if absf(3.0 - distance) < reach and (trap.is_dangerous_at(now + t) or trap.is_dangerous_at(now + t + 0.1)):
			return false
		if distance > 3.0 + reach:
			return true
	return true


# ---------------------------------------------------------------------------
# Bot de parkour (mismas reglas que en las Fases 4, 6 y 7)
# ---------------------------------------------------------------------------

func _wait_safe(safe: Callable, max_seconds: float) -> float:
	var waited: float = 0.0
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		if safe.call():
			return waited
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
	return -1.0


## Cruce de la plataforma de una barredora desde parado en "x0" (X local de
## la sección), saltando en "takeoffs" (locales). Margen de 0,25 m.
func _sweeper_safe(sweeper: Sweeper, section: Node3D, x0: float, takeoffs: Array, shift: float = 0.0) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var y: float = 0.0
	var vy: float = 0.0
	var on_floor: bool = true
	var next: int = 0
	var center: Vector3 = section.to_local(sweeper.global_position)
	var margin: float = 0.25
	var now: float = sweeper.get_time() + shift
	for step: int in 240:
		var t: float = step * dt
		if on_floor:
			vx = minf(vx + ACCELERATION * dt, RUN_SPEED)
			if next < takeoffs.size() and x >= float(takeoffs[next]):
				vy = JUMP_VELOCITY
				on_floor = false
				next += 1
		else:
			vy -= GRAVITY * dt
			y += vy * dt
			if y <= 0.0 and vy < 0.0:
				y = 0.0
				on_floor = true
				if next >= takeoffs.size():
					return true
		x += vx * dt
		if y < 0.7 + margin:
			var dx: float = x - center.x
			var dz: float = LANE - center.z
			var angle: float = sweeper.get_angle_at(now + t)
			var along: float = dx * cos(angle) + dz * -sin(angle)
			var across: float = absf(dx * -sin(angle) - dz * cos(angle))
			if along > 0.0 and along < 3.2 + PLAYER_RADIUS + margin and across < 0.125 + PLAYER_RADIUS + margin:
				return false
	return true


## Carrera desde parado en "x0" (X local) a través de las franjas de los
## péndulos: ninguna hoja a la altura ni a lo ancho del carril (con margen).
func _pendulums_safe(pendulums: Array[Pendulum], section: Node3D, x0: float, shift: float = 0.0) -> bool:
	var dt: float = 1.0 / 60.0
	var x: float = x0
	var vx: float = 0.0
	var strip: float = 0.15 + PLAYER_RADIUS + 0.2
	var last_x: float = -INF
	for pendulum: Pendulum in pendulums:
		last_x = maxf(last_x, section.to_local(pendulum.global_position).x)
	for step: int in 300:
		var t: float = step * dt
		vx = minf(vx + ACCELERATION * dt, RUN_SPEED)
		x += vx * dt
		for pendulum: Pendulum in pendulums:
			if absf(x - section.to_local(pendulum.global_position).x) < strip:
				var blade: Vector3 = pendulum.get_blade_position_at(pendulum.get_time() + shift + t)
				if absf(blade.z - LANE) < 0.85 + PLAYER_RADIUS + 0.2 and blade.y - 0.85 < PLAYER_HEIGHT + 0.2:
					return false
		if x > last_x + strip:
			return true
	return true


func _run_jumps(player: Player, edges: Array, landed: Callable, max_seconds: float,
		after_pad: bool = false) -> Dictionary:
	_press_world(player, Vector3.RIGHT)
	Input.action_press("run")
	var next: int = 0
	var jump_held: bool = false
	var airborne_since_last: bool = edges.is_empty()
	var launched: bool = false
	var start_y: float = player.global_position.y
	var result: Dictionary = {"ok": false, "landing_x": -1.0, "end": Vector3.ZERO}
	for frame: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if jump_held:
			Input.action_release("jump")
			jump_held = false
		var pos: Vector3 = player.global_position
		if not player.is_on_floor():
			airborne_since_last = true
			if after_pad and next >= edges.size() and player.velocity.y > 9.0:
				launched = true
		if next < edges.size() and player.is_on_floor() and pos.x >= float(edges[next]):
			Input.action_press("jump")
			jump_held = true
			next += 1
			airborne_since_last = false
			continue
		var done_jumping: bool = launched if after_pad else (next >= edges.size() and airborne_since_last)
		if done_jumping and player.is_on_floor() and landed.call(pos):
			result["ok"] = true
			result["landing_x"] = pos.x
			break
		if pos.y < start_y - 1.5:
			break
	_release_all()
	result["end"] = player.global_position
	return result


func _walk_to(player: Player, axis: int, target: float) -> void:
	if absf(target - player.global_position[axis]) < 0.1:
		return
	var sign_dir: float = signf(target - player.global_position[axis])
	var world_dir := Vector3.ZERO
	world_dir[axis] = sign_dir
	_press_world(player, world_dir)
	for frame: int in int(6.0 * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var remaining: float = (target - player.global_position[axis]) * sign_dir
		var speed: float = absf(player.velocity[axis])
		if player.is_on_floor() and remaining <= speed * speed / (2.0 * DECELERATION) + 0.02:
			break
	_release_all()
	for i: int in 20:
		await get_tree().physics_frame


func _on_piece(player: Player, piece: Node3D) -> bool:
	var size: Vector3 = piece.get("size") as Vector3
	var center: Vector3 = piece.global_position
	var pos: Vector3 = player.global_position
	return (
		absf(pos.x - center.x) <= size.x * 0.5
		and absf(pos.z - center.z) <= size.z * 0.5
		and absf(pos.y - (center.y + size.y * 0.5)) < 0.15
	)


func _settle() -> void:
	_release_all()
	for i: int in 30:
		await get_tree().physics_frame


func _stop_distance(player: Player) -> float:
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	return speed * speed / (2.0 * DECELERATION)


func _press_world(player: Player, world_dir: Vector3) -> void:
	var basis: Basis = player.camera_pivot.global_transform.basis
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


func _place(player: Player, position: Vector3) -> void:
	_release_all()
	player.set_physics_process(false)
	await get_tree().physics_frame
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	for i: int in 10:
		await get_tree().physics_frame


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


## La invulnerabilidad se mide en tiempo real: con --fixed-fps los pasos de
## física van más rápido, así que se espera a que acabe en lugar de contarlos.
func _wait_vulnerable() -> void:
	while GameManager.is_invulnerable():
		await get_tree().physics_frame


func _wait_seconds(seconds: float) -> void:
	for i: int in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _print_time(label: String, start_frame: int) -> void:
	print("  %s terminado en %.1f s" % [label,
		float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second])


# ---------------------------------------------------------------------------
# Cambio de escena de las metas
# ---------------------------------------------------------------------------

func _begin_scene_watch() -> void:
	var placeholder := Node.new()
	placeholder.name = "PlaceholderScene"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder


## Cuenta pasos de física: en headless a velocidad real los fotogramas de
## proceso van mucho más rápido que 60 por segundo.
func _await_scene(expected_path: String, max_seconds: float) -> Node:
	var loaded: Node = null
	for i: int in int(max_seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		var current: Node = get_tree().current_scene
		if current != null and current.scene_file_path == expected_path:
			loaded = current
			break
	for i: int in 40:
		await get_tree().physics_frame
	return loaded


func _discard_loaded_scene(loaded: Node) -> void:
	if loaded != null and is_instance_valid(loaded):
		loaded.queue_free()
	var placeholder: Node = get_tree().root.get_node_or_null("PlaceholderScene")
	if placeholder != null:
		placeholder.queue_free()
	get_tree().current_scene = self
	await get_tree().process_frame
	await get_tree().process_frame


# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

func _hits(hazards: Array[Node]) -> int:
	var total: int = 0
	for hazard: Node in hazards:
		total += (hazard as Hazard).get_hit_count()
	return total


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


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
