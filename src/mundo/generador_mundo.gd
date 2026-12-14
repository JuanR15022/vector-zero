class_name GeneradorMundo
extends RefCounted
## Base de los generadores de mundo por misión (fase 4A). Cada tramo pide su geometría al generador del mundo de la
## misión (clave de datos "mundo" del tramo o del entorno: &"asteroides" | &"canon" | &"estacion" | &"tormenta" |
## &"nodriza" | &"final"). Las piezas (Piezas) salen de un RNG PROPIO sembrado por dato ("semilla_mundo" del entorno +
## índice del tramo): no tocan Juego.rng, así el mundo no cambia las oleadas y es determinista.
## Ninguna pieza invade el corredor del raíl (rectángulo ±22×±12 m + margen, todas las ramas), las rutas del bot
## (normal y explorar, segmento a segmento), los blancos, Núcleos, rescate, portal ni los secretos ajenos: lo que choca se
## descarta PIEZA A PIEZA, así un macizo atravesado por una ruta queda con un túnel o un arco justo ahí.
## Los generadores concretos (MundoCinturon, MundoCanon, MundoEstacion, MundoTormenta, MundoNodriza, MundoFinal) solo
## deciden qué piezas van y dónde: `paso_rail` (cada PASO_RAIL m del camino), `arena` (zona abierta) y `jefe`.

const RAIL_ANCHO: float = 22.0
const RAIL_ALTO: float = 12.0
const MARGEN_RAIL: float = 8.0
const MARGEN_RUTA: float = 16.0
const MUESTRA_RAIL: float = 8.0
const MUESTRA_RUTA: float = 6.0
const PASO_RAIL: float = 36.0
## Reservas (radio) alrededor de blancos, Núcleos, rescate y portal de salida (este, además de su radio).
const RESERVA_BLANCO: float = 40.0
const RESERVA_NUCLEO: float = 18.0
const RESERVA_RESCATE: float = 60.0
const RESERVA_PORTAL: float = 24.0
## Grosor de las paredes de los tubos de Secretos (Secretos.GROSOR) + holgura.
const HOLGURA_TUBO: float = 5.0
const MAX_LUCES: int = 2
## Fase 12: banda del raíl donde aparecen las torretas (TramoRail._aparecer: |x| 32-44 m, |y| ≤ 12 m). Ninguna pieza con
## colisión ni decoración nueva queda a menos de MARGEN_TORRETA (radio de la torreta + el margen de Mision.campo.ocupado)
## de ella: así una torreta nunca aparece dentro de una roca o pared (antes se movía hacia arriba y podía quedar dentro
## del techo o escondida detrás).
const BANDA_X: Array[float] = [32.0, 38.0, 44.0]
const BANDA_Y: Array[float] = [-12.0, 0.0, 12.0]
const MARGEN_TORRETA: float = 8.0

## Modo de cada paso del raíl.
const TRONCO: int = 0
const CERRADO: int = 1
const ABIERTO: int = 2

var piezas: Piezas = Piezas.new()
## Luces de acento {"p": Vector3, "color": Color, "rango": float} (CampoAsteroides crea como mucho unas pocas).
var luces: Array[Dictionary] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var descartadas: int = 0
## Material de las paredes de cuevas/túneles y de los macizos de cada mundo (lo fija cada generador).
var material_masa: StringName = &"roca"
var _rejilla: RejillaPuntos = RejillaPuntos.new()
var _margen: float = MARGEN_RAIL
## {"c": Vector3, "r": float, "id": StringName}
var _reservas: Array[Dictionary] = []
var _libre: Callable = Callable()
var _grupo: StringName = &""
## Fase 12: decoración. RNG propio (no cambia la geometría de siempre al variar la densidad por preset) y densidad del
## preset (DatosDecoracion). Las piezas de decoración llevan "detalle": true (alcance de dibujo corto, sin sombra).
var rng_detalle: RandomNumberGenerator = RandomNumberGenerator.new()
var densidad: float = 1.0
## Maquinaria que gira (turbinas, ventiladores): {"t": Transform3D (pivote; gira sobre su eje Z), "radio": float,
## "vel": rad/s, "piezas": Array[Dictionary] (malla, material, t local, medidas)}. Sin colisión: su barrido queda
## reservado (no invade raíl, rutas ni reservas).
var giratorios: Array[Dictionary] = []
var _banda: RejillaPuntos = RejillaPuntos.new()
var _es_detalle: bool = false
## Reservas solo para la decoración: puntos de aparición de las oleadas de la zona.
var _reservas_detalle: Array[Dictionary] = []
## v1.1: mundo de este generador y pasajes estrechos opcionales de la zona (DatosPasajes): {"id", "tipo", "t" (marco:
## -Z a lo largo), "a" y "b" (bocas), "ancho", "alto", "largo"}. Azar propio: no cambia la geometría de siempre.
var mundo_id: StringName = &""
var pasajes: Array[Dictionary] = []
var rng_pasajes: RandomNumberGenerator = RandomNumberGenerator.new()
## v1.2 · Obstáculos destructibles (DatosDestructibles). Azar propio (no toca `rng`, `rng_detalle` ni Juego.rng: la geometría de
## siempre y las oleadas no cambian). Algunas rocas pequeñas de las piezas se marcan con "destructible": true (siguen en
## `piezas` tal cual: solo cambia cómo las dibuja CampoAsteroides); los extra y los tapones de pasaje van aparte, en
## `destructibles` ({"t", "medidas", "malla", "material", "colision", "tipo": &"extra" | &"tapon", "grupo"}), y NO están en
## `piezas`, así ninguna prueba ni consulta de geometría los toma por pared indispensable.
var destructibles: Array[Dictionary] = []
var rng_destruct: RandomNumberGenerator = RandomNumberGenerator.new()
var destructibles_activos: bool = false
var _conversion: bool = false
var _pasos_rail: Array[Dictionary] = []


static func crear(mundo: StringName) -> GeneradorMundo:
	var generador: GeneradorMundo = null
	match mundo:
		&"asteroides":
			generador = MundoCinturon.new()
		&"canon":
			generador = MundoCanon.new()
		&"estacion":
			generador = MundoEstacion.new()
		&"tormenta":
			generador = MundoTormenta.new()
		&"nodriza":
			generador = MundoNodriza.new()
		&"final":
			generador = MundoFinal.new()
	if generador != null:
		generador.mundo_id = mundo
	return generador


