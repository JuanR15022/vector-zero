class_name MundoCinturon
extends GeneradorMundo
## M1 · Umbral de Ceniza (GDD §7, §12.2): cinturón de asteroides de Vesta-4. Rocas facetadas gris cálido, muchas con vetas
## de lava; estructuras mineras (torres de perforación con luz, plataformas, vigas); nubes de polvo dorado.
## Raíl: rocas grandes sueltas y torres mineras a los lados. Ruta Baja (cerrada) = grieta de un asteroide partido: paredes y
## techo de roca con lava. Ruta Alta (abierta) = campo de plataformas mineras. Zona: los asteroides gigantes son cúmulos
## atravesados por túneles mineros (donde pasa una ruta) y unidos por vigas de metal; el jefe, junto al asteroide madre.

const ROCAS: Array[StringName] = [&"roca_3", &"roca_4", &"roca_5", &"roca_0", &"roca_1", &"roca_2"]
const LAVA: Array[StringName] = [&"roca_3", &"roca_4", &"roca_5"]
const GRISES: Array[StringName] = [&"roca_0", &"roca_1", &"roca_2"]
## Fase 12: borde interior de las paredes de la grieta (m del eje del raíl): fuera de la banda de torretas.
const PARED_GRIETA: float = 53.0


func _init() -> void:
	material_masa = &"roca_ceniza_oscura"


func _roca_local(m: Transform3D, local: Vector3, r: float, mallas: Array[StringName]) -> void:
	var malla: StringName = mallas[rng.randi_range(0, mallas.size() - 1)]
	roca(m * local, r, malla, &"" if vetas(malla) else &"roca_ceniza")


func paso_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	match modo:
		CERRADO:
			# Grieta: paredes de roca a ambos lados, techo y suelo irregulares; casi todo con vetas. Fase 12: las paredes
			# empiezan pasada la banda donde aparecen las torretas (GeneradorMundo.BANDA_X + MARGEN_TORRETA).
			for lado: float in [-1.0, 1.0]:
				var r: float = rng.randf_range(14.0, 22.0)
				_roca_local(m, Vector3(lado * (PARED_GRIETA + r), rng.randf_range(-12.0, 4.0), 0.0), r, LAVA)
				var r2: float = rng.randf_range(16.0, 24.0)
				_roca_local(m, Vector3(lado * (PARED_GRIETA + r2), rng.randf_range(16.0, 34.0), rng.randf_range(-10.0, 10.0)), r2, ROCAS)
			if n % 2 == 0:
				var r3: float = rng.randf_range(14.0, 22.0)
				_roca_local(m, Vector3(rng.randf_range(-24.0, 24.0), 30.0 + r3, 0.0), r3, ROCAS)
			var r4: float = rng.randf_range(14.0, 22.0)
			_roca_local(m, Vector3(rng.randf_range(-26.0, 26.0), -30.0 - r4, 0.0), r4, LAVA)
		ABIERTO:
			# Ruta Alta: plataformas mineras flotantes con balizas encendidas.
			if n % 2 == 0:
				var lado: float = -1.0 if n % 4 == 0 else 1.0
				var p: Vector3 = Vector3(lado * rng.randf_range(68.0, 120.0), rng.randf_range(-30.0, 30.0), 0.0)
				poner_local(m, p, Vector3(26.0, 4.0, 26.0), &"caja", &"mina_metal")
				poner_local(m, p + Vector3(0.0, -14.0, 0.0), Vector3(5.0, 24.0, 5.0), &"caja", &"mina_metal")
				poner_local(m, p + Vector3(0.0, 4.0, 0.0), Vector3(3.0, 3.0, 3.0), &"caja", &"lava", Piezas.SIN_COLISION)
			if n % 2 == 1:
				var lado2: float = 1.0 if n % 4 == 1 else -1.0
				_roca_local(m, Vector3(lado2 * rng.randf_range(90.0, 200.0), rng.randf_range(-60.0, 60.0), 0.0), rng.randf_range(16.0, 34.0), GRISES)
		_:
			# Tronco: rocas grandes sueltas, torres de perforación y polvo dorado.
			var lado3: float = -1.0 if rng.randf() < 0.5 else 1.0
			_roca_local(m, Vector3(lado3 * rng.randf_range(100.0, 230.0), rng.randf_range(-80.0, 80.0), 0.0), rng.randf_range(18.0, 40.0), ROCAS)
			if n % 4 == 2:
				var x: float = lado3 * -rng.randf_range(75.0, 130.0)
				poner_local(m, Vector3(x, -10.0, 0.0), Vector3(9.0, 130.0, 9.0), &"prisma", &"mina_metal")
				poner_local(m, Vector3(x, -70.0, 0.0), Vector3(30.0, 12.0, 30.0), &"bloque_1", &"roca_ceniza_oscura")
				poner_local(m, Vector3(x, 57.0, 0.0), Vector3(4.0, 4.0, 4.0), &"caja", &"lava", Piezas.SIN_COLISION)
				poner_local(m, Vector3(x, 40.0, 0.0), Vector3(22.0, 3.0, 3.0), &"caja", &"mina_metal")
				# Fase 12: baliza de navegación que parpadea en la punta y tanques en la base.
				_es_detalle = true
				poner_local(m, Vector3(x, 61.0, 0.0), Vector3(1.6, 1.6, 1.6), &"caja", &"baliza_roja", Piezas.SIN_COLISION)
				for k: float in [-1.0, 1.0]:
					poner_local(m, Vector3(x + k * 9.0, -58.0, 4.0), Vector3(6.0, 12.0, 6.0), &"cilindro", &"tuberia_cobre", Piezas.SIN_COLISION)
					poner_local(m, Vector3(x + k * 11.0, 40.0, 0.0), Vector3(1.0, 1.0, 1.0), &"caja", &"alerta_ambar", Piezas.SIN_COLISION)
				_es_detalle = false
			if n % 6 == 3:
				var lado4: float = -lado3
				poner_local(m, Vector3(lado4 * rng.randf_range(170.0, 320.0), rng.randf_range(-60.0, 60.0), 0.0),
					Vector3(160.0, 60.0, 140.0) * rng.randf_range(0.7, 1.2), &"nube", &"polvo_dorado", Piezas.SIN_COLISION)


