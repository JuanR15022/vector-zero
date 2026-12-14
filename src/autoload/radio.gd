extends Node
## Cola de líneas de radio con prioridad (jefe > historia > ambiente), disparadores por Eventos y anti-repetición por tramo.

signal linea(personaje: StringName, clave: String, duracion: float)
signal vaciado()

const COLA_MAX: int = 4
const PREFIJO_FRAGMENTO: String = "frag_"

var _cola: Array[Dictionary] = []
var _programadas: Array[Dictionary] = []
var _actual: Dictionary = {}
var _restante: float = 0.0
var _mision_cargada: StringName = &""
var _vistas: Dictionary = {}
var _golpes_recibidos: int = 0
## La misión terminó completada: sus líneas de cierre siguen sonando y todo se limpia al empezar la siguiente.
var _terminada: bool = false
## v1.4: segundos que la línea siguiente lleva esperando a que el copiloto termine su aviso (DatosCopiloto.ESPERA_RADIO_MAX).
var _espera_copiloto: float = 0.0


func _ready() -> void:
	Eventos.tramo_iniciado.connect(_al_tramo_iniciado)
	Eventos.secreto_encontrado.connect(_al_secreto)
	Eventos.coleccionable.connect(_al_coleccionable)
	Eventos.rescate.connect(_al_rescate)
	Eventos.objetivo_cumplido.connect(_al_objetivo_cumplido)
	Eventos.jefe_fase.connect(_al_jefe_fase)
	Eventos.enemigo_destruido.connect(_al_enemigo_destruido)
	Eventos.combo_cambio.connect(_al_combo_cambio)
	Eventos.jugador_golpeado.connect(_al_jugador_golpeado)
	Eventos.jugador_muerto.connect(_al_jugador_muerto)
	Eventos.mision_terminada.connect(_al_terminar_mision)
	Eventos.radio.connect(_al_radio_directo)
	# v1.3: el as rival VESPER (enemigo del paquete P) habla al aparecer, al retirarse y al caer (DatosRadioGuion.VESPER).
	Eventos.vesper_aparece.connect(func(_enemigo: Node3D) -> void: _al_radio_directo(&"vesper_aparece"))
	Eventos.vesper_retirada.connect(func(_enemigo: Node3D) -> void: _al_radio_directo(&"vesper_huye"))
	Eventos.vesper_derribado.connect(func(_enemigo: Node3D) -> void: _al_radio_directo(&"vesper_derribado"))


func decir(personaje: StringName, clave: String, duracion: float = 3.0,
		prioridad: int = DatosRadioGuion.PRIO_HISTORIA, id_linea: StringName = &"") -> void:
	if clave.is_empty():
		return
	if not _actual.is_empty() and _restante > 0.0 and String(_actual.get("clave", "")) == clave:
		return
	for item: Dictionary in _cola:
		if String(item.get("clave", "")) == clave:
			return
	if prioridad >= DatosRadioGuion.PRIO_JEFE:
		var filtrada: Array[Dictionary] = []
		for item: Dictionary in _cola:
			if int(item.get("prioridad", 0)) > DatosRadioGuion.PRIO_AMBIENTE:
				filtrada.append(item)
		_cola = filtrada
	var entrada: Dictionary = {
		"id": id_linea,
		"personaje": personaje,
		"clave": clave,
		"duracion": maxf(duracion, 0.5),
		"prioridad": prioridad,
	}
	var insertado: bool = false
	for i: int in range(_cola.size()):
		if int(_cola[i].get("prioridad", 0)) < prioridad:
			_cola.insert(i, entrada)
			insertado = true
			break
	if not insertado:
		_cola.append(entrada)
	while _cola.size() > COLA_MAX:
		_cola.pop_back()


func vaciar() -> void:
	_cola.clear()
	_programadas.clear()
	_actual = {}
	_restante = 0.0
	Sonido.parar_voz()
	vaciado.emit()


func reiniciar_mision() -> void:
	_terminada = false
	_vistas.clear()
	_mision_cargada = &""
	_golpes_recibidos = 0
	vaciar()


func pendientes() -> int:
	return _cola.size()


func activa() -> Dictionary:
	return _actual.duplicate()


## v1.4: ¿hay una línea diciéndose ahora mismo? Con voz, mientras dura el audio (no la cola de pantalla que le sigue);
## sin voz, mientras dura en pantalla. El copiloto lo consulta para no hablar encima (Copiloto.bloqueo_radio()).
func voz_viva() -> bool:
	if _actual.is_empty():
		return false
	var cola_pantalla: float = DatosVoces.COLA_PANTALLA if float(_actual.get("voz", 0.0)) > 0.0 else 0.0
	return _restante > cola_pantalla


