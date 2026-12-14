extends Node
## v1.4 · Copiloto (autoload): el computador de a bordo. Sondea a DatosCopiloto.SONDEO_HZ lo que pasa alrededor de la nave
## (misiles, terreno, escudo, munición, enemigos a la cola), oye lo que ya emiten Eventos y la nave (daño por zonas,
## derribos, objetivos) y lo dice con voz propia y subtítulo, sin pisar a la Radio. La decisión de qué se dice es de
## ColaCopiloto (pura); aquí solo se leen datos por la API pública de Mision y Nave y se reproduce el audio.
## En headless no suena nada (no-op), pero la cola, las prioridades y la señal `linea` funcionan igual (pruebas y bot).
## Otros sistemas pueden avisarle con `avisar(evento, datos)`.

## Empieza a sonar una línea: clave de texto/voz, categoría y segundos que dura.
signal linea(clave: String, categoria: StringName, duracion: float)
## Se cortó lo que sonaba (fin de misión, muerte, línea de historia).
signal callado()

var cola: ColaCopiloto = ColaCopiloto.new()
## Última línea dicha y registro corto de las últimas (pruebas y depuración).
var ultima: String = ""
var historial: Array[String] = []

var _mision: Mision = null
var _nave: Nave = null
var _reloj: float = 0.0
var _sondeo: float = 0.0
var _reproductor: AudioStreamPlayer = null
var _episodio: Dictionary = {}
var _sin_amenaza: float = 0.0
var _golpe_misil_t: float = -INF
var _terreno_previo: float = INF
var _escudo_armado: bool = true
var _escudo_caido: bool = false
var _casco_armado: bool = true
var _misiles_previos: int = -1
var _bengalas_previas: int = -1
var _canon_fallando: bool = false
var _detras_t: float = 0.0
var _vivos_previos: int = 0
var _derribo_turno: int = 0
var _zona_dicha: Dictionary = {}
var _rayo: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_rayo.collision_mask = Capas.MUNDO
	get_tree().node_added.connect(_al_agregar_nodo)
	Eventos.enemigo_destruido.connect(_al_derribo)
	Eventos.objetivo_cumplido.connect(_al_objetivo)
	Eventos.jugador_golpeado.connect(_al_golpe)
	Eventos.jugador_muerto.connect(func() -> void: callar())
	Eventos.mision_terminada.connect(_al_terminar_mision)
	Eventos.jefe_ataque.connect(func(tipo: StringName, _aviso: float) -> void: avisar(&"jefe_ataque", {"tipo": tipo}))
	Eventos.hover_cambio.connect(func(activo: bool) -> void: avisar(&"hover", {"activo": activo}))
	Eventos.oculto_cambio.connect(func(oculto: bool) -> void: avisar(&"oculto", {"oculto": oculto}))
	if DisplayServer.get_name() != "headless" and (AudioServer.get_driver_name() != "Dummy" or OS.has_feature("movie")):
		_reproductor = AudioStreamPlayer.new()
		_reproductor.name = "VozCopiloto"
		_reproductor.bus = DatosCopiloto.BUS if AudioServer.get_bus_index(DatosCopiloto.BUS) >= 0 else &"Master"
		add_child(_reproductor)


# --- API pública -----------------------------------------------------------------------------------------------------

## Aviso de otro sistema. Eventos que entiende:
##   &"zona_danada" {"zona": StringName, "fraccion": daño 0..1} (o {"zona", "estado": 1..3})
##   &"hover" {"activo": bool} · &"oculto" {"oculto": bool} · &"fijando" {} · &"misil_fijado" {}
##   &"linea" {"clave": String, "categoria": StringName} (cualquier línea COP_V_* con su categoría de DatosCopiloto)
## Devuelve true si el aviso quedó en cola.
func avisar(evento: StringName, datos: Dictionary = {}) -> bool:
	match evento:
		&"zona_danada":
			var estado: int = int(datos.get("estado", DatosDanoZonas.estado_de(float(datos.get("fraccion", 0.0)))))
			return _avisar_zona(StringName(datos.get("zona", &"")), estado)
		&"hover":
			return bool(datos.get("activo", true)) and decir(&"estado", DatosCopiloto.HOVER)
		&"oculto":
			return decir(&"estado", DatosCopiloto.OCULTO if bool(datos.get("oculto", true)) else DatosCopiloto.DETECTADO)
		&"jefe_ataque":
			var clave_jefe: String = String(DatosCopiloto.JEFE_ATAQUES.get(StringName(datos.get("tipo", &"")), ""))
			return not clave_jefe.is_empty() and decir(&"jefe", clave_jefe)
		&"fijando", &"misil_fijado":
			return decir(&"fijando", DatosCopiloto.FIJANDO)
		&"linea":
			return decir(StringName(datos.get("categoria", &"estado")), String(datos.get("clave", "")))
	return false


