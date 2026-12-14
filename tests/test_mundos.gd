extends RefCounted
## Pruebas de los mundos (fase 4A): cada generador (m1..m6) crea su mundo con semilla fija y es determinista; el raíl
## (rectángulo ±22×±12 m de todas las ramas) y las rutas del bot (normal y explorar, segmento a segmento) quedan libres
## de geometría (B-011); cada secreto tiene su geometría; las ramas de cada bifurcación se ven distintas; la misión
## construida en escena dibuja las piezas, tiene cielo por shader y (M4) relámpagos.

const MISIONES: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
const MUNDOS: Dictionary = {&"m1": &"asteroides", &"m2": &"canon", &"m3": &"estacion", &"m4": &"tormenta", &"m5": &"nodriza",
	&"m6": &"final"}
## Un poco menos que lo que reserva el generador (GeneradorMundo.MARGEN_RAIL / MARGEN_RUTA).
const MARGEN_RAIL: float = 7.0
const MARGEN_RUTA: float = 14.0
const MARGEN_ROCA_RUTA: float = 12.0

var _cache: Dictionary = {}


## Misión con sus tramos preparados y su geometría generada (sin árbol de escena), como la arma Mision._ready().
static func construir(id: StringName) -> Mision:
	var mision: Mision = Mision.new()
	mision.id_mision = id
	mision.definicion = DatosCampana.definicion(id)
	Juego.sembrar(1)
	mision._construir_tramos()
	var rocas: Array[Vector4] = []
	for t: Tramo in mision.tramos:
		var propio: Tramo = t
		t.generar_rocas(rocas, func(punto: Vector3, radio: float) -> bool: return mision._libre_de_otros(propio, punto, radio))
	mision.set_meta(&"rocas", rocas)
	return mision


static func piezas_de(mision: Mision) -> Piezas:
	var todas: Piezas = Piezas.new()
	for t: Tramo in mision.tramos:
		var generador: GeneradorMundo = t.get("generador") as GeneradorMundo
		if generador == null:
			continue
		for p: Dictionary in generador.piezas.lista:
			todas.agregar(p["malla"], p["material"], p["t"], p["medidas"], int(p["colision"]), p["grupo"], bool(p.get("detalle", false)))
	return todas


func _mision(id: StringName) -> Mision:
	if not _cache.has(id):
		_cache[id] = construir(id)
	return _cache[id]


static func _firma(piezas: Piezas) -> String:
	var suma: Vector3 = Vector3.ZERO
	for p: Dictionary in piezas.lista:
		suma += (p["t"] as Transform3D).origin + (p["medidas"] as Vector3) * 0.37
	return "%d|%.2f|%.2f|%.2f" % [piezas.lista.size(), suma.x, suma.y, suma.z]


func test_generadores_deterministas(_arbol: SceneTree) -> String:
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		if GeneradorMundo.mundo_de(mision, {}) != MUNDOS[id]:
			return "%s no usa el mundo %s" % [id, MUNDOS[id]]
		var piezas: Piezas = piezas_de(mision)
		var detalle: String = ""
		for t: Tramo in mision.tramos:
			var generador: GeneradorMundo = t.get("generador") as GeneradorMundo
			if generador != null:
				detalle += " T%d=%d/-%d" % [t.indice, generador.piezas.lista.size(), generador.descartadas]
		print("Mundo %s (%s): %d piezas (tramo=puestas/-descartadas:%s), %d rocas" % [id, MUNDOS[id], piezas.lista.size(), detalle,
			(mision.get_meta(&"rocas") as Array).size()])
		if piezas.lista.size() < 400:
			return "%s: mundo pobre (%d piezas)" % [id, piezas.lista.size()]
		var otra: Mision = construir(id)
		var firma_a: String = _firma(piezas)
		var firma_b: String = _firma(piezas_de(otra))
		otra.free()
		if firma_a != firma_b:
			return "%s no es determinista: %s vs %s" % [id, firma_a, firma_b]
	return ""


func test_raiel_libre_de_geometria(_arbol: SceneTree) -> String:
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		var piezas: Piezas = piezas_de(mision)
		for t: Tramo in mision.tramos:
			var rail: TramoRail = t as TramoRail
			if rail == null:
				continue
			for c: Curve3D in rail.alternativas:
				var total: float = c.get_baked_length()
				var d: float = 0.0
				while d <= total:
					var m: Transform3D = rail.marco_en(c, total, d)
					for x: float in [-22.0, -11.0, 0.0, 11.0, 22.0]:
						for y: float in [-12.0, 0.0, 12.0]:
							var p: Vector3 = m * Vector3(x, y, 0.0)
							if piezas.choca(p, MARGEN_RAIL):
								return "%s tramo %d: geometría en el raíl a %.0f m (%s)" % [id, rail.indice, d, _culpable(piezas, p, MARGEN_RAIL)]
					d += 6.0
	return ""


