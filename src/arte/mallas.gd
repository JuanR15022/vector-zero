class_name Mallas
extends RefCounted
## Mallas low-poly por código (flat shading) con superficies por material. Se cachean: una malla por tipo.

static var _cache: Dictionary = {}
## Fase 12: rocas con vetas como grietas finas del material (true) o caras de lava (false, versión 4A).
const VETAS_FINAS: bool = true


static func obtener(id: StringName) -> Mesh:
	if _cache.has(id):
		return _cache[id]
	var malla: Mesh
	match id:
		&"nave":
			malla = _nave()
		&"caza":
			malla = _caza()
		&"torreta":
			malla = _torreta()
		&"kamikaze":
			malla = _kamikaze()
		&"roca_0", &"roca_1", &"roca_2":
			var variante: int = int(String(id).get_slice("_", 1))
			malla = Modelos.malla_roca(variante)
			if malla == null:
				malla = _roca(variante)
		&"roca_3", &"roca_4", &"roca_5":
			# Rocas facetadas con vetas incandescentes (M1).
			malla = _roca(int(String(id).get_slice("_", 1)), true)
		&"bloque_0", &"bloque_1", &"bloque_2":
			malla = _bloque(int(String(id).get_slice("_", 1)))
		&"caja":
			var unidad: BoxMesh = BoxMesh.new()
			unidad.size = Vector3.ONE
			malla = unidad
		&"prisma":
			malla = _prisma()
		&"octaedro":
			malla = _octaedro_unidad()
		&"piramide":
			malla = _piramide()
		&"cilindro":
			malla = _cilindro(8)
		&"cristal":
			malla = _cristal()
		&"aspa":
			malla = _aspa()
		&"esfera":
			malla = _esfera(false)
		&"nube":
			malla = _esfera(true)
		&"laser":
			var caja: BoxMesh = BoxMesh.new()
			caja.size = Vector3(0.22, 0.22, 4.5)
			malla = caja
		&"misil":
			var prisma: BoxMesh = BoxMesh.new()
			prisma.size = Vector3(0.35, 0.35, 1.8)
			malla = prisma
		&"explosion":
			var esfera: SphereMesh = SphereMesh.new()
			esfera.radius = 1.0
			esfera.height = 2.0
			esfera.radial_segments = 12
			esfera.rings = 6
			malla = esfera
		&"rayo":
			# Caja unitaria que el Rayo estira a su largo y grosor.
			var haz: BoxMesh = BoxMesh.new()
			haz.size = Vector3.ONE
			malla = haz
		&"onda":
			# Anillo unitario (radio 1) que la Onda escala al crecer.
			var anillo: TorusMesh = TorusMesh.new()
			anillo.inner_radius = 0.96
			anillo.outer_radius = 1.0
			anillo.rings = 48
			anillo.ring_segments = 6
			malla = anillo
		&"escudo_frontal":
			# Casquete del escudo del Portador (media esfera aplastada).
			var casquete: SphereMesh = SphereMesh.new()
			casquete.radius = 1.0
			casquete.height = 1.0
			casquete.is_hemisphere = true
			casquete.radial_segments = 16
			casquete.rings = 4
			malla = casquete
		&"polvo":
			var mota: BoxMesh = BoxMesh.new()
			mota.size = Vector3.ONE
			malla = mota
		_:
			malla = BoxMesh.new()
	_cache[id] = malla
	return malla


## Agrega triángulos convexos a la superficie orientándolos hacia fuera de `centro` (Godot: horario visto de frente).
static func _triangulos(st: SurfaceTool, puntos: PackedVector3Array, centro: Vector3) -> void:
	for i: int in range(0, puntos.size() - 2, 3):
		var a: Vector3 = puntos[i]
		var b: Vector3 = puntos[i + 1]
		var c: Vector3 = puntos[i + 2]
		var normal: Vector3 = (b - a).cross(c - a)
		if normal.dot((a + b + c) / 3.0 - centro) > 0.0:
			var cambio: Vector3 = b
			b = c
			c = cambio
		st.set_smooth_group(-1)
		st.add_vertex(a)
		st.set_smooth_group(-1)
		st.add_vertex(b)
		st.set_smooth_group(-1)
		st.add_vertex(c)


## Octaedro deformable: punta delantera (-z), trasera (+z), lados x e y.
static func _octaedro(st: SurfaceTool, centro: Vector3, x: float, arriba: float, abajo: float, frente: float, atras: float) -> void:
	var n: Vector3 = centro + Vector3(0, 0, -frente)
	var t: Vector3 = centro + Vector3(0, 0, atras)
	var l: Vector3 = centro + Vector3(-x, 0, 0)
	var r: Vector3 = centro + Vector3(x, 0, 0)
	var u: Vector3 = centro + Vector3(0, arriba, 0)
	var d: Vector3 = centro + Vector3(0, -abajo, 0)
	_triangulos(st, PackedVector3Array([n, l, u, n, u, r, n, r, d, n, d, l, t, u, l, t, r, u, t, d, r, t, l, d]), centro)


