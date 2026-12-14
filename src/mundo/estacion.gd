class_name MundoEstacion
extends GeneradorMundo
## M3 · Anillo de Cristal (GDD §7, §12.2): estación orbital Aether-1 sobre un planeta azul. Blanco y acero, paneles
## solares dorados, luces frías. Raíl: marcos estructurales que rodean el corredor, vigas paralelas, alas de paneles
## solares y módulos cilíndricos. Galería de Hangares (cerrada) = túnel de servicio con compuertas de emergencia a
## medio cerrar. Anillo Exterior (abierto) = espacio abierto junto a los segmentos del anillo gigante.
## Zona (Sector Anillo-B): los gigantes son módulos anulares (anillo + eje + radios) unidos por conductos huecos que se
## vuelan por dentro y por fuera; mástiles de antena y matrices solares. Jefe: la corona de la estación debajo.


func _init() -> void:
	material_masa = &"estacion_acero"


func paso_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	match modo:
		CERRADO:
			# Túnel de servicio de la galería de hangares.
			for lado: float in [-1.0, 1.0]:
				poner_local(m, Vector3(lado * 65.0, 0.0, 0.0), Vector3(10.0, 96.0, PASO_RAIL * 1.25), &"caja", &"estacion_blanco")
				franja(Transform3D(m.basis, m * Vector3(lado * 59.7, -30.0, 0.0)), Vector3(0.6, 1.2, PASO_RAIL * 1.1), &"luz_fria")
			poner_local(m, Vector3(0.0, -40.0, 0.0), Vector3(124.0, 10.0, PASO_RAIL * 1.25), &"caja", &"estacion_acero")
			poner_local(m, Vector3(0.0, 43.0, 0.0), Vector3(124.0, 10.0, PASO_RAIL * 1.25), &"caja", &"estacion_acero")
			if n % 2 == 0:
				franja(Transform3D(m.basis, m * Vector3(0.0, 37.7, 0.0)), Vector3(50.0, 0.5, 4.0), &"luz_fria")
			if n % 5 == 2:
				# Compuerta de emergencia a medio cerrar. Fase 12: las hojas bajan del techo y suben del suelo (antes
				# entraban de los lados hasta 38 m del eje, justo donde aparecen las torretas: quedaban metidas dentro).
				for lado: float in [-1.0, 1.0]:
					poner_local(m, Vector3(0.0, lado * 29.5, 0.0), Vector3(120.0, 15.0, 4.0), &"caja", &"estacion_acero")
					franja(Transform3D(m.basis, m * Vector3(0.0, lado * 21.7, 0.0)), Vector3(110.0, 0.6, 4.4), &"alerta_ambar")
		ABIERTO:
			# Anillo exterior: segmentos enormes del anillo a un lado y restos.
			# Tubo hexagonal del anillo gigante a la izquierda, con alas de paneles hacia fuera y ventanales.
			poner_local(m, Vector3(-230.0, 40.0, 0.0), Vector3(60.0, PASO_RAIL * 1.3, 60.0), &"prisma", &"estacion_blanco",
				Piezas.CAJA, Basis(Vector3.RIGHT, PI * 0.5))
			if n % 2 == 0:
				franja(Transform3D(m.basis, m * Vector3(-199.5, 40.0, 0.0)), Vector3(0.5, 6.0, PASO_RAIL * 0.8), &"luz_fria")
				poner_local(m, Vector3(-300.0, 40.0, 0.0), Vector3(80.0, 1.5, 30.0), &"caja", &"panel_solar")
			if n % 3 == 1:
				poner_local(m, Vector3(rng.randf_range(80.0, 170.0), rng.randf_range(-60.0, 60.0), 0.0), Vector3(14.0, 8.0, 22.0) * rng.randf_range(0.8, 1.6),
					&"caja", &"estacion_acero", Piezas.CAJA, Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU))
		_:
			for lado: float in [-1.0, 1.0]:
				poner_local(m, Vector3(lado * 78.0, -46.0, 0.0), Vector3(4.0, 4.0, PASO_RAIL * 1.04), &"caja", &"estacion_acero")
			if n % 4 == 0:
				# Marco estructural alrededor del corredor.
				for lado: float in [-1.0, 1.0]:
					poner_local(m, Vector3(lado * 62.0, 0.0, 0.0), Vector3(6.0, 92.0, 6.0), &"caja", &"estacion_acero")
					poner_local(m, Vector3(0.0, lado * 43.0, 0.0), Vector3(130.0, 6.0, 6.0), &"caja", &"estacion_blanco")
					franja(Transform3D(m.basis, m * Vector3(0.0, lado * 39.7, 0.0)), Vector3(90.0, 0.6, 0.6), &"luz_fria")
			if n % 3 == 1:
				var lado2: float = -1.0 if n % 6 == 1 else 1.0
				var p: Vector3 = Vector3(lado2 * rng.randf_range(115.0, 190.0), rng.randf_range(-30.0, 40.0), 0.0)
				poner_local(m, p, Vector3(4.0, 4.0, 70.0), &"caja", &"estacion_acero", Piezas.CAJA, Basis(Vector3.UP, PI * 0.5))
				for ala: float in [-1.0, 1.0]:
					poner_local(m, p + Vector3(ala * 22.0, 0.0, 0.0), Vector3(38.0, 1.2, 22.0), &"caja", &"panel_solar",
						Piezas.CAJA, Basis(Vector3.RIGHT, 0.35))
			if n % 7 == 3:
				var lado3: float = 1.0 if n % 14 == 3 else -1.0
				var q: Vector3 = Vector3(lado3 * rng.randf_range(140.0, 230.0), rng.randf_range(-50.0, 70.0), 0.0)
				poner_local(m, q, Vector3(36.0, 90.0, 36.0), &"prisma", &"estacion_blanco", Piezas.CAJA, Basis(Vector3.RIGHT, PI * 0.5))
				franja(Transform3D(m.basis, m * (q + Vector3(-lado3 * 15.8, 0.0, 0.0))), Vector3(1.0, 3.0, 60.0), &"luz_fria")


