class_name MundoCanon
extends GeneradorMundo
## M2 · Garganta de Ocre (GDD §7, §12.2): cañones del planeta árido Kaelor. Paredes de arenisca en tres estratos
## escalonados (oscura abajo, clara arriba), suelo, puentes de la Forja con línea carmesí y arcos de roca.
## Raíl: el cañón principal. Lecho Seco (cerrado) = suelo muy bajo y puentes bajos seguidos. Cresta Alta (abierta) =
## cresta expuesta sin paredes con mesetas a lo lejos. Zona (Cuenca de los Monolitos): suelo, acantilados en los bordes
## este y oeste, mesetas (los gigantes: columnas de bloques con arcos donde pasa una ruta), monolitos y peñascos.
## Jefe: muro de la presa al frente y paredes del cañón a los lados.

const PARED_X: float = 60.0
const ESTRATOS: Array[Vector3] = [Vector3(-70.0, 30.0, 0.0), Vector3(30.0, 120.0, 6.0), Vector3(120.0, 230.0, 14.0)]
const MATERIALES: Array[StringName] = [&"arenisca_oscura", &"arenisca", &"arenisca_clara"]


func _init() -> void:
	material_masa = &"arenisca_oscura"


func _bloque_local(m: Transform3D, local: Vector3, medidas: Vector3, material: StringName) -> void:
	poner_local(m, local, medidas, StringName("bloque_%d" % rng.randi_range(0, 2)), material)


func _suelo(m: Transform3D, arriba: float, ancho: float) -> void:
	_bloque_local(m, Vector3(rng.randf_range(-6.0, 6.0), arriba - 12.0, 0.0), Vector3(ancho, 24.0, PASO_RAIL * 1.35), &"arenisca_oscura")


func _pared(m: Transform3D, lado: float, x: float, estratos: int) -> void:
	for i: int in range(estratos):
		var e: Vector3 = ESTRATOS[i]
		var dentro: float = x + e.z + rng.randf_range(0.0, 8.0)
		_bloque_local(m, Vector3(lado * (dentro + 20.0), (e.x + e.y) * 0.5, 0.0), Vector3(40.0, e.y - e.x, PASO_RAIL * 1.4), MATERIALES[i])


func paso_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	match modo:
		CERRADO:
			# Lecho seco: suelo a ras, paredes y puentes bajos cada pocos pasos.
			_suelo(m, -24.0, 150.0)
			for lado: float in [-1.0, 1.0]:
				_pared(m, lado, PARED_X, 3)
			if n % 3 == 0:
				_bloque_local(m, Vector3(0.0, 31.0, 0.0), Vector3(150.0, 12.0, 16.0), &"arenisca")
		ABIERTO:
			# Cresta expuesta: espinazo de roca bajo la nave y mesetas lejanas.
			_suelo(m, -40.0, 90.0)
			_bloque_local(m, Vector3(0.0, -95.0, 0.0), Vector3(160.0, 80.0, PASO_RAIL * 1.3), &"arenisca_oscura")
			if n % 4 == 1:
				var lado2: float = -1.0 if n % 8 == 1 else 1.0
				var alto: float = rng.randf_range(140.0, 240.0)
				_bloque_local(m, Vector3(lado2 * rng.randf_range(190.0, 320.0), -120.0 + alto * 0.5, 0.0),
					Vector3(rng.randf_range(70.0, 120.0), alto, rng.randf_range(70.0, 120.0)), MATERIALES[rng.randi_range(0, 2)])
		_:
			_suelo(m, -46.0, 160.0)
			for lado: float in [-1.0, 1.0]:
				_pared(m, lado, PARED_X + rng.randf_range(0.0, 6.0), 3)
			if n % 11 == 5:
				# Puente de la Forja.
				poner_local(m, Vector3(0.0, 42.0, 0.0), Vector3(150.0, 8.0, 14.0), &"caja", &"torre_metal")
				franja(Transform3D(m.basis, m * Vector3(0.0, 37.7, 0.0)), Vector3(130.0, 0.5, 2.0), &"linea_carmesi")
			elif n % 17 == 9:
				# Arco natural de roca.
				_bloque_local(m, Vector3(0.0, 80.0, 0.0), Vector3(170.0, 24.0, 34.0), &"arenisca")