static func _tetra(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var centro: Vector3 = (a + b + c + d) / 4.0
	_triangulos(st, PackedVector3Array([a, b, c, a, b, d, a, c, d, b, c, d]), centro)


static func _iniciar() -> SurfaceTool:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _cerrar(st: SurfaceTool, material: Material, malla: ArrayMesh) -> void:
	st.generate_normals()
	st.set_material(material)
	st.commit(malla)


static func _nave() -> ArrayMesh:
	var malla: ArrayMesh = ArrayMesh.new()
	var casco: SurfaceTool = _iniciar()
	var n: Vector3 = Vector3(0, 0, -3.2)
	var a: Vector3 = Vector3(-0.5, 0.35, 1.2)
	var b: Vector3 = Vector3(0.5, 0.35, 1.2)
	var c: Vector3 = Vector3(0.5, -0.3, 1.2)
	var d: Vector3 = Vector3(-0.5, -0.3, 1.2)
	_triangulos(casco, PackedVector3Array([n, a, b, n, b, c, n, c, d, n, d, a, a, b, c, a, c, d]), Vector3(0, 0, 0.2))
	for lado: float in [-1.0, 1.0]:
		_tetra(casco, Vector3(0.4 * lado, 0.05, -0.6), Vector3(3.1 * lado, -0.15, 1.5),
			Vector3(0.4 * lado, 0.05, 1.2), Vector3(0.45 * lado, -0.14, 0.5))
		# Aleta vertical.
		_tetra(casco, Vector3(0.45 * lado, 0.3, 0.4), Vector3(0.55 * lado, 1.0, 1.4),
			Vector3(0.45 * lado, 0.3, 1.2), Vector3(0.6 * lado, 0.25, 1.0))
	_cerrar(casco, Materiales.obtener(&"casco"), malla)
	var acento: SurfaceTool = _iniciar()
	_tetra(acento, Vector3(0, 0.3, -1.4), Vector3(-0.28, 0.33, 0.0), Vector3(0.28, 0.33, 0.0), Vector3(0, 0.62, -0.3))
	_tetra(acento, Vector3(-0.35, 0.2, 1.22), Vector3(0.35, 0.2, 1.22), Vector3(0, -0.22, 1.22), Vector3(0, 0, 1.6))
	_cerrar(acento, Materiales.obtener(&"acento_jugador"), malla)
	return malla


static func _caza() -> ArrayMesh:
	var malla: ArrayMesh = ArrayMesh.new()
	var casco: SurfaceTool = _iniciar()
	_octaedro(casco, Vector3.ZERO, 3.0, 0.7, 0.5, 2.6, 1.5)
	_cerrar(casco, Materiales.obtener(&"enemigo"), malla)
	var acento: SurfaceTool = _iniciar()
	_octaedro(acento, Vector3(0, 0.35, -1.0), 0.45, 0.35, 0.2, 0.9, 0.5)
	_cerrar(acento, Materiales.obtener(&"acento_enemigo"), malla)
	return malla


static func _torreta() -> ArrayMesh:
	var malla: ArrayMesh = ArrayMesh.new()
	var casco: SurfaceTool = _iniciar()
	_octaedro(casco, Vector3.ZERO, 3.0, 2.2, 2.2, 3.0, 3.0)
	_octaedro(casco, Vector3(0, 0, -3.2), 0.5, 0.5, 0.5, 3.0, 0.5)
	_cerrar(casco, Materiales.obtener(&"enemigo"), malla)
	var acento: SurfaceTool = _iniciar()
	_octaedro(acento, Vector3(0, 1.4, -1.6), 0.8, 0.5, 0.3, 0.8, 0.6)
	_cerrar(acento, Materiales.obtener(&"acento_enemigo"), malla)
	return malla


static func _kamikaze() -> ArrayMesh:
	var malla: ArrayMesh = ArrayMesh.new()
	var casco: SurfaceTool = _iniciar()
	_octaedro(casco, Vector3.ZERO, 1.6, 1.6, 1.6, 2.6, 1.2)
	for lado: float in [-1.0, 1.0]:
		_tetra(casco, Vector3(1.2 * lado, 0, -0.3), Vector3(2.6 * lado, 0, 0.6), Vector3(1.2 * lado, 0.5, 0.5), Vector3(1.2 * lado, -0.5, 0.5))
	_cerrar(casco, Materiales.obtener(&"enemigo"), malla)
	var acento: SurfaceTool = _iniciar()
	_octaedro(acento, Vector3(0, 0, -1.8), 0.6, 0.6, 0.6, 1.0, 0.4)
	_cerrar(acento, Materiales.obtener(&"acento_enemigo"), malla)
	return malla


## Roca: icosaedro subdividido una vez con relieve determinista (sin azar: es arte, no juego). Radio ~1.
static func _roca(variante: int, vetas: bool = false) -> ArrayMesh:
	var puntos: PackedVector3Array = PackedVector3Array()
	for punto: Vector3 in _icosfera():
		puntos.append(_relieve(punto, variante))
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	if not vetas:
		_triangulos(st, puntos, Vector3.ZERO)
		_cerrar(st, Materiales.obtener(&"roca"), malla)
		return malla
	# Fase 12: las vetas son grietas finas incandescentes del material (mundo_superficie, estilo VETAS) en vez de caras
	# enteras de lava (se veían como triángulos naranjas pegados).
	if VETAS_FINAS:
		_triangulos(st, puntos, Vector3.ZERO)
		_cerrar(st, Materiales.mundo(&"roca_vetas"), malla)
		return malla
	# Vetas: las caras que caen en una banda (determinista) van con material de lava.
	var roca: PackedVector3Array = PackedVector3Array()
	var lava: PackedVector3Array = PackedVector3Array()
	for i: int in range(0, puntos.size(), 3):
		var centro: Vector3 = (puntos[i] + puntos[i + 1] + puntos[i + 2]) / 3.0
		var banda: float = absf(sin(centro.x * 4.3 + centro.y * 2.1 * float(variante) + centro.z * 1.7))
		var destino: PackedVector3Array = lava if banda < 0.08 else roca
		destino.append(puntos[i])
		destino.append(puntos[i + 1])
		destino.append(puntos[i + 2])
	_triangulos(st, roca, Vector3.ZERO)
	_cerrar(st, Materiales.obtener(&"roca_ceniza"), malla)
	if not lava.is_empty():
		var st_lava: SurfaceTool = _iniciar()
		_triangulos(st_lava, lava, Vector3.ZERO)
		_cerrar(st_lava, Materiales.obtener(&"lava"), malla)
	return malla


## Triángulos de un icosaedro subdividido una vez sobre la esfera unidad (80 caras).
static func _icosfera() -> PackedVector3Array:
	var t: float = (1.0 + sqrt(5.0)) / 2.0
	var vertices: Array[Vector3] = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var caras: Array[Vector3i] = [Vector3i(0, 11, 5), Vector3i(0, 5, 1), Vector3i(0, 1, 7), Vector3i(0, 7, 10), Vector3i(0, 10, 11),
		Vector3i(1, 5, 9), Vector3i(5, 11, 4), Vector3i(11, 10, 2), Vector3i(10, 7, 6), Vector3i(7, 1, 8),
		Vector3i(3, 9, 4), Vector3i(3, 4, 2), Vector3i(3, 2, 6), Vector3i(3, 6, 8), Vector3i(3, 8, 9),
		Vector3i(4, 9, 5), Vector3i(2, 4, 11), Vector3i(6, 2, 10), Vector3i(8, 6, 7), Vector3i(9, 8, 1)]
	var puntos: PackedVector3Array = PackedVector3Array()
	for cara: Vector3i in caras:
		var a: Vector3 = vertices[cara.x].normalized()
		var b: Vector3 = vertices[cara.y].normalized()
		var c: Vector3 = vertices[cara.z].normalized()
		var ab: Vector3 = ((a + b) * 0.5).normalized()
		var bc: Vector3 = ((b + c) * 0.5).normalized()
		var ca: Vector3 = ((c + a) * 0.5).normalized()
		puntos.append_array(PackedVector3Array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca]))
	return puntos


