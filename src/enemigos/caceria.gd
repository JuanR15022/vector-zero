class_name Caceria
extends RefCounted
## v1.2 · TÚ PERSIGUES: una cacería = una presa (EnemigoCaza con IA de huida, Presa) que el jugador debe derribar antes de
## que escape por su punto de salida o se le acabe el tiempo. La usan el objetivo OPCIONAL de la campaña (Objetivos) y el
## desafío "Cacería de Presas" de vuelo libre (Desafios). Estados: espera (aún no sale) · activa · derribada · escapada ·
## perdida (la retiró el juego: reaparición o fin de tramo). Un dueño la hace avanzar con `avanzar(delta)`.
## Recompensa al derribarla: bono de puntaje (sin multiplicador), créditos (completos la primera vez por misión y nivel;
## después al DatosPresas.REPETIDA) y aviso en HUD y radio. El bot de QA no la lanza (su balance no cambia).

signal derribada(presa: EnemigoCaza)
signal escapada(presa: EnemigoCaza)
signal perdida()

const ESPERA: StringName = &"espera"
const ACTIVA: StringName = &"activa"
const DERRIBADA: StringName = &"derribada"
const ESCAPADA: StringName = &"escapada"
const PERDIDA: StringName = &"perdida"

var mision: Mision = null
var arena: TramoArena = null
var nivel: StringName = &"novato"
## Datos de esta cacería: "tiempo" (s para escapar), "puntos" y "creditos" (sustituyen los del nivel; creditos 0 = no paga).
var def: Dictionary = {}
var estado: StringName = ESPERA
var presa: EnemigoCaza = null
## Segundos desde que salió la presa.
var tiempo: float = 0.0
var lanzamientos: int = 0
var ultimo_pago: int = 0
var ultimo_bono: int = 0
var _escape_marca: MeshInstance3D = null


## Engancha la cacería a una misión y su zona (TramoArena con límites).
func configurar(duenia: Mision, zona: TramoArena, id_nivel: StringName, datos: Dictionary = {}) -> void:
	mision = duenia
	arena = zona
	nivel = id_nivel if DatosPresas.existe(id_nivel) else &"novato"
	def = datos


## Una cacería solo se lanza con jugador (el bot de QA la ignora) y con la nave viva dentro de una zona libre.
func puede_lanzarse() -> bool:
	return mision != null and arena != null and arena.limites != null and mision.nave != null and mision.nave.activa \
		and not (mision.control is ControlBot) and not mision.finalizada and mision.tramo_actual == arena


func tiempo_limite() -> float:
	return float(def.get("tiempo", DatosPresas.tiempo_escape(nivel)))


func restante() -> float:
	return maxf(0.0, tiempo_limite() - tiempo) if estado == ACTIVA else 0.0


func activa() -> bool:
	return estado == ACTIVA and presa != null and is_instance_valid(presa)


func avanzar(delta: float) -> void:
	if estado == ACTIVA:
		tiempo += delta


## Hace salir a la presa: lejos del jugador, con su ruta de huida. Devuelve null si no se puede.
func lanzar() -> EnemigoCaza:
	if not puede_lanzarse():
		return null
	var jpos: Vector3 = mision.nave.global_position
	var inicio: Vector3 = _punto_de_aparicion(jpos)
	var ruta: Array[Vector3] = _construir_ruta(inicio, jpos)
	var enemigo: EnemigoCaza = mision.crear_enemigo(DatosPresas.tipo_de(nivel),
		Transform3D(Util3D.mirando(ruta[0] - inicio), inicio), arena.indice) as EnemigoCaza
	if enemigo == null:
		return null
	var ia: Presa = Presa.new(nivel)
	ia.configurar(ruta, tiempo_limite(), hash(String(enemigo.name)))
	enemigo.presa = ia
	enemigo.direccion = (ruta[0] - inicio).normalized()
	enemigo.fijar_rumbo(enemigo.direccion)
	presa = enemigo
	estado = ACTIVA
	tiempo = 0.0
	lanzamientos += 1
	enemigo.destruido.connect(_al_destruirse)
	_marcar(enemigo)
	avisar_salida()
	return enemigo


## Aviso claro de que la presa salió: cartel del HUD y línea de radio.
func avisar_salida() -> void:
	var clave: String = "HUD_PRESA_" + String(nivel).to_upper()
	mision.cartel(TranslationServer.translate(clave))
	Radio.decir(&"clara", "RADIO_PRESA_" + String(nivel).to_upper(), 4.2)
	Sonido.efecto(&"jefe_aviso", mision.nave.global_position)