func arena(tramo: TramoArena) -> void:
	var m: Vector3 = medio(tramo)
	var suelo_y: float = -m.y * 1.04
	var b: Basis = tramo.base
	# Suelo en losas.
	var x: float = -m.x * 1.25
	while x <= m.x * 1.25:
		var z: float = -m.z * 1.25
		while z <= m.z * 1.25:
			bloque(tramo.aglobal(Vector3(x, suelo_y - 16.0, z)), Vector3(230.0, 32.0, 230.0), &"arenisca_oscura", b)
			z += 220.0
		x += 220.0
	# Acantilados este y oeste.
	for lado: float in [-1.0, 1.0]:
		var z2: float = -m.z * 1.2
		while z2 <= m.z * 1.2:
			for i: int in range(3):
				var e: Vector3 = ESTRATOS[i] * 1.6
				var cx: float = lado * (m.x * 0.74 + 60.0 + e.z * 2.0)
				bloque(tramo.aglobal(Vector3(cx, suelo_y + (e.y - e.x) * 0.5 + e.x + 112.0, z2)),
					Vector3(120.0, e.y - e.x, 130.0), MATERIALES[i], b)
			z2 += 120.0
	# Mesetas (gigantes): columnas de bloques del suelo a la cima.
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var cima: float = g.y + g.w * 0.95
		for ix: int in range(-1, 2):
			for iz: int in range(-1, 2):
				var cx2: float = g.x + float(ix) * g.w * 0.55
				var cz: float = g.z + float(iz) * g.w * 0.55
				var y: float = suelo_y
				var k: int = 0
				while y < cima - float(absi(ix) + absi(iz)) * 18.0:
					bloque(tramo.aglobal(Vector3(cx2, y + 24.0, cz)), Vector3(g.w * 0.62, 48.0, g.w * 0.62), MATERIALES[mini(k >> 1, 2)], b)
					y += 46.0
					k += 1
	# Monolitos y peñascos.
	for i: int in range(24):
		var alto: float = rng.randf_range(70.0, 200.0)
		var p: Vector3 = Vector3(rng.randf_range(-m.x, m.x) * 0.7, suelo_y + alto * 0.5, rng.randf_range(-m.z, m.z))
		poner(Transform3D(b * Basis(Vector3.UP, rng.randf() * TAU), tramo.aglobal(p)), Vector3(rng.randf_range(16.0, 30.0), alto, rng.randf_range(16.0, 30.0)),
			&"prisma", MATERIALES[rng.randi_range(0, 2)])
	for i: int in range(36):
		var r: float = rng.randf_range(8.0, 22.0)
		bloque(tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x), suelo_y + r * 0.4, rng.randf_range(-m.z, m.z))), Vector3.ONE * r * 2.0,
			MATERIALES[rng.randi_range(0, 1)], b)
	for i: int in range(8):
		var p2: Vector3 = Vector3(rng.randf_range(-m.x, m.x), suelo_y + rng.randf_range(30.0, 90.0), rng.randf_range(-m.z, m.z))
		poner(Transform3D(b, tramo.aglobal(p2)), Vector3(260.0, 50.0, 220.0), &"nube", &"nube_ambar", Piezas.SIN_COLISION)


# --- Fase 12: decoración ------------------------------------------------------------------------------------------

## Racimo de cristales que brota de `base` (punto en el suelo o la pared) hacia `arriba`.
func _cristales(base: Vector3, arriba: Basis, tam: float, material: StringName) -> void:
	for k: int in range(cuantas(4.0) + 1):
		var giro: Basis = arriba * Basis.from_euler(Vector3(rng_detalle.randf_range(-0.55, 0.55), rng_detalle.randf() * TAU, rng_detalle.randf_range(-0.55, 0.55)))
		var alto: float = tam * rng_detalle.randf_range(0.5, 1.0)
		poner(Transform3D(giro, base + giro.y * alto * 0.4 + arriba.x * rng_detalle.randf_range(-1.0, 1.0) * tam * 0.3),
			Vector3(alto * 0.3, alto, alto * 0.3), &"cristal", material, Piezas.SIN_COLISION)


