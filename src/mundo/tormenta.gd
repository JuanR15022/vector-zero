class_name MundoTormenta
extends GeneradorMundo
## M4 · Ojo de Azufre (GDD §7, §12.2): tormenta de gas de Nébula-6. Bancos de nubes ámbar y turquesa (sin colisión),
## islotes flotantes de pizarra con musgo, torres metálicas de cosecha y arcos eléctricos violeta; los relámpagos (luz que
## parpadea, sin daño) los pone Relampagos desde el entorno. Raíl: embudo de nubes con islotes. Puentes de Cosecha
## (cerrada) = torres a ambos lados y puentes por encima. Capa de Tormenta (abierta) = nubes densas y arcos eléctricos.
## Zona (Archipiélago del Vórtice): los gigantes son islas flotantes (meseta + raíz de roca), la primera con la turbina
## gigante; puentes de energía entre islas, bancos de nubes. Jefe: muro de nubes del ojo y pararrayos alrededor.

const NUBES: Array[StringName] = [&"nube_ambar", &"nube_turquesa"]

const RAICES: Array[StringName] = [&"roca_0", &"roca_1", &"roca_2"]


func _init() -> void:
	material_masa = &"isla_roca"


func _nube(t: Transform3D, medidas: Vector3) -> void:
	poner(t, medidas, &"nube", NUBES[rng.randi_range(0, 1)], Piezas.SIN_COLISION)


func _arco(m: Transform3D, local: Vector3, alto: float) -> void:
	var p: Vector3 = local
	for i: int in range(4):
		var q: Vector3 = p + Vector3(rng.randf_range(-10.0, 10.0), alto / 4.0, rng.randf_range(-6.0, 6.0))
		var a: Vector3 = m * p
		var b: Vector3 = m * q
		franja(Transform3D(Util3D.mirando(b - a), (a + b) * 0.5), Vector3(0.8, 0.8, a.distance_to(b)), &"rayo_violeta")
		p = q


func paso_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	match modo:
		CERRADO:
			# Puentes de cosecha entre torres metálicas.
			if n % 3 == 0:
				for lado: float in [-1.0, 1.0]:
					poner_local(m, Vector3(lado * 72.0, -40.0, 0.0), Vector3(16.0, 280.0, 16.0), &"prisma", &"torre_metal")
					poner_local(m, Vector3(lado * 72.0, 101.0, 0.0), Vector3(6.0, 6.0, 6.0), &"caja", &"luz_fria", Piezas.SIN_COLISION)
			if n % 3 == 1:
				poner_local(m, Vector3(0.0, 36.0, 0.0), Vector3(160.0, 6.0, 12.0), &"caja", &"torre_metal")
				franja(Transform3D(m.basis, m * Vector3(0.0, 32.7, 0.0)), Vector3(120.0, 0.5, 2.0), &"luz_fria")
				poner_local(m, Vector3(0.0, -40.0, 0.0), Vector3(150.0, 5.0, 10.0), &"caja", &"torre_metal")
			if n % 2 == 0:
				_nube(Transform3D(m.basis, m * Vector3(rng.randf_range(-1.0, 1.0) * 160.0, -110.0, 0.0)), Vector3(180.0, 50.0, 140.0))
		ABIERTO:
			# Capa de tormenta: nubes a los lados y encima, arcos eléctricos.
			for lado: float in [-1.0, 1.0]:
				_nube(Transform3D(m.basis, m * Vector3(lado * rng.randf_range(80.0, 130.0), rng.randf_range(-30.0, 30.0), 0.0)),
					Vector3(rng.randf_range(70.0, 110.0), rng.randf_range(50.0, 90.0), rng.randf_range(70.0, 110.0)))
			if n % 2 == 1:
				_nube(Transform3D(m.basis, m * Vector3(rng.randf_range(-40.0, 40.0), 80.0, 0.0)), Vector3(160.0, 50.0, 110.0))
			if n % 4 == 2:
				_arco(m, Vector3((-1.0 if n % 8 == 2 else 1.0) * rng.randf_range(100.0, 180.0), -60.0, 0.0), 140.0)
		_:
			if n % 2 == 0:
				for lado: float in [-1.0, 1.0]:
					_nube(Transform3D(m.basis, m * Vector3(lado * rng.randf_range(90.0, 150.0), rng.randf_range(-40.0, 40.0), 0.0)),
						Vector3(rng.randf_range(70.0, 120.0), rng.randf_range(50.0, 90.0), rng.randf_range(70.0, 120.0)))
			if n % 5 == 1:
				var lado2: float = -1.0 if n % 10 == 1 else 1.0
				_islote(m * Vector3(lado2 * rng.randf_range(90.0, 180.0), rng.randf_range(-50.0, 30.0), 0.0), m.basis, rng.randf_range(18.0, 30.0))
			if n % 9 == 4:
				_arco(m, Vector3(rng.randf_range(-1.0, 1.0) * 200.0, -70.0, 0.0), 150.0)