## Pide decir una línea de una categoría (pasa por la cola: puede descartarse).
func decir(categoria: StringName, clave: String) -> bool:
	cola.nivel = Ajustes.copiloto_nivel()
	return cola.pedir(categoria, clave, _reloj)


func hablando() -> bool:
	return cola.hablando()


## Corta el aviso en curso y vacía la cola.
func callar() -> void:
	var sonaba: bool = cola.hablando() or cola.pendientes() > 0
	cola.vaciar()
	if _reproductor != null:
		_reproductor.stop()
	if sonaba:
		callado.emit()


## Muestra de voz para Opciones (suena aunque no haya misión). Devuelve su duración (0 sin audio).
func probar() -> float:
	return _reproducir(DatosCopiloto.MUESTRA_OPCIONES)


## Olvida la misión anterior (esperas, seguimiento de misiles y estados).
func reiniciar() -> void:
	cola.vaciar(true)
	cola.dichas = 0
	cola.descartadas = 0
	cola.por_categoria.clear()
	ultima = ""
	historial.clear()
	_episodio = {}
	_sin_amenaza = 0.0
	_golpe_misil_t = -INF
	_terreno_previo = INF
	_escudo_armado = true
	_escudo_caido = false
	_casco_armado = true
	_misiles_previos = -1
	_bengalas_previas = -1
	_canon_fallando = false
	_detras_t = 0.0
	_vivos_previos = 0
	_zona_dicha.clear()
	if _reproductor != null:
		_reproductor.stop()


# --- Ciclo -----------------------------------------------------------------------------------------------------------

func _al_agregar_nodo(nodo: Node) -> void:
	if nodo is Mision:
		_mision = nodo as Mision
		_nave = null
		reiniciar()


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _en_vuelo():
		_enlazar_nave()
		_sondeo += delta
		var paso: float = 1.0 / DatosCopiloto.SONDEO_HZ
		if _sondeo >= paso:
			_sondeo = fmod(_sondeo, paso)
			sondear(paso)
	_avanzar_cola(delta)


## Avanza la cola y reproduce lo que toque (también lo llaman las pruebas).
func _avanzar_cola(delta: float) -> void:
	cola.nivel = Ajustes.copiloto_nivel()
	var bloqueo: int = bloqueo_radio()
	if bloqueo >= ColaCopiloto.BLOQUEADO and cola.hablando() and _reproductor != null and _reproductor.playing:
		# Empezó una línea de historia mientras hablaba: se calla (la Radio ya esperó lo que podía).
		callar()
	var siguiente: Dictionary = cola.avanzar(delta, _reloj, bloqueo)
	if siguiente.is_empty():
		return
	var clave: String = String(siguiente["clave"])
	var duracion: float = _reproducir(clave)
	if duracion <= 0.0:
		duracion = DatosCopiloto.duracion_estimada(tr(clave))
	cola.fijar_duracion(duracion)
	ultima = clave
	historial.append(clave)
	if historial.size() > 32:
		historial.pop_front()
	linea.emit(clave, StringName(siguiente["categoria"]), duracion)


## Cuánto deja hablar la Radio ahora (ColaCopiloto.LIBRE / SOLO_CRITICO / BLOQUEADO).
func bloqueo_radio() -> int:
	if not Radio.voz_viva():
		return ColaCopiloto.SOLO_CRITICO if Radio.pendientes() > 0 else ColaCopiloto.LIBRE
	var prioridad: int = int(Radio.activa().get("prioridad", DatosRadioGuion.PRIO_HISTORIA))
	return ColaCopiloto.BLOQUEADO if prioridad >= DatosCopiloto.RADIO_BLOQUEA_TODO else ColaCopiloto.SOLO_CRITICO