# --- Fase 12: decoración ------------------------------------------------------------------------------------------

## Antena: mástil, plato y baliza que parpadea en la punta (marco `b`, base en `p`, hacia +Y de `b`).
func _antena(p: Vector3, b: Basis, alto: float) -> void:
	poner(Transform3D(b, p + b.y * alto * 0.5), Vector3(1.2, alto, 1.2), &"cilindro", &"estacion_acero", Piezas.SIN_COLISION)
	var plato: Basis = b * Basis(Vector3.RIGHT, rng_detalle.randf_range(0.4, 1.0)) * Basis(Vector3.UP, rng_detalle.randf() * TAU)
	poner(Transform3D(plato, p + b.y * alto * 0.7), Vector3(alto * 0.35, 0.8, alto * 0.35), &"cilindro", &"estacion_blanco", Piezas.SIN_COLISION)
	poner(Transform3D(b, p + b.y * (alto + 0.6)), Vector3(1.0, 1.0, 1.0), &"caja", &"baliza_roja", Piezas.SIN_COLISION)


## Restos flotantes: placas y vigas sueltas con giro al azar (pequeños, sin colisión).
func _restos(c: Vector3) -> void:
	var giro: Basis = Basis.from_euler(Vector3(rng_detalle.randf(), rng_detalle.randf(), rng_detalle.randf()) * TAU)
	var tam: float = rng_detalle.randf_range(1.5, 4.0)
	match rng_detalle.randi_range(0, 2):
		0:
			poner(Transform3D(giro, c), Vector3(tam * 2.0, 0.4, tam * 1.4), &"caja", &"panel_solar", Piezas.SIN_COLISION)
		1:
			poner(Transform3D(giro, c), Vector3(0.6, 0.6, tam * 3.0), &"caja", &"estacion_acero", Piezas.SIN_COLISION)
		_:
			poner(Transform3D(giro, c), Vector3(tam, tam * 0.6, tam * 1.2), &"caja", &"casco_roto", Piezas.SIN_COLISION)