func _islote(c: Vector3, base: Basis, r: float) -> void:
	bloque(c, Vector3(r * 2.2, r * 0.45, r * 2.0), &"isla_musgo", base)
	roca(c - base.y * r * 0.6, r * 0.75, &"roca_1", &"isla_roca")
	roca(c - base.y * r * 1.3, r * 0.45, &"roca_2", &"isla_roca")


## Isla flotante grande: meseta de bloques con musgo y raíz de roca que se estrecha hacia abajo.
func _isla(tramo: TramoArena, c: Vector3, r: float) -> void:
	var b: Basis = tramo.base
	for ix: int in range(-1, 2):
		for iz: int in range(-1, 2):
			if absi(ix) + absi(iz) == 2 and rng.randf() < 0.5:
				continue
			bloque(c + b * Vector3(float(ix), 0.0, float(iz)) * r * 0.6, Vector3(r * 0.7, 16.0, r * 0.7), &"isla_musgo", b)
	var capas: Array[Vector2] = [Vector2(-24.0, 0.75), Vector2(-55.0, 0.5), Vector2(-85.0, 0.28)]
	for capa: Vector2 in capas:
		cumulo(c + b.y * capa.x, r * capa.y, RAICES, &"isla_roca")


func arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	var centros: Array[Vector3] = []
	var primera: bool = true
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		centros.append(c)
		_isla(tramo, c, g.w)
		if primera:
			# Turbina gigante: torre y rotor de tres aspas. Fase 12: el rotor gira (CampoAsteroides); su barrido queda
			# reservado por el generador (no invade raíl, rutas ni reservas) y las aspas no tienen colisión.
			primera = false
			var cima: Vector3 = c + b.y * 110.0
			poner(Transform3D(b, c + b.y * 55.0), Vector3(22.0, 110.0, 22.0), &"prisma", &"torre_metal")
			# El rotor va en una góndola; se prueba hacia atrás, delante, arriba o a los lados (y algo más pequeño) hasta que
			# su barrido no toque el blanco que hay junto a la turbina ni las rutas.
			var puesto: bool = false
			for radio_aspa: float in [85.0, 70.0, 56.0]:
				for desvio: Vector3 in [b.z * 70.0, -b.z * 70.0, b.y * 95.0, b.x * 80.0, -b.x * 80.0]:
					var pivote: Vector3 = cima + desvio
					var giro_gondola: Basis = b if absf(desvio.dot(b.y)) < 1.0 else b * Basis(Vector3.RIGHT, PI * 0.5)
					if rotor(Transform3D(giro_gondola, pivote), 3, radio_aspa, radio_aspa * 0.17, DatosDecoracion.GIRO_TURBINA, &"torre_metal", &"tuberia") >= 0:
						viga(cima, pivote, Vector2(9.0, 9.0), &"torre_metal", 30.0)
						puesto = true
						break
				if puesto:
					break
			poner(Transform3D(b, cima), Vector3(16.0, 16.0, 22.0), &"caja", &"torre_metal")
			poner(Transform3D(b, cima + b.y * 8.6), Vector3(3.0, 1.2, 3.0), &"caja", &"baliza_roja", Piezas.SIN_COLISION)
		else:
			poner(Transform3D(b, c + b.y * 45.0), Vector3(10.0, 80.0, 10.0), &"prisma", &"torre_metal")
			poner(Transform3D(b, c + b.y * 87.0), Vector3(4.0, 4.0, 4.0), &"caja", &"rayo_violeta", Piezas.SIN_COLISION)
	# Puentes de energía entre islas vecinas (sin colisión).
	for i: int in range(centros.size()):
		var j: int = (i + 1) % centros.size()
		if i == j:
			continue
		var a: Vector3 = centros[i] + b.y * 12.0
		var e: Vector3 = centros[j] + b.y * 12.0
		var partes: int = maxi(1, ceili(a.distance_to(e) / 60.0))
		for k: int in range(partes):
			var p: Vector3 = a.lerp(e, (float(k) + 0.5) / float(partes))
			franja(Transform3D(Util3D.mirando(e - a), p), Vector3(6.0, 0.6, a.distance_to(e) / float(partes) + 0.2), &"cristal_energia")
	var m: Vector3 = medio(tramo)
	for i: int in range(24):
		var p2: Vector3 = Vector3(rng.randf_range(-m.x, m.x), rng.randf_range(-m.y, m.y) * 0.8, rng.randf_range(-m.z, m.z))
		_nube(Transform3D(b, tramo.aglobal(p2)), Vector3(rng.randf_range(120.0, 240.0), rng.randf_range(60.0, 110.0), rng.randf_range(120.0, 220.0)))
	for i: int in range(10):
		var p3: Vector3 = Vector3(rng.randf_range(-m.x, m.x), rng.randf_range(-m.y, m.y) * 0.6, rng.randf_range(-m.z, m.z))
		_islote(tramo.aglobal(p3), b, rng.randf_range(16.0, 28.0))
	for i: int in range(5):
		var p4: Vector3 = Vector3(rng.randf_range(-m.x, m.x), -m.y * 1.05, rng.randf_range(-m.z, m.z))
		poner(Transform3D(b, tramo.aglobal(p4)), Vector3(700.0, 60.0, 600.0), &"nube", &"nube_turquesa", Piezas.SIN_COLISION)