func arena(tramo: TramoArena) -> void:
	var centros: Array[Vector3] = []
	var radios: Array[float] = []
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		centros.append(c)
		radios.append(g.w)
		cumulo(c, g.w, ROCAS, &"roca_ceniza")
		# Torre de perforación clavada en la cima.
		var cima: Vector3 = c + tramo.base.y * g.w * 0.85
		poner(Transform3D(tramo.base, cima + tramo.base.y * 45.0), Vector3(10.0, 90.0, 10.0), &"prisma", &"mina_metal")
		poner(Transform3D(tramo.base, cima + tramo.base.y * 92.0), Vector3(5.0, 5.0, 5.0), &"caja", &"lava", Piezas.SIN_COLISION)
	# Arcos de metal: vigas dobles entre gigantes vecinos.
	for i: int in range(centros.size()):
		var j: int = (i + 1) % centros.size()
		if i == j:
			continue
		var dir: Vector3 = (centros[j] - centros[i]).normalized()
		var a: Vector3 = centros[i] + dir * radios[i] * 0.8
		var b: Vector3 = centros[j] - dir * radios[j] * 0.8
		for alto: float in [-6.0, 6.0]:
			viga(a + tramo.base.y * (alto + 30.0), b + tramo.base.y * (alto + 30.0), Vector2(5.0, 5.0), &"mina_metal")
	var m: Vector3 = medio(tramo)
	for i: int in range(40):
		var p: Vector3 = tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x), rng.randf_range(-m.y, m.y), rng.randf_range(-m.z, m.z)))
		var malla: StringName = ROCAS[rng.randi_range(0, ROCAS.size() - 1)]
		roca(p, rng.randf_range(6.0, 14.0), malla, &"" if vetas(malla) else &"roca_ceniza")
	for i: int in range(10):
		var p: Vector3 = tramo.aglobal(Vector3(rng.randf_range(-m.x, m.x) * 1.1, rng.randf_range(-m.y, m.y), rng.randf_range(-m.z, m.z) * 1.1))
		poner(Transform3D(tramo.base, p), Vector3(200.0, 70.0, 170.0) * rng.randf_range(0.7, 1.3), &"nube", &"polvo_dorado", Piezas.SIN_COLISION)


