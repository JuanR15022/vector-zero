class_name Sigilo
extends RefCounted
## v1.4 · SIGILO (ver DatosSigilo). Detector de la nave del jugador; la Nave lo avanza cada tick. Solo en vuelo libre.
## - Reparte las revisiones: cada enemigo se revisa DatosSigilo.HZ veces por segundo con UN rayo contra el mundo (enemigo ->
##   nave), unos pocos por tick (nada de todos contra todos). Sin línea PERDER_T s, el enemigo pierde el rastro
##   (Enemigo.perder_rastro: deja de apuntar y sale a buscar o se queda vigilando); al recuperarla, vuelve a su IA.
## - Disparar delata (`revelar`): los enemigos a menos de OIDO m recuperan el rastro.
## - Resume el estado para el HUD y la voz: libre (nadie que detecte), detectado, cubierto (nadie la ve ahora; `progreso`
##   sube hasta que la pierden), buscado (la buscan) y oculto (nadie tiene rastro ni busca). Emite Eventos.sigilo_cambio y
##   Eventos.oculto_cambio.

var nave: Nave = null
var estado: StringName = DatosSigilo.LIBRE
var oculto: bool = false
## 0..1: cuánto falta para que el último enemigo con rastro la pierda (estado cubierto).
var progreso: float = 0.0
## Enemigos que la ven ahora, que conservan el rastro y que la buscan.
var con_vista: int = 0
var con_rastro: int = 0
var buscando: int = 0
## Segundos que le quedan al aviso "DETECTADO" (al ser redescubierta).
var detectado_t: float = 0.0
## Rayos lanzados en total (las pruebas miden el coste).
var rayos: int = 0
var _indice: int = 0
var _acum: float = 0.0
var _consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


func _init(duenia: Nave) -> void:
	nave = duenia
	_consulta.collision_mask = Capas.MUNDO


## ¿Hay línea de visión (sin geometría del mundo en medio) entre dos puntos?
func hay_linea(desde: Vector3, hasta: Vector3) -> bool:
	if nave == null or not nave.is_inside_tree():
		return true
	_consulta.from = desde
	_consulta.to = hasta
	rayos += 1
	return nave.get_world_3d().direct_space_state.intersect_ray(_consulta).is_empty()


func avanzar(delta: float) -> void:
	detectado_t = maxf(0.0, detectado_t - delta)
	var mision: Mision = nave.mision if nave != null else null
	if mision == null:
		return
	if not nave.activa or not mision.en_libre():
		_soltar(mision)
		_fijar(DatosSigilo.LIBRE)
		return
	var lista: Array[Enemigo] = mision.enemigos
	var n: int = lista.size()
	if n == 0:
		_fijar(DatosSigilo.LIBRE)
		return
	_acum += float(n) * DatosSigilo.HZ * delta
	var cuantos: int = mini(n, int(_acum))
	_acum -= float(cuantos)
	var periodo: float = 1.0 / DatosSigilo.HZ
	var donde: Vector3 = nave.global_position
	for _k: int in range(cuantos):
		_indice = (_indice + 1) % n
		var e: Enemigo = lista[_indice]
		if not is_instance_valid(e) or not e.vivo() or e.rastro_firme():
			continue
		e.sigilo_revisar(hay_linea(e.global_position, donde), periodo, donde)
	_resumir(lista)


## La nave disparó: los enemigos a menos de OIDO m recuperan el rastro (y saben dónde está).
func revelar() -> void:
	var mision: Mision = nave.mision if nave != null else null
	if mision == null or not mision.en_libre():
		return
	var donde: Vector3 = nave.global_position
	var oido2: float = DatosSigilo.OIDO * DatosSigilo.OIDO
	for e: Enemigo in mision.enemigos:
		if is_instance_valid(e) and e.vivo() and not e.rastro_firme() and e.global_position.distance_squared_to(donde) <= oido2:
			e.sigilo_revisar(true, 0.0, donde)


func _resumir(lista: Array[Enemigo]) -> void:
	var vista: int = 0
	var rastro: int = 0
	var buscan: int = 0
	var total: int = 0
	var falta: float = 0.0
	for e: Enemigo in lista:
		if not is_instance_valid(e) or not e.vivo() or not e.cuenta_sigilo():
			continue
		total += 1
		if e.rastro_firme():
			vista += 1
			rastro += 1
		elif e.rastro_perdido:
			if e.busqueda != null and e.busqueda.busca:
				buscan += 1
		else:
			rastro += 1
			if e.sin_ver <= 0.0:
				vista += 1
			falta = maxf(falta, 1.0 - e.sin_ver / DatosSigilo.PERDER_T)
	con_vista = vista
	con_rastro = rastro
	buscando = buscan
	progreso = 0.0
	if total == 0:
		_fijar(DatosSigilo.LIBRE)
	elif vista > 0:
		_fijar(DatosSigilo.DETECTADO)
	elif rastro > 0:
		progreso = clampf(1.0 - falta, 0.0, 1.0)
		_fijar(DatosSigilo.CUBIERTO)
	elif buscan > 0:
		_fijar(DatosSigilo.BUSCADO)
	else:
		_fijar(DatosSigilo.OCULTO)


func _fijar(nuevo: StringName) -> void:
	if nuevo == estado:
		return
	var antes_oculto: bool = oculto
	estado = nuevo
	oculto = nuevo == DatosSigilo.BUSCADO or nuevo == DatosSigilo.OCULTO
	if antes_oculto and nuevo == DatosSigilo.DETECTADO:
		detectado_t = DatosSigilo.AVISO_DETECTADO
	Eventos.sigilo_cambio.emit(estado)
	if oculto != antes_oculto:
		Eventos.oculto_cambio.emit(oculto)


## Fuera del vuelo libre (raíl, nave caída) nadie busca: todos recuperan el rastro.
func _soltar(mision: Mision) -> void:
	for e: Enemigo in mision.enemigos:
		if is_instance_valid(e) and (e.rastro_perdido or e.sin_ver > 0.0):
			e.recuperar_rastro()