func _process(delta: float) -> void:
	if not _programadas.is_empty():
		var restantes: Array[Dictionary] = []
		for prog: Dictionary in _programadas:
			var t: float = float(prog["tiempo"]) - delta
			if t <= 0.0:
				_encolar_guion(prog["entrada"] as Dictionary)
			else:
				prog["tiempo"] = t
				restantes.append(prog)
		_programadas = restantes
	_restante -= delta
	if _restante <= 0.0:
		if not _cola.is_empty():
			# v1.4: si el copiloto está a media frase, la línea espera a que termine (un momento, no más).
			if Copiloto.hablando() and _espera_copiloto < DatosCopiloto.ESPERA_RADIO_MAX:
				_espera_copiloto += delta
				return
			_espera_copiloto = 0.0
			var siguiente: Dictionary = _cola.pop_front()
			_actual = siguiente
			_restante = float(siguiente["duracion"])
			# v1.2: si la línea tiene voz, suena y la línea dura lo que el audio (DatosVoces); si no, como siempre.
			var voz: float = Sonido.reproducir_voz(String(siguiente["clave"]))
			_actual["voz"] = voz
			if voz > 0.0:
				_restante = maxf(voz + DatosVoces.COLA_PANTALLA, DatosVoces.MINIMO_PANTALLA)
			var id_dicha: StringName = StringName(siguiente.get("id", &""))
			if not id_dicha.is_empty():
				_vistas[id_dicha] = true
				_registrar_fragmento_leido(id_dicha)
			linea.emit(StringName(siguiente["personaje"]), String(siguiente["clave"]), _restante)
		else:
			_actual = {}
			_restante = 0.0


func _asegurar_mision() -> void:
	if Juego.mision_actual != _mision_cargada:
		_mision_cargada = Juego.mision_actual
		_vistas.clear()
		_golpes_recibidos = 0


## Segunda partida: ya se vio el final de campaña (habilita variantes y líneas extra "tras_final").
func _tras_final() -> bool:
	var p: Variant = Guardado.datos.get("progreso")
	return p is Dictionary and Progreso.tras_final(p as Dictionary)


func _elegible(entrada: Dictionary) -> bool:
	return not bool(entrada.get("tras_final", false)) or _tras_final()


func _encolar_guion(entrada: Dictionary) -> void:
	var id_entrada: StringName = StringName(entrada.get("id", &""))
	if not id_entrada.is_empty() and _vistas.has(id_entrada):
		return
	if not _elegible(entrada):
		return
	var personaje: StringName = StringName(entrada["personaje"])
	var clave: String = String(entrada["clave"])
	if _tras_final() and not id_entrada.is_empty():
		var variante: Dictionary = DatosRadioGuion.variante_tras_final(id_entrada)
		if not variante.is_empty():
			clave = String(variante.get("clave", clave))
			personaje = StringName(variante.get("personaje", personaje))
	decir(
		personaje,
		clave,
		float(entrada["duracion"]),
		int(entrada.get("prioridad", DatosRadioGuion.PRIO_HISTORIA)),
		id_entrada
	)


func _disparar_evento(evento: StringName, tramo_filtro: int = -1, fase_filtro: int = -1,
		param_filtro: StringName = &"") -> bool:
	_asegurar_mision()
	if Juego.modo in [&"vuelo_libre", &"infinito", &"asalto", &"relevo"]:
		return false
	var lista: Array[Dictionary] = DatosRadioGuion.lineas_mision(_mision_cargada)
	if lista.is_empty():
		return false
	for entrada: Dictionary in lista:
		if StringName(entrada.get("evento", &"")) != evento:
			continue
		var id_entrada: StringName = StringName(entrada["id"])
		if _vistas.has(id_entrada):
			continue
		if not _elegible(entrada):
			continue
		if tramo_filtro >= 0 and int(entrada.get("tramo", -1)) != tramo_filtro:
			continue
		if fase_filtro >= 0 and int(entrada.get("fase", -1)) != fase_filtro:
			continue
		# Sin parámetro solo valen las líneas genéricas; con parámetro, coincidencia exacta.
		if StringName(entrada.get("param", &"")) != param_filtro:
			continue
		if _en_cola(id_entrada):
			continue
		_encolar_guion(entrada)
		return true
	return false


func _programar_evento(evento: StringName, tramo_filtro: int = -1, fase_filtro: int = -1) -> void:
	_asegurar_mision()
	for entrada: Dictionary in DatosRadioGuion.lineas_mision(_mision_cargada):
		if StringName(entrada.get("evento", &"")) != evento:
			continue
		var id_entrada: StringName = StringName(entrada["id"])
		if _vistas.has(id_entrada):
			continue
		if not _elegible(entrada):
			continue
		if tramo_filtro >= 0 and int(entrada.get("tramo", -1)) != tramo_filtro:
			continue
		if fase_filtro >= 0 and int(entrada.get("fase", -1)) != fase_filtro:
			continue
		_programadas.append({"tiempo": float(entrada.get("retraso", 5.0)), "entrada": entrada})