## Matorral seco: tres púas bajas y oscuras.
func _matorral(base: Vector3, arriba: Basis, tam: float) -> void:
	for k: int in range(3):
		var giro: Basis = arriba * Basis.from_euler(Vector3(rng_detalle.randf_range(-0.5, 0.5), rng_detalle.randf() * TAU, rng_detalle.randf_range(-0.5, 0.5)))
		poner(Transform3D(giro, base + giro.y * tam * 0.4), Vector3(tam * 0.5, tam, tam * 0.5), &"piramide", &"matorral", Piezas.SIN_COLISION)


func detalle_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	var arriba: Basis = m.basis
	var suelo: float = -46.0 if modo == TRONCO else (-24.0 if modo == CERRADO else -40.0)
	if modo == ABIERTO:
		# Cresta expuesta: agujas bajas talladas por el viento a los lados del espinazo (sin matorral: aquí no crece).
		for i: int in range(cuantas(1.0)):
			var lado0: float = -1.0 if rng_detalle.randf() < 0.5 else 1.0
			var alto0: float = rng_detalle.randf_range(8.0, 20.0)
			poner(Transform3D(arriba * Basis(Vector3.UP, rng_detalle.randf() * TAU), m * Vector3(lado0 * rng_detalle.randf_range(54.0, 80.0), suelo + alto0 * 0.5,
				rng_detalle.randf_range(-14.0, 14.0))), Vector3(5.0, alto0, 5.0), &"piramide", &"arenisca_clara", Piezas.SIN_COLISION)
		return
	# Peñascos y matorrales en el lecho del cañón (por debajo del corredor).
	for i: int in range(cuantas(1.5)):
		var x: float = rng_detalle.randf_range(-58.0, 58.0)
		var r: float = rng_detalle.randf_range(2.0, 6.0)
		bloque(m * Vector3(x, suelo + r * 0.5, rng_detalle.randf_range(-16.0, 16.0)), Vector3(r * 2.2, r * 1.4, r * 1.8), &"arenisca_oscura", arriba)
	for i: int in range(cuantas(0.7 if modo == TRONCO else 1.2)):
		_matorral(m * Vector3(rng_detalle.randf_range(-58.0, 58.0), suelo, rng_detalle.randf_range(-16.0, 16.0)), arriba, rng_detalle.randf_range(1.5, 3.0))
	if n % 3 == 1:
		# Vetas de cristal rosado en el pie de las paredes.
		var lado: float = -1.0 if n % 6 == 1 else 1.0
		_cristales(m * Vector3(lado * PARED_X, suelo + 2.0, rng_detalle.randf_range(-12.0, 12.0)), arriba * Basis(Vector3.BACK, lado * 0.5),
			rng_detalle.randf_range(5.0, 9.0), &"cristal_rosa")
	if modo == TRONCO and n % 4 == 3:
		# Agujas de roca (hoodoos) en el borde del cañón.
		for lado2: float in [-1.0, 1.0]:
			var alto: float = rng_detalle.randf_range(50.0, 110.0)
			var p: Vector3 = Vector3(lado2 * rng_detalle.randf_range(95.0, 150.0), 230.0 + alto * 0.5 - 10.0, rng_detalle.randf_range(-10.0, 10.0))
			poner(Transform3D(arriba * Basis(Vector3.UP, rng_detalle.randf() * TAU), m * p), Vector3(18.0, alto, 18.0), &"prisma",
				MATERIALES[rng_detalle.randi_range(1, 2)])
			bloque(m * (p + Vector3(0.0, alto * 0.5 + 6.0, 0.0)), Vector3(30.0, 12.0, 26.0), &"arenisca_oscura", arriba)