## Esfera low-poly de diámetro 1 (poliedro facetado); `nube`: hinchada e irregular, para bancos de nubes.
static func _esfera(nube: bool) -> ArrayMesh:
	var puntos: PackedVector3Array = PackedVector3Array()
	for punto: Vector3 in _icosfera():
		var escala: float = 0.5
		if nube:
			escala *= 0.82 + 0.18 * absf(sin(punto.x * 5.0 + punto.y * 3.0) * cos(punto.z * 4.0 - punto.y))
			punto.y *= 0.7
		puntos.append(punto * escala)
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	_triangulos(st, puntos, Vector3.ZERO)
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


## Bloque de roca dentro del cubo unidad: cada cara en 3×3 vértices hundidos hacia dentro (nunca hacia fuera, así la
## colisión de caja nunca queda más pequeña que lo que se ve). El hundimiento depende solo de la posición del vértice.
static func _bloque(variante: int) -> ArrayMesh:
	var puntos: PackedVector3Array = PackedVector3Array()
	var ejes: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	for normal: Vector3 in ejes:
		var u: Vector3 = Vector3.UP if absf(normal.y) < 0.5 else Vector3.RIGHT
		var v: Vector3 = normal.cross(u)
		var rejilla: Array[Vector3] = []
		for j: int in range(3):
			for i: int in range(3):
				var p: Vector3 = normal * 0.5 + u * (float(i) * 0.5 - 0.5) + v * (float(j) * 0.5 - 0.5)
				rejilla.append(_hundir(p, variante))
		for j: int in range(2):
			for i: int in range(2):
				var a: Vector3 = rejilla[j * 3 + i]
				var b: Vector3 = rejilla[j * 3 + i + 1]
				var c: Vector3 = rejilla[(j + 1) * 3 + i + 1]
				var d: Vector3 = rejilla[(j + 1) * 3 + i]
				puntos.append_array(PackedVector3Array([a, b, c, a, c, d]))
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	_triangulos(st, puntos, Vector3.ZERO)
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