## Mundo de un tramo: su clave "mundo" o la del entorno de la misión (&"" = sin generador: escena de prueba, arenas de jefe).
static func mundo_de(mision: Mision, datos: Dictionary) -> StringName:
	if datos.has("mundo"):
		return StringName(datos["mundo"])
	if mision == null:
		return &""
	var entorno: Dictionary = mision.definicion.get("entorno", {})
	return StringName(entorno.get("mundo", &""))


static func semilla_de(mision: Mision, indice: int) -> int:
	var entorno: Dictionary = mision.definicion.get("entorno", {}) if mision != null else {}
	return hash([int(entorno.get("semilla_mundo", 1)), indice, String(entorno.get("mundo", ""))])


func _iniciar(mision: Mision, indice: int, libre: Callable, margen: float) -> void:
	rng.seed = semilla_de(mision, indice)
	rng_detalle.seed = hash([semilla_de(mision, indice), "detalle"])
	densidad = DatosDecoracion.densidad()
	_libre = libre
	_margen = margen
	rng_destruct.seed = hash([semilla_de(mision, indice), "destructibles"])
	destructibles_activos = mision != null and DatosDestructibles.activa_en(mision.id_mision) and not DatosDestructibles.estilo(mundo_id).is_empty()


# --- Raíl ------------------------------------------------------------------------------------------------------

func generar_rail(tramo: TramoRail, libre: Callable) -> void:
	_iniciar(tramo.mision, tramo.indice, libre, MARGEN_RAIL)
	for k: int in range(tramo.alternativas.size()):
		var c: Curve3D = tramo.alternativas[k]
		var total: float = c.get_baked_length()
		var d: float = -40.0
		while d <= total + 40.0:
			var m: Transform3D = tramo.marco_en(c, total, d)
			for x: float in [-RAIL_ANCHO, -RAIL_ANCHO * 0.5, 0.0, RAIL_ANCHO * 0.5, RAIL_ANCHO]:
				for y: float in [-RAIL_ALTO, 0.0, RAIL_ALTO]:
					_rejilla.agregar(m * Vector3(x, y, 0.0))
			d += MUESTRA_RAIL
		# Banda de torretas: muestreo fino (cada 4 m a lo largo, 3 m de lado) para que el margen sea fiel.
		d = -40.0
		while d <= total + 40.0:
			var mb: Transform3D = tramo.marco_en(c, total, d)
			for x: int in range(int(BANDA_X[0]), int(BANDA_X[BANDA_X.size() - 1]) + 1, 3):
				for y: int in range(int(BANDA_Y[0]), int(BANDA_Y[BANDA_Y.size() - 1]) + 1, 4):
					_banda.agregar(mb * Vector3(float(x), float(y), 0.0))
					_banda.agregar(mb * Vector3(-float(x), float(y), 0.0))
			d += 4.0
	var estilo: int = TRONCO
	match StringName(tramo.datos.get("estilo", &"")):
		&"cerrado":
			estilo = CERRADO
		&"abierto":
			estilo = ABIERTO
	for k: int in range(tramo.alternativas.size()):
		var c: Curve3D = tramo.alternativas[k]
		var total: float = c.get_baked_length()
		var desde: float = 0.0 if k == 0 else tramo.d_separacion
		var hasta: float = total if k == 0 else tramo.d_union[k]
		var d: float = desde
		while d <= hasta:
			var modo: int = estilo
			if not tramo.ramas.is_empty() and d > tramo.d_separacion and d < tramo.d_union[k]:
				modo = CERRADO if bool((tramo.ramas[k] as Dictionary).get("paredes", false)) else ABIERTO
			var marco: Transform3D = tramo.marco_en(c, total, d)
			# v1.2: en las grietas y túneles del raíl (CERRADO) ninguna roca se vuelve destructible.
			_conversion = destructibles_activos and modo != CERRADO
			paso_rail(marco, d, modo)
			_conversion = false
			if destructibles_activos and modo != CERRADO:
				_pasos_rail.append({"m": marco})
			_es_detalle = true
			detalle_rail(marco, d, modo)
			_es_detalle = false
			d += PASO_RAIL
	_extras_rail()


## Un paso de construcción del raíl: `m` es el marco del camino (x lateral, y arriba, -z avance) a `d` m del inicio.
func paso_rail(_m: Transform3D, _d: float, _modo: int) -> void:
	pass


## Fase 12: decoración de un paso del raíl (con rng_detalle y `densidad`; todo lo que pone pasa las mismas reglas).
func detalle_rail(_m: Transform3D, _d: float, _modo: int) -> void:
	pass


# --- Zona abierta / arena --------------------------------------------------------------------------------------

