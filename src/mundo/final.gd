class_name MundoFinal
extends GeneradorMundo
## M6 · Horizonte Cero (GDD §7, §12.2): corona solar de Helión y núcleo de ÁBACO-0. Poliedros negros con filigrana
## dorada, plasma y cristal energético. Raíl: poliedros flotantes, marcos de filigrana alrededor del corredor y
## llamaradas de plasma a lo lejos. Anillo de Enfriamiento (cerrada) y el escape final ("estilo": &"cerrado") =
## conducto de paneles negros con vetas doradas. Cresta Solar (abierta) = columnas de plasma y pocos poliedros.
## Zona (Corona del Reactor): torres colectoras (los gigantes: pilas de poliedros con anillos dorados), puentes de cristal,
## la megaesfera al fondo. Jefe: anillo de poliedros y aros dorados alrededor del núcleo.

const OCTAEDROS: Array[StringName] = [&"octaedro"]


func _init() -> void:
	material_masa = &"poliedro_negro"


func _poliedro(c: Vector3, tam: float) -> void:
	var giro: Basis = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
	poner(Transform3D(giro, c), Vector3.ONE * tam, &"octaedro", &"poliedro_negro", Piezas.ESFERA)


func _plasma(a: Vector3, b: Vector3, grosor: float) -> void:
	var partes: int = maxi(1, ceili(a.distance_to(b) / 50.0))
	for k: int in range(partes):
		var p: Vector3 = a.lerp(b, (float(k) + 0.5) / float(partes))
		franja(Transform3D(Util3D.mirando(b - a), p), Vector3(grosor, grosor, a.distance_to(b) / float(partes) + 0.2), &"plasma")


func paso_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	match modo:
		CERRADO:
			var largo: float = PASO_RAIL * 1.25
			for lado: float in [-1.0, 1.0]:
				poner_local(m, Vector3(lado * 66.0, 0.0, 0.0), Vector3(12.0, 104.0, largo), &"caja", &"poliedro_negro")
				poner_local(m, Vector3(0.0, lado * 46.0, 0.0), Vector3(132.0, 12.0, largo), &"caja", &"poliedro_negro")
				franja(Transform3D(m.basis, m * Vector3(lado * 59.7, lado * 24.0, 0.0)), Vector3(0.6, 1.2, largo * 0.9), &"filigrana_oro")
			if n % 3 == 0:
				for lado: float in [-1.0, 1.0]:
					franja(Transform3D(m.basis, m * Vector3(lado * 59.7, 0.0, 0.0)), Vector3(0.6, 70.0, 1.2), &"filigrana_oro")
				_poliedro(m * Vector3(-50.0, 34.0, 0.0), 22.0)
		ABIERTO:
			if n % 3 == 0:
				var lado2: float = -1.0 if n % 6 == 0 else 1.0
				var base: Vector3 = m * Vector3(lado2 * rng.randf_range(200.0, 300.0), -220.0, 0.0)
				_plasma(base, base + m.basis.y * 420.0, 10.0)
			if n % 2 == 1:
				_poliedro(m * Vector3(rng.randf_range(-1.0, 1.0) * 180.0, rng.randf_range(-80.0, 80.0), 0.0), rng.randf_range(20.0, 40.0))
		_:
			var lado3: float = -1.0 if rng.randf() < 0.5 else 1.0
			_poliedro(m * Vector3(lado3 * rng.randf_range(85.0, 230.0), rng.randf_range(-90.0, 90.0), 0.0), rng.randf_range(24.0, 60.0))
			if n % 5 == 0:
				for lado: float in [-1.0, 1.0]:
					franja(Transform3D(m.basis, m * Vector3(lado * 62.0, 0.0, 0.0)), Vector3(2.0, 90.0, 2.0), &"filigrana_oro")
					franja(Transform3D(m.basis, m * Vector3(0.0, lado * 44.0, 0.0)), Vector3(126.0, 2.0, 2.0), &"filigrana_oro")
			if n % 8 == 4:
				var c: Vector3 = m * Vector3(-lado3 * rng.randf_range(240.0, 340.0), 0.0, 0.0)
				var radio: float = rng.randf_range(90.0, 150.0)
				var previo: Vector3 = c + m.basis.y * -radio
				for i: int in range(1, 7):
					var angulo: float = PI * float(i) / 6.0
					var p: Vector3 = c + m.basis.y * -cos(angulo) * radio + m.basis.x * sin(angulo) * radio * 0.6 * -lado3
					_plasma(previo, p, 6.0)
					previo = p


func arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	var centros: Array[Vector3] = []
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		centros.append(c)
		# Torre colectora: pila de poliedros y aros dorados.
		for k: int in range(-2, 3):
			_poliedro(c + b.y * float(k) * g.w * 0.5, g.w * (0.75 - absf(float(k)) * 0.1))
		for k: int in range(-1, 2):
			var aro: Vector3 = c + b.y * (float(k) * g.w * 0.5 + g.w * 0.25)
			for i: int in range(12):
				var angulo: float = TAU * float(i) / 12.0
				var radial: Vector3 = b * Vector3(cos(angulo), 0.0, sin(angulo))
				var tangente: Vector3 = b * Vector3(-sin(angulo), 0.0, cos(angulo))
				franja(Transform3D(Basis(radial, b.y, tangente), aro + radial * g.w * 0.62), Vector3(2.0, 2.0, TAU * g.w * 0.62 / 12.0), &"filigrana_oro")
		_plasma(c + b.y * g.w * 1.2, c + b.y * g.w * 2.6, 6.0)
	# Puentes de cristal energético entre torres.
	for i: int in range(centros.size()):
		var j: int = (i + 1) % centros.size()
		if i != j:
			var a: Vector3 = centros[i]
			var e: Vector3 = centros[j]
			var partes: int = maxi(1, ceili(a.distance_to(e) / 60.0))
			for k: int in range(partes):
				franja(Transform3D(Util3D.mirando(e - a), a.lerp(e, (float(k) + 0.5) / float(partes))),
					Vector3(8.0, 0.8, a.distance_to(e) / float(partes) + 0.2), &"cristal_energia")
	var m: Vector3 = medio(tramo)
	# Megaesfera al fondo y poliedros sueltos.
	cumulo(tramo.aglobal(Vector3(-m.x * 0.45, 0.0, -m.z * 1.2)), 260.0, OCTAEDROS, &"poliedro_negro")
	for i: int in range(25):
		_poliedro(tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x), rng.randf_range(-m.y, m.y), rng.randf_range(-m.z, m.z))), rng.randf_range(12.0, 36.0))
	for i: int in range(6):
		var p: Vector3 = tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x) * 1.2, -m.y * 1.2, rng.randf_range(-m.z, m.z) * 1.2))
		_plasma(p, p + b.y * 500.0 + b.x * rng.randf_range(-80.0, 80.0), 12.0)


# --- Fase 12: decoración ------------------------------------------------------------------------------------------

## Anillo dorado que gira alrededor de `pivote` (eje Z): segmentos de filigrana con un hueco, sin colisión.
func _aro_giratorio(pivote: Transform3D, radio: float, grosor: float, vel: float) -> void:
	var indice: int = girador(pivote, radio, vel, grosor * 2.0, true)
	var n: int = 20
	for i: int in range(n):
		if i % 7 == 6:
			continue
		var angulo: float = TAU * (float(i) + 0.5) / float(n)
		var radial: Vector3 = Vector3(cos(angulo), sin(angulo), 0.0)
		var tangente: Vector3 = Vector3(-sin(angulo), cos(angulo), 0.0)
		pieza_giratoria(indice, Transform3D(Basis(radial, Vector3.FORWARD, tangente), radial * radio),
			Vector3(grosor, grosor, TAU * radio / float(n) * 0.92), &"caja", &"filigrana_oro")


## Esquirla de obsidiana con filo dorado que flota.
func _esquirla(c: Vector3, tam: float) -> void:
	var giro: Basis = Basis.from_euler(Vector3(rng_detalle.randf(), rng_detalle.randf(), rng_detalle.randf()) * TAU)
	poner(Transform3D(giro, c), Vector3(tam * 0.35, tam, tam * 0.35), &"cristal", &"poliedro_negro", Piezas.SIN_COLISION)