func detalle_arena(tramo: TramoArena) -> void:
	var m: Vector3 = medio(tramo)
	var b: Basis = tramo.base
	var suelo_y: float = -m.y * 1.04
	# Racimos de cristal, peñascos y matorral por el suelo de la cuenca.
	for i: int in range(cuantas(30.0)):
		var p: Vector3 = Vector3(rng_detalle.randf_range(-m.x, m.x), suelo_y, rng_detalle.randf_range(-m.z, m.z))
		_cristales(tramo.aglobal(p), b, rng_detalle.randf_range(6.0, 16.0), &"cristal_rosa" if i % 3 != 0 else &"cristal_oro")
	for i: int in range(cuantas(60.0)):
		var p2: Vector3 = Vector3(rng_detalle.randf_range(-m.x, m.x) * 1.1, suelo_y, rng_detalle.randf_range(-m.z, m.z) * 1.1)
		if i % 2 == 0:
			_matorral(tramo.aglobal(p2), b, rng_detalle.randf_range(2.0, 4.0))
		else:
			var r: float = rng_detalle.randf_range(2.0, 5.0)
			bloque(tramo.aglobal(p2 + Vector3(0.0, r * 0.5, 0.0)), Vector3(r * 2.2, r * 1.4, r * 1.8), MATERIALES[rng_detalle.randi_range(0, 1)], b)
	# Arcos naturales en el borde (fondo con profundidad).
	for i: int in range(cuantas(4.0)):
		var lado: float = -1.0 if i % 2 == 0 else 1.0
		var c: Vector3 = Vector3(lado * m.x * rng_detalle.randf_range(0.55, 0.7), suelo_y, rng_detalle.randf_range(-m.z, m.z) * 0.9)
		var alto: float = rng_detalle.randf_range(90.0, 150.0)
		for pata: float in [-1.0, 1.0]:
			poner(Transform3D(b, tramo.aglobal(c + Vector3(0.0, alto * 0.5, pata * 45.0))), Vector3(24.0, alto, 22.0), &"bloque_2", &"arenisca")
		poner(Transform3D(b, tramo.aglobal(c + Vector3(0.0, alto + 10.0, 0.0))), Vector3(28.0, 22.0, 122.0), &"bloque_0", &"arenisca_clara")


func jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	var suelo_y: float = -r * 1.02
	# Muro de la presa al frente (-Z) con líneas carmesí.
	var x: float = -r * 1.3
	while x <= r * 1.3:
		var y: float = suelo_y
		while y < r * 0.55:
			poner(Transform3D(b, tramo.aglobal(Vector3(x, y + 50.0, -r * 1.18))), Vector3(122.0, 100.0, 40.0), &"caja", &"mina_metal")
			y += 100.0
		franja(Transform3D(b, tramo.aglobal(Vector3(x, r * 0.2, -r * 1.18 + 20.5))), Vector3(110.0, 1.0, 0.5), &"linea_carmesi")
		x += 120.0
	# Paredes del cañón a los lados y suelo.
	for lado: float in [-1.0, 1.0]:
		var z: float = -r * 1.2
		while z <= r * 1.2:
			for i: int in range(3):
				var e: Vector3 = ESTRATOS[i] * 1.4
				bloque(tramo.aglobal(Vector3(lado * (r * 1.15 + 60.0 + e.z * 2.0), suelo_y + e.x + 98.0 + (e.y - e.x) * 0.5, z)),
					Vector3(120.0, e.y - e.x, 125.0), MATERIALES[i], b)
			z += 120.0
	var x2: float = -r * 1.3
	while x2 <= r * 1.3:
		var z2: float = -r * 1.3
		while z2 <= r * 1.3:
			bloque(tramo.aglobal(Vector3(x2, suelo_y - 16.0, z2)), Vector3(225.0, 32.0, 225.0), &"arenisca_oscura", b)
			z2 += 220.0
		x2 += 220.0