static func _hundir(p: Vector3, variante: int) -> Vector3:
	var k: float = 2.3 + float(variante) * 1.3
	var ruido: float = 0.5 + 0.5 * sin(p.x * 7.1 * k + p.y * 3.7 + p.z * 5.3 * k)
	# Esquinas más hundidas (biselado irregular); centros de cara apenas.
	var esquina: float = (absf(p.x) + absf(p.y) + absf(p.z)) / 1.5
	return p * (1.0 - (0.04 + 0.12 * ruido) * esquina)


## Prisma hexagonal de altura 1 (eje Y) inscrito en el cubo unidad.
static func _prisma() -> ArrayMesh:
	var puntos: PackedVector3Array = PackedVector3Array()
	var arriba: Vector3 = Vector3(0, 0.5, 0)
	var abajo: Vector3 = Vector3(0, -0.5, 0)
	for i: int in range(6):
		var a0: float = TAU * float(i) / 6.0
		var a1: float = TAU * float(i + 1) / 6.0
		var p0: Vector3 = Vector3(cos(a0) * 0.5, 0, sin(a0) * 0.5)
		var p1: Vector3 = Vector3(cos(a1) * 0.5, 0, sin(a1) * 0.5)
		puntos.append_array(PackedVector3Array([arriba, p0 + arriba, p1 + arriba, abajo, p0 + abajo, p1 + abajo,
			p0 + arriba, p0 + abajo, p1 + abajo, p0 + arriba, p1 + abajo, p1 + arriba]))
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	_triangulos(st, puntos, Vector3.ZERO)
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


## Octaedro de diámetro 1 (vértices a 0,5 del centro): poliedros negros de M6.
static func _octaedro_unidad() -> ArrayMesh:
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	_octaedro(st, Vector3.ZERO, 0.5, 0.5, 0.5, 0.5, 0.5)
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


## Pirámide de base cuadrada dentro del cubo unidad (punta arriba): agujas, espolones y torres.
static func _piramide() -> ArrayMesh:
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	var punta: Vector3 = Vector3(0, 0.5, 0)
	var a: Vector3 = Vector3(-0.5, -0.5, -0.5)
	var b: Vector3 = Vector3(0.5, -0.5, -0.5)
	var c: Vector3 = Vector3(0.5, -0.5, 0.5)
	var d: Vector3 = Vector3(-0.5, -0.5, 0.5)
	_triangulos(st, PackedVector3Array([punta, a, b, punta, b, c, punta, c, d, punta, d, a, a, b, c, a, c, d]), Vector3(0, -0.2, 0))
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


## Fase 12: cilindro de `lados` caras, altura 1 (eje Y) inscrito en el cubo unidad (tuberías, mástiles, tanques).
static func _cilindro(lados: int) -> ArrayMesh:
	var puntos: PackedVector3Array = PackedVector3Array()
	var arriba: Vector3 = Vector3(0, 0.5, 0)
	var abajo: Vector3 = Vector3(0, -0.5, 0)
	for i: int in range(lados):
		var a0: float = TAU * float(i) / float(lados)
		var a1: float = TAU * float(i + 1) / float(lados)
		var p0: Vector3 = Vector3(cos(a0) * 0.5, 0, sin(a0) * 0.5)
		var p1: Vector3 = Vector3(cos(a1) * 0.5, 0, sin(a1) * 0.5)
		puntos.append_array(PackedVector3Array([arriba, p0 + arriba, p1 + arriba, abajo, p0 + abajo, p1 + abajo,
			p0 + arriba, p0 + abajo, p1 + abajo, p0 + arriba, p1 + abajo, p1 + arriba]))
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	_triangulos(st, puntos, Vector3.ZERO)
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