func _reproducir(clave: String) -> float:
	if not Sonido.voces_disponibles():
		return 0.0
	var audio: AudioStream = DatosVoces.cargar(clave)
	if audio == null:
		return 0.0
	if _reproductor != null:
		var volumen: float = Ajustes.volumen_copiloto()
		_reproductor.volume_db = linear_to_db(volumen) if volumen > 0.001 else -80.0
		_reproductor.stream = audio
		_reproductor.play()
	return audio.get_length()


func _en_vuelo() -> bool:
	if not is_instance_valid(_mision) or not _mision.is_inside_tree() or _mision.finalizada:
		return false
	var nave: Nave = _mision.nave
	return nave != null and is_instance_valid(nave) and nave.activa and nave.salud != null and nave.salud.viva()


func _enlazar_nave() -> void:
	if _nave == _mision.nave:
		return
	_nave = _mision.nave
	_nave.danos.estado_cambiado.connect(_al_cambiar_zona)
	_nave.danos.reparado.connect(_al_reparar)
	_misiles_previos = _nave.misiles
	_bengalas_previas = _nave.equipo.bengalas if _nave.equipo != null else -1
	_vivos_previos = _mision.enemigos.size()


# --- Sensores (a SONDEO_HZ) --------------------------------------------------------------------------------------------

## Un sondeo completo (lo llaman las pruebas con una misión de verdad). `paso` = segundos desde el sondeo anterior.
func sondear(paso: float) -> void:
	if not _en_vuelo():
		return
	_enlazar_nave()
	_sondear_misiles(paso)
	_sondear_terreno()
	_sondear_salud()
	_sondear_equipo()
	_sondear_enemigos(paso)


func _sondear_misiles(paso: float) -> void:
	# El misil más cercano que te sigue manda: los avisos van por episodio, no por misil (una salva no se recita entera).
	var cercano: Misil = null
	var distancia: float = INF
	var relativo: Vector3 = Vector3.ZERO
	if _mision.misiles_enemigos != null:
		for misil: Misil in _mision.misiles_enemigos.misiles:
			if not misil.activo or misil.perdido or misil.objetivo != _nave:
				continue
			var hacia: Vector3 = misil.global_position - _nave.global_position
			var d: float = hacia.length()
			if d <= DatosCopiloto.MISIL_RADIO and d < distancia:
				cercano = misil
				distancia = d
				relativo = hacia
	if cercano != null:
		_sin_amenaza = 0.0
		if _episodio.is_empty():
			_episodio = {"inicio": _reloj}
		var mismo: bool = int(_episodio.get("id", -1)) == cercano.id_lanzamiento
		var cierre: float = (float(_episodio.get("distancia", distancia)) - distancia) / maxf(paso, 0.001) if mismo else 0.0
		if not mismo:
			# Otro misil pasa a ser el más cercano: "¡rompe ya!" se rearma para él (los escalones no se repiten).
			_episodio["rompe"] = false
		_episodio["id"] = cercano.id_lanzamiento
		_episodio["distancia"] = distancia
		var aviso: Dictionary = SensoresCopiloto.aviso_misil(_episodio, distancia, cierre, SensoresCopiloto.lado(_nave.basis_vuelo(), relativo))
		if not aviso.is_empty():
			var aceptado: bool = decir(StringName(aviso["categoria"]), String(aviso["clave"]))
			if StringName(aviso["categoria"]) == &"misil_aviso":
				_episodio["mudo"] = not aceptado
		return
	if not _episodio.is_empty():
		_sin_amenaza += paso
		if _sin_amenaza >= DatosCopiloto.MISIL_FIN_EPISODIO:
			# Se acabó el episodio: si avisó y ningún misil te dio desde que empezó, se evadieron.
			var avisado: bool = bool(_episodio.get("anunciado", false)) and not bool(_episodio.get("mudo", false))
			if avisado and _golpe_misil_t < float(_episodio.get("inicio", 0.0)):
				decir(&"evadido", DatosCopiloto.EVADIDO)
			_episodio = {}
		return
	if cola.categoria_libre(&"fijando", _reloj):
		var fijacion: Dictionary = _mision.estado_fijacion_enemiga()
		if bool(fijacion.get("activo", false)) and float(fijacion.get("progreso", 0.0)) >= DatosCopiloto.FIJANDO_PROGRESO:
			decir(&"fijando", DatosCopiloto.FIJANDO)