func _al_tramo_iniciado(indice: int) -> void:
	if _terminada:
		reiniciar_mision()
	_asegurar_mision()
	_programadas.clear()
	if Juego.modo in [&"vuelo_libre", &"infinito", &"asalto"]:
		return
	if indice == 0:
		_disparar_evento(&"inicio_mision", 0)
	else:
		_disparar_evento(&"tramo_iniciado", indice)
	_programar_evento(&"tramo_tiempo", indice)


func _al_secreto(id_secreto: StringName) -> void:
	if not id_secreto.is_empty() and _disparar_evento(&"secreto_encontrado", -1, -1, id_secreto):
		return
	_disparar_evento(&"secreto_encontrado")


func _al_coleccionable(id_col: StringName) -> void:
	_leer_fragmento(id_col)
	_disparar_evento(&"coleccionable")


## Núcleo de Datos recogido: suena su fragmento de archivo (una sola vez; después se relee en la Galería).
func _leer_fragmento(id_col: StringName) -> void:
	if Juego.modo in [&"infinito", &"asalto", &"arcade"]:
		return
	var texto: String = String(id_col)
	if not texto.begins_with("nucleo_"):
		return
	var id_fragmento: StringName = DatosArchivo.id_fragmento(Juego.mision_actual, texto.substr(7).to_int())
	if not DatosArchivo.existe(id_fragmento):
		return
	var p: Variant = Guardado.datos.get("progreso")
	if not p is Dictionary or Progreso.fragmento_leido(p as Dictionary, id_fragmento):
		return
	var clave: String = DatosArchivo.clave_texto(id_fragmento)
	decir(&"registro", clave, DatosArchivo.duracion_radio(tr(clave)), DatosRadioGuion.PRIO_HISTORIA,
		StringName(PREFIJO_FRAGMENTO + String(id_fragmento)))


## Al sonar un fragmento queda marcado como leído (se guarda con el siguiente guardado normal).
func _registrar_fragmento_leido(id_linea: StringName) -> void:
	var texto: String = String(id_linea)
	if not texto.begins_with(PREFIJO_FRAGMENTO):
		return
	var p: Variant = Guardado.datos.get("progreso")
	if p is Dictionary:
		Progreso.marcar_fragmento_leido(p as Dictionary, StringName(texto.substr(PREFIJO_FRAGMENTO.length())))


func _al_rescate(_id_rescate: StringName) -> void:
	_disparar_evento(&"rescate")


func _al_objetivo_cumplido(id_objetivo: StringName) -> void:
	if not id_objetivo.is_empty() and _disparar_evento(&"objetivo_cumplido", -1, -1, id_objetivo):
		return
	_disparar_evento(&"objetivo_cumplido")


func _al_jefe_fase(fase: int) -> void:
	_disparar_evento(&"jefe_fase", -1, fase)
	_programar_evento(&"jefe_fase_extra", -1, fase)


func _al_enemigo_destruido(enemigo: Node3D, por_jugador: bool) -> void:
	if enemigo is ParteJefe:
		var parte: ParteJefe = enemigo as ParteJefe
		if parte.es_nucleo:
			_disparar_evento(&"jefe_derrotado")
			_programar_evento(&"jefe_derrotado_extra")
		elif por_jugador:
			_disparar_evento(&"jefe_parte_destruida")


func _al_combo_cambio(_combo: int, multiplicador: float) -> void:
	if multiplicador >= 4.0:
		_disparar_evento(&"combo_cambio")


func _al_jugador_golpeado(golpe: Golpe, dano: float) -> void:
	if golpe != null and golpe.tipo == Golpe.MISIL:
		_disparar_evento(&"jugador_golpeado", -1, -1, &"misil")
		return
	_golpes_recibidos += 1
	if dano >= 15.0 or _golpes_recibidos >= 3:
		_disparar_evento(&"jugador_golpeado", -1, -1, &"escudo_bajo")


func _al_jugador_muerto() -> void:
	_programadas.clear()
	_disparar_evento(&"jugador_muerto")


func _al_terminar_mision(resultado: Dictionary) -> void:
	if bool(resultado.get("completada", false)) and not (Juego.modo in [&"vuelo_libre", &"infinito", &"asalto"]):
		_programadas.clear()
		_disparar_evento(&"mision_terminada")
		_programar_evento(&"mision_terminada_extra")
		_terminada = true
		return
	reiniciar_mision()


func _en_cola(id_linea: StringName) -> bool:
	if StringName(_actual.get("id", &"")) == id_linea:
		return true
	for item: Dictionary in _cola:
		if StringName(item.get("id", &"")) == id_linea:
			return true
	return false


func _al_radio_directo(linea_id: StringName) -> void:
	var entrada: Dictionary = DatosRadioGuion.buscar_por_id(linea_id)
	if not entrada.is_empty():
		_encolar_guion(entrada)