func generar_arena(tramo: TramoArena, libre: Callable) -> void:
	_iniciar(tramo.mision, tramo.indice, libre, MARGEN_RUTA)
	var entrada: Vector3 = tramo.ancla.origin
	# Entrada y salida: corredor del raíl completo (±22×±12 m), que el tramo anterior y el siguiente cruzan la zona.
	_reservar_corredor(entrada + tramo.ancla.basis.z * 260.0, entrada)
	_rejilla.agregar_segmento(entrada, tramo.centro, MUESTRA_RUTA)
	for nombre: StringName in [&"normal", &"explorar"]:
		var previo: Vector3 = entrada
		for paso: Dictionary in tramo.ruta_bot(nombre):
			var p: Vector3 = paso["p"]
			_rejilla.agregar_segmento(previo, p, MUESTRA_RUTA)
			previo = p
		if tramo.tiene_salida():
			_rejilla.agregar_segmento(previo, tramo.salida().origin, MUESTRA_RUTA)
	if tramo.tiene_salida():
		var s: Transform3D = tramo.salida()
		_reservar_corredor(s.origin + s.basis.z * 160.0, s.origin - s.basis.z * 900.0)
		var radio_portal: float = float((tramo.datos["salida"] as Dictionary).get("radio", 30.0))
		_reservar(s.origin, radio_portal + RESERVA_PORTAL, &"")
	for def: Dictionary in tramo.datos.get("blancos", []):
		_reservar(tramo.aglobal(def["en"]), RESERVA_BLANCO, &"")
	for def: Dictionary in tramo.datos.get("coleccionables", []):
		_reservar(tramo.aglobal(def["en"]), RESERVA_NUCLEO, &"")
	if tramo.datos.has("rescate"):
		_reservar(tramo.aglobal((tramo.datos["rescate"] as Dictionary)["en"]), RESERVA_RESCATE, &"")
	for def: Dictionary in tramo.datos.get("secretos", []):
		var r: float = float(def.get("largo", def.get("tamano", 10.0))) * 0.5 + 30.0
		_reservar(tramo.aglobal(def["en"]), r, StringName(def["id"]))
	# Desafíos de vuelo libre (fase 3D): anillos, el circuito entre ellos y balizas quedan libres.
	if bool(tramo.datos.get("zona_abierta", false)) and DatosDesafios.tiene(tramo.mision.id_mision):
		var desafio: Dictionary = DatosDesafios.de(tramo.mision.id_mision)
		for clave: String in ["anillos", "balizas"]:
			var previo: Vector3 = Vector3.INF
			for local: Vector3 in (desafio.get(clave, {}) as Dictionary).get("puntos", []):
				var p: Vector3 = tramo.aglobal(local)
				_reservar(p, 40.0, &"")
				if clave == "anillos" and previo != Vector3.INF:
					_rejilla.agregar_segmento(previo, p, MUESTRA_RUTA)
				previo = p
	# Fase 12: la decoración deja libres los puntos de aparición de las oleadas y patrullas ("en" + dispersión).
	for clave: String in ["oleadas", "patrullas"]:
		for oleada: Dictionary in tramo.datos.get(clave, []):
			for grupo: Dictionary in oleada.get("grupos", []):
				if grupo.has("en"):
					var r_aparicion: float = float(grupo.get("dispersion", 60.0)) * 1.2 + DatosDecoracion.RESERVA_APARICION
					_reservas_detalle.append({"c": tramo.aglobal(grupo["en"]), "r": r_aparicion, "id": &""})
	if StringName(tramo.datos.get("fin", &"")) == &"jefe":
		_reservar(tramo.centro, float(tramo.datos.get("hueco_centro", 200.0)), &"")
		jefe(tramo)
		_es_detalle = true
		detalle_jefe(tramo)
		_es_detalle = false
	else:
		# v1.1: primero los pasajes estrechos (reservan su hueco: nada de lo que venga después lo tapa).
		_generar_pasajes(tramo)
		_conversion = destructibles_activos
		arena(tramo)
		_conversion = false
		secretos(tramo)
		_extras_zona(tramo)
		_es_detalle = true
		detalle_arena(tramo)
		_es_detalle = false


# --- Pasajes estrechos (v1.1) -----------------------------------------------------------------------------------

## Coloca los pasajes del mundo (DatosPasajes.POR_MUNDO) en sitios donde caben enteros: sin tocar rutas, reservas,
## apariciones ni otros tramos, con las dos bocas despejadas y dentro de la zona.
func _generar_pasajes(tramo: TramoArena) -> void:
	var formas: Array = DatosPasajes.POR_MUNDO.get(mundo_id, [])
	if formas.is_empty():
		return
	rng_pasajes.seed = hash([semilla_de(tramo.mision, tramo.indice), "pasajes"])
	var cantidad: int = formas.size() if tramo.limites.radio >= DatosPasajes.ZONA_CHICA else mini(formas.size(), DatosPasajes.MAX_ZONA_CHICA)
	var m: Vector3 = medio(tramo) * DatosPasajes.FRACCION_ZONA
	for k: int in range(cantidad):
		var forma: StringName = formas[k]
		for _intento: int in range(DatosPasajes.INTENTOS):
			var local: Vector3 = Vector3(rng_pasajes.randf_range(-m.x, m.x),
				rng_pasajes.randf_range(-m.y, m.y) * DatosPasajes.FRACCION_VERTICAL / DatosPasajes.FRACCION_ZONA, rng_pasajes.randf_range(-m.z, m.z))
			var marco: Transform3D = Transform3D(tramo.base * Basis(Vector3.UP, rng_pasajes.randf() * TAU), tramo.aglobal(local))
			if _poner_pasaje(tramo, marco, forma, StringName("pasaje_%d_%d" % [tramo.indice, k])):
				break


## Piezas (sin colocar) de un pasaje con esa forma en el marco dado (-Z a lo largo del paso).
func piezas_pasaje(marco: Transform3D, forma: StringName) -> Array[Dictionary]:
	var d: Dictionary = DatosPasajes.FORMAS[forma]
	var w: float = float(d["ancho"])
	var h: float = float(d["alto"])
	var largo: float = float(d["largo"])
	var g: float = float(d["grosor"])
	var lista: Array[Dictionary] = []
	var partes: int = 3
	match forma:
		&"desfiladero":
			for k: int in range(partes):
				var z: float = (float(k) - 1.0) * largo / float(partes)
				for lado: float in [-1.0, 1.0]:
					lista.append(_pieza_local(marco, Vector3(lado * (w + g) * 0.5, 0.0, z), Vector3(g, h, largo / float(partes) + 0.3), material_masa))
		&"tunel":
			for k: int in range(partes):
				var z: float = (float(k) - 1.0) * largo / float(partes)
				for lado: float in [-1.0, 1.0]:
					lista.append(_pieza_local(marco, Vector3(lado * (w + g) * 0.5, 0.0, z), Vector3(g, h + g * 2.0, largo / float(partes) + 0.3), material_masa))
					lista.append(_pieza_local(marco, Vector3(0.0, lado * (h + g) * 0.5, z), Vector3(w, g, largo / float(partes) + 0.3), material_masa))
		&"techo":
			for k: int in range(partes):
				var z: float = (float(k) - 1.0) * largo / float(partes)
				for lado: float in [-1.0, 1.0]:
					lista.append(_pieza_local(marco, Vector3(0.0, lado * (h + g) * 0.5, z), Vector3(w, g, largo / float(partes) + 0.3), material_masa))
		&"arco":
			var porticos: int = int(d["porticos"])
			var lp: float = float(d["largo_portico"])
			for k: int in range(porticos):
				var z: float = -largo * 0.5 + lp * 0.5 + float(k) * (largo - lp) / float(maxi(porticos - 1, 1))
				for lado: float in [-1.0, 1.0]:
					lista.append(_pieza_local(marco, Vector3(lado * (w + g) * 0.5, -g * 0.5, z), Vector3(g, h + g, lp), material_masa))
				lista.append(_pieza_local(marco, Vector3(0.0, (h + g) * 0.5, z), Vector3(w + g * 2.0, g, lp), material_masa))
	return lista