func _sondear_terreno() -> void:
	var velocidad: Vector3 = _nave.velocidad_mundo
	var rapidez: float = velocidad.length()
	if rapidez < DatosCopiloto.TERRENO_VELOCIDAD_MIN or not cola.categoria_libre(&"terreno", _reloj) or not _nave.is_inside_tree():
		_terreno_previo = INF
		return
	var espacio: PhysicsDirectSpaceState3D = _nave.get_world_3d().direct_space_state
	if espacio == null:
		return
	var origen: Vector3 = _nave.global_position
	var adelante: Vector3 = velocidad / rapidez
	var alcance: float = SensoresCopiloto.alcance_terreno(rapidez)
	var distancia: float = _rayo_libre(espacio, origen, adelante, alcance)
	if distancia >= alcance:
		_terreno_previo = INF
		return
	# Dos sondeos seguidos chocando y acercándose: no avisa por rozar una pared al girar.
	var acercando: bool = distancia < _terreno_previo
	var confirmado: bool = _terreno_previo < INF and acercando
	_terreno_previo = distancia
	if not confirmado:
		return
	var base: Basis = _nave.basis_vuelo()
	var a: float = DatosCopiloto.TERRENO_APERTURA
	var libres: Dictionary = {
		&"arriba": _rayo_libre(espacio, origen, (adelante + base.y * a).normalized(), alcance) >= alcance,
		&"abajo": _rayo_libre(espacio, origen, (adelante - base.y * a).normalized(), alcance) >= alcance,
		&"izquierda": _rayo_libre(espacio, origen, (adelante - base.x * a).normalized(), alcance) >= alcance,
		&"derecha": _rayo_libre(espacio, origen, (adelante + base.x * a).normalized(), alcance) >= alcance,
	}
	decir(&"terreno", SensoresCopiloto.aviso_terreno(libres))


## Distancia libre en esa dirección (m); `alcance` si no hay nada.
func _rayo_libre(espacio: PhysicsDirectSpaceState3D, origen: Vector3, direccion: Vector3, alcance: float) -> float:
	_rayo.from = origen
	_rayo.to = origen + direccion * alcance
	var choque: Dictionary = espacio.intersect_ray(_rayo)
	if choque.is_empty():
		return alcance
	return origen.distance_to(choque["position"] as Vector3)


func _sondear_salud() -> void:
	var salud: Salud = _nave.salud
	if salud.inmortal:
		return
	if salud.escudo_max > 0.0:
		var fraccion: float = salud.escudo / salud.escudo_max
		if salud.escudo <= 0.0:
			if not _escudo_caido:
				_escudo_caido = true
				_escudo_armado = false
				decir(&"escudo", DatosCopiloto.ESCUDO_CAIDO)
		elif _escudo_armado and fraccion < DatosCopiloto.ESCUDO_BAJO:
			_escudo_armado = false
			decir(&"escudo", DatosCopiloto.ESCUDO_BAJO_L)
		elif fraccion >= DatosCopiloto.ESCUDO_REARME:
			_escudo_armado = true
			if _escudo_caido and fraccion >= 0.99:
				_escudo_caido = false
				decir(&"estado", DatosCopiloto.ESCUDO_OK)
	var casco: float = salud.vida / maxf(salud.vida_max, 0.001)
	if _casco_armado and casco < DatosCopiloto.CASCO_CRITICO:
		_casco_armado = false
		decir(&"casco", DatosCopiloto.CASCO)
	elif casco >= DatosCopiloto.CASCO_REARME:
		_casco_armado = true


func _sondear_equipo() -> void:
	var misiles: int = _nave.misiles
	if misiles < _misiles_previos:
		if misiles == 0:
			decir(&"municion", DatosCopiloto.SIN_MISILES)
		elif misiles == 1 and int(_nave.datos.get("misiles_cargador", 0)) > 2:
			decir(&"municion", DatosCopiloto.ULTIMO_MISIL)
	_misiles_previos = misiles
	if _nave.equipo != null:
		var bengalas: int = _nave.equipo.bengalas
		if bengalas == 0 and _bengalas_previas > 0:
			decir(&"municion", DatosCopiloto.SIN_BENGALAS)
		_bengalas_previas = bengalas
	var fallando: bool = _nave.fallo_arma_t > 0.0
	if fallando and not _canon_fallando:
		decir(&"canon", DatosCopiloto.CANON)
	_canon_fallando = fallando


