class_name MundoNodriza
extends GeneradorMundo
## M5 · Vientre de Hierro (GDD §7, §12.2): interior de la nave nodriza La Fragua. Obsidiana y grafito, líneas carmesí,
## hornos de metal fundido. Raíl: corredor industrial cerrado (paredes, suelo, techo), pilares, prensas hidráulicas que
## bajan del techo y compuertas abiertas. Línea de Fundición (cerrada) = hornos encendidos en el suelo y las paredes.
## Depósito (abierta) = nave mucho más ancha y alta con pilas de contenedores. Zona (Gran Hangar): cámara enorme cerrada
## (suelo, techo y paredes con la entrada y la salida abiertas por las rutas), pilares, grúas y fragatas a medio construir
## (los gigantes: costillas y quilla); pozo de fundición. Jefe: cámara octogonal.

const ANCHO: float = 64.0
const SUELO: float = -42.0
const TECHO: float = 46.0
## Fase 12: paredes, suelo y techo del Gran Hangar a esta fracción de la zona.
const HOLGURA_HANGAR: float = 1.2


func _init() -> void:
	material_masa = &"grafito_claro"


func _caja(m: Transform3D, local: Vector3, medidas: Vector3, material: StringName) -> void:
	poner_local(m, local, medidas, &"caja", material)


func _corredor(m: Transform3D, ancho: float, suelo: float, techo: float) -> void:
	var largo: float = PASO_RAIL * 1.25
	for lado: float in [-1.0, 1.0]:
		_caja(m, Vector3(lado * (ancho + 7.0), (suelo + techo) * 0.5, 0.0), Vector3(14.0, techo - suelo + 24.0, largo), &"obsidiana")
		for y: float in [suelo + 18.0, techo - 20.0]:
			franja(Transform3D(m.basis, m * Vector3(lado * (ancho - 0.3), y, 0.0)), Vector3(0.6, 1.4, largo * 0.95), &"linea_carmesi")
	_caja(m, Vector3(0.0, suelo - 6.0, 0.0), Vector3(ancho * 2.0, 12.0, largo), &"grafito_claro")
	_caja(m, Vector3(0.0, techo + 6.0, 0.0), Vector3(ancho * 2.0, 12.0, largo), &"obsidiana")


func paso_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	match modo:
		CERRADO:
			# Línea de fundición: hornos en el suelo y bocas de horno en las paredes.
			_corredor(m, ANCHO, SUELO, TECHO)
			franja(Transform3D(m.basis, m * Vector3(0.0, SUELO + 0.3, 0.0)), Vector3(40.0, 0.5, PASO_RAIL * 0.7), &"horno")
			if n % 2 == 0:
				for lado: float in [-1.0, 1.0]:
					franja(Transform3D(m.basis, m * Vector3(lado * (ANCHO - 0.4), SUELO + 9.0, 0.0)), Vector3(0.8, 14.0, 18.0), &"horno")
		ABIERTO:
			# Depósito de ensamblaje: nave ancha con pilas de contenedores junto a las paredes.
			_corredor(m, 120.0, -50.0, 90.0)
			for lado: float in [-1.0, 1.0]:
				var alto: int = rng.randi_range(1, 4)
				for k: int in range(alto):
					_caja(m, Vector3(lado * rng.randf_range(80.0, 104.0), -50.0 + 8.0 + float(k) * 16.0, rng.randf_range(-6.0, 6.0)),
						Vector3(16.0, 16.0, 26.0), &"torre_metal" if (k + n) % 3 == 0 else &"grafito_claro")
		_:
			_corredor(m, ANCHO, SUELO, TECHO)
			if n % 2 == 0:
				for lado: float in [-1.0, 1.0]:
					# Fase 12: pegados a la pared (antes a 50 m del eje: dentro de la banda de las torretas).
					poner_local(m, Vector3(lado * (ANCHO - 3.0), (SUELO + TECHO) * 0.5, 0.0), Vector3(10.0, TECHO - SUELO, 10.0), &"prisma", &"grafito_claro")
			if n % 7 == 3:
				# Prensa hidráulica: bloque que cuelga del techo sobre el corredor.
				_caja(m, Vector3(0.0, 35.0, 0.0), Vector3(70.0, 22.0, 18.0), &"grafito_claro")
				franja(Transform3D(m.basis, m * Vector3(0.0, 23.7, 0.0)), Vector3(60.0, 0.5, 1.5), &"linea_carmesi")
			elif n % 9 == 5:
				# Compuerta abierta: hojas retraídas y dintel.
				# Fase 12: hojas más retraídas (antes llegaban a 38 m del eje, donde aparecen las torretas).
				for lado: float in [-1.0, 1.0]:
					_caja(m, Vector3(lado * 59.0, (SUELO + TECHO) * 0.5, 0.0), Vector3(10.0, TECHO - SUELO, 5.0), &"obsidiana")
					franja(Transform3D(m.basis, m * Vector3(lado * 53.7, (SUELO + TECHO) * 0.5, 0.0)), Vector3(0.6, TECHO - SUELO - 4.0, 5.4), &"linea_carmesi")
				_caja(m, Vector3(0.0, TECHO - 9.0, 0.0), Vector3(ANCHO * 2.0, 18.0, 5.0), &"obsidiana")