func detalle_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	for i: int in range(cuantas(2.0)):
		var lado: float = -1.0 if rng_detalle.randf() < 0.5 else 1.0
		_esquirla(m * Vector3(lado * rng_detalle.randf_range(62.0, 200.0), rng_detalle.randf_range(-90.0, 90.0), rng_detalle.randf_range(-16.0, 16.0)),
			rng_detalle.randf_range(3.0, 9.0))
	if modo == CERRADO and n % 2 == 0:
		# Venas de energía que laten en las paredes del conducto.
		for lado2: float in [-1.0, 1.0]:
			franja(Transform3D(m.basis, m * Vector3(lado2 * 59.7, -24.0, 0.0)), Vector3(0.6, 0.8, PASO_RAIL * 0.9), &"latido_oro")
	if modo == TRONCO and n % 6 == 3 and rng_detalle.randf() < densidad:
		# Aro de energía girando lejos, alrededor de un poliedro.
		var lado3: float = -1.0 if n % 12 == 3 else 1.0
		var c: Vector3 = m * Vector3(lado3 * rng_detalle.randf_range(170.0, 260.0), rng_detalle.randf_range(-40.0, 60.0), 0.0)
		var giro: Basis = m.basis * Basis.from_euler(Vector3(rng_detalle.randf_range(-0.8, 0.8), rng_detalle.randf() * TAU, 0.0))
		_aro_giratorio(Transform3D(giro, c), rng_detalle.randf_range(30.0, 50.0), 1.2, rng_detalle.randf_range(0.2, 0.5) * (-1.0 if n % 2 == 0 else 1.0))
	if modo == ABIERTO and n % 4 == 1:
		poner(Transform3D(m.basis, m * Vector3((-1.0 if n % 8 == 1 else 1.0) * rng_detalle.randf_range(160.0, 300.0), -120.0, 0.0)),
			Vector3(220.0, 70.0, 180.0), &"nube", &"plasma_niebla", Piezas.SIN_COLISION)


func detalle_arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		# Dos aros giratorios inclinados alrededor de cada torre colectora.
		for k: int in range(2):
			var giro: Basis = b * Basis(Vector3.RIGHT, PI * 0.5 + (0.35 if k == 0 else -0.35)) * Basis(Vector3.BACK, float(k))
			_aro_giratorio(Transform3D(giro, c + b.y * g.w * (0.6 if k == 0 else -0.3)), g.w * (1.0 + 0.2 * float(k)), 1.4,
				0.25 * (1.0 if k == 0 else -1.4))
		for i: int in range(cuantas(10.0)):
			var angulo: float = rng_detalle.randf() * TAU
			_esquirla(c + b * Vector3(cos(angulo), rng_detalle.randf_range(-1.0, 1.0), sin(angulo)) * g.w * rng_detalle.randf_range(1.3, 1.7),
				rng_detalle.randf_range(4.0, 10.0))
	var m: Vector3 = medio(tramo)
	for i: int in range(cuantas(5.0)):
		var p: Vector3 = Vector3(rng_detalle.randf_range(-m.x, m.x), -m.y * rng_detalle.randf_range(0.9, 1.2), rng_detalle.randf_range(-m.z, m.z))
		poner(Transform3D(b, tramo.aglobal(p)), Vector3(320.0, 80.0, 280.0), &"nube", &"plasma_niebla", Piezas.SIN_COLISION)


func detalle_jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	_aro_giratorio(Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), tramo.centro), r * 1.35, 4.0, 0.12)
	for i: int in range(cuantas(30.0)):
		var angulo: float = rng_detalle.randf() * TAU
		_esquirla(tramo.centro + b * Vector3(cos(angulo), rng_detalle.randf_range(-0.4, 0.4), sin(angulo)) * r * rng_detalle.randf_range(1.25, 1.5),
			rng_detalle.randf_range(5.0, 14.0))


func jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	for i: int in range(16):
		var angulo: float = TAU * float(i) / 16.0
		_poliedro(tramo.centro + b * Vector3(cos(angulo), rng.randf_range(-0.3, 0.3), sin(angulo)) * r * 1.18, rng.randf_range(40.0, 80.0))
	for inclinacion: float in [0.0, 0.5, -0.5]:
		var giro: Basis = b * Basis(Vector3.RIGHT, inclinacion)
		for i: int in range(24):
			var angulo: float = TAU * float(i) / 24.0
			var radial: Vector3 = giro * Vector3(cos(angulo), 0.0, sin(angulo))
			var tangente: Vector3 = giro * Vector3(-sin(angulo), 0.0, cos(angulo))
			franja(Transform3D(Basis(radial, giro.y, tangente), tramo.centro + radial * r * 1.05), Vector3(3.0, 3.0, TAU * r * 1.05 / 24.0), &"filigrana_oro")
