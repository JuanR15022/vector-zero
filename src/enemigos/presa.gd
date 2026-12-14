class_name Presa
extends RefCounted
## v1.2 · IA de HUIDA de una aeronave que el jugador caza (se engancha a un EnemigoCaza: `caza.presa`). Un objeto por
## presa, sin nodos. Decide a IA_HZ y deja el rumbo con `caza.fijar_rumbo`; el movimiento lo hace el propio caza, así que
## nunca atraviesa paredes (barrido de casco y sondas de Pilotaje). Según su nivel (DatosPresas / DatosPilotaje):
##   - ruta: puntos intermedios y, al final, el PUNTO DE ESCAPE; si llega, se va (`escapo`). Si pasa su tiempo, también.
##   - fuga: cuanto más cerca está el jugador, más se aleja de él en vez de seguir la ruta.
##   - quiebres (y tijera del as), vuelta vertical, turbo de huida, bengalas ante misiles (o al verse fijado, el as).
##   - pasajes estrechos de la zona (arena.generador.pasajes): medio a veces, as casi siempre.
##   - refuerzos: pide una oleada pequeña cuando lo presionan mucho o lo hieren.
##   - novato: vaivén nervioso, reacciona tarde y, al ir pegado al terreno acosado, puede estrellarse (derribo del jugador).

const ESTADO_HUIR: StringName = &"huir"
const ESTADO_QUIEBRE: StringName = &"quiebre"
const ESTADO_VUELTA: StringName = &"vuelta"
const ESTADO_PASAJE: StringName = &"pasaje"

var nivel: StringName = &"novato"
## Copia propia de la ficha del nivel (las pruebas la retocan sin tocar los datos).
var ficha: Dictionary = {}
var estado: StringName = ESTADO_HUIR
## Puntos por visitar (el último es el de escape).
var ruta: Array[Vector3] = []
var escape: Vector3 = Vector3.ZERO
var escapo: bool = false
var tiempo: float = 0.0
## Segundos tras los que se va aunque no haya llegado (0 = sin límite).
var tiempo_max: float = 0.0
var refuerzos_pedidos: int = 0
## Cuántas veces hizo cada cosa (lo lee el bot de QA y las pruebas): quiebres, tijeras, vueltas, turbos, pasajes, bengalas,
## refuerzos.
var registro: Dictionary = {"quiebres": 0, "tijeras": 0, "vueltas": 0, "turbos": 0, "pasajes": 0, "bengalas": 0, "refuerzos": 0}
var _acoso_t: float = 0.0
var _quiebre_cd: float = 0.0
var _vuelta_cd: float = 0.0
var _turbo_cd: float = 0.0
var _turbo_t: float = 0.0
var _refuerzo_cd: float = 0.0
var _man_t: float = 0.0
var _man_total: float = 1.0
var _man_dir: Vector3 = Vector3.ZERO
var _lado: float = 1.0
var _tijeras_pendientes: int = 0
var _pasaje: Array[Vector3] = []
var _pasaje_fase: int = 0
var _pasaje_t: float = 0.0
var _pasaje_espera: float = 0.0
var _fijado_t: float = 0.0
var _fase: float = 0.0
var _reloj: float = 0.0
var _mejor_distancia: float = INF
var _sin_avance: float = 0.0
## Dirección del último rumbo pedido (las pruebas la leen).
var rumbo: Vector3 = Vector3.FORWARD


func _init(id_nivel: StringName = &"novato") -> void:
	nivel = id_nivel if DatosPresas.existe(id_nivel) else &"novato"
	ficha = DatosPresas.ficha(nivel).duplicate()
	_pasaje_espera = float(DatosPresas.MANIOBRA["pasaje_primera_espera"])


## Ruta de huida (el último punto es el escape) y tiempo máximo.
func configurar(puntos: Array[Vector3], segundos: float, semilla: int = 0) -> void:
	ruta = puntos.duplicate()
	escape = ruta.back() if not ruta.is_empty() else Vector3.ZERO
	tiempo_max = segundos
	_fase = fposmod(float(semilla % 10007) * 0.618, TAU)
	_lado = 1.0 if Juego.rng.randf() < 0.5 else -1.0