func _pieza_local(marco: Transform3D, local: Vector3, medidas: Vector3, material: StringName, colision: int = Piezas.CAJA) -> Dictionary:
	return {"malla": &"caja", "material": material, "t": Transform3D(marco.basis.orthonormalized(), marco * local), "medidas": medidas,
		"colision": colision, "grupo": _grupo}


## Intenta poner un pasaje entero; si alguna pieza no cabe o una boca queda tapada o fuera de la zona, no pone nada.
func _poner_pasaje(tramo: TramoArena, marco: Transform3D, forma: StringName, id: StringName) -> bool:
	var d: Dictionary = DatosPasajes.FORMAS[forma]
	var largo: float = float(d["largo"])
	var w: float = float(d["ancho"])
	var h: float = float(d["alto"])
	var centro: Vector3 = marco.origin
	if centro.distance_to(tramo.centro) < DatosPasajes.LEJOS_DEL_CENTRO:
		return false
	for otro: Dictionary in pasajes:
		if centro.distance_to((otro["t"] as Transform3D).origin) < DatosPasajes.SEPARACION:
			return false
	var a: Vector3 = marco * Vector3(0.0, 0.0, largo * 0.5)
	var b: Vector3 = marco * Vector3(0.0, 0.0, -largo * 0.5)
	var eje: Vector3 = (b - a).normalized()
	var hueco: float = minf(w, h) * 0.5
	# El eje (con el tramo libre delante de cada boca) queda dentro de la zona, lejos de las apariciones y despejado.
	var pasos: int = ceili((largo + DatosPasajes.BOCA_LIBRE * 2.0) / 20.0)
	for i: int in range(pasos + 1):
		var p: Vector3 = (a - eje * DatosPasajes.BOCA_LIBRE).lerp(b + eje * DatosPasajes.BOCA_LIBRE, float(i) / float(pasos))
		if tramo.limites.fraccion(p) > DatosPasajes.LIMITE_MAX:
			return false
		if piezas.choca(p, hueco + 2.0):
			return false
		if _libre.is_valid() and not _libre.call(p, hueco):
			return false
		for reserva: Dictionary in _reservas_detalle:
			if p.distance_to(reserva["c"]) < float(reserva["r"]) + hueco:
				return false
		for reserva: Dictionary in _reservas:
			if p.distance_to(reserva["c"]) < float(reserva["r"]) + hueco:
				return false
	_grupo = id
	var candidatas: Array[Dictionary] = piezas_pasaje(marco, forma)
	for candidata: Dictionary in candidatas:
		if not cabe(candidata):
			_grupo = &""
			return false
	for candidata: Dictionary in candidatas:
		piezas.agregar(candidata["malla"], candidata["material"], candidata["t"], candidata["medidas"], int(candidata["colision"]), _grupo)
	# Hueco reservado (lo propio del pasaje no cuenta): ni el mundo ni la decoración ni las rocas lo tapan.
	for i: int in range(pasos + 1):
		var p: Vector3 = (a - eje * DatosPasajes.BOCA_LIBRE).lerp(b + eje * DatosPasajes.BOCA_LIBRE, float(i) / float(pasos))
		_reservar(p, hueco + 3.0, id)
	_marcar_pasaje(marco, forma)
	# v1.2: algunos pasajes cerrados llevan un tapón agrietado en una boca (el atajo se abre a tiros).
	var con_tapon: bool = false
	if destructibles_activos and forma in DatosDestructibles.TAPON_FORMAS and rng_destruct.randf() < DatosDestructibles.PROBABILIDAD_TAPON:
		con_tapon = _poner_tapon(marco, forma, id)
	_grupo = &""
	pasajes.append({"id": id, "tipo": forma, "t": Transform3D(marco.basis.orthonormalized(), centro), "a": a, "b": b, "ancho": w, "alto": h,
		"largo": largo, "tapon": con_tapon})
	return true


## Luces de las bocas y guías por dentro (sin colisión): el jugador ve de lejos que por ahí se pasa.
func _marcar_pasaje(marco: Transform3D, forma: StringName) -> void:
	var d: Dictionary = DatosPasajes.FORMAS[forma]
	var w: float = float(d["ancho"])
	var h: float = minf(float(d["alto"]), 40.0)
	var largo: float = float(d["largo"])
	var marca: StringName = DatosPasajes.MATERIAL_MARCA
	for boca: float in [-0.5, 0.5]:
		var z: float = boca * (largo + 1.5)
		for lado: float in [-1.0, 1.0]:
			franja(Transform3D(marco.basis, marco * Vector3(lado * (w * 0.5 - 0.8), 0.0, z)), Vector3(1.2, h * 0.9, 1.2), marca)
		if forma != &"desfiladero":
			franja(Transform3D(marco.basis, marco * Vector3(0.0, h * 0.5 - 0.8, z)), Vector3(w * 0.9, 1.2, 1.2), marca)
	var guias: int = maxi(1, int(largo / DatosPasajes.PASO_GUIA))
	for i: int in range(1, guias):
		var z2: float = -largo * 0.5 + largo * float(i) / float(guias)
		for lado2: float in [-1.0, 1.0]:
			if forma == &"techo":
				franja(Transform3D(marco.basis, marco * Vector3(lado2 * w * 0.3, h * 0.5 - 0.5, z2)), Vector3(6.0, 0.6, 1.0), marca)
			else:
				franja(Transform3D(marco.basis, marco * Vector3(lado2 * (w * 0.5 - 0.5), 0.0, z2)), Vector3(0.6, 6.0, 1.0), marca)
	luz(marco.origin, Color(0.55, 0.85, 1.0), 80.0)


## ¿El punto (con su margen) cae en el hueco de algún pasaje o delante de una de sus bocas?
func en_pasaje(punto: Vector3, margen: float) -> bool:
	for pasaje: Dictionary in pasajes:
		var local: Vector3 = (pasaje["t"] as Transform3D).affine_inverse() * punto
		if absf(local.x) < float(pasaje["ancho"]) * 0.5 + margen and absf(local.y) < minf(float(pasaje["alto"]), 60.0) * 0.5 + margen \
				and absf(local.z) < float(pasaje["largo"]) * 0.5 + DatosPasajes.BOCA_LIBRE + margen:
			return true
	return false