# --- Fase 12: decoración ------------------------------------------------------------------------------------------

## Tubería recta de `a` a `b` (diámetro `grosor`) con abrazaderas; sin colisión (va pegada a paredes y techos).
func _tuberia(a: Vector3, b: Vector3, grosor: float, material: StringName) -> void:
	var largo: float = a.distance_to(b)
	if largo < 1.0:
		return
	var base: Basis = Util3D.mirando(b - a) * Basis(Vector3.RIGHT, PI * 0.5)
	poner(Transform3D(base, (a + b) * 0.5), Vector3(grosor, largo, grosor), &"cilindro", material, Piezas.SIN_COLISION)
	# Abrazaderas cada ~45 m (una en tramos cortos).
	var abrazaderas: int = maxi(1, int(largo / 45.0))
	for k: int in range(abrazaderas):
		var p: Vector3 = a.lerp(b, (float(k) + 0.5) / float(abrazaderas))
		poner(Transform3D(base, p), Vector3(grosor * 1.3, grosor * 0.4, grosor * 1.3), &"cilindro", &"tuberia", Piezas.SIN_COLISION)


func detalle_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	var ancho: float = 120.0 if modo == ABIERTO else ANCHO
	var techo: float = 90.0 if modo == ABIERTO else TECHO
	var suelo: float = -50.0 if modo == ABIERTO else SUELO
	var largo: float = PASO_RAIL * 0.62
	if modo == CERRADO:
		# Línea de fundición: cadenas que cuelgan del techo con crisoles al rojo (sin haces de tuberías).
		if n % 2 == 1:
			for lado0: float in [-1.0, 1.0]:
				var x0: float = lado0 * rng_detalle.randf_range(30.0, 50.0)
				poner(Transform3D(m.basis, m * Vector3(x0, TECHO - 6.0, 0.0)), Vector3(0.7, 12.0, 0.7), &"cilindro", &"tuberia", Piezas.SIN_COLISION)
				poner(Transform3D(m.basis, m * Vector3(x0, TECHO - 14.0, 0.0)), Vector3(6.0, 5.0, 6.0), &"cilindro", &"grafito_claro", Piezas.SIN_COLISION)
				poner(Transform3D(m.basis, m * Vector3(x0, TECHO - 11.4, 0.0)), Vector3(4.6, 0.3, 4.6), &"cilindro", &"horno", Piezas.SIN_COLISION)
		return
	# Haces de tuberías a lo largo de las paredes y del techo.
	for lado: float in [-1.0, 1.0]:
		for k: int in range(2):
			var y: float = techo - 6.0 - float(k) * 3.4
			_tuberia(m * Vector3(lado * (ancho - 2.2 - float(k) * 0.4), y, -largo), m * Vector3(lado * (ancho - 2.2 - float(k) * 0.4), y, largo),
				2.2 - float(k) * 0.6, &"tuberia_cobre" if k == 0 else &"tuberia")
		_tuberia(m * Vector3(lado * (ancho - 1.8), suelo + 4.0, -largo), m * Vector3(lado * (ancho - 1.8), suelo + 4.0, largo), 3.0, &"tuberia")
	if n % 3 == 1:
		# Luces de alerta giratorias (latido) en las paredes.
		for lado2: float in [-1.0, 1.0]:
			franja(Transform3D(m.basis, m * Vector3(lado2 * (ancho - 0.6), techo - 14.0, 0.0)), Vector3(1.0, 1.6, 1.6), &"alerta_roja" if n % 2 == 0 else &"alerta_ambar")
	if n % 4 == 1 and modo != CERRADO:
		# Ventilador en el techo (maquinaria en movimiento).
		var pivote: Transform3D = Transform3D(m.basis * Basis(Vector3.RIGHT, PI * 0.5), m * Vector3(rng_detalle.randf_range(-20.0, 20.0), techo - 1.5, 0.0))
		rotor(pivote, 4, 13.0, 4.0, DatosDecoracion.GIRO_VENTILADOR, &"grafito_claro", &"tuberia")
	if n % 2 == 0 and rng_detalle.randf() < densidad:
		# Vapor que escapa cerca del techo.
		var lado3: float = -1.0 if rng_detalle.randf() < 0.5 else 1.0
		poner(Transform3D(m.basis, m * Vector3(lado3 * (ancho - 12.0), techo - 10.0, rng_detalle.randf_range(-10.0, 10.0))),
			Vector3(18.0, 9.0, 16.0), &"nube", &"vapor", Piezas.SIN_COLISION)