func _al_destruirse(enemigo: Enemigo, por_jugador: bool) -> void:
	if estado != ACTIVA or enemigo != presa:
		return
	var donde: Vector3 = enemigo.global_position
	if por_jugador:
		estado = DERRIBADA
		recompensar(donde)
		derribada.emit(presa)
	elif presa.presa != null and presa.presa.escapo:
		estado = ESCAPADA
		mision.cartel(TranslationServer.translate("HUD_PRESA_ESCAPO"))
		Radio.decir(&"clara", "RADIO_PRESA_ESCAPO", 3.6)
		escapada.emit(presa)
	else:
		estado = PERDIDA
		perdida.emit()


## Bono de puntaje y créditos al derribarla (también la presa que se estrella contra el terreno).
func recompensar(donde: Vector3) -> void:
	var r: Dictionary = DatosPresas.recompensa(nivel)
	ultimo_bono = int(def.get("puntos", r["puntos"]))
	var creditos: int = int(def.get("creditos", r["creditos"]))
	ultimo_pago = _pagar(creditos)
	mision.marcador.bono(ultimo_bono)
	Efectos.numero_flotante(donde + Vector3(0.0, 8.0, 0.0), TranslationServer.translate("HUD_PRESA_FLOTANTE") % ultimo_bono,
		Paleta.AMARILLO_BALIZA, 1.4)
	var texto: String = TranslationServer.translate("HUD_PRESA_DERRIBADA") % ultimo_bono
	if ultimo_pago > 0:
		texto = TranslationServer.translate("HUD_PRESA_DERRIBADA_CR") % [ultimo_bono, ultimo_pago]
	mision.cartel(texto)
	Sonido.efecto(&"rescate_ok", donde)
	Radio.decir(&"clara", "RADIO_PRESA_DERRIBADA", 3.6)


## Créditos a la cartera de la misión: completos la primera vez por misión y nivel, después a DatosPresas.REPETIDA.
func _pagar(creditos: int) -> int:
	if creditos <= 0 or mision == null:
		return 0
	var clave: String = "%s:%s" % [mision.id_mision, nivel]
	var seccion: Dictionary = seccion_guardado()
	var cobradas: Array = seccion["cobradas"]
	var pago: int = creditos
	if clave in cobradas:
		pago = roundi(float(creditos) * DatosPresas.REPETIDA)
	else:
		cobradas.append(clave)
	mision.cartera["creditos"] = int(mision.cartera.get("creditos", 0)) + pago
	if is_same(mision.cartera, Guardado.datos.get("progreso")):
		Guardado.guardar()
	return pago


## Anillo de aviso alrededor de la presa (la distingue de los demás enemigos a simple vista).
func _marcar(enemigo: EnemigoCaza) -> void:
	var radio: float = float(enemigo.datos["radio"]) * 2.4
	var malla: TorusMesh = TorusMesh.new()
	malla.inner_radius = radio - 0.35
	malla.outer_radius = radio
	_escape_marca = MeshInstance3D.new()
	_escape_marca.name = "MarcaPresa"
	_escape_marca.mesh = malla
	_escape_marca.material_override = Materiales.obtener(&"aviso")
	_escape_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El toro de Godot está en el plano XZ: se gira para que su eje sea el de avance.
	_escape_marca.basis = Basis(Vector3.RIGHT, PI * 0.5)
	enemigo.add_child(_escape_marca)


# --- Geometría de la huida -------------------------------------------------------------------------------------

## Punto al azar dentro de la zona entre dos fracciones de su límite (en caja, cada eje a esa fracción de su medida).
func punto_en_zona(fraccion_min: float, fraccion_max: float) -> Vector3:
	var rng: RandomNumberGenerator = Juego.rng
	var lim: Limites = arena.limites
	var f: float = rng.randf_range(fraccion_min, fraccion_max)
	if lim.caja != Vector3.ZERO:
		var local: Vector3 = Vector3(rng.randf_range(-1.0, 1.0) * lim.caja.x, rng.randf_range(-0.8, 0.8) * lim.caja.y,
			rng.randf_range(-1.0, 1.0) * lim.caja.z) * f
		return lim.centro + lim.orientacion * local
	var dir: Vector3 = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.5, 0.5), rng.randf_range(-1.0, 1.0)).normalized()
	return lim.centro + dir * lim.radio * f


func _libre(punto: Vector3) -> bool:
	if arena.limites.fraccion(punto) >= arena.limites.aviso:
		return false
	var libre: float = float(DatosPresas.RUTA["libre"])
	if mision.campo != null and mision.campo.ocupado(punto, libre):
		return false
	return arena.generador == null or not arena.generador.piezas.choca(punto, libre)