## Segmentos de las rutas del bot de una zona (como los recorre: desde la entrada, waypoint a waypoint, y al portal).
static func segmentos(arena: TramoArena) -> Array[PackedVector3Array]:
	var lista: Array[PackedVector3Array] = []
	for nombre: StringName in [&"normal", &"explorar"]:
		var previo: Vector3 = arena.ancla.origin
		for paso: Dictionary in arena.ruta_bot(nombre):
			lista.append(PackedVector3Array([previo, paso["p"]]))
			previo = paso["p"]
		if arena.tiene_salida():
			lista.append(PackedVector3Array([previo, arena.salida().origin]))
	return lista


func test_rutas_bot_libres_de_geometria(_arbol: SceneTree) -> String:
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		var piezas: Piezas = piezas_de(mision)
		var rocas: Array[Vector4] = mision.get_meta(&"rocas")
		for t: Tramo in mision.tramos:
			var arena: TramoArena = t as TramoArena
			if arena == null:
				continue
			for segmento: PackedVector3Array in segmentos(arena):
				var a: Vector3 = segmento[0]
				var b: Vector3 = segmento[1]
				var pasos: int = maxi(1, ceili(a.distance_to(b) / 4.0))
				for i: int in range(pasos + 1):
					var p: Vector3 = a.lerp(b, float(i) / float(pasos))
					if piezas.choca(p, MARGEN_RUTA):
						return "%s tramo %d: la ruta %s→%s cruza geometría en %s (%s)" % [id, arena.indice, a.round(), b.round(), p.round(),
							_culpable(piezas, p, MARGEN_RUTA)]
					for roca: Vector4 in rocas:
						if p.distance_to(Vector3(roca.x, roca.y, roca.z)) < roca.w + MARGEN_ROCA_RUTA:
							return "%s tramo %d: la ruta %s→%s cruza una roca de radio %.0f en %s" % [id, arena.indice, a.round(), b.round(),
								roca.w, p.round()]
	return ""


static func _culpable(piezas: Piezas, p: Vector3, margen: float) -> String:
	for indice: int in piezas.cercanas(p, margen):
		var pieza: Dictionary = piezas.lista[indice]
		if Piezas.distancia(pieza, p) < margen:
			return "%s/%s en %s, grupo '%s'" % [pieza["malla"], pieza["material"], (pieza["t"] as Transform3D).origin.round(), pieza["grupo"]]
	return "?"


func test_secretos_con_geometria(_arbol: SceneTree) -> String:
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		var piezas: Piezas = piezas_de(mision)
		var por_grupo: Dictionary = {}
		for p: Dictionary in piezas.lista:
			por_grupo[p["grupo"]] = int(por_grupo.get(p["grupo"], 0)) + 1
		var hay: int = 0
		for t: Tramo in mision.tramos:
			for def: Dictionary in t.datos.get("secretos", []):
				hay += 1
				var minimo: int = 6 if StringName(def["tipo"]) != &"contenedor" else 4
				var cuantas: int = int(por_grupo.get(StringName(def["id"]), 0))
				if cuantas < minimo:
					return "%s: el secreto %s (%s) tiene %d piezas (mínimo %d)" % [id, def["id"], def["tipo"], cuantas, minimo]
		if hay < 3:
			return "%s: solo %d secretos" % [id, hay]
	return ""


func test_bifurcaciones_distintas(_arbol: SceneTree) -> String:
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		var piezas: Piezas = piezas_de(mision)
		for t: Tramo in mision.tramos:
			var rail: TramoRail = t as TramoRail
			if rail == null or rail.ramas.is_empty():
				continue
			# Muestras de la parte propia de cada rama; cada pieza cuenta para la rama que tiene más cerca (a < 250 m).
			var muestras: Array[PackedVector3Array] = []
			for k: int in range(rail.alternativas.size()):
				var c: Curve3D = rail.alternativas[k]
				var total: float = c.get_baked_length()
				var propias: PackedVector3Array = PackedVector3Array()
				var d: float = rail.d_separacion + 150.0
				while d < rail.d_union[k] - 150.0:
					propias.append(rail.marco_en(c, total, d).origin)
					d += 40.0
				muestras.append(propias)
			var firmas: Array[Dictionary] = [{}, {}]
			for p: Dictionary in piezas.lista:
				var origen: Vector3 = (p["t"] as Transform3D).origin
				var cerca: Array[float] = [INF, INF]
				for k: int in range(2):
					for m: Vector3 in muestras[k]:
						cerca[k] = minf(cerca[k], m.distance_to(origen))
				var rama: int = 0 if cerca[0] < cerca[1] else 1
				if cerca[rama] < 250.0:
					var clave: String = "%s/%s" % [p["malla"], p["material"]]
					firmas[rama][clave] = int(firmas[rama].get(clave, 0)) + 1
			if firmas[0].is_empty() or firmas[1].is_empty():
				return "%s: una rama de la bifurcación no tiene geometría propia" % id
			var diferencia: float = _diferencia(firmas[0], firmas[1])
			if diferencia < 0.4:
				return "%s: las dos ramas se ven casi iguales (diferencia %.2f): %s / %s" % [id, diferencia, firmas[0], firmas[1]]
	return ""