func detalle_arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	var m: Vector3 = medio(tramo)
	var borde: Vector3 = m * HOLGURA_HANGAR
	# Ventiladores gigantes en las paredes laterales (giran) y luces de alerta.
	for lado: float in [-1.0, 1.0]:
		for z: float in [-0.5, 0.5]:
			var p: Vector3 = Vector3(lado * (borde.x - 2.0), borde.y * 0.35, z * borde.z)
			var pivote: Transform3D = Transform3D(b * Basis(Vector3.UP, PI * 0.5), tramo.aglobal(p))
			if rotor(pivote, 5, 46.0, 10.0, DatosDecoracion.GIRO_VENTILADOR * 0.5, &"grafito_claro", &"obsidiana") >= 0:
				franja(Transform3D(b, tramo.aglobal(p + Vector3(-lado * 0.6, 54.0, 0.0))), Vector3(0.8, 3.0, 30.0), &"alerta_ambar")
		# Tuberías gruesas a lo largo de las paredes.
		for k: int in range(3):
			var y: float = -borde.y + 30.0 + float(k) * 9.0
			_tuberia(tramo.aglobal(Vector3(lado * (borde.x - 4.0 - float(k)), y, -borde.z)), tramo.aglobal(Vector3(lado * (borde.x - 4.0 - float(k)), y, borde.z)),
				5.0 - float(k), &"tuberia_cobre" if k == 1 else &"tuberia")
	# Lámparas colgadas del techo (pozos de luz cálida) y vapor del suelo.
	for i: int in range(cuantas(16.0)):
		var p2: Vector3 = Vector3(rng_detalle.randf_range(-borde.x, borde.x) * 0.9, borde.y - 2.0, rng_detalle.randf_range(-borde.z, borde.z) * 0.9)
		poner(Transform3D(b, tramo.aglobal(p2 - Vector3(0.0, 9.0, 0.0))), Vector3(0.6, 18.0, 0.6), &"cilindro", &"tuberia", Piezas.SIN_COLISION)
		poner(Transform3D(b, tramo.aglobal(p2 - Vector3(0.0, 18.5, 0.0))), Vector3(8.0, 1.2, 8.0), &"cilindro", &"horno", Piezas.SIN_COLISION)
	for i: int in range(cuantas(10.0)):
		var p3: Vector3 = Vector3(rng_detalle.randf_range(-borde.x, borde.x) * 0.85, -borde.y + 14.0, rng_detalle.randf_range(-borde.z, borde.z) * 0.85)
		poner(Transform3D(b, tramo.aglobal(p3)), Vector3(40.0, 26.0, 36.0), &"nube", &"vapor", Piezas.SIN_COLISION)
	# Balizas en las fragatas a medio construir.
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		for k: float in [-1.0, 1.0]:
			franja(Transform3D(b, c + b.z * k * g.w * 1.1 + b.y * g.w * 0.39), Vector3(2.0, 2.0, 2.0), &"alerta_roja")