func factor_velocidad() -> float:
	var f: float = float(ficha["velocidad"])
	if _turbo_t > 0.0:
		f *= float(ficha["turbo_factor"])
	elif estado == ESTADO_QUIEBRE:
		f *= float(DatosPresas.MANIOBRA["quiebre_velocidad"])
	return f


func factor_giro() -> float:
	var f: float = float(ficha["giro"])
	if estado == ESTADO_QUIEBRE or estado == ESTADO_VUELTA:
		f *= float(DatosPresas.MANIOBRA["giro_maniobra"])
	return f


## ¿Esta presa maniobra ahora mismo (quiebre, vuelta)?
func maniobrando() -> bool:
	return _man_t > 0.0


func _enfriar(dt: float) -> void:
	_quiebre_cd = maxf(0.0, _quiebre_cd - dt)
	_vuelta_cd = maxf(0.0, _vuelta_cd - dt)
	_turbo_cd = maxf(0.0, _turbo_cd - dt)
	_turbo_t = maxf(0.0, _turbo_t - dt)
	_refuerzo_cd = maxf(0.0, _refuerzo_cd - dt)
	_pasaje_espera = maxf(0.0, _pasaje_espera - dt)


## Decisión (a IA_HZ). `j` puede ser null (el jugador cayó): sigue su ruta.
func decidir(caza: EnemigoCaza, j: Nave) -> void:
	var dt: float = 1.0 / DatosEnemigos.IA_HZ
	tiempo += dt
	_reloj += dt
	_enfriar(dt)
	if escapo or not is_instance_valid(caza):
		return
	if tiempo_max > 0.0 and tiempo >= tiempo_max:
		escapar(caza)
		return
	var pos: Vector3 = caza.global_position
	var llegada: float = float(DatosPresas.RUTA["llegada"])
	while ruta.size() > 1 and pos.distance_to(ruta[0]) < llegada * 2.5:
		ruta.pop_front()
		_mejor_distancia = INF
	if ruta.is_empty():
		ruta.append(pos + caza.direccion * 400.0)
		escape = ruta[0]
	if ruta.size() == 1 and pos.distance_to(ruta[0]) < llegada:
		escapar(caza)
		return
	_vigilar_avance(caza, pos)
	if escapo:
		return
	var hacia_meta: Vector3 = (ruta[0] - pos).normalized()
	var deseada: Vector3 = hacia_meta
	var distancia: float = INF
	var acosada: bool = false
	var en_mira: bool = false
	var fuga: Vector3 = -caza.direccion
	if j != null:
		var desde_j: Vector3 = pos - j.global_position
		distancia = desde_j.length()
		acosada = distancia < float(ficha["acoso"])
		en_mira = distancia < float(ficha["quiebre_alcance"]) and j.frente().angle_to(desde_j) < float(ficha["quiebre_cono"])
		fuga = desde_j.normalized()
		var peso: float = float(ficha["fuga"]) * smoothstep(float(ficha["acoso"]), float(ficha["acoso"]) * 0.3, distancia)
		deseada = (hacia_meta * (1.0 - peso) + fuga * peso).normalized()
		# Un choque suyo contra el terreno mientras lo acosan cuenta como maniobra del jugador.
		if distancia < float(ficha["acoso"]) * DatosPresas.ACOSO_MANIOBRA:
			caza.pilotaje.sin_perseguir = 0.0
	_acoso_t = _acoso_t + dt if acosada else maxf(0.0, _acoso_t - dt)
	var reacciona: bool = _acoso_t >= float(ficha["reaccion"])
	# --- Maniobras (por prioridad) ---
	if _man_t > 0.0:
		deseada = _seguir_maniobra(dt, hacia_meta, fuga)
	elif reacciona and j != null and estado != ESTADO_PASAJE:
		if float(ficha["vuelta_cd"]) > 0.0 and _vuelta_cd <= 0.0 and distancia < float(DatosPresas.MANIOBRA["vuelta_alcance"]) and en_mira:
			_iniciar_vuelta()
			deseada = _seguir_maniobra(0.0, hacia_meta, fuga)
		elif _quiebre_cd <= 0.0 and en_mira:
			_iniciar_quiebre(fuga, false)
			deseada = _seguir_maniobra(0.0, hacia_meta, fuga)
		if float(ficha["turbo_dur"]) > 0.0 and _turbo_cd <= 0.0 and distancia < float(ficha["acoso"]) * 0.6:
			_turbo_t = float(ficha["turbo_dur"])
			_turbo_cd = float(ficha["turbo_cd"])
			registro["turbos"] = int(registro["turbos"]) + 1
	elif _man_t <= 0.0 and estado != ESTADO_PASAJE:
		estado = ESTADO_HUIR
	# --- Pasaje estrecho ---
	if estado != ESTADO_PASAJE and _man_t <= 0.0 and j != null and acosada and _pasaje_espera <= 0.0 and float(ficha["pasaje"]) > 0.0:
		_pasaje_espera = float(DatosPresas.PASAJE["espera"])
		if Juego.rng.randf() < float(ficha["pasaje"]):
			_elegir_pasaje(caza, j)
	if estado == ESTADO_PASAJE:
		deseada = _seguir_pasaje(pos)
	elif _man_t <= 0.0 and float(ficha["vaiven"]) > 0.0:
		# Rumbo nervioso del novato (y un temblor leve del medio).
		var base: Basis = Util3D.mirando(caza.direccion)
		var hz: float = float(ficha["vaiven_hz"])
		var amp: float = float(ficha["vaiven"])
		deseada += base.x * sin(_reloj * hz + _fase) * amp + base.y * cos(_reloj * hz * 0.8 + _fase * 1.7) * amp * 0.6
	# --- Bengalas, refuerzos ---
	_defensas(caza, j, dt)
	if j != null:
		_refuerzos(caza, j, distancia)
	rumbo = deseada.normalized()
	caza.fijar_rumbo(caza.pilotaje.evitar(caza, rumbo))