## Fase 12: cristal (prisma hexagonal con punta) de altura 1 (eje Y, base en y = -0,5), dentro del cubo unidad.
static func _cristal() -> ArrayMesh:
	var puntos: PackedVector3Array = PackedVector3Array()
	var punta: Vector3 = Vector3(0.04, 0.5, -0.03)
	var abajo: Vector3 = Vector3(0, -0.5, 0)
	for i: int in range(6):
		var a0: float = TAU * float(i) / 6.0
		var a1: float = TAU * float(i + 1) / 6.0
		var b0: Vector3 = Vector3(cos(a0) * 0.5, -0.5, sin(a0) * 0.5)
		var b1: Vector3 = Vector3(cos(a1) * 0.5, -0.5, sin(a1) * 0.5)
		var m0: Vector3 = Vector3(cos(a0) * 0.42, 0.18, sin(a0) * 0.42)
		var m1: Vector3 = Vector3(cos(a1) * 0.42, 0.18, sin(a1) * 0.42)
		puntos.append_array(PackedVector3Array([abajo, b0, b1, b0, m0, m1, b0, m1, b1, m0, punta, m1]))
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	_triangulos(st, puntos, Vector3(0, -0.1, 0))
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


## Fase 12: aspa de turbina/ventilador dentro del cubo unidad: perfil ancho en la raíz (y = -0,5) que se afina y gira.
static func _aspa() -> ArrayMesh:
	var puntos: PackedVector3Array = PackedVector3Array()
	var tramos: int = 4
	for i: int in range(tramos):
		var y0: float = -0.5 + float(i) / float(tramos)
		var y1: float = -0.5 + float(i + 1) / float(tramos)
		var w0: float = lerpf(0.5, 0.22, float(i) / float(tramos))
		var w1: float = lerpf(0.5, 0.22, float(i + 1) / float(tramos))
		var g0: float = 0.35 * float(i) / float(tramos)
		var g1: float = 0.35 * float(i + 1) / float(tramos)
		var a: Vector3 = Vector3(-w0 * cos(g0), y0, -w0 * sin(g0) * 0.5)
		var b: Vector3 = Vector3(w0 * cos(g0), y0, w0 * sin(g0) * 0.5)
		var c: Vector3 = Vector3(w1 * cos(g1), y1, w1 * sin(g1) * 0.5)
		var d: Vector3 = Vector3(-w1 * cos(g1), y1, -w1 * sin(g1) * 0.5)
		var grosor: Vector3 = Vector3(0, 0, 0.5)
		# Cara delantera y trasera (placa con algo de grosor).
		puntos.append_array(PackedVector3Array([a - grosor, b - grosor, c - grosor, a - grosor, c - grosor, d - grosor,
			a + grosor, c + grosor, b + grosor, a + grosor, d + grosor, c + grosor]))
	var malla: ArrayMesh = ArrayMesh.new()
	var st: SurfaceTool = _iniciar()
	for i: int in range(0, puntos.size(), 3):
		st.set_smooth_group(-1)
		st.add_vertex(puntos[i])
		st.set_smooth_group(-1)
		st.add_vertex(puntos[i + 1])
		st.set_smooth_group(-1)
		st.add_vertex(puntos[i + 2])
	_cerrar(st, Materiales.obtener(&"roca"), malla)
	return malla


static func _relieve(punto: Vector3, variante: int) -> Vector3:
	var k: float = 1.7 + float(variante) * 0.9
	var onda: float = sin(punto.x * 3.1 * k + punto.y * 1.3) * 0.5 + sin(punto.y * 2.3 * k - punto.z * 2.9) * 0.35 \
		+ sin(punto.z * 4.1 + punto.x * 1.7 * k) * 0.25
	var escala: Vector3 = Vector3(1.0 + 0.12 * float(variante), 1.0 - 0.08 * float(variante), 1.0)
	return punto * (1.0 + onda * 0.12) * escala


# --- Siluetas de las naves del jugador (v1.2) ------------------------------------------------------------------------
## Tipo de color por vértice de las piezas añadidas: el shader de piezas lo convierte en pintura, panel oscuro o acento.
const PIEZA_PINTURA: float = 0.0
const PIEZA_OSCURO: float = 0.5
const PIEZA_ACENTO: float = 1.0