func _reservar_corredor(a: Vector3, b: Vector3) -> void:
	var base: Basis = Util3D.mirando(b - a)
	for x: float in [-RAIL_ANCHO, 0.0, RAIL_ANCHO]:
		for y: float in [-RAIL_ALTO, 0.0, RAIL_ALTO]:
			var desvio: Vector3 = base * Vector3(x, y, 0.0)
			_rejilla.agregar_segmento(a + desvio, b + desvio, MUESTRA_RUTA)


func arena(_tramo: TramoArena) -> void:
	pass


func jefe(_tramo: TramoArena) -> void:
	pass


## Fase 12: decoración de la zona abierta y de la arena del jefe (rng_detalle, `densidad`).
func detalle_arena(_tramo: TramoArena) -> void:
	pass


func detalle_jefe(_tramo: TramoArena) -> void:
	pass


## Cuántas piezas de decoración poner para `base` en el preset medio (redondeo determinista con rng_detalle).
func cuantas(base: float) -> int:
	var x: float = base * densidad
	var n: int = int(floor(x))
	if rng_detalle.randf() < x - float(n):
		n += 1
	return n


func _reservar(centro: Vector3, radio: float, id: StringName) -> void:
	_reservas.append({"c": centro, "r": radio, "id": id})


## Medias medidas de la zona (caja) o un cubo del radio (esfera).
static func medio(tramo: TramoArena) -> Vector3:
	if tramo.limites.caja != Vector3.ZERO:
		return tramo.limites.caja
	return Vector3.ONE * tramo.limites.radio


# --- Colocación ------------------------------------------------------------------------------------------------

## Pieza en coordenadas locales del marco `m` (con un giro local opcional).
func poner_local(m: Transform3D, local: Vector3, medidas: Vector3, malla: StringName, material: StringName,
		colision: int = Piezas.CAJA, giro: Basis = Basis.IDENTITY) -> bool:
	return poner(Transform3D(m.basis * giro, m * local), medidas, malla, material, colision)


## Agrega la pieza si no invade nada reservado. Devuelve si quedó.
func poner(t: Transform3D, medidas: Vector3, malla: StringName, material: StringName, colision: int = Piezas.CAJA) -> bool:
	var candidata: Dictionary = {"malla": malla, "material": material, "t": Transform3D(t.basis.orthonormalized(), t.origin),
		"medidas": medidas, "colision": colision, "grupo": _grupo}
	if not cabe(candidata):
		descartadas += 1
		return false
	piezas.agregar(malla, material, t, medidas, colision, _grupo, _es_detalle)
	return true


func cabe(pieza: Dictionary) -> bool:
	if _rejilla.toca(pieza, _margen):
		return false
	if (_es_detalle or int(pieza["colision"]) != Piezas.SIN_COLISION) and _banda.cantidad > 0 \
			and _banda.toca(pieza, MARGEN_TORRETA):
		return false
	if _es_detalle:
		for reserva: Dictionary in _reservas_detalle:
			if Piezas.distancia(pieza, reserva["c"]) < float(reserva["r"]):
				return false
	for reserva: Dictionary in _reservas:
		if _grupo != &"" and StringName(reserva["id"]) == _grupo:
			continue
		if Piezas.distancia(pieza, reserva["c"]) < float(reserva["r"]):
			return false
	if _libre.is_valid() and not _libre.call((pieza["t"] as Transform3D).origin, minf(Piezas.radio(pieza), 30.0)):
		return false
	return true


## Bloque de roca (una de 3 variantes) de `medidas`, orientado con un giro al azar alrededor de Y.
func bloque(centro: Vector3, medidas: Vector3, material: StringName, base: Basis = Basis.IDENTITY) -> bool:
	var azar: RandomNumberGenerator = _azar()
	var giro: Basis = base * Basis(Vector3.UP, azar.randf() * TAU)
	return poner(Transform3D(giro, centro), medidas, StringName("bloque_%d" % azar.randi_range(0, 2)), material)


## RNG de lo que se está poniendo: el de la decoración (fase 12) no toca la secuencia de la geometría de siempre.
func _azar() -> RandomNumberGenerator:
	return rng_detalle if _es_detalle else rng


## Roca facetada (malla de radio 1, colisión de esfera) de radio `r`.
func roca(centro: Vector3, r: float, malla: StringName, material: StringName) -> bool:
	var azar: RandomNumberGenerator = _azar()
	var giro: Basis = Basis.from_euler(Vector3(azar.randf() * TAU, azar.randf() * TAU, azar.randf() * TAU))
	var puesta: bool = poner(Transform3D(giro, centro), Vector3.ONE * r * 2.0, malla, material, Piezas.ESFERA)
	if puesta and _conversion and not _es_detalle and r >= DatosDestructibles.RADIO_MIN_ROCA and r <= DatosDestructibles.RADIO_MAX_ROCA:
		_marcar_destructible_si_toca()
	return puesta


## Marca la última pieza puesta (una roca) como destructible con la fracción de DatosDestructibles.FRACCION_ROCAS.
func _marcar_destructible_si_toca() -> void:
	if rng_destruct.randf() < DatosDestructibles.FRACCION_ROCAS:
		piezas.lista[piezas.lista.size() - 1]["destructible"] = true


# --- Destructibles extra y tapones (v1.2) ---------------------------------------------------------------------------

## Registra un destructible aparte (fuera de `piezas`) si cabe: sin invadir raíl, rutas, reservas, apariciones ni la banda de
## torretas (las mismas reglas que la decoración) y, salvo los tapones, sin tocar piezas sólidas ni otros destructibles.
func _registrar_destructible(t: Transform3D, medidas: Vector3, malla: StringName, material: StringName, colision: int, tipo: StringName,
		grupo: StringName) -> bool:
	var candidata: Dictionary = {"malla": malla, "material": material, "t": Transform3D(t.basis.orthonormalized(), t.origin), "medidas": medidas,
		"colision": colision, "grupo": grupo}
	var antes_detalle: bool = _es_detalle
	var antes_grupo: StringName = _grupo
	_es_detalle = true
	_grupo = grupo
	var cabe_aqui: bool = cabe(candidata)
	_es_detalle = antes_detalle
	_grupo = antes_grupo
	if not cabe_aqui:
		return false
	var radio_nuevo: float = Piezas.radio(candidata) if colision == Piezas.CAJA else medidas.x * 0.5
	if tipo != &"tapon":
		if piezas.choca(t.origin, radio_nuevo + 3.0):
			return false
		for otro: Dictionary in destructibles:
			var radio_otro: float = Piezas.radio(otro) if int(otro["colision"]) == Piezas.CAJA else (otro["medidas"] as Vector3).x * 0.5
			if t.origin.distance_to((otro["t"] as Transform3D).origin) < radio_nuevo + radio_otro + 3.0:
				return false
	destructibles.append(candidata.merged({"tipo": tipo}))
	return true