func detalle_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	match modo:
		CERRADO:
			# Luces de servicio que laten en el techo y balizas en las paredes.
			if n % 2 == 1:
				for lado: float in [-1.0, 1.0]:
					franja(Transform3D(m.basis, m * Vector3(lado * 59.5, 30.0, 0.0)), Vector3(0.6, 2.0, 2.0), &"baliza_roja" if lado < 0.0 else &"baliza_verde")
			for lado2: float in [-1.0, 1.0]:
				poner_local(m, Vector3(lado2 * 58.0, -30.0, rng_detalle.randf_range(-12.0, 12.0)), Vector3(3.0, 6.0, 3.0), &"cilindro", &"tuberia", Piezas.SIN_COLISION)
		ABIERTO:
			for i: int in range(cuantas(3.0)):
				_restos(m * Vector3(rng_detalle.randf_range(60.0, 220.0) * (-1.0 if rng_detalle.randf() < 0.3 else 1.0),
					rng_detalle.randf_range(-70.0, 70.0), rng_detalle.randf_range(-16.0, 16.0)))
			if n % 2 == 1:
				# Ventanales y antenas en el tubo del anillo gigante.
				_antena(m * Vector3(-230.0, 70.0, rng_detalle.randf_range(-10.0, 10.0)), m.basis, rng_detalle.randf_range(14.0, 26.0))
		_:
			if n % 4 == 0:
				# Luces de navegación en las esquinas del marco: rojo a babor, verde a estribor; blanca arriba.
				for lado3: float in [-1.0, 1.0]:
					franja(Transform3D(m.basis, m * Vector3(lado3 * 62.0, -46.5, 0.0)), Vector3(1.4, 1.4, 1.4), &"baliza_roja" if lado3 < 0.0 else &"baliza_verde")
				franja(Transform3D(m.basis, m * Vector3(0.0, 46.6, 0.0)), Vector3(1.4, 1.4, 1.4), &"baliza_blanca")
			if n % 2 == 1:
				# Cápsulas de servicio en las vigas largas.
				var lado4: float = -1.0 if n % 4 == 1 else 1.0
				poner_local(m, Vector3(lado4 * 78.0, -40.0, rng_detalle.randf_range(-10.0, 10.0)), Vector3(7.0, 8.0, 9.0), &"caja", &"estacion_blanco", Piezas.SIN_COLISION)
				franja(Transform3D(m.basis, m * Vector3(lado4 * 74.3, -39.0, 0.0)), Vector3(0.4, 1.5, 5.0), &"latido_frio")
			for i: int in range(cuantas(1.5)):
				_restos(m * Vector3(rng_detalle.randf_range(70.0, 200.0) * (-1.0 if rng_detalle.randf() < 0.5 else 1.0),
					rng_detalle.randf_range(-80.0, 80.0), rng_detalle.randf_range(-16.0, 16.0)))


func detalle_arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		# Balizas a lo largo del anillo y antenas en el eje.
		for i: int in range(16):
			var angulo: float = TAU * (float(i) + 0.5) / 16.0
			var radial: Vector3 = b * Vector3(cos(angulo), 0.0, sin(angulo))
			franja(Transform3D(b, c + radial * (g.w + 9.4) + b.y * 7.4), Vector3(1.4, 1.4, 1.4), &"baliza_roja" if i % 2 == 0 else &"baliza_blanca")
		_antena(c + b.y * 35.0, b, rng_detalle.randf_range(24.0, 40.0))
		_antena(c - b.y * 35.0, b * Basis(Vector3.RIGHT, PI), rng_detalle.randf_range(18.0, 30.0))
	var m: Vector3 = medio(tramo)
	# Contenedores de carga a la deriva (con colisión) y restos pequeños.
	for i: int in range(cuantas(10.0)):
		var p: Vector3 = tramo.aglobal(Vector3(rng_detalle.randf_range(-m.x, m.x), rng_detalle.randf_range(-m.y, m.y) * 0.8, rng_detalle.randf_range(-m.z, m.z)))
		var giro: Basis = Basis.from_euler(Vector3(rng_detalle.randf(), rng_detalle.randf(), rng_detalle.randf()) * TAU)
		if poner(Transform3D(giro, p), Vector3(6.0, 6.0, 14.0), &"caja", &"estacion_acero" if i % 2 == 0 else &"casco_roto"):
			franja(Transform3D(giro, p + giro.y * 3.1), Vector3(1.0, 0.3, 10.0), &"latido_frio")
	for i: int in range(cuantas(40.0)):
		_restos(tramo.aglobal(Vector3(rng_detalle.randf_range(-m.x, m.x), rng_detalle.randf_range(-m.y, m.y), rng_detalle.randf_range(-m.z, m.z)) * 1.15))