## Sin acercarse a su meta en ~10 s (atascado en una roca): salta al siguiente punto; sin salida, se va.
func _vigilar_avance(caza: EnemigoCaza, pos: Vector3) -> void:
	var d: float = pos.distance_to(ruta[0])
	if d < _mejor_distancia - 4.0:
		_mejor_distancia = d
		_sin_avance = 0.0
		return
	_sin_avance += 1.0 / DatosEnemigos.IA_HZ
	if _sin_avance < float(DatosPresas.MANIOBRA["atasco"]) or estado == ESTADO_PASAJE:
		return
	_sin_avance = 0.0
	_mejor_distancia = INF
	if ruta.size() > 1:
		ruta.pop_front()
	else:
		escapar(caza)


func _iniciar_quiebre(fuga: Vector3, encadenado: bool) -> void:
	var lado: Vector3 = fuga.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	if not encadenado:
		_lado = 1.0 if Juego.rng.randf() < 0.5 else -1.0
		_tijeras_pendientes = int(ficha["tijera"])
	else:
		_lado = -_lado
		registro["tijeras"] = int(registro["tijeras"]) + 1
	_man_dir = (lado.normalized() * _lado + Vector3.UP * Juego.rng.randf_range(-0.5, 0.5)).normalized()
	_man_total = float(ficha["quiebre_dur"])
	_man_t = _man_total
	_quiebre_cd = float(ficha["quiebre_cd"])
	estado = ESTADO_QUIEBRE
	registro["quiebres"] = int(registro["quiebres"]) + 1