## Un destructible extra del estilo del mundo (roca flotante, bloque, resto o módulo débil) en `centro`.
func _poner_extra(centro: Vector3) -> bool:
	var estilo: Dictionary = DatosDestructibles.estilo(mundo_id)
	var mallas: Array = estilo["mallas"]
	var malla: StringName = mallas[rng_destruct.randi_range(0, mallas.size() - 1)]
	var tamano: Vector2 = estilo["tamano"]
	var r: float = rng_destruct.randf_range(tamano.x, tamano.y)
	var giro: Basis = Basis.from_euler(Vector3(rng_destruct.randf() * TAU, rng_destruct.randf() * TAU, rng_destruct.randf() * TAU))
	var esfera: bool = StringName(estilo["forma"]) == &"esfera"
	var medidas: Vector3 = Vector3.ONE * r * 2.0
	if not esfera:
		medidas = Vector3(r * 2.0 * rng_destruct.randf_range(0.8, 1.2), r * 2.0 * rng_destruct.randf_range(0.6, 1.0), r * 2.0 * rng_destruct.randf_range(0.8, 1.2))
	return _registrar_destructible(Transform3D(giro, centro), medidas, malla, StringName(estilo["material"]),
		Piezas.ESFERA if esfera else Piezas.CAJA, &"extra", &"")


## Destructibles sueltos en el espacio libre de una zona abierta (lejos del centro; el resto lo descarta `cabe`).
func _extras_zona(tramo: TramoArena) -> void:
	if not destructibles_activos:
		return
	var m: Vector3 = medio(tramo) * 0.85
	var colocados: int = 0
	for _intento: int in range(DatosDestructibles.EXTRAS_ZONA * 14):
		if colocados >= DatosDestructibles.EXTRAS_ZONA:
			break
		var centro: Vector3 = tramo.aglobal(Vector3(rng_destruct.randf_range(-m.x, m.x), rng_destruct.randf_range(-m.y, m.y), rng_destruct.randf_range(-m.z, m.z)))
		if tramo.limites.fraccion(centro) > DatosPasajes.LIMITE_MAX or centro.distance_to(tramo.centro) < DatosPasajes.LEJOS_DEL_CENTRO:
			continue
		if _poner_extra(centro):
			colocados += 1


## Destructibles al lado del raíl (uno cada ~PASO_RAIL / PROBABILIDAD_RAIL m en tramos abiertos y troncos): siempre fuera del
## corredor y de la banda de torretas; el raíl nunca los necesita.
func _extras_rail() -> void:
	if not destructibles_activos:
		_pasos_rail.clear()
		return
	for paso: Dictionary in _pasos_rail:
		var m: Transform3D = paso["m"]
		var lado: float = -1.0 if rng_destruct.randf() < 0.5 else 1.0
		var local: Vector3 = Vector3(lado * rng_destruct.randf_range(DatosDestructibles.RAIL_X.x, DatosDestructibles.RAIL_X.y),
			rng_destruct.randf_range(-DatosDestructibles.RAIL_Y, DatosDestructibles.RAIL_Y), rng_destruct.randf_range(-DatosDestructibles.RAIL_Z, DatosDestructibles.RAIL_Z))
		if rng_destruct.randf() < DatosDestructibles.PROBABILIDAD_RAIL:
			_poner_extra(m * local)
	_pasos_rail.clear()


## Tapón agrietado en una boca del pasaje (marco del pasaje, -Z a lo largo): llena el hueco entre las paredes. El pasaje
## sigue siendo opcional (nadie lo necesita) y con un par de tiros se abre el atajo.
func _poner_tapon(marco: Transform3D, forma: StringName, id: StringName) -> bool:
	var d: Dictionary = DatosPasajes.FORMAS[forma]
	var w: float = float(d["ancho"])
	var h: float = float(d["alto"])
	var largo: float = float(d["largo"])
	var g: float = float(d["grosor"])
	var e: float = DatosDestructibles.TAPON_GROSOR
	var boca: float = -1.0 if rng_destruct.randf() < 0.5 else 1.0
	var medidas: Vector3 = Vector3(w + 0.6, h, e)
	var z: float = boca * (largo * 0.5 - e * 0.5)
	var y: float = 0.0
	if forma == &"arco":
		medidas = Vector3(w + 0.6, h + g, e)
		y = -g * 0.5
		z = boca * (largo * 0.5 - float(d["largo_portico"]) * 0.5)
	var malla: StringName = DatosDestructibles.MALLAS_TAPON[rng_destruct.randi_range(0, DatosDestructibles.MALLAS_TAPON.size() - 1)]
	return _registrar_destructible(Transform3D(marco.basis.orthonormalized(), marco * Vector3(0.0, y, z)), medidas, malla, material_masa, Piezas.CAJA, &"tapon", id)


## Cúmulo de rocas que forma un macizo de radio `radio`: lo que toque una ruta se descarta y queda un túnel.
func cumulo(centro: Vector3, radio: float, mallas: Array[StringName], material: StringName) -> void:
	var paso: float = radio * 0.42
	var n: int = ceili(radio / paso)
	for ix: int in range(-n, n + 1):
		for iy: int in range(-n, n + 1):
			for iz: int in range(-n, n + 1):
				var local: Vector3 = Vector3(ix, iy * 0.8, iz) * paso
				if local.length() > radio - paso * 0.3:
					continue
				local += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * paso * 0.2
				var malla: StringName = mallas[rng.randi_range(0, mallas.size() - 1)]
				roca(centro + local, paso * rng.randf_range(0.7, 0.85), malla, &"" if vetas(malla) else material)


