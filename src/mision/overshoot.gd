class_name Overshoot
extends RefCounted
## v1.2 · OVERSHOOT (frenar para que te pasen, como en Top Gun). Uno por misión; Mision lo avanza cada tick.
## - Cada 1/HZ s recorre UNA vez la lista de enemigos y se queda con el perseguidor más cercano: va detrás de la nave
##   (cono trasero), la sigue (su movimiento apunta hacia el frente de la nave) y tiene nivel de pilotaje (o puede
##   perseguir). Es genérico: no mira tipos concretos, así vale para los enemigos que se añadan.
## - Ventana: con el perseguidor entre VENTANA_MIN y VENTANA_MAX m. Pisar el freno (flanco: mantenerlo pisado no vale)
##   y sostenerlo FRENO_SOSTENIDO s con la ventana abierta es un intento; entre PERFECTO_MIN y PERFECTO_MAX es perfecto.
## - El enemigo se pasa por delante o no según su nivel (DatosOvershoot.FICHAS, con Juego.rng); si se pasa, la misión da el
##   bono (una sola vez por enemigo) y, si fue perfecto, cámara lenta breve. Un enemigo intentado no vuelve a reaccionar
##   hasta pasado REINTENTO s.
## - Tutorial: la primera vez (persistente en el guardado) que se abre la ventana con un jugador humano, el HUD avisa "¡FRENA!".
## - Registro por nivel de pilotaje en Mision.pilotaje: overshoot_ventanas, overshoot_intentos, overshoots, overshoot_leidos.

var mision: Mision = null
## Perseguidor más cercano (o null) y su distancia (m; INF sin perseguidor). Lo lee el bot.
var perseguidor: Enemigo = null
var distancia: float = INF
## Totales de la partida.
var intentos: int = 0
var overshoots: int = 0
## true = no enseña el tutorial (bot, pruebas). Si es false lo decide el tipo de control de la nave.
var sin_tutorial: bool = false
## Veces que se pidió el aviso del tutorial en esta misión (pruebas).
var tutoriales_mostrados: int = 0
## >= 0 sustituye la probabilidad de pasarse de la ficha del nivel (pruebas).
var prob_forzada: float = -1.0
var _reloj: float = 0.0
var _freno_prev: bool = false
var _pendiente: Enemigo = null
var _pendiente_perfecto: bool = false
var _pendiente_t: float = 0.0
## instance_id -> segundos que le quedan sin reaccionar.
var _reintento: Dictionary = {}
## instance_id de los enemigos que ya dieron bono.
var _bonificados: Dictionary = {}
## Último perseguidor que abrió ventana (para contar ventanas una vez por enemigo y acercamiento).
var _ventana_de: int = 0


func _init(duenia: Mision) -> void:
	mision = duenia


## Nivel de pilotaje con el que reacciona `e` (&"" = no persigue: no cuenta). Las partes de jefe no persiguen.
static func nivel_de(e: Enemigo) -> StringName:
	if e == null or e is ParteJefe:
		return &""
	var propio: StringName = StringName(e.datos.get("overshoot_nivel", &""))
	if propio != &"":
		return propio
	var nivel: StringName = e.nivel_pilotaje()
	if nivel != &"":
		return nivel
	if bool(e.datos.get("puede_perseguir", false)):
		return DatosOvershoot.NIVEL_DEFECTO
	return &""


## ¿El perseguidor está dentro de la ventana (ni pronto ni tarde)?
func ventana_abierta() -> bool:
	return perseguidor != null and distancia >= DatosOvershoot.VENTANA_MIN and distancia <= DatosOvershoot.VENTANA_MAX


## ¿Un frenazo ahora sería perfecto?
func perfecta() -> bool:
	return perseguidor != null and distancia >= DatosOvershoot.PERFECTO_MIN and distancia <= DatosOvershoot.PERFECTO_MAX


func reiniciar() -> void:
	perseguidor = null
	distancia = INF
	_pendiente = null
	_freno_prev = false
	_reintento.clear()


func avanzar(delta: float) -> void:
	var nave: Nave = mision.nave if mision != null else null
	if nave == null or not nave.activa or nave.vuelo == null:
		perseguidor = null
		distancia = INF
		_pendiente = null
		_freno_prev = false
		return
	if not _reintento.is_empty():
		for id: Variant in _reintento.keys():
			var resto: float = float(_reintento[id]) - delta
			if resto <= 0.0:
				_reintento.erase(id)
			else:
				_reintento[id] = resto
	_reloj -= delta
	var frenando: bool = nave.vuelo.freno_activo
	# v1.4 (freno libre): el flanco solo vale como frenazo si la nave venía rápida (ni casi parada ni en sobrevuelo).
	var flanco: bool = frenando and not _freno_prev and frenazo_valido(nave)
	_freno_prev = frenando
	if _reloj <= 0.0 or flanco:
		_reloj = 1.0 / DatosOvershoot.HZ
		buscar(nave)
	if flanco and ventana_abierta() and _pendiente == null:
		_pendiente = perseguidor
		_pendiente_perfecto = perfecta()
		_pendiente_t = 0.0
	if _pendiente != null:
		if not frenando or not is_instance_valid(_pendiente) or not _pendiente.vivo():
			_pendiente = null
		else:
			_pendiente_t += delta
			if _pendiente_t >= DatosOvershoot.FRENO_SOSTENIDO:
				var quien: Enemigo = _pendiente
				_pendiente = null
				resolver(quien, _pendiente_perfecto)