## Piezas que se suman al modelo base para que cada nave tenga silueta propia (solo visual: no toca colisiones). `mitad` es
## la mitad de la caja del modelo base (m); las piezas se diseñan en fracciones de ella. Una sola superficie con color por
## vértice (ver PIEZA_*). Devuelve null si la nave no añade piezas (la Albatros es el modelo base).
static func piezas_nave(id: StringName, mitad: Vector3) -> ArrayMesh:
	if not DatosNaves.SILUETAS.has(id) or not (DatosNaves.SILUETAS[id] as Dictionary).has("piezas"):
		return null
	var clave: StringName = StringName("piezas_%s_%s" % [id, mitad])
	if _cache.has(clave):
		return _cache[clave] as ArrayMesh
	var st: SurfaceTool = _iniciar()
	match id:
		&"cernicalo":
			_piezas_cernicalo(st, mitad)
		&"bastion":
			_piezas_bastion(st, mitad)
		&"colibri":
			_piezas_colibri(st, mitad)
		&"condor":
			_piezas_condor(st, mitad)
		&"fenix":
			_piezas_fenix(st, mitad)
		_:
			return null
	var malla: ArrayMesh = ArrayMesh.new()
	# Material de reserva de la superficie (Modelos pone encima el shader de piezas); con null el renderizador vacío da ERROR.
	_cerrar(st, Materiales.obtener(&"casco"), malla)
	_cache[clave] = malla
	return malla


static func _p(mitad: Vector3, x: float, y: float, z: float) -> Vector3:
	return Vector3(x * mitad.x, y * mitad.y, z * mitad.z)