# --- Fase 12: decoración ------------------------------------------------------------------------------------------

## Raíces colgantes bajo una isla (vegetación): tramos finos que bajan oscilando.
func _raices(c: Vector3, b: Basis, r: float) -> void:
	for i: int in range(cuantas(5.0)):
		var p: Vector3 = c + b * Vector3(rng_detalle.randf_range(-r, r) * 0.5, -r * 0.4, rng_detalle.randf_range(-r, r) * 0.5)
		var largo: float = rng_detalle.randf_range(r * 0.4, r * 1.0)
		var giro: Basis = b * Basis.from_euler(Vector3(rng_detalle.randf_range(-0.25, 0.25), 0.0, rng_detalle.randf_range(-0.25, 0.25)))
		poner(Transform3D(giro, p - giro.y * largo * 0.5), Vector3(0.9, largo, 0.9), &"cilindro", &"raiz", Piezas.SIN_COLISION)


func detalle_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	# Bolsas de gas violeta lejos a los lados (profundidad) y rocas pequeñas que flotan.
	if n % 5 == 0 and rng_detalle.randf() < densidad:
		var lado: float = -1.0 if rng_detalle.randf() < 0.5 else 1.0
		poner(Transform3D(m.basis, m * Vector3(lado * rng_detalle.randf_range(180.0, 320.0), rng_detalle.randf_range(-80.0, 60.0), 0.0)),
			Vector3(rng_detalle.randf_range(120.0, 220.0), rng_detalle.randf_range(50.0, 90.0), rng_detalle.randf_range(120.0, 200.0)),
			&"nube", &"gas_violeta", Piezas.SIN_COLISION)
	for i: int in range(cuantas(1.5)):
		var lado2: float = -1.0 if rng_detalle.randf() < 0.5 else 1.0
		var giro: Basis = Basis.from_euler(Vector3(rng_detalle.randf(), rng_detalle.randf(), rng_detalle.randf()) * TAU)
		poner(Transform3D(giro, m * Vector3(lado2 * rng_detalle.randf_range(65.0, 160.0), rng_detalle.randf_range(-60.0, 60.0), 0.0)),
			Vector3.ONE * rng_detalle.randf_range(2.0, 5.0), RAICES[rng_detalle.randi_range(0, 2)], &"isla_roca", Piezas.SIN_COLISION)
	if modo == CERRADO and n % 3 == 0:
		# Pararrayos con luz de alerta en lo alto de las torres de cosecha.
		for lado3: float in [-1.0, 1.0]:
			poner_local(m, Vector3(lado3 * 72.0, 112.0, 0.0), Vector3(1.2, 18.0, 1.2), &"cilindro", &"torre_metal", Piezas.SIN_COLISION)
			poner_local(m, Vector3(lado3 * 72.0, 121.6, 0.0), Vector3(1.6, 1.6, 1.6), &"caja", &"baliza_roja", Piezas.SIN_COLISION)


