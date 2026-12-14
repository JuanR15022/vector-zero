extends Node
## El último dispositivo que produjo una entrada intencional, incluso con el árbol en pausa.

signal dispositivo_cambiado(tipo: StringName)
## v1.2: el mando que se estaba usando se desconectó (Flujo pausa la misión). Sale antes de volver al teclado.
signal mando_en_uso_desconectado

const TECLADO: StringName = &"teclado"
const PLAYSTATION: StringName = &"playstation"
const XBOX: StringName = &"xbox"
const LUZ_PILOTO: Color = Color(0.1, 0.65, 0.95)
const RADIO_EXPLOSION: float = 65.0
## Motor débil, motor fuerte y duración (segundos).
const VIBRACIONES: Dictionary = {
	&"golpe": Vector3(0.46, 0.30, 0.17),
	&"explosion": Vector3(0.32, 0.52, 0.24),
	&"turbo": Vector3(0.36, 0.18, 0.20),
	&"tonel": Vector3(0.58, 0.24, 0.18),
	&"jefe": Vector3(0.56, 0.72, 0.36),
	&"muerte": Vector3(0.74, 1.0, 0.65),
	&"fijacion": Vector3(0.26, 0.10, 0.09),
	&"misil_cerca": Vector3(0.42, 0.55, 0.20),
	&"bengalas": Vector3(0.38, 0.22, 0.14),
}

var tipo_actual: StringName = TECLADO
var familia_mando: StringName = XBOX
var mando_actual: int = -1
var mando_restringido: int = -1
var _luz_relevo: Color = LUZ_PILOTO
var _headless: bool = false
var _piloto: WeakRef
var _fin_pulso: int = 0
var _fuerza_pulso: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_headless = DisplayServer.get_name() == "headless"
	Input.joy_connection_changed.connect(_al_conectar)
	Ajustes.cambiado.connect(_al_cambiar_ajuste)
	Eventos.jugador_golpeado.connect(_al_golpe)
	Eventos.jugador_muerto.connect(func() -> void: vibrar(&"muerte"))
	Eventos.enemigo_destruido.connect(_al_destruir_enemigo)
	Eventos.jefe_fase.connect(func(_fase: int) -> void: vibrar(&"jefe"))


static func tipo_mando(nombre_mando: String, guid: String = "") -> StringName:
	var texto: String = nombre_mando.to_lower()
	var id_mando: String = guid.to_lower()
	if ("dualsense" in texto or "dualshock" in texto or "playstation" in texto or "sony" in texto
			or "ps4 controller" in texto or "ps5 controller" in texto
			or (id_mando.length() == 32 and id_mando.substr(8, 4) == "4c05")):
		return PLAYSTATION
	return XBOX


func _input(evento: InputEvent) -> void:
	registrar_evento(evento)


func registrar_evento(evento: InputEvent) -> void:
	if evento is InputEventJoypadButton:
		if mando_restringido >= 0 and evento.device != mando_restringido:
			return
		if evento.is_pressed():
			_usar_mando(evento.device)
	elif evento is InputEventJoypadMotion:
		if mando_restringido >= 0 and evento.device != mando_restringido:
			return
		var eje: InputEventJoypadMotion = evento as InputEventJoypadMotion
		var gatillo: bool = eje.axis == JOY_AXIS_TRIGGER_LEFT or eje.axis == JOY_AXIS_TRIGGER_RIGHT
		var umbral: float = 0.08 if gatillo else maxf(0.20, Ajustes.zona_muerta_mando())
		if absf(eje.axis_value) > umbral:
			_usar_mando(evento.device)
	elif evento is InputEventMouseMotion:
		if mando_restringido >= 0:
			return
		if (evento as InputEventMouseMotion).relative.length_squared() >= 4.0:
			_cambiar(TECLADO, -1)
	elif evento is InputEventKey or evento is InputEventMouseButton:
		if mando_restringido >= 0:
			return
		if evento.is_pressed() and not evento.is_echo():
			_cambiar(TECLADO, -1)