## Las rocas con vetas de lava llevan sus propios materiales (no se les pone material encima).
static func vetas(malla: StringName) -> bool:
	return malla == &"roca_3" or malla == &"roca_4" or malla == &"roca_5"


## Anillo de `n` tramos de caja (sección `seccion`: ancho radial × alto) alrededor del eje Y de `base`.
func anillo(centro: Vector3, base: Basis, radio: float, n: int, seccion: Vector2, material: StringName) -> void:
	var largo: float = TAU * radio / float(n) * 1.06
	for i: int in range(n):
		var angulo: float = TAU * (float(i) + 0.5) / float(n)
		var radial: Vector3 = base * Vector3(cos(angulo), 0.0, sin(angulo))
		var tangente: Vector3 = base * Vector3(-sin(angulo), 0.0, cos(angulo))
		var giro: Basis = Basis(radial, base.y, tangente).orthonormalized()
		poner(Transform3D(giro, centro + radial * radio), Vector3(seccion.x, seccion.y, largo), &"caja", material)


## Conducto hueco de sección `hueco` (ancho × alto) de `a` a `b`, en tramos de ~40 m: se vuela por dentro y por fuera.
func ducto(a: Vector3, b: Vector3, hueco: Vector2, grosor: float, material: StringName, acento: StringName = &"") -> void:
	var total: float = a.distance_to(b)
	if total < 1.0:
		return
	var partes: int = maxi(1, ceili(total / 40.0))
	var base: Basis = Util3D.mirando(b - a)
	var largo: float = total / float(partes) + 0.4
	for i: int in range(partes):
		var m: Transform3D = Transform3D(base, a.lerp(b, (float(i) + 0.5) / float(partes)))
		for lado: float in [-1.0, 1.0]:
			poner_local(m, Vector3(lado * (hueco.x + grosor) * 0.5, 0.0, 0.0), Vector3(grosor, hueco.y + grosor * 2.0, largo), &"caja", material)
			poner_local(m, Vector3(0.0, lado * (hueco.y + grosor) * 0.5, 0.0), Vector3(hueco.x, grosor, largo), &"caja", material)
		if acento != &"" and i % 2 == 0:
			franja(Transform3D(base, m * Vector3(0.0, hueco.y * 0.5 + grosor + 0.3, 0.0)), Vector3(hueco.x * 0.4, 0.5, largo * 0.8), acento)


## Viga recta de `a` a `b` partida en tramos de ~`largo` m (si una ruta la cruza, solo cae ese tramo).
func viga(a: Vector3, b: Vector3, grosor: Vector2, material: StringName, largo: float = 40.0, malla: StringName = &"caja") -> void:
	var total: float = a.distance_to(b)
	if total < 1.0:
		return
	var partes: int = maxi(1, ceili(total / largo))
	var base: Basis = Util3D.mirando(b - a)
	for i: int in range(partes):
		var centro: Vector3 = a.lerp(b, (float(i) + 0.5) / float(partes))
		poner(Transform3D(base, centro), Vector3(grosor.x, grosor.y, total / float(partes) + 0.5), malla, material)


## Franja emisiva sin colisión (acentos de luz, bordes, ventanales).
func franja(t: Transform3D, medidas: Vector3, material: StringName) -> bool:
	return poner(t, medidas, &"caja", material, Piezas.SIN_COLISION)


## Fase 12: maquinaria que gira sobre el eje Z de `pivote` con radio de barrido `radio` y grosor `grosor` (a lo largo
## del eje). Devuelve su índice o -1 si su barrido invade algo reservado (entonces no se pone). `aro`: solo ocupa el
## borde (un aro que gira sobre sí mismo barre su propio toro); si no, el disco entero. Piezas con pieza_giratoria().
func girador(pivote: Transform3D, radio: float, vel: float, grosor: float = 0.0, aro: bool = false) -> int:
	var t: Transform3D = Transform3D(pivote.basis.orthonormalized(), pivote.origin)
	var holgura: float = DatosDecoracion.RESERVA_GIRO
	var espesor: float = maxf(grosor, radio * 0.25) + holgura * 2.0
	var barridos: Array[Dictionary] = []
	if aro:
		var n: int = 16
		for i: int in range(n):
			var angulo: float = TAU * (float(i) + 0.5) / float(n)
			var radial: Vector3 = Vector3(cos(angulo), sin(angulo), 0.0)
			var tangente: Vector3 = Vector3(-sin(angulo), cos(angulo), 0.0)
			barridos.append({"t": t * Transform3D(Basis(radial, Vector3.FORWARD, tangente), radial * radio),
				"medidas": Vector3(espesor, espesor, TAU * radio / float(n) + holgura)})
	else:
		barridos.append({"t": t, "medidas": Vector3((radio + holgura) * 2.0, (radio + holgura) * 2.0, espesor)})
	var antes: bool = _es_detalle
	_es_detalle = true
	var libre: bool = true
	for barrido: Dictionary in barridos:
		var candidata: Dictionary = {"malla": &"caja", "material": &"", "t": barrido["t"], "medidas": barrido["medidas"],
			"colision": Piezas.CAJA, "grupo": _grupo}
		if not cabe(candidata):
			libre = false
			break
	_es_detalle = antes
	if not libre:
		descartadas += 1
		return -1
	giratorios.append({"t": t, "radio": radio, "vel": vel, "piezas": []})
	return giratorios.size() - 1


## Pieza de un girador (`local`: transformación respecto al pivote; la malla unidad se escala a `medidas`).
func pieza_giratoria(indice: int, local: Transform3D, medidas: Vector3, malla: StringName, material: StringName) -> void:
	if indice < 0:
		return
	((giratorios[indice] as Dictionary)["piezas"] as Array).append({"malla": malla, "material": material, "t": local, "medidas": medidas})


## Rotor de `aspas` aspas (radio `largo`, ancho `ancho`) con buje, alrededor del eje Z de `pivote`.
func rotor(pivote: Transform3D, aspas: int, largo: float, ancho: float, vel: float, material: StringName, buje: StringName) -> int:
	var indice: int = girador(pivote, largo, vel)
	if indice < 0:
		return -1
	for i: int in range(aspas):
		var giro: Basis = Basis(Vector3.BACK, TAU * float(i) / float(aspas))
		pieza_giratoria(indice, Transform3D(giro, giro * Vector3(0.0, largo * 0.5 + ancho * 0.2, 0.0)),
			Vector3(ancho, largo, ancho * 0.18), &"aspa", material)
	pieza_giratoria(indice, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), Vector3(ancho * 0.9, ancho * 0.7, ancho * 0.9), &"cilindro", buje)
	return indice


