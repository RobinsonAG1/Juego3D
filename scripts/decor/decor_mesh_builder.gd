class_name DecorMeshBuilder
extends RefCounted
## Junta formas primitivas (cajas, cilindros, conos, esferas) en UNA malla.
##
## Cada prop del kit es una sola malla con color por vértice y, como mucho,
## tres superficies que comparten material con todos los demás props:
##   0 = opaca            (mat_decor.tres)
##   1 = emisiva          (mat_decor_emissive.tres; energía en el alfa)
##   2 = tela que ondea   (mat_decor_banner.tres)
## Así un prop cuesta 1-2 llamadas de dibujo y no hay un material por objeto.
## El sombreado es plano (facetado), igual que el del explorador.

const SURFACE_OPAQUE: int = 0
const SURFACE_EMISSIVE: int = 1
const SURFACE_CLOTH: int = 2
## El alfa del color emisivo guarda energía / ENERGY_SCALE.
const ENERGY_SCALE: float = 4.0
const MATERIAL_PATHS: Array[String] = [
	"res://assets/materials/decor/mat_decor.tres",
	"res://assets/materials/decor/mat_decor_emissive.tres",
	"res://assets/materials/decor/mat_decor_banner.tres",
]


class Bucket:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()


var _buckets: Array[Bucket] = [Bucket.new(), Bucket.new(), Bucket.new()]


## Transformación a partir de posición, giro en grados y escala.
static func xf(position: Vector3, euler_degrees: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE) -> Transform3D:
	var radians := Vector3(deg_to_rad(euler_degrees.x), deg_to_rad(euler_degrees.y), deg_to_rad(euler_degrees.z))
	return Transform3D(Basis.from_euler(radians).scaled_local(scale), position)


## Color para la superficie emisiva con la energía indicada (0 a 4).
static func glow(color: Color, energy: float) -> Color:
	return Color(color.r, color.g, color.b, clampf(energy / ENERGY_SCALE, 0.0, 1.0))


## Variación suave de valor (no de tono ni de saturación).
static func shade(color: Color, rng: RandomNumberGenerator, amount: float = 0.08) -> Color:
	var factor: float = 1.0 + rng.randf_range(-amount, amount)
	return Color.from_hsv(color.h, color.s, clampf(color.v * factor, 0.0, 1.0), color.a)


## Triángulo orientado hacia fuera respecto al punto interior "inside".
func tri(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color, surface: int = SURFACE_OPAQUE) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.length_squared() < 1e-12:
		return
	normal = normal.normalized()
	if normal.dot(a - inside) < 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
		normal = -normal
	var linear: Color = color.srgb_to_linear()
	linear.a = color.a
	var bucket: Bucket = _buckets[surface]
	# Godot dibuja las caras frontales en sentido horario.
	bucket.vertices.append(a)
	bucket.vertices.append(c)
	bucket.vertices.append(b)
	for i: int in 3:
		bucket.normals.append(normal)
		bucket.colors.append(linear)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, color: Color, surface: int = SURFACE_OPAQUE) -> void:
	tri(a, b, c, inside, color, surface)
	tri(a, c, d, inside, color, surface)


## Caja centrada en el origen de "t".
func box(t: Transform3D, size: Vector3, color: Color, surface: int = SURFACE_OPAQUE) -> void:
	var h: Vector3 = size * 0.5
	var p: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				p.append(t * Vector3(sx * h.x, sy * h.y, sz * h.z))
	var inside: Vector3 = t.origin
	# Índices: bit 4 = X, bit 2 = Y, bit 1 = Z.
	quad(p[0], p[1], p[3], p[2], inside, color, surface)
	quad(p[4], p[5], p[7], p[6], inside, color, surface)
	quad(p[0], p[1], p[5], p[4], inside, color, surface)
	quad(p[2], p[3], p[7], p[6], inside, color, surface)
	quad(p[0], p[2], p[6], p[4], inside, color, surface)
	quad(p[1], p[3], p[7], p[5], inside, color, surface)


## Cilindro o cono truncado con la base en el origen de "t" y eje +Y.
## Con r_top = 0 es un cono. Las tapas son opcionales para no gastar
## triángulos en caras que no se ven.
func cylinder(t: Transform3D, r_bottom: float, r_top: float, height: float, sides: int, color: Color,
		surface: int = SURFACE_OPAQUE, cap_bottom: bool = false, cap_top: bool = true) -> void:
	var inside: Vector3 = t * Vector3(0.0, height * 0.5, 0.0)
	var bottom_center: Vector3 = t.origin
	var top_center: Vector3 = t * Vector3(0.0, height, 0.0)
	for i: int in sides:
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var b0: Vector3 = t * (d0 * r_bottom)
		var b1: Vector3 = t * (d1 * r_bottom)
		var t0: Vector3 = t * (d0 * r_top + Vector3(0.0, height, 0.0))
		var t1: Vector3 = t * (d1 * r_top + Vector3(0.0, height, 0.0))
		quad(b0, b1, t1, t0, inside, color, surface)
		if cap_bottom and r_bottom > 0.0:
			tri(bottom_center, b0, b1, inside, color, surface)
		if cap_top and r_top > 0.0:
			tri(top_center, t0, t1, inside, color, surface)


## Esfera de pocos polígonos centrada en "t". "jitter" la deforma (rocas).
func blob(t: Transform3D, radii: Vector3, color: Color, surface: int = SURFACE_OPAQUE,
		rng: RandomNumberGenerator = null, jitter: float = 0.0, segments: int = 6, rings: int = 3) -> void:
	var grid: Array[PackedVector3Array] = []
	for j: int in rings + 1:
		var row := PackedVector3Array()
		var phi: float = PI * float(j) / float(rings)
		for i: int in segments:
			var theta: float = TAU * float(i) / float(segments)
			var k: float = 1.0
			if rng != null and jitter > 0.0 and j > 0 and j < rings:
				k += rng.randf_range(-jitter, jitter)
			var point := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)) * radii * k
			row.append(t * point)
		grid.append(row)
	var inside: Vector3 = t.origin
	for j: int in rings:
		for i: int in segments:
			var n: int = (i + 1) % segments
			quad(grid[j][i], grid[j][n], grid[j + 1][n], grid[j + 1][i], inside, color, surface)


func get_triangle_count() -> int:
	var total: int = 0
	for bucket: Bucket in _buckets:
		total += bucket.vertices.size() / 3
	return total


## Devuelve la malla con una superficie por tipo de material usado.
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for surface: int in _buckets.size():
		var bucket: Bucket = _buckets[surface]
		if bucket.vertices.is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = bucket.vertices
		arrays[Mesh.ARRAY_NORMAL] = bucket.normals
		arrays[Mesh.ARRAY_COLOR] = bucket.colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, load(MATERIAL_PATHS[surface]) as Material)
	return mesh