static func _tetra_color(st: SurfaceTool, tipo: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.set_color(Color(tipo, 0.0, 0.0))
	_tetra(st, a, b, c, d)


static func _octaedro_color(st: SurfaceTool, tipo: float, centro: Vector3, x: float, arriba: float, abajo: float, frente: float, atras: float) -> void:
	st.set_color(Color(tipo, 0.0, 0.0))
	_octaedro(st, centro, x, arriba, abajo, frente, atras)


## Caja alineada a los ejes (12 triángulos) con centro y semiextensiones dados.
static func _caja_color(st: SurfaceTool, tipo: float, centro: Vector3, mitad_caja: Vector3) -> void:
	var v: Array[Vector3] = []
	for k: int in range(8):
		v.append(centro + Vector3(mitad_caja.x * (1.0 if k & 1 else -1.0), mitad_caja.y * (1.0 if k & 2 else -1.0),
			mitad_caja.z * (1.0 if k & 4 else -1.0)))
	var caras: Array[int] = [0, 1, 3, 0, 3, 2, 4, 5, 7, 4, 7, 6, 0, 1, 5, 0, 5, 4, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 3, 7, 1, 7, 5]
	var puntos: PackedVector3Array = PackedVector3Array()
	for i: int in caras:
		puntos.append(v[i])
	st.set_color(Color(tipo, 0.0, 0.0))
	_triangulos(st, puntos, centro)


## Cernícalo: interceptor. Aguja en el morro, canards, dos góndolas de motor largas y finas, cuchillas en las puntas de ala.
static func _piezas_cernicalo(st: SurfaceTool, m: Vector3) -> void:
	_tetra_color(st, PIEZA_PINTURA, _p(m, 0.0, 0.0, -1.42), _p(m, 0.07, 0.07, -0.8), _p(m, -0.07, 0.07, -0.8), _p(m, 0.0, -0.08, -0.8))
	for lado: float in [-1.0, 1.0]:
		_tetra_color(st, PIEZA_PINTURA, _p(m, 0.1 * lado, 0.0, -0.62), _p(m, 0.62 * lado, -0.03, -0.28),
			_p(m, 0.12 * lado, 0.0, -0.22), _p(m, 0.2 * lado, 0.07, -0.4))
		_octaedro_color(st, PIEZA_OSCURO, _p(m, 0.3 * lado, -0.02, 0.62), 0.1 * m.x, 0.1 * m.y, 0.1 * m.y, 0.42 * m.z, 0.4 * m.z)
		_tetra_color(st, PIEZA_ACENTO, _p(m, 0.3 * lado, 0.0, 1.0), _p(m, 0.36 * lado, 0.05, 1.12), _p(m, 0.24 * lado, 0.05, 1.12),
			_p(m, 0.3 * lado, -0.07, 1.12))
		_tetra_color(st, PIEZA_PINTURA, _p(m, 0.92 * lado, 0.0, 0.1), _p(m, 1.22 * lado, 0.04, 0.95), _p(m, 0.92 * lado, 0.0, 0.75),
			_p(m, 1.02 * lado, 0.26, 0.62))


## Bastión: caza pesado. Hombreras blindadas, góndolas de motor gruesas con anillo de acento, quilla ventral, cuña de proa
## y cañones largos en las alas.
static func _piezas_bastion(st: SurfaceTool, m: Vector3) -> void:
	_tetra_color(st, PIEZA_PINTURA, _p(m, 0.0, 0.16, -0.78), _p(m, 0.0, 0.34, -0.2), _p(m, -0.3, 0.1, -0.3), _p(m, 0.3, 0.1, -0.3))
	_tetra_color(st, PIEZA_OSCURO, _p(m, 0.0, -0.1, -0.6), _p(m, 0.0, -0.58, 0.42), _p(m, -0.17, -0.08, 0.6), _p(m, 0.17, -0.08, 0.6))
	for lado: float in [-1.0, 1.0]:
		_caja_color(st, PIEZA_PINTURA, _p(m, 0.56 * lado, 0.2, -0.05), _p(m, 0.26, 0.1, 0.42))
		_octaedro_color(st, PIEZA_OSCURO, _p(m, 0.4 * lado, -0.02, 0.66), 0.2 * m.x, 0.19 * m.y, 0.19 * m.y, 0.36 * m.z, 0.3 * m.z)
		_caja_color(st, PIEZA_ACENTO, _p(m, 0.4 * lado, -0.02, 0.97), _p(m, 0.14, 0.13, 0.03))
		_caja_color(st, PIEZA_OSCURO, _p(m, 0.86 * lado, -0.1, -0.25), _p(m, 0.07, 0.07, 0.62))
		_caja_color(st, PIEZA_ACENTO, _p(m, 0.86 * lado, -0.1, -0.9), _p(m, 0.04, 0.04, 0.05))


## Colibrí (v1.2): acrobática. Aguja corta de proa, alas-cuchilla muy barridas hacia atrás con punta de acento, canards, aleta dorsal
## alta y dos propulsores pequeños.
static func _piezas_colibri(st: SurfaceTool, m: Vector3) -> void:
	_tetra_color(st, PIEZA_PINTURA, _p(m, 0.0, 0.0, -1.3), _p(m, 0.06, 0.06, -0.7), _p(m, -0.06, 0.06, -0.7), _p(m, 0.0, -0.07, -0.7))
	_tetra_color(st, PIEZA_PINTURA, _p(m, 0.0, 0.1, 0.15), _p(m, 0.0, 0.66, 1.0), _p(m, 0.05, 0.1, 0.92), _p(m, -0.05, 0.1, 0.92))
	for lado: float in [-1.0, 1.0]:
		_tetra_color(st, PIEZA_PINTURA, _p(m, 0.12 * lado, 0.0, -0.12), _p(m, 1.5 * lado, 0.02, 1.08), _p(m, 0.16 * lado, 0.0, 0.58),
			_p(m, 0.55 * lado, 0.08, 0.32))
		_tetra_color(st, PIEZA_ACENTO, _p(m, 1.5 * lado, 0.02, 1.08), _p(m, 1.4 * lado, 0.06, 0.86), _p(m, 1.56 * lado, 0.06, 0.9),
			_p(m, 1.46 * lado, -0.06, 0.92))
		_tetra_color(st, PIEZA_PINTURA, _p(m, 0.1 * lado, 0.0, -0.6), _p(m, 0.52 * lado, 0.0, -0.32), _p(m, 0.12 * lado, 0.0, -0.26),
			_p(m, 0.2 * lado, 0.05, -0.4))
		_octaedro_color(st, PIEZA_OSCURO, _p(m, 0.2 * lado, 0.0, 0.84), 0.07 * m.x, 0.07 * m.y, 0.07 * m.y, 0.3 * m.z, 0.26 * m.z)
		_tetra_color(st, PIEZA_ACENTO, _p(m, 0.2 * lado, 0.0, 1.12), _p(m, 0.25 * lado, 0.04, 1.2), _p(m, 0.15 * lado, 0.04, 1.2),
			_p(m, 0.2 * lado, -0.05, 1.2))


## Cóndor (v1.2): artillería. Cañón largo bajo el morro con boca de acento, espina dorsal y plato de sensores, vainas de misiles
## bajo las alas (dos por lado) y aletas anchas de ala.
static func _piezas_condor(st: SurfaceTool, m: Vector3) -> void:
	_caja_color(st, PIEZA_OSCURO, _p(m, 0.0, -0.15, -0.68), _p(m, 0.05, 0.05, 0.58))
	_caja_color(st, PIEZA_ACENTO, _p(m, 0.0, -0.15, -1.3), _p(m, 0.075, 0.075, 0.05))
	_tetra_color(st, PIEZA_PINTURA, _p(m, 0.0, 0.1, -0.5), _p(m, 0.0, 0.3, 0.1), _p(m, -0.1, 0.1, 0.2), _p(m, 0.1, 0.1, 0.2))
	_tetra_color(st, PIEZA_PINTURA, _p(m, 0.0, 0.1, 0.2), _p(m, 0.0, 0.42, 0.95), _p(m, 0.08, 0.1, 0.95), _p(m, -0.08, 0.1, 0.95))
	_octaedro_color(st, PIEZA_ACENTO, _p(m, 0.0, 0.34, -0.05), 0.09 * m.x, 0.07 * m.y, 0.05 * m.y, 0.1 * m.z, 0.1 * m.z)
	for lado: float in [-1.0, 1.0]:
		_caja_color(st, PIEZA_OSCURO, _p(m, 0.5 * lado, -0.12, 0.1), _p(m, 0.1, 0.09, 0.4))
		_caja_color(st, PIEZA_ACENTO, _p(m, 0.5 * lado, -0.12, -0.34), _p(m, 0.07, 0.06, 0.03))
		_caja_color(st, PIEZA_OSCURO, _p(m, 0.8 * lado, -0.1, 0.22), _p(m, 0.07, 0.07, 0.3))
		_caja_color(st, PIEZA_ACENTO, _p(m, 0.8 * lado, -0.1, -0.1), _p(m, 0.05, 0.05, 0.03))
		_tetra_color(st, PIEZA_PINTURA, _p(m, 0.3 * lado, 0.0, 0.2), _p(m, 1.08 * lado, 0.0, 0.92), _p(m, 0.4 * lado, 0.0, 0.96),
			_p(m, 0.62 * lado, 0.09, 0.6))
		_octaedro_color(st, PIEZA_OSCURO, _p(m, 0.22 * lado, 0.0, 0.8), 0.1 * m.x, 0.1 * m.y, 0.1 * m.y, 0.34 * m.z, 0.3 * m.z)


## Fénix (v1.2): legendaria. Cresta de proa con núcleo de acento, alas con las puntas alzadas, tres plumas de cola por lado
## abiertas en abanico (acento / pintura / acento) y un rescoldo luminoso sobre el fuselaje.
static func _piezas_fenix(st: SurfaceTool, m: Vector3) -> void:
	_tetra_color(st, PIEZA_PINTURA, _p(m, 0.0, 0.05, -1.0), _p(m, 0.0, 0.42, -0.35), _p(m, -0.2, 0.05, -0.45), _p(m, 0.2, 0.05, -0.45))
	_tetra_color(st, PIEZA_ACENTO, _p(m, 0.0, 0.1, -0.8), _p(m, 0.0, 0.3, -0.4), _p(m, -0.1, 0.1, -0.5), _p(m, 0.1, 0.1, -0.5))
	_octaedro_color(st, PIEZA_ACENTO, _p(m, 0.0, 0.17, 0.35), 0.1 * m.x, 0.09 * m.y, 0.05 * m.y, 0.16 * m.z, 0.14 * m.z)
	for lado: float in [-1.0, 1.0]:
		_tetra_color(st, PIEZA_PINTURA, _p(m, 0.2 * lado, 0.02, -0.3), _p(m, 1.18 * lado, 0.42, 0.22), _p(m, 0.3 * lado, 0.02, 0.62),
			_p(m, 0.72 * lado, 0.2, 0.12))
		_tetra_color(st, PIEZA_ACENTO, _p(m, 1.18 * lado, 0.42, 0.22), _p(m, 1.1 * lado, 0.34, 0.0), _p(m, 1.24 * lado, 0.34, 0.04),
			_p(m, 1.16 * lado, 0.28, 0.1))
		_octaedro_color(st, PIEZA_OSCURO, _p(m, 0.26 * lado, 0.0, 0.7), 0.09 * m.x, 0.09 * m.y, 0.09 * m.y, 0.3 * m.z, 0.26 * m.z)
		for k: int in range(3):
			var punta: Vector3 = _p(m, (0.28 + 0.3 * float(k)) * lado, 0.3 - 0.11 * float(k), 1.52 - 0.13 * float(k))
			var tipo: float = PIEZA_PINTURA if k == 1 else PIEZA_ACENTO
			_tetra_color(st, tipo, _p(m, 0.15 * lado, 0.0, 0.6), punta, _p(m, 0.25 * lado, 0.08, 0.86), _p(m, 0.15 * lado, -0.08, 0.86))