func detalle_arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	var primera: bool = true
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		_raices(c - b.y * 20.0, b, g.w)
		# Cristales de energía en la meseta.
		for i: int in range(cuantas(5.0)):
			var p: Vector3 = c + b * Vector3(rng_detalle.randf_range(-0.7, 0.7) * g.w, 8.0, rng_detalle.randf_range(-0.7, 0.7) * g.w)
			var alto: float = rng_detalle.randf_range(6.0, 14.0)
			var giro: Basis = b * Basis.from_euler(Vector3(rng_detalle.randf_range(-0.4, 0.4), rng_detalle.randf() * TAU, rng_detalle.randf_range(-0.4, 0.4)))
			poner(Transform3D(giro, p + giro.y * alto * 0.4), Vector3(alto * 0.3, alto, alto * 0.3), &"cristal", &"cristal_violeta", Piezas.SIN_COLISION)
		if primera:
			primera = false
			continue
		# Aerogeneradores pequeños en las demás islas (también giran).
		var torre: Vector3 = c + b * Vector3(g.w * 0.35, 0.0, -g.w * 0.3)
		if poner(Transform3D(b, torre + b.y * 30.0), Vector3(4.0, 60.0, 4.0), &"cilindro", &"torre_metal"):
			rotor(Transform3D(b, torre + b.y * 60.0 + b.z * 3.0), 3, 22.0, 4.0, DatosDecoracion.GIRO_TURBINA * 2.2, &"torre_metal", &"tuberia")
	var m: Vector3 = medio(tramo)
	for i: int in range(cuantas(3.0)):
		var p2: Vector3 = Vector3(rng_detalle.randf_range(-m.x, m.x), rng_detalle.randf_range(-m.y, m.y) * 0.8, rng_detalle.randf_range(-m.z, m.z)) * 1.3
		poner(Transform3D(b, tramo.aglobal(p2)), Vector3(rng_detalle.randf_range(160.0, 260.0), rng_detalle.randf_range(60.0, 100.0), rng_detalle.randf_range(150.0, 240.0)),
			&"nube", &"gas_violeta", Piezas.SIN_COLISION)


func jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	for i: int in range(16):
		var angulo: float = TAU * float(i) / 16.0
		var radial: Vector3 = b * Vector3(cos(angulo), 0.0, sin(angulo))
		_nube(Transform3D(Util3D.mirando(radial), tramo.centro + radial * r * 1.3), Vector3(260.0, 700.0, 140.0))
		if i % 2 == 0:
			var p: Vector3 = tramo.centro + radial * r * 1.08 - b.y * r * 0.3
			poner(Transform3D(b, p), Vector3(10.0, 200.0, 10.0), &"prisma", &"torre_metal")
			poner(Transform3D(b, p + b.y * 102.0), Vector3(5.0, 5.0, 5.0), &"caja", &"rayo_violeta", Piezas.SIN_COLISION)
	poner(Transform3D(b, tramo.centro - b.y * r * 1.1), Vector3(r * 3.0, 80.0, r * 3.0), &"nube", &"nube_turquesa", Piezas.SIN_COLISION)