func detalle_jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	var c: Vector3 = tramo.aglobal(Vector3(0.0, -r * 0.8, 0.0))
	for i: int in range(24):
		var angulo: float = TAU * (float(i) + 0.5) / 24.0
		var radial: Vector3 = b * Vector3(cos(angulo), 0.0, sin(angulo))
		franja(Transform3D(b, c + radial * r * 1.2 + b.y * 14.0), Vector3(2.0, 2.0, 2.0), &"baliza_roja" if i % 3 == 0 else &"baliza_blanca")


func _modulo(tramo: TramoArena, c: Vector3, r: float) -> void:
	var b: Basis = tramo.base
	anillo(c, b, r, 20, Vector2(18.0, 14.0), &"estacion_blanco")
	anillo(c + b.y * 9.5, b, r, 20, Vector2(6.0, 2.0), &"luz_fria")
	poner(Transform3D(b, c), Vector3(34.0, 70.0, 34.0), &"prisma", &"estacion_acero")
	for i: int in range(4):
		var angulo: float = TAU * (float(i) + 0.125) / 4.0
		var radial: Vector3 = b * Vector3(cos(angulo), 0.0, sin(angulo))
		viga(c + radial * 18.0, c + radial * (r - 10.0), Vector2(5.0, 5.0), &"estacion_acero")


func arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	var centros: Array[Vector3] = []
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		centros.append(c)
		_modulo(tramo, c, g.w)
	# Conductos entre ejes de módulos (por fuera del anillo: se vuelan por dentro).
	for i: int in range(centros.size()):
		var j: int = (i + 1) % centros.size()
		if i == j:
			continue
		var dir: Vector3 = (centros[j] - centros[i]).normalized()
		ducto(centros[i] + dir * 140.0 - b.y * 70.0, centros[j] - dir * 140.0 - b.y * 70.0, Vector2(44.0, 36.0), 5.0,
			&"estacion_acero", &"luz_fria")
	var m: Vector3 = medio(tramo)
	# Mástiles de antena y matrices solares.
	for i: int in range(10):
		var p: Vector3 = tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x), rng.randf_range(-m.y, m.y) * 0.6, rng.randf_range(-m.z, m.z)))
		poner(Transform3D(b, p), Vector3(4.0, 120.0, 4.0), &"caja", &"estacion_acero")
		poner(Transform3D(b, p + b.y * 61.0), Vector3(3.0, 3.0, 3.0), &"caja", &"luz_fria", Piezas.SIN_COLISION)
	for i: int in range(8):
		var p2: Vector3 = tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x), rng.randf_range(-m.y, m.y) * 0.7, rng.randf_range(-m.z, m.z)))
		var giro: Basis = b * Basis(Vector3.UP, rng.randf() * TAU)
		viga(p2 - giro.x * 70.0, p2 + giro.x * 70.0, Vector2(4.0, 4.0), &"estacion_acero")
		for k: int in range(-2, 3):
			poner(Transform3D(giro * Basis(Vector3.RIGHT, 0.3), p2 + giro.x * float(k) * 27.0 + giro.z * 16.0), Vector3(24.0, 1.2, 28.0),
				&"caja", &"panel_solar")
	for i: int in range(40):
		var p3: Vector3 = tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x), rng.randf_range(-m.y, m.y), rng.randf_range(-m.z, m.z)))
		poner(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU), p3), Vector3(12.0, 6.0, 18.0) * rng.randf_range(0.7, 1.8),
			&"caja", &"estacion_acero" if i % 3 != 0 else &"estacion_blanco")


func jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	var b: Basis = tramo.base
	var c: Vector3 = tramo.aglobal(Vector3(0.0, -r * 0.8, 0.0))
	anillo(c, b, r * 1.2, 32, Vector2(40.0, 26.0), &"estacion_blanco")
	anillo(c + b.y * 14.0, b, r * 1.2, 32, Vector2(10.0, 2.0), &"luz_fria")
	anillo(c - b.y * 40.0, b, r * 0.8, 24, Vector2(26.0, 20.0), &"estacion_acero")
	for i: int in range(6):
		var angulo: float = TAU * float(i) / 6.0
		var p: Vector3 = c + b * Vector3(cos(angulo), 0.0, sin(angulo)) * r * 1.2
		poner(Transform3D(b, p + b.y * 90.0), Vector3(10.0, 180.0, 10.0), &"prisma", &"estacion_acero")
		poner(Transform3D(b, p + b.y * 182.0), Vector3(4.0, 4.0, 4.0), &"caja", &"luz_fria", Piezas.SIN_COLISION)