func detalle_jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	for i: int in range(8):
		var angulo: float = TAU * (float(i) + 0.5) / 8.0
		var radial: Vector3 = b * Vector3(cos(angulo), 0.0, sin(angulo))
		franja(Transform3D(Util3D.mirando(radial), tramo.centro + radial * (r * 1.12 - 0.6) + b.y * r * 0.3), Vector3(6.0, 2.0, 0.6), &"alerta_roja")


## Fragata a medio construir: quilla, costillas en U y planchas sueltas (eje largo = -Z de la zona).
func _fragata(tramo: TramoArena, c: Vector3, r: float) -> void:
	var b: Basis = tramo.base
	var largo: float = r * 2.2
	viga(c - b.y * r * 0.35 + b.z * largo * 0.5, c - b.y * r * 0.35 - b.z * largo * 0.5, Vector2(14.0, 10.0), &"grafito_claro")
	var costillas: int = 7
	for i: int in range(costillas):
		var z: float = -largo * 0.5 + largo * (float(i) + 0.5) / float(costillas)
		var centro: Vector3 = c + b.z * z
		for lado: float in [-1.0, 1.0]:
			poner(Transform3D(b, centro + b.x * lado * r * 0.45), Vector3(6.0, r * 0.7, 8.0), &"caja", &"torre_metal")
		poner(Transform3D(b, centro + b.y * r * 0.35), Vector3(r * 0.9, 6.0, 8.0), &"caja", &"torre_metal")
		if i % 2 == 0:
			franja(Transform3D(b, centro + b.y * r * 0.35 - b.y * 3.4), Vector3(r * 0.6, 0.5, 1.2), &"linea_carmesi")
	poner(Transform3D(b, c + b.y * r * 0.4 + b.z * largo * 0.2), Vector3(r * 0.95, 4.0, largo * 0.35), &"caja", &"obsidiana")


func arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	var m: Vector3 = medio(tramo)
	var paso: float = 160.0
	# Más allá del borde de la zona (fracción 1): el giro asistido actúa antes de tocar techo o paredes. Fase 12: 1,08 →
	# HOLGURA_HANGAR (el bot raspaba techo y paredes al volver del límite).
	var borde: Vector3 = m * HOLGURA_HANGAR
	# Suelo y techo.
	var x: float = -borde.x
	while x <= borde.x + 1.0:
		var z: float = -borde.z
		while z <= borde.z + 1.0:
			poner(Transform3D(b, tramo.aglobal(Vector3(x, -borde.y - 10.0, z))), Vector3(paso + 2.0, 20.0, paso + 2.0), &"caja", &"grafito_claro")
			poner(Transform3D(b, tramo.aglobal(Vector3(x, borde.y + 10.0, z))), Vector3(paso + 2.0, 20.0, paso + 2.0), &"caja", &"obsidiana")
			z += paso
		franja(Transform3D(b, tramo.aglobal(Vector3(x, -borde.y + 0.3, 0.0))), Vector3(2.0, 0.5, borde.z * 2.0), &"linea_carmesi")
		x += paso
	# Paredes (las rutas de entrada y salida les abren el paso).
	for lado: float in [-1.0, 1.0]:
		var y: float = -borde.y + paso * 0.5
		while y < borde.y + paso * 0.5:
			var t: float = -borde.z
			while t <= borde.z + 1.0:
				poner(Transform3D(b, tramo.aglobal(Vector3(lado * (borde.x + 10.0), y, t))), Vector3(20.0, paso + 2.0, paso + 2.0), &"caja", &"obsidiana")
				t += paso
			var s: float = -borde.x
			while s <= borde.x + 1.0:
				poner(Transform3D(b, tramo.aglobal(Vector3(s, y, lado * (borde.z + 10.0)))), Vector3(paso + 2.0, paso + 2.0, 20.0), &"caja", &"obsidiana")
				s += paso
			y += paso
		franja(Transform3D(b, tramo.aglobal(Vector3(lado * (borde.x - 0.4), 0.0, 0.0))), Vector3(0.6, 2.0, borde.z * 2.0), &"linea_carmesi")
	# Pilares, grúas y fragatas.
	for i: int in range(8):
		var p: Vector3 = Vector3(rng.randf_range(-borde.x, borde.x) * 0.85, 0.0, rng.randf_range(-borde.z, borde.z) * 0.85)
		poner(Transform3D(b, tramo.aglobal(p)), Vector3(36.0, borde.y * 2.0, 36.0), &"prisma", &"grafito_claro")
		if i < 3:
			var brazo: Vector3 = Vector3(p.x, borde.y - 30.0, p.z)
			viga(tramo.aglobal(brazo), tramo.aglobal(brazo + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * 220.0),
				Vector2(10.0, 12.0), &"torre_metal")
	for g: Vector4 in tramo.datos.get("gigantes", []):
		_fragata(tramo, tramo.aglobal(Vector3(g.x, g.y, g.z)), g.w)
	# Pozo de fundición en el centro del suelo.
	poner(Transform3D(b, tramo.aglobal(Vector3(0.0, -borde.y + 1.0, 120.0))), Vector3(160.0, 2.0, 90.0), &"caja", &"horno", Piezas.SIN_COLISION)
	luz(tramo.aglobal(Vector3(0.0, -borde.y + 40.0, 120.0)), Paleta.HORNO, 180.0)


func jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	var lado_oct: float = 2.0 * r * 1.12 * tan(PI / 8.0)
	for i: int in range(8):
		var angulo: float = TAU * float(i) / 8.0
		var radial: Vector3 = b * Vector3(cos(angulo), 0.0, sin(angulo))
		var giro: Basis = Util3D.mirando(radial)
		for k: int in range(-2, 3):
			var p: Vector3 = tramo.centro + radial * (r * 1.12 + 10.0) + b.y * float(k) * r * 0.55
			poner(Transform3D(giro, p), Vector3(lado_oct + 4.0, r * 0.56, 20.0), &"caja", &"obsidiana")
		franja(Transform3D(giro, tramo.centro + radial * (r * 1.12 - 0.4)), Vector3(lado_oct * 0.9, 1.5, 0.6), &"linea_carmesi")
	for y: float in [-1.0, 1.0]:
		var x: float = -r * 1.2
		while x <= r * 1.2:
			var z: float = -r * 1.2
			while z <= r * 1.2:
				poner(Transform3D(b, tramo.centro + b * Vector3(x, y * (r * 1.05 + 10.0), z)), Vector3(202.0, 20.0, 202.0), &"caja",
					&"grafito_claro" if y < 0.0 else &"obsidiana")
				z += 200.0
			x += 200.0