func _iniciar_vuelta() -> void:
	_man_total = float(DatosPresas.MANIOBRA["vuelta_dur"])
	_man_t = _man_total
	_vuelta_cd = float(ficha["vuelta_cd"])
	_tijeras_pendientes = 0
	estado = ESTADO_VUELTA
	registro["vueltas"] = int(registro["vueltas"]) + 1


func _seguir_maniobra(dt: float, hacia_meta: Vector3, fuga: Vector3) -> Vector3:
	_man_t = maxf(0.0, _man_t - dt)
	var avance: float = 1.0 - _man_t / maxf(_man_total, 0.01)
	var deseada: Vector3
	if estado == ESTADO_VUELTA:
		# Sube en vertical y, a media pirueta, se deja caer hacia su ruta (el perseguidor se pasa de largo).
		deseada = (Vector3.UP + fuga * 0.2) if avance < float(DatosPresas.MANIOBRA["vuelta_subida"]) else (Vector3.DOWN * 0.5 + hacia_meta * 0.8)
	else:
		deseada = _man_dir * 1.0 + hacia_meta * 0.25
	if _man_t <= 0.0:
		if estado == ESTADO_QUIEBRE and _tijeras_pendientes > 0:
			_tijeras_pendientes -= 1
			_iniciar_quiebre(fuga, true)
			return _man_dir
		estado = ESTADO_HUIR
	return deseada.normalized()


## Pasaje estrecho más cercano cuya boca queda hacia donde huye (no hacia el jugador); lo cruza por la otra boca.
func _elegir_pasaje(caza: EnemigoCaza, j: Nave) -> void:
	var arena: TramoArena = (caza.mision.tramo_actual as TramoArena) if caza.mision != null else null
	if arena == null or arena.generador == null or arena.generador.pasajes.is_empty():
		return
	var pos: Vector3 = caza.global_position
	var lejos_j: Vector3 = (pos - j.global_position).normalized()
	var aprox: float = float(DatosPresas.PASAJE["aproximacion"])
	var mejor: float = float(ficha["pasaje_alcance"])
	var puntos: Array[Vector3] = []
	for pasaje: Dictionary in arena.generador.pasajes:
		for invertido: bool in [false, true]:
			var boca: Vector3 = pasaje["b"] if invertido else pasaje["a"]
			var otra: Vector3 = pasaje["a"] if invertido else pasaje["b"]
			var eje: Vector3 = (otra - boca).normalized()
			var entrada: Vector3 = boca - eje * aprox
			var d: float = pos.distance_to(entrada)
			if d < mejor and (entrada - pos).normalized().dot(lejos_j) > -0.2:
				mejor = d
				puntos = [entrada, boca, otra, otra + eje * aprox * 0.6]
	if puntos.is_empty():
		return
	_pasaje = puntos
	_pasaje_fase = 0
	_pasaje_t = 0.0
	estado = ESTADO_PASAJE
	registro["pasajes"] = int(registro["pasajes"]) + 1


func _seguir_pasaje(pos: Vector3) -> Vector3:
	_pasaje_t += 1.0 / DatosEnemigos.IA_HZ
	if _pasaje_fase < _pasaje.size() and pos.distance_to(_pasaje[_pasaje_fase]) < float(DatosPresas.PASAJE["llegada"]):
		_pasaje_fase += 1
	if _pasaje_fase >= _pasaje.size() or _pasaje_t > float(DatosPresas.PASAJE["tiempo_max"]):
		_pasaje.clear()
		_pasaje_espera = float(DatosPresas.PASAJE["espera"])
		estado = ESTADO_HUIR
		_mejor_distancia = INF
		return (ruta[0] - pos).normalized()
	return (_pasaje[_pasaje_fase] - pos).normalized()


## Bengalas ante un misil en vuelo (probabilidad del nivel) y, el as, al verse fijado.
func _defensas(caza: EnemigoCaza, j: Nave, dt: float) -> void:
	var antes: int = caza.bengalas_soltadas
	caza.reaccionar_misiles(float(ficha["bengalas"]))
	if bool(ficha["bengalas_fijado"]) and j != null and j.fijacion.fijado(caza):
		_fijado_t += dt
		if _fijado_t > 0.5:
			caza.soltar_bengalas()
			_fijado_t = 0.0
	else:
		_fijado_t = 0.0
	registro["bengalas"] = int(registro["bengalas"]) + (caza.bengalas_soltadas - antes)