func luz(p: Vector3, color: Color, rango: float) -> void:
	if luces.size() < MAX_LUCES:
		luces.append({"p": p, "color": color, "rango": rango})


# --- Secretos ---------------------------------------------------------------------------------------------------

## Geometría de cada secreto de la zona: cueva/túnel = macizo que envuelve el tubo de Secretos (se entra y se
## atraviesa); contenedor = nicho de estructuras abierto hacia el lado por el que llega la ruta.
func secretos(tramo: TramoArena) -> void:
	for def: Dictionary in tramo.datos.get("secretos", []):
		_grupo = StringName(def["id"])
		var centro: Vector3 = tramo.aglobal(def["en"])
		match StringName(def["tipo"]):
			&"cueva", &"tunel":
				var dir: Vector3 = tramo.base * (def.get("dir", Vector3.FORWARD) as Vector3)
				var medidas: Vector3 = Vector3(float(def["ancho"]), float(def["alto"]), float(def["largo"]))
				cascaron(Transform3D(Util3D.mirando(dir), centro), medidas, StringName(def["tipo"]) == &"cueva")
			&"contenedor":
				var abierto: Vector3 = _llegada(tramo, StringName(def["id"]), centro)
				nicho(Transform3D(Util3D.mirando(-abierto), centro), float(def.get("tamano", 6.0)))
		_grupo = &""


## Dirección (desde el secreto) por la que llega la ruta del bot a dispararle; si no hay, hacia el centro de la zona.
func _llegada(tramo: TramoArena, id: StringName, centro: Vector3) -> Vector3:
	for nombre: StringName in [&"explorar", &"normal"]:
		var previo: Vector3 = tramo.ancla.origin
		for paso: Dictionary in tramo.ruta_bot(nombre):
			if StringName(paso.get("disparar", &"")) == id and previo.distance_to(centro) > 1.0:
				return (previo - centro).normalized()
			previo = paso["p"]
	var hacia: Vector3 = tramo.centro - centro
	return hacia.normalized() if hacia.length() > 1.0 else Vector3.BACK


## Macizo alrededor de un tubo (marco: centro y -Z a lo largo): 4 losas pegadas a las paredes del tubo + masa exterior
## + balizas amarillas en las dos bocas. `cueva`: la masa es más grande (una montaña con la cueva dentro).
func cascaron(marco: Transform3D, medidas: Vector3, cueva: bool) -> void:
	var s: float = 26.0
	var w: float = medidas.x * 0.5 + HOLGURA_TUBO
	var h: float = medidas.y * 0.5 + HOLGURA_TUBO
	var largo: float = medidas.z
	# Losas en 3 tramos a lo largo: si una ruta roza una, el resto del macizo sigue en pie.
	for k: int in range(3):
		var z: float = (float(k) - 1.0) * largo / 3.0
		for lado: float in [-1.0, 1.0]:
			poner_local(marco, Vector3(lado * (w + s * 0.5), 0.0, z), Vector3(s, h * 2.0 + s * 2.0, largo / 3.0 + 0.2), &"caja", material_masa)
			poner_local(marco, Vector3(0.0, lado * (h + s * 0.5), z), Vector3(w * 2.0, s, largo / 3.0 + 0.2), &"caja", material_masa)
	var exterior: float = 1.6 if cueva else 1.0
	for i: int in range(6 if cueva else 3):
		var angulo: float = TAU * float(i) / (6.0 if cueva else 3.0) + rng.randf() * 0.5
		var lejos: float = (w + s) * 1.25
		var local: Vector3 = Vector3(cos(angulo) * lejos, sin(angulo) * lejos * 0.8, rng.randf_range(-0.25, 0.25) * largo)
		var tam: Vector3 = Vector3(s * 2.0, s * 1.8, largo * 0.8) * exterior * rng.randf_range(0.85, 1.15)
		var t: Transform3D = Transform3D(marco.basis, marco * local)
		poner(t, tam, StringName("bloque_%d" % rng.randi_range(0, 2)), material_masa)
	# Balizas en las bocas: el jugador ve dónde entrar.
	for boca: float in [-0.5, 0.5]:
		for lado: float in [-1.0, 1.0]:
			var p: Vector3 = Vector3(lado * (w - 1.5), -h + 2.5, boca * largo)
			franja(Transform3D(marco.basis, marco * p), Vector3(1.2, 3.5, 1.2), &"baliza_secreto")
	luz(marco * Vector3(0.0, 0.0, largo * 0.5 + 8.0), Paleta.AMARILLO_BALIZA, 70.0)


## Nicho de estructuras alrededor de un contenedor (marco: +Z = lado abierto, hacia donde llega la ruta).
func nicho(marco: Transform3D, tamano: float) -> void:
	var r: float = 40.0 + tamano
	var alto: float = r * 0.75
	var s: float = 10.0
	poner_local(marco, Vector3(0.0, 0.0, -r), Vector3(r * 2.0, alto * 2.0, s), &"caja", material_masa)
	for lado: float in [-1.0, 1.0]:
		poner_local(marco, Vector3(lado * r, 0.0, -r * 0.2), Vector3(s, alto * 2.0, r * 1.6), &"caja", material_masa)
		poner_local(marco, Vector3(0.0, lado * alto, -r * 0.2), Vector3(r * 2.0, s, r * 1.6), &"caja", material_masa)
	for i: int in range(4):
		var cara: float = -1.0 if i % 2 == 0 else 1.0
		var local: Vector3 = Vector3(cara * (r - s), -alto + 7.0, -r * 0.6 + float(i >> 1) * 18.0)
		poner_local(marco, local, Vector3(9.0, 9.0, 12.0), &"caja", &"mina_metal")
	franja(Transform3D(marco.basis, marco * Vector3(0.0, alto - s * 0.5 - 0.6, r * 0.55)), Vector3(r * 2.0, 1.0, 1.0), &"baliza_secreto")
	luz(marco * Vector3(0.0, alto * 0.5, 0.0), Paleta.AMBAR_CONTENEDOR, 60.0)