func fijar_mando_relevo(id_mando: int, color_luz: Color = LUZ_PILOTO) -> void:
	mando_restringido = id_mando
	_luz_relevo = color_luz
	if id_mando >= 0:
		var familia: StringName = tipo_mando(Input.get_joy_name(id_mando), Input.get_joy_guid(id_mando))
		familia_mando = familia
		_cambiar(familia, id_mando)
		if not _headless and familia == PLAYSTATION and Input.has_joy_light(id_mando):
			Input.set_joy_light(id_mando, _luz_relevo)


func liberar_mando_relevo() -> void:
	var previo: int = mando_restringido
	mando_restringido = -1
	_luz_relevo = LUZ_PILOTO
	if previo >= 0 and not _headless and Input.has_joy_light(previo):
		Input.set_joy_light(previo, LUZ_PILOTO)


func registrar_piloto(nave: Nave) -> void:
	if not _headless and (_piloto == null or _piloto.get_ref() != nave):
		_piloto = weakref(nave)


func vibrar(motivo: StringName, peso: float = 1.0) -> bool:
	if _headless or mando_actual < 0 or _nave_jugador() == null or not Ajustes.vibracion_mando():
		return false
	var fuerza: float = Ajustes.fuerza_vibracion_mando() * clampf(peso, 0.0, 1.0)
	if fuerza <= 0.0 or not VIBRACIONES.has(motivo) or not Input.has_joy_vibration(mando_actual):
		return false
	var perfil: Vector3 = VIBRACIONES[motivo]
	var pico: float = maxf(perfil.x, perfil.y) * fuerza
	var ahora: int = Time.get_ticks_msec()
	if ahora < _fin_pulso and pico < _fuerza_pulso:
		return false
	Input.start_joy_vibration(mando_actual, perfil.x * fuerza, perfil.y * fuerza, perfil.z)
	_fin_pulso = ahora + roundi(perfil.z * 1000.0)
	_fuerza_pulso = pico
	return true


func _usar_mando(id_mando: int) -> void:
	if id_mando == mando_actual:
		return
	var familia: StringName = tipo_mando(Input.get_joy_name(id_mando), Input.get_joy_guid(id_mando))
	familia_mando = familia
	_cambiar(familia, id_mando)
	if not _headless and familia == PLAYSTATION and Input.has_joy_light(id_mando):
		Input.set_joy_light(id_mando, _luz_relevo if mando_restringido >= 0 else LUZ_PILOTO)


func _cambiar(tipo: StringName, id_mando: int) -> void:
	if tipo == tipo_actual and id_mando == mando_actual:
		return
	_detener_vibracion()
	tipo_actual = tipo
	mando_actual = id_mando
	dispositivo_cambiado.emit(tipo_actual)


func _al_conectar(id_mando: int, conectado: bool) -> void:
	if not conectado and id_mando == mando_actual:
		mando_en_uso_desconectado.emit()
		_cambiar(TECLADO, -1)


func _al_cambiar_ajuste(clave: String) -> void:
	if clave in ["vibracion_mando", "fuerza_vibracion_mando", "controles"]:
		_detener_vibracion()


func _detener_vibracion() -> void:
	if not _headless and mando_actual >= 0 and _fin_pulso > Time.get_ticks_msec():
		Input.stop_joy_vibration(mando_actual)
	_fin_pulso = 0


func _nave_jugador() -> Nave:
	if _piloto == null:
		return null
	var nave: Nave = _piloto.get_ref() as Nave
	if nave == null or not nave.is_inside_tree() or not nave.control is ControlJugador:
		return null
	return nave


func _al_golpe(golpe: Golpe, dano: float) -> void:
	var motivo: StringName = &"explosion" if golpe != null and golpe.tipo == Golpe.EXPLOSION else &"golpe"
	vibrar(motivo, clampf(dano / 30.0, 0.25, 1.0))


func _al_destruir_enemigo(enemigo: Node3D, _por_jugador: bool) -> void:
	var nave: Nave = _nave_jugador()
	if nave == null or not is_instance_valid(enemigo) or not enemigo.is_inside_tree():
		return
	var distancia: float = nave.global_position.distance_to(enemigo.global_position)
	if distancia < RADIO_EXPLOSION:
		vibrar(&"explosion", 1.0 - distancia / RADIO_EXPLOSION)