## Pide refuerzos si le queda alguna petición y la presionan mucho tiempo o está herida.
func _refuerzos(caza: EnemigoCaza, j: Nave, distancia: float) -> void:
	if refuerzos_pedidos >= int(ficha["refuerzos"]) or _refuerzo_cd > 0.0 or distancia > float(ficha["acoso"]):
		return
	var vida: float = caza.salud.vida / maxf(caza.salud.vida_max, 1.0)
	var presionada: bool = _acoso_t >= float(ficha["refuerzos_tras"])
	var herida: bool = float(ficha["refuerzos_vida"]) > 0.0 and vida <= float(ficha["refuerzos_vida"])
	if presionada or herida:
		pedir_refuerzos(caza, j)


## Hace aparecer la salva de refuerzos del nivel, lejos del jugador y detrás de la presa. Devuelve los enemigos creados.
func pedir_refuerzos(caza: EnemigoCaza, j: Nave) -> Array[Enemigo]:
	var nuevos: Array[Enemigo] = []
	var mision: Mision = caza.mision
	if mision == null or not DatosPresas.REFUERZOS.has(nivel):
		return nuevos
	var grupos: Array = DatosPresas.REFUERZOS[nivel] if refuerzos_pedidos == 0 else DatosPresas.REFUERZOS_SEGUNDA
	refuerzos_pedidos += 1
	_refuerzo_cd = float(DatosPresas.MANIOBRA["refuerzo_cd"])
	registro["refuerzos"] = int(registro["refuerzos"]) + 1
	var jpos: Vector3 = j.global_position if j != null else caza.global_position + caza.direccion * 300.0
	var atras: Vector3 = (caza.global_position - jpos).normalized()
	var lado: Vector3 = atras.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	lado = lado.normalized()
	var k: int = 0
	for grupo: Dictionary in grupos:
		for _i: int in range(int(grupo["cantidad"])):
			k += 1
			var punto: Vector3 = caza.global_position + atras * float(DatosPresas.MANIOBRA["refuerzo_atras"]) + lado * (float(k % 3) - 1.0) * float(DatosPresas.MANIOBRA["refuerzo_lado"]) \
				+ Vector3.UP * (float(k % 2) * 30.0 - 15.0)
			var radio: float = float(DatosEnemigos.tipo(grupo["tipo"])["radio"])
			for intento: int in range(6):
				if mision.campo == null or not mision.campo.ocupado(punto, radio + 8.0):
					break
				punto += atras * 40.0 + Vector3.UP * 25.0
			var enemigo: Enemigo = mision.crear_enemigo(StringName(grupo["tipo"]),
				Transform3D(Util3D.mirando(jpos - punto), punto), caza.tramo)
			nuevos.append(enemigo)
	mision.cartel(TranslationServer.translate("HUD_PRESA_REFUERZOS"))
	Sonido.efecto(&"jefe_aviso", caza.global_position)
	return nuevos


## Se va: destello de salto y desaparece sin puntaje (la cacería lo ve como escapada).
func escapar(caza: EnemigoCaza) -> void:
	if escapo:
		return
	escapo = true
	if is_instance_valid(caza):
		var pos: Vector3 = caza.global_position
		Sonido.efecto(&"checkpoint", pos)
		var mundo: EfectosMundo = Efectos.mundo
		if mundo != null and is_instance_valid(mundo):
			var col: Color = Paleta.CIAN_PULSO
			mundo.onda(pos, Vector3.UP, 2.0, 24.0, 0.45, col)
			mundo.chispas(pos, 18, col, 26.0, 0.4, 1.0)
			mundo.luz(pos, col, 6.5, 34.0, 0.3)
		caza.retirar()