func _sondear_enemigos(paso: float) -> void:
	var frente: Vector3 = _nave.frente()
	var origen: Vector3 = _nave.global_position
	var vivos: int = 0
	var a_la_cola: bool = false
	for enemigo: Enemigo in _mision.enemigos:
		if not is_instance_valid(enemigo) or not enemigo.vivo():
			continue
		vivos += 1
		if not a_la_cola and SensoresCopiloto.a_la_cola(frente, enemigo.global_position - origen, enemigo.direccion):
			a_la_cola = true
	_detras_t = _detras_t + paso if a_la_cola else 0.0
	if _detras_t >= DatosCopiloto.DETRAS_TIEMPO and cola.categoria_libre(&"detras", _reloj):
		decir(&"detras", DatosCopiloto.DETRAS)
		_detras_t = 0.0
	if vivos - _vivos_previos >= DatosCopiloto.CONTACTOS_SALTO:
		decir(&"contactos", DatosCopiloto.CONTACTOS)
	elif vivos == 0 and _vivos_previos > 0 and _mision.en_libre():
		decir(&"despejado", DatosCopiloto.DESPEJADO)
	_vivos_previos = vivos


# --- Lo que ya emiten otros sistemas ---------------------------------------------------------------------------------

func _al_cambiar_zona(zona: StringName, estado: int) -> void:
	_avisar_zona(zona, estado)


func _avisar_zona(zona: StringName, estado: int) -> bool:
	if estado <= int(_zona_dicha.get(zona, 0)):
		# Reparación parcial o aviso repetido (la señal de la nave y avisar() pueden llegar las dos).
		_zona_dicha[zona] = mini(estado, int(_zona_dicha.get(zona, 0)))
		return false
	_zona_dicha[zona] = estado
	return decir(&"zona", DatosCopiloto.zona(zona, estado))


func _al_reparar() -> void:
	var habia: bool = false
	for zona: Variant in _zona_dicha.keys():
		habia = habia or int(_zona_dicha[zona]) > 0
		_zona_dicha[zona] = _nave.danos.estado(zona as StringName) if _nave != null and is_instance_valid(_nave) else 0
	if habia and _en_vuelo():
		decir(&"estado", DatosCopiloto.REPARADO)


func _al_derribo(enemigo: Node3D, por_jugador: bool) -> void:
	if not por_jugador or enemigo is ParteJefe or not _en_vuelo():
		return
	if decir(&"derribo", DatosCopiloto.DERRIBOS[_derribo_turno % DatosCopiloto.DERRIBOS.size()]):
		_derribo_turno += 1


func _al_objetivo(_id: StringName) -> void:
	if _en_vuelo():
		decir(&"objetivo", DatosCopiloto.OBJETIVO)


func _al_terminar_mision(_resultado: Dictionary) -> void:
	callar()
	# Con el bot, una línea de resumen para medir si el copiloto satura (avisos por minuto y por categoría).
	if "--bot" in OS.get_cmdline_user_args() and is_instance_valid(_mision):
		print(resumen(_mision.tiempo))


## "Copiloto: N avisos en T s (x por minuto), D descartados · categoría=n ..."
func resumen(segundos: float) -> String:
	var partes: PackedStringArray = PackedStringArray()
	for categoria: Variant in cola.por_categoria:
		partes.append("%s=%d" % [categoria, int(cola.por_categoria[categoria])])
	partes.sort()
	var por_minuto: float = float(cola.dichas) * 60.0 / maxf(segundos, 1.0)
	return "Copiloto: %d avisos en %.0f s (%.1f por minuto), %d descartados · %s" % [cola.dichas, segundos, por_minuto,
		cola.descartadas, " ".join(partes)]


func _al_golpe(golpe: Golpe, _dano: float) -> void:
	if golpe != null and golpe.tipo == Golpe.MISIL:
		_golpe_misil_t = _reloj