## ¿Pisar el freno ahora sería un frenazo de verdad? (DatosOvershoot.FRENAZO_VELOCIDAD)
static func frenazo_valido(nave: Nave) -> bool:
	return not nave.vuelo.hover and nave.vuelo.velocidad >= float(nave.vuelo.datos["velocidad_base"]) * DatosOvershoot.FRENAZO_VELOCIDAD


## Recorre una vez la lista de enemigos y se queda con el perseguidor más cercano (detrás, siguiéndola, con nivel).
func buscar(nave: Nave) -> void:
	var frente: Vector3 = nave.frente()
	var origen: Vector3 = nave.global_position
	var mejor: Enemigo = null
	var mejor_d2: float = DatosOvershoot.VENTANA_MAX * DatosOvershoot.VENTANA_MAX
	var vel_min2: float = DatosOvershoot.VELOCIDAD_MIN * DatosOvershoot.VELOCIDAD_MIN
	for e: Enemigo in mision.enemigos:
		if not is_instance_valid(e) or e.sobrepaso != null or not e.vivo():
			continue
		var rel: Vector3 = e.global_position - origen
		var d2: float = rel.length_squared()
		if d2 >= mejor_d2 or d2 < 0.01:
			continue
		var d: float = sqrt(d2)
		if -rel.dot(frente) < DatosOvershoot.CONO_DETRAS * d:
			continue
		var v: Vector3 = e.velocidad_mundo
		var v2: float = v.length_squared()
		if v2 < vel_min2 or v.dot(frente) < DatosOvershoot.RUMBO_MIN * sqrt(v2):
			continue
		if _reintento.has(e.get_instance_id()) or nivel_de(e) == &"":
			continue
		mejor = e
		mejor_d2 = d2
	perseguidor = mejor
	distancia = sqrt(mejor_d2) if mejor != null else INF
	if mejor != null and ventana_abierta() and mejor.get_instance_id() != _ventana_de:
		_ventana_de = mejor.get_instance_id()
		mision.anotar_pilotaje(nivel_de(mejor), &"overshoot_ventanas")
		_tutorial(nave)


## Intento sobre `e`: se pasa o lo lee según su nivel. Devuelve true si se pasó por delante.
func resolver(e: Enemigo, perfecto: bool) -> bool:
	var nave: Nave = mision.nave
	if e == null or not is_instance_valid(e) or not e.vivo() or nave == null:
		return false
	var nivel: StringName = nivel_de(e)
	var pasa: bool = se_pasa(nivel, perfecto) if prob_forzada < 0.0 else Juego.rng.randf() < prob_forzada
	intentos += 1
	_reintento[e.get_instance_id()] = DatosOvershoot.REINTENTO
	mision.anotar_pilotaje(nivel, &"overshoot_intentos")
	# Solo el que se pasa queda en manos del guion de la pasada. El que lo lee sigue con su propia IA: tenerlo 1 s clavado a
	# la cola en cada frenada (también las de girar) dejaba a los ases pegados sin fin (m6, semilla 1: 27 min en la zona).
	if pasa:
		e.sobrepaso = Sobrepaso.new(nave, e, pasa, perfecto)
	e.al_sobrepaso(pasa)
	if not pasa:
		mision.anotar_pilotaje(nivel, &"overshoot_leidos")
		return false
	overshoots += 1
	mision.anotar_pilotaje(nivel, &"overshoots")
	var con_bono: bool = not _bonificados.has(e.get_instance_id())
	_bonificados[e.get_instance_id()] = true
	mision.registrar_overshoot(e, perfecto, con_bono)
	return true


## Tirada (Juego.rng) de si un perseguidor de `nivel` se pasa por delante con un frenazo (perfecto o no).
static func se_pasa(nivel: StringName, perfecto: bool) -> bool:
	var ficha: Dictionary = DatosOvershoot.ficha(nivel)
	return Juego.rng.randf() < float(ficha["prob_pasa_perfecto"] if perfecto else ficha["prob_pasa"])


## ¿Ya dio bono este enemigo?
func bonificado(e: Enemigo) -> bool:
	return e != null and _bonificados.has(e.get_instance_id())


func _tutorial(nave: Nave) -> void:
	if sin_tutorial or nave.control == null or nave.control is ControlBot or tutorial_visto():
		return
	marcar_tutorial()
	tutoriales_mostrados += 1
	if mision.hud != null:
		mision.hud.aviso_frena()


## Tutorial "¡FRENA!" ya visto (persistente: Guardado.datos["tutoriales"]).
static func tutorial_visto() -> bool:
	var vistos: Variant = Guardado.datos.get("tutoriales", {})
	return vistos is Dictionary and bool((vistos as Dictionary).get(DatosOvershoot.TUTORIAL_CLAVE, false))


static func marcar_tutorial() -> void:
	var vistos: Variant = Guardado.datos.get("tutoriales", {})
	var tabla: Dictionary = vistos if vistos is Dictionary else {}
	tabla[DatosOvershoot.TUTORIAL_CLAVE] = true
	Guardado.datos["tutoriales"] = tabla
	Guardado.guardar()