func _punto_de_aparicion(jpos: Vector3) -> Vector3:
	var conf: Dictionary = DatosPresas.RUTA
	var mejor: Vector3 = Vector3.INF
	var mejor_error: float = INF
	for _i: int in range(int(conf["intentos"])):
		var p: Vector3 = punto_en_zona(0.2, float(conf["fraccion_max"]))
		if not _libre(p):
			continue
		var d: float = p.distance_to(jpos)
		var error: float = maxf(0.0, float(conf["aparicion_min"]) - d) + maxf(0.0, d - float(conf["aparicion_max"]))
		if error < mejor_error:
			mejor_error = error
			mejor = p
			if error == 0.0:
				break
	if mejor == Vector3.INF:
		var lim: Limites = arena.limites
		mejor = lim.centro + (lim.centro - jpos).normalized() * float(conf["aparicion_min"])
	return mejor


## Puntos intermedios (separados entre sí) y, al final, el de escape: en el borde de la zona, lejos del último y del jugador.
func _construir_ruta(inicio: Vector3, jpos: Vector3) -> Array[Vector3]:
	var conf: Dictionary = DatosPresas.RUTA
	var ruta: Array[Vector3] = []
	var anterior: Vector3 = inicio
	for _k: int in range(int(conf["intermedios"])):
		var elegido: Vector3 = Vector3.INF
		for _i: int in range(int(conf["intentos"])):
			var p: Vector3 = punto_en_zona(float(conf["fraccion_min"]), float(conf["fraccion_max"]))
			if _libre(p) and p.distance_to(anterior) >= float(conf["separacion_min"]):
				elegido = p
				break
		if elegido == Vector3.INF:
			elegido = anterior + (arena.limites.centro - anterior).normalized() * float(conf["separacion_min"])
		ruta.append(elegido)
		anterior = elegido
	var salida: Vector3 = Vector3.INF
	var mejor: float = -1.0
	var f: float = float(conf["escape_fraccion"])
	for _i: int in range(int(conf["intentos"])):
		var p: Vector3 = punto_en_zona(f * 0.9, f)
		if not _libre(p):
			continue
		var valor: float = p.distance_to(anterior) + 0.5 * p.distance_to(jpos)
		if valor > mejor:
			mejor = valor
			salida = p
	if salida == Vector3.INF:
		salida = arena.limites.centro + (anterior - jpos).normalized() * arena.limites.radio * f * 0.8
	ruta.append(salida)
	return ruta


# --- Guardado ---------------------------------------------------------------------------------------------------

## Sección del guardado de las cacerías: {"cobradas": ["m1:novato", ...], "records": {misión: {"tiempo": s}}}. Se crea al
## primer uso (los guardados viejos no la traen y no fallan).
static func seccion_guardado() -> Dictionary:
	var seccion: Variant = Guardado.datos.get("caceria")
	if not seccion is Dictionary:
		seccion = {}
		Guardado.datos["caceria"] = seccion
	var s: Dictionary = seccion
	if not s.get("cobradas") is Array:
		s["cobradas"] = []
	if not s.get("records") is Dictionary:
		s["records"] = {}
	return s


## Mejor tiempo (s) de la cacería de vuelo libre en esa misión; 0 = sin récord.
static func record(id_mision: StringName) -> float:
	var ficha: Variant = (seccion_guardado()["records"] as Dictionary).get(String(id_mision))
	return float((ficha as Dictionary).get("tiempo", 0.0)) if ficha is Dictionary else 0.0


## Anota el tiempo total del desafío si mejora el récord. Devuelve true si es récord nuevo.
static func registrar_record(id_mision: StringName, segundos: float) -> bool:
	if segundos <= 0.0:
		return false
	var anterior: float = record(id_mision)
	if anterior > 0.0 and segundos >= anterior:
		return false
	(seccion_guardado()["records"] as Dictionary)[String(id_mision)] = {"tiempo": snappedf(segundos, 0.01)}
	Guardado.guardar()
	return true


## "1:23,4" para el cartel del récord.
static func formato_tiempo(segundos: float) -> String:
	var minutos: int = int(segundos / 60.0)
	return "%d:%04.1f" % [minutos, segundos - float(minutos) * 60.0]


## Gancho de la misión: enlaza cada zona abierta de campaña que traiga un objetivo con "presa" (Objetivos.enlazar). No hace
## nada con el bot de QA ni en vuelo libre.
static func preparar(duenia: Mision) -> void:
	if duenia.control is ControlBot or duenia.modo_juego != &"campana":
		return
	for t: Tramo in duenia.tramos:
		var zona: TramoArena = t as TramoArena
		if zona != null and not zona.vuelo_libre:
			zona.objetivos.enlazar(duenia, zona)