# --- Fase 12: decoración ------------------------------------------------------------------------------------------

func _esquirla(c: Vector3, r: float) -> void:
	var giro: Basis = Basis.from_euler(Vector3(rng_detalle.randf(), rng_detalle.randf(), rng_detalle.randf()) * TAU)
	var malla: StringName = GRISES[rng_detalle.randi_range(0, 2)]
	var material: StringName = &"hielo" if rng_detalle.randf() < 0.35 else &"roca_ceniza"
	poner(Transform3D(giro, c), Vector3.ONE * r * 2.0, malla, material, Piezas.ESFERA if r > 4.0 else Piezas.SIN_COLISION)


## Restos de una nave: casco partido, ala, costillas y una brasa; lo grande con colisión.
func _restos(c: Vector3, base: Basis, escala: float) -> void:
	var giro: Basis = base * Basis.from_euler(Vector3(rng_detalle.randf_range(-0.6, 0.6), rng_detalle.randf() * TAU, rng_detalle.randf_range(-0.6, 0.6)))
	poner(Transform3D(giro, c), Vector3(7.0, 4.5, 20.0) * escala, &"caja", &"casco_roto")
	poner(Transform3D(giro * Basis(Vector3.FORWARD, 0.5), c + giro * Vector3(8.0, -1.0, 4.0) * escala), Vector3(12.0, 1.0, 7.0) * escala,
		&"piramide", &"casco_roto", Piezas.SIN_COLISION)
	for k: int in range(3):
		poner(Transform3D(giro * Basis(Vector3.BACK, 0.3 * float(k)), c + giro * Vector3(0.0, 3.0, -12.0 - float(k) * 3.0) * escala),
			Vector3(6.0, 0.6, 0.6) * escala, &"caja", &"tuberia", Piezas.SIN_COLISION)
	poner(Transform3D(giro, c + giro * Vector3(0.0, 0.0, 10.5) * escala), Vector3(2.0, 2.0, 1.0) * escala, &"caja", &"alerta_ambar", Piezas.SIN_COLISION)


func detalle_rail(m: Transform3D, d: float, modo: int) -> void:
	var n: int = int(d / PASO_RAIL)
	# Esquirlas de roca y hielo a los lados (lejos de la banda de torretas).
	for i: int in range(cuantas(3.0 if modo != CERRADO else 1.5)):
		var lado: float = -1.0 if rng_detalle.randf() < 0.5 else 1.0
		var p: Vector3 = Vector3(lado * rng_detalle.randf_range(62.0, 200.0), rng_detalle.randf_range(-90.0, 90.0), rng_detalle.randf_range(-18.0, 18.0))
		_esquirla(m * p, rng_detalle.randf_range(1.2, 3.5))
	if modo == TRONCO and n % 5 == 2 and rng_detalle.randf() < densidad:
		var lado2: float = -1.0 if n % 10 == 2 else 1.0
		_restos(m * Vector3(lado2 * rng_detalle.randf_range(80.0, 150.0), rng_detalle.randf_range(-40.0, 40.0), 0.0), m.basis, rng_detalle.randf_range(0.9, 1.4))
	if modo == CERRADO and n % 2 == 1:
		# Cristales de hielo en las paredes de la grieta.
		for lado3: float in [-1.0, 1.0]:
			var base: Vector3 = Vector3(lado3 * (PARED_GRIETA + 1.0), rng_detalle.randf_range(-30.0, -14.0), rng_detalle.randf_range(-12.0, 12.0))
			var giro: Basis = m.basis * Basis(Vector3.BACK, lado3 * rng_detalle.randf_range(0.6, 1.1))
			for k: int in range(cuantas(3.0)):
				var alto: float = rng_detalle.randf_range(3.0, 7.0)
				poner(Transform3D(giro * Basis(Vector3.RIGHT, rng_detalle.randf_range(-0.4, 0.4)), m * (base + Vector3(0.0, float(k) * 2.5, float(k) * 2.0))),
					Vector3(alto * 0.35, alto, alto * 0.35), &"cristal", &"cristal_hielo", Piezas.SIN_COLISION)