## Distancia L1 entre las proporciones de cada tipo de pieza (0 = idénticas, 2 = nada en común).
static func _diferencia(a: Dictionary, b: Dictionary) -> float:
	var total_a: float = 0.0
	var total_b: float = 0.0
	for clave: String in a:
		total_a += float(a[clave])
	for clave: String in b:
		total_b += float(b[clave])
	var claves: Dictionary = a.merged(b)
	var suma: float = 0.0
	for clave: String in claves:
		suma += absf(float(a.get(clave, 0)) / total_a - float(b.get(clave, 0)) / total_b)
	return suma


## Fase 12: decoración de cada mundo: existe (y mucha), no invade el raíl (corredor + margen), ni las rutas del bot,
## ni los puntos de aparición de las oleadas de zona; la banda de aparición de torretas del raíl queda libre de toda
## pieza con colisión y de toda decoración (antes una torreta podía nacer dentro de una pared y subir hasta el techo).
func test_decoracion_respeta_raiel_rutas_y_apariciones(_arbol: SceneTree) -> String:
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		var todas: Piezas = piezas_de(mision)
		var detalle: Piezas = Piezas.new()
		for p: Dictionary in todas.lista:
			if bool(p.get("detalle", false)):
				# Toda la decoración cuenta como sólida para la prueba (aunque no tenga colisión).
				detalle.agregar(p["malla"], p["material"], p["t"], p["medidas"], Piezas.CAJA, p["grupo"], true)
		if detalle.lista.size() < 150:
			return "%s: poca decoración (%d piezas)" % [id, detalle.lista.size()]
		for t: Tramo in mision.tramos:
			var rail: TramoRail = t as TramoRail
			if rail != null:
				# La banda de torretas se comprueba contra la geometría del propio tramo (la que su generador controla; en
				# las uniones entre tramos el final de uno puede rozar el principio del siguiente).
				var propias: Piezas = Piezas.new()
				if rail.generador != null:
					for p0: Dictionary in rail.generador.piezas.lista:
						if int(p0["colision"]) != Piezas.SIN_COLISION or bool(p0.get("detalle", false)):
							var forma0: int = Piezas.CAJA if int(p0["colision"]) == Piezas.SIN_COLISION else int(p0["colision"])
							propias.agregar(p0["malla"], p0["material"], p0["t"], p0["medidas"], forma0, p0["grupo"])
				for c: Curve3D in rail.alternativas:
					var total: float = c.get_baked_length()
					var d: float = 0.0
					while d <= total:
						var m: Transform3D = rail.marco_en(c, total, d)
						for x: float in [-22.0, 0.0, 22.0]:
							for y: float in [-12.0, 0.0, 12.0]:
								var p: Vector3 = m * Vector3(x, y, 0.0)
								if detalle.choca(p, MARGEN_RAIL):
									return "%s tramo %d: decoración en el raíl a %.0f m (%s)" % [id, rail.indice, d, _culpable(detalle, p, MARGEN_RAIL)]
						for x2: float in GeneradorMundo.BANDA_X:
							for y2: float in GeneradorMundo.BANDA_Y:
								for lado: float in [-1.0, 1.0]:
									var q: Vector3 = m * Vector3(lado * x2, y2, 0.0)
									if propias.choca(q, GeneradorMundo.MARGEN_TORRETA - 1.5):
										return "%s tramo %d: geometría donde aparecen torretas a %.0f m (%s)" % [id, rail.indice, d,
											_culpable(propias, q, GeneradorMundo.MARGEN_TORRETA - 1.5)]
						d += 6.0
			var arena: TramoArena = t as TramoArena
			if arena == null:
				continue
			for segmento: PackedVector3Array in segmentos(arena):
				var pasos: int = maxi(1, ceili(segmento[0].distance_to(segmento[1]) / 4.0))
				for i: int in range(pasos + 1):
					var p2: Vector3 = segmento[0].lerp(segmento[1], float(i) / float(pasos))
					if detalle.choca(p2, MARGEN_RUTA):
						return "%s tramo %d: decoración en la ruta del bot en %s (%s)" % [id, arena.indice, p2.round(), _culpable(detalle, p2, MARGEN_RUTA)]
			for clave: String in ["oleadas", "patrullas"]:
				for oleada: Dictionary in arena.datos.get(clave, []):
					for grupo: Dictionary in oleada.get("grupos", []):
						if not grupo.has("en"):
							continue
						var punto: Vector3 = arena.aglobal(grupo["en"])
						var radio: float = float(grupo.get("dispersion", 60.0))
						if detalle.choca(punto, radio):
							return "%s tramo %d: decoración donde aparece una oleada (%s, radio %.0f): %s" % [id, arena.indice, punto.round(), radio,
								_culpable(detalle, punto, radio)]
	return ""