func detalle_arena(tramo: TramoArena) -> void:
	var b: Basis = tramo.base
	for g: Vector4 in tramo.datos.get("gigantes", []):
		var c: Vector3 = tramo.aglobal(Vector3(g.x, g.y, g.z))
		# Cinturón de esquirlas alrededor de cada gigante.
		for i: int in range(cuantas(26.0)):
			var angulo: float = rng_detalle.randf() * TAU
			var radial: Vector3 = b * Vector3(cos(angulo), rng_detalle.randf_range(-0.12, 0.12), sin(angulo))
			_esquirla(c + radial * g.w * rng_detalle.randf_range(1.15, 1.6), rng_detalle.randf_range(1.0, 3.8))
		# Equipo minero en la cima: tanques, focos y balizas.
		var cima: Vector3 = c + b.y * g.w * 0.85
		for k: int in range(4):
			var a: float = TAU * float(k) / 4.0 + 0.4
			var p: Vector3 = cima + b * Vector3(cos(a), 0.0, sin(a)) * 18.0
			poner(Transform3D(b, p), Vector3(7.0, 10.0, 7.0), &"cilindro", &"tuberia_cobre", Piezas.SIN_COLISION)
			poner(Transform3D(b, p + b.y * 5.6), Vector3(1.2, 1.2, 1.2), &"caja", &"baliza_roja", Piezas.SIN_COLISION)
	# Restos de naves por la zona, cerca del borde (fuera de las rutas y de las apariciones).
	var m: Vector3 = medio(tramo)
	for i: int in range(cuantas(6.0)):
		var p2: Vector3 = Vector3(rng_detalle.randf_range(-1.0, 1.0) * m.x, rng_detalle.randf_range(-0.8, 0.8) * m.y, rng_detalle.randf_range(-1.0, 1.0) * m.z)
		_restos(tramo.aglobal(p2), b, rng_detalle.randf_range(1.0, 1.8))
	# Campo de hielo y roca en la corteza exterior de la zona (profundidad).
	for i: int in range(cuantas(40.0)):
		var dir: Vector3 = Vector3(rng_detalle.randf_range(-1, 1), rng_detalle.randf_range(-0.5, 0.5), rng_detalle.randf_range(-1, 1)).normalized()
		var p3: Vector3 = tramo.centro + b * (dir * m * rng_detalle.randf_range(1.2, 1.7))
		_esquirla(p3, rng_detalle.randf_range(5.0, 16.0))


func detalle_jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	for i: int in range(cuantas(60.0)):
		var angulo: float = rng_detalle.randf() * TAU
		var p: Vector3 = tramo.aglobal(Vector3(cos(angulo) * r * rng_detalle.randf_range(1.2, 1.5), rng_detalle.randf_range(-0.35, 0.35) * r,
			sin(angulo) * r * rng_detalle.randf_range(1.2, 1.5)))
		_esquirla(p, rng_detalle.randf_range(1.5, 6.0))


func jefe(tramo: TramoArena) -> void:
	var r: float = tramo.limites.radio
	# Asteroide madre bajo la arena y anillo de rocas alrededor.
	cumulo(tramo.aglobal(Vector3(0.0, -r * 1.1, -r * 0.4)), r * 0.4, ROCAS, &"roca_ceniza")
	for i: int in range(10):
		var angulo: float = TAU * float(i) / 10.0
		var p: Vector3 = tramo.aglobal(Vector3(cos(angulo) * r * 1.15, rng.randf_range(-r, r) * 0.3, sin(angulo) * r * 1.15))
		cumulo(p, rng.randf_range(40.0, 70.0), ROCAS, &"roca_ceniza")