## Fase 12: la maquinaria gira (turbina de M4, ventiladores de M5, aros de M6) y su barrido no invade el raíl ni las rutas.
func test_maquinaria_que_gira(_arbol: SceneTree) -> String:
	for id: StringName in [&"m4", &"m5", &"m6"]:
		var mision: Mision = _mision(id)
		var cuantos: int = 0
		for t: Tramo in mision.tramos:
			var generador: GeneradorMundo = t.get("generador") as GeneradorMundo
			if generador == null:
				continue
			for g: Dictionary in generador.giratorios:
				cuantos += 1
				if (g["piezas"] as Array).is_empty() or absf(float(g["vel"])) <= 0.0:
					return "%s: un girador sin piezas o sin velocidad" % id
		if cuantos == 0:
			return "%s: no hay maquinaria que gire" % id
	# La turbina gigante de M4 (zona) existe.
	var zona_m4: TramoArena = null
	for t: Tramo in _mision(&"m4").tramos:
		if t is TramoArena and not (t as TramoArena).datos.get("gigantes", []).is_empty():
			zona_m4 = t
	if zona_m4 == null or zona_m4.generador.giratorios.is_empty():
		return "M4: la turbina gigante no gira (no hay girador en el Archipiélago)"
	if float((zona_m4.generador.giratorios[0] as Dictionary)["radio"]) < 60.0:
		return "M4: el primer girador del Archipiélago no es la turbina gigante"
	return ""


## Fase 12: la decoración depende del preset (densidad) sin cambiar la geometría con colisión de siempre.
func test_densidad_por_preset_no_cambia_colisiones(_arbol: SceneTree) -> String:
	var antes: StringName = Ajustes._preset_forzado
	var firmas: Array[String] = []
	var detalles: Array[int] = []
	for nivel: StringName in [&"bajo", &"alto"]:
		Ajustes._preset_forzado = nivel
		var mision: Mision = construir(&"m2")
		var solidas: Piezas = Piezas.new()
		var n_detalle: int = 0
		for p: Dictionary in piezas_de(mision).lista:
			if bool(p.get("detalle", false)):
				n_detalle += 1
			elif int(p["colision"]) != Piezas.SIN_COLISION:
				solidas.agregar(p["malla"], p["material"], p["t"], p["medidas"], int(p["colision"]), p["grupo"])
		firmas.append(_firma(solidas))
		detalles.append(n_detalle)
		mision.free()
	Ajustes._preset_forzado = antes
	if firmas[0] != firmas[1]:
		return "la geometría con colisión cambia con el preset: %s vs %s" % [firmas[0], firmas[1]]
	if detalles[0] >= detalles[1]:
		return "la densidad de decoración no sube con el preset (bajo %d, alto %d)" % [detalles[0], detalles[1]]
	return ""


func test_mision_en_escena_con_mundo(arbol: SceneTree) -> String:
	var mision: Mision = Mision.new()
	mision.id_mision = &"m4"
	mision.semilla = 1
	mision.con_hud = false
	arbol.root.add_child(mision)
	var error: String = ""
	if mision.campo.cantidad_piezas() < 400:
		error = "la misión no dibuja las piezas del mundo (%d)" % mision.campo.cantidad_piezas()
	var mundo: WorldEnvironment = null
	for hijo: Node in mision.get_children():
		if hijo is WorldEnvironment:
			mundo = hijo
	if error.is_empty() and (mundo == null or not mundo.environment.sky.sky_material is ShaderMaterial):
		error = "sin cielo por shader"
	if error.is_empty() and mision.get_node_or_null("Relampagos") == null:
		error = "M4 sin relámpagos"
	if error.is_empty() and mision.campo.ocupado(mision.nave.global_position, 6.0):
		error = "la nave empieza dentro de geometría"
	if error.is_empty() and mision.campo.luces.size() > CampoAsteroides.MAX_LUCES:
		error = "demasiadas luces de acento"
	mision.free()
	for id: StringName in _cache:
		(_cache[id] as Mision).free()
	_cache.clear()
	return error
