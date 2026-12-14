class_name ControlJugador
extends ControlFuente
## Teclado + ratón y mando.
## Ratón en LIBRE: mueve una retícula virtual (una dirección del mundo) y la nave gira para apuntar hacia ella,
## como en los arcade de naves con ratón; cuanto más lejos está la retícula del morro, más rápido gira.
## Ratón en RAÍL: la retícula marca el punto del corredor al que se desplaza la nave.
## Stick / WASD: ejes directos. Barrel roll: Espacio / B (hacia el lado al que se mueve), doble toque A/D o LB/RB.
## Vuelta en U: Q / cruceta abajo (GDD §2.1; R queda para reiniciar en la fase 1).

const DOBLE_TOQUE: float = 0.28
## Radianes de retícula por píxel de ratón (libre) y fracción del corredor por píxel (raíl), antes de la sensibilidad.
const RATON_LIBRE: float = 0.0022
const RATON_RAIL: float = 0.0032
## Ángulo máximo entre el morro y la retícula virtual, y ganancia ángulo -> ejes.
const MIRA_MAX: float = 0.8
const GANANCIA_MIRA: float = 3.0
## En raíl la nave va al punto de la retícula: m de error para ir a fondo.
const RAIL_ERROR_TOTAL: float = 6.0
const PUNTERIA_FINA: float = 0.55
const CADENCIA_MINIMA: float = 0.25
const ACCIONES_VUELO: Array[StringName] = [
	&"cabeceo_arriba", &"cabeceo_abajo", &"guinada_izq", &"guinada_der",
	&"mira_arriba", &"mira_abajo", &"mira_izq", &"mira_der",
	&"barrel", &"roll_izq", &"roll_der",
	&"turbo", &"freno", &"disparo", &"misil",
	&"vuelta", &"especial", &"bengalas", &"habilidad", &"vista_trasera",
]
const ACCIONES_STICK: Array[StringName] = [
	&"cabeceo_arriba", &"cabeceo_abajo", &"guinada_izq", &"guinada_der",
	&"mira_arriba", &"mira_abajo", &"mira_izq", &"mira_der",
]

## Filtro de dispositivo para modo Relevo (-1 = cualquier mando; >= 0 = solo ese id de mando).
var mando_permitido: int = -1
var permitir_mando: bool = true
var permitir_teclado: bool = true

var _acciones_fuerza: Dictionary = {}
var _acciones_recien: Dictionary = {}
var _ejes_crudos: Dictionary = {}

var _delta_raton: Vector2 = Vector2.ZERO
var _usa_raton: bool = false
var _apuntado: Vector3 = Vector3.ZERO
var _reticula: Vector2 = Vector2.ZERO
var _modo_anterior: int = -1
var _reloj: float = 0.0
var _ultimo_roll: Dictionary = {-1: -10.0, 1: -10.0}
var _con_pantalla: bool = false
var _turbo_anterior: bool = false
var _tonel_anterior: bool = false
var _freno_parcial: float = 1.0
var _en_hover: bool = false
## v1.5 (B-064): fotograma de física de la última lectura (-1 = ninguna). Si entre dos lecturas pasó más de uno, el vuelo
## estuvo parado (pausa, tienda, cinemática): las pulsaciones "recién hechas" de ese momento cerraron el menú y no actúan.
## SIN_LECTURA = todavía ninguna.
const SIN_LECTURA: int = -1000000000
var _ultimo_frame: int = SIN_LECTURA
var _ultima_pausa: int = Juego.secuencia_pausa


func _init() -> void:
	# El jugador dispara la habilidad del piloto con su botón (acción "habilidad"), no sola.
	habilidad_auto = false


func _ready() -> void:
	_con_pantalla = DisplayServer.get_name() != "headless"
	if _con_pantalla:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(evento: InputEvent) -> void:
	procesar_evento(evento)


func _unhandled_input(evento: InputEvent) -> void:
	if not permitir_teclado:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_delta_raton += (evento as InputEventMouseMotion).relative
	elif evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed and _con_pantalla \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func esta_filtrado() -> bool:
	return mando_permitido >= 0 or not permitir_mando or not permitir_teclado


func configurar_dispositivo(modo_entrada: StringName, id_mando: int = -1) -> void:
	match modo_entrada:
		DatosRelevo.ENTRADA_DOS_MANDOS:
			permitir_teclado = false
			permitir_mando = true
			mando_permitido = maxi(0, id_mando)
		DatosRelevo.ENTRADA_TECLADO:
			permitir_teclado = true
			permitir_mando = false
			mando_permitido = -1
		_:
			permitir_teclado = true
			permitir_mando = true
			mando_permitido = -1
	_acciones_fuerza.clear()
	_acciones_recien.clear()
	_ejes_crudos.clear()
	_delta_raton = Vector2.ZERO


func procesar_evento(evento: InputEvent) -> void:
	if not esta_filtrado() or evento == null:
		return
	if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
		if not permitir_mando:
			return
		if mando_permitido >= 0 and evento.device != mando_permitido:
			return
	elif evento is InputEventKey or evento is InputEventMouseButton or evento is InputEventMouseMotion:
		if not permitir_teclado:
			return
	else:
		return

	if evento is InputEventJoypadMotion:
		var mov: InputEventJoypadMotion = evento as InputEventJoypadMotion
		for accion: StringName in ACCIONES_VUELO:
			for ev: InputEvent in InputMap.action_get_events(accion):
				if not ev is InputEventJoypadMotion:
					continue
				var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
				if jm.axis != mov.axis:
					continue
				var signo: float = 1.0 if jm.axis_value >= 0.0 else -1.0
				var raw: float = clampf(mov.axis_value * signo, 0.0, 1.0)
				if accion in ACCIONES_STICK:
					_ejes_crudos[accion] = raw
				var dz: float = InputMap.action_get_deadzone(accion)
				var fuerza: float = clampf((raw - dz) / maxf(1.0 - dz, 0.001), 0.0, 1.0) if raw > dz else 0.0
				var previa: float = float(_acciones_fuerza.get(accion, 0.0))
				_acciones_fuerza[accion] = fuerza
				if fuerza > 0.0 and previa <= 0.0:
					_acciones_recien[accion] = true
		return

	if evento is InputEventMouseMotion:
		return

	var pulsado: bool = evento.is_pressed()
	var eco: bool = evento.is_echo()
	for accion: StringName in ACCIONES_VUELO:
		if not evento.is_action(accion):
			continue
		var previa: float = float(_acciones_fuerza.get(accion, 0.0))
		_acciones_fuerza[accion] = 1.0 if pulsado else 0.0
		if accion in ACCIONES_STICK:
			_ejes_crudos[accion] = 1.0 if pulsado else 0.0
		if pulsado and not eco and previa <= 0.0:
			_acciones_recien[accion] = true


## Cierto si esta lectura llega tras un parón del vuelo (más de un fotograma de física sin leer).
static func tras_paron(frame_actual: int, ultimo_frame: int) -> bool:
	return ultimo_frame != SIN_LECTURA and frame_actual - ultimo_frame > 1


func actualizar(delta: float, nave: Nave) -> void:
	_reloj += delta
	var frame: int = Engine.get_physics_frames()
	# La B que cierra la pausa (o la tienda) es también el tonel: al volver no debe hacer un tonel.
	var recien: bool = _ultima_pausa == Juego.secuencia_pausa and not tras_paron(frame, _ultimo_frame)
	_ultima_pausa = Juego.secuencia_pausa
	_ultimo_frame = frame
	if not recien and esta_filtrado():
		# Si el juego se pausó mientras estaba pulsado un botón o eje, al soltarlo en pausa no llegó _input():
		# limpiar el estado filtrado evita que el disparo o el giro queden atascados al reanudar.
		_acciones_fuerza.clear()
		_acciones_recien.clear()
		_ejes_crudos.clear()
		_delta_raton = Vector2.ZERO
	var sens: float = Ajustes.sensibilidad()
	var invertir: float = -1.0 if Ajustes.invertir_y() else 1.0
	var invertir_x: float = -1.0 if Ajustes.invertir_x() else 1.0
	var stick_base: Vector2 = _ejes_vuelo()
	var stick: Vector2 = ((stick_base + _ejes_mira() * PUNTERIA_FINA) * sens).limit_length(1.0)
	stick.y *= invertir
	stick.x *= invertir_x
	# Ratón: x a la derecha, y hacia arriba (el ratón hacia arriba sube el morro, salvo Y invertida).
	var raton: Vector2 = Vector2(_delta_raton.x * invertir_x, -_delta_raton.y * invertir) * sens if permitir_teclado else Vector2.ZERO
	_delta_raton = Vector2.ZERO
	var vuelo: Vuelo = nave.vuelo
	if vuelo.modo != _modo_anterior:
		_modo_anterior = vuelo.modo
		_apuntado = -vuelo.orientacion.z
		_reticula = Vector2.ZERO
	mira = Vector3.INF
	deriva = Vector2.ZERO
	if vuelo.modo == Vuelo.RAIL:
		_actualizar_rail(nave, stick, raton)
	elif vuelo.hover:
		_actualizar_hover(nave, stick_base, raton, sens, invertir, invertir_x)
	else:
		_actualizar_libre(nave, stick, raton)
	_en_hover = vuelo.hover
	alabeo = 0.0
	for lado: int in [-1, 1]:
		# Doble toque de A/D (o del stick) = barrel roll hacia ese lado.
		var accion: StringName = &"guinada_izq" if lado < 0 else &"guinada_der"
		if recien and _accion_recien(accion):
			if _reloj - float(_ultimo_roll[lado]) <= DOBLE_TOQUE:
				barrel = lado
				_ultimo_roll[lado] = -10.0
			else:
				_ultimo_roll[lado] = _reloj
	if not recien:
		pass
	elif _accion_recien(&"roll_izq"):
		barrel = -1
	elif _accion_recien(&"roll_der"):
		barrel = 1
	elif _accion_recien(&"barrel"):
		barrel = -1 if ejes.x < -0.1 else 1
	turbo = _accion_presionada(&"turbo")
	var presion_freno: float = _accion_fuerza(&"freno")
	var presion_disparo: float = _accion_fuerza(&"disparo")
	freno = presion_freno > 0.0
	freno_presion = presion_freno if freno else 1.0
	disparo = presion_disparo > 0.0
	_aplicar_gatillos(nave, presion_freno, presion_disparo)
	misil = _accion_presionada(&"misil")
	vuelta = vuelta or (recien and _accion_recien(&"vuelta"))
	especial = especial or (recien and _accion_recien(&"especial"))
	bengalas = bengalas or (recien and _accion_recien(&"bengalas"))
	habilidad = habilidad or (recien and _accion_recien(&"habilidad"))
	vista_trasera = _accion_presionada(&"vista_trasera")
	_acciones_recien.clear()
	if _con_pantalla:
		_notificar_maniobras(nave)


func _accion_presionada(accion: StringName) -> bool:
	if not esta_filtrado():
		return Input.is_action_pressed(accion)
	return float(_acciones_fuerza.get(accion, 0.0)) > 0.0


func _accion_recien(accion: StringName) -> bool:
	if not esta_filtrado():
		return Input.is_action_just_pressed(accion)
	return bool(_acciones_recien.get(accion, false))


func _accion_fuerza(accion: StringName) -> float:
	if not esta_filtrado():
		return Input.get_action_strength(accion)
	return float(_acciones_fuerza.get(accion, 0.0))


func _ejes_vuelo() -> Vector2:
	if not esta_filtrado():
		return ejes_vuelo_mando()
	return _vector_filtrado(&"guinada_izq", &"guinada_der", &"cabeceo_abajo", &"cabeceo_arriba")


func _ejes_mira() -> Vector2:
	if not esta_filtrado():
		return ejes_mira_mando()
	return _vector_filtrado(&"mira_izq", &"mira_der", &"mira_abajo", &"mira_arriba")


func _vector_filtrado(neg_x: StringName, pos_x: StringName, neg_y: StringName, pos_y: StringName) -> Vector2:
	var v: Vector2 = Vector2(
		float(_ejes_crudos.get(pos_x, 0.0)) - float(_ejes_crudos.get(neg_x, 0.0)),
		float(_ejes_crudos.get(pos_y, 0.0)) - float(_ejes_crudos.get(neg_y, 0.0))
	)
	var dz: float = Ajustes.zona_muerta_mando()
	var largo: float = v.length()
	if largo <= dz:
		return Vector2.ZERO
	return v.normalized() * minf(1.0, (largo - dz) / maxf(1.0 - dz, 0.001))


static func ejes_vuelo_mando() -> Vector2:
	return Input.get_vector(&"guinada_izq", &"guinada_der", &"cabeceo_abajo", &"cabeceo_arriba", Ajustes.zona_muerta_mando())


static func ejes_mira_mando() -> Vector2:
	return Input.get_vector(&"mira_izq", &"mira_der", &"mira_abajo", &"mira_arriba", Ajustes.zona_muerta_mando())


func _aplicar_gatillos(nave: Nave, presion_freno: float, presion_disparo: float) -> void:
	# La ficha base se comparte con el resto de la nave. El vuelo recibe su propia
	# copia mientras el freno es parcial y vuelve a los valores base al soltarlo.
	var mezcla: float = presion_freno if freno else 1.0
	if not is_equal_approx(mezcla, _freno_parcial):
		_freno_parcial = mezcla
		var datos_base: Dictionary = nave.datos
		if mezcla == 1.0:
			nave.vuelo.datos = datos_base
		else:
			if is_same(nave.vuelo.datos, datos_base):
				nave.vuelo.datos = datos_base.duplicate()
			var crucero: float = float(datos_base["velocidad_base"])
			nave.vuelo.datos["velocidad_freno"] = lerpf(crucero, float(datos_base["velocidad_freno"]), mezcla)
			nave.vuelo.datos["freno_gasto"] = float(datos_base["freno_gasto"]) * mezcla
			nave.vuelo.datos["rail_retraso_freno"] = float(datos_base["rail_retraso_freno"]) * mezcla
			nave.vuelo.datos["factor_giro_freno"] = lerpf(1.0, float(datos_base["factor_giro_freno"]), mezcla)
	var proporcion: float = lerpf(CADENCIA_MINIMA, 1.0, presion_disparo) if disparo else 1.0
	nave.armas.cadencia = float(nave.datos["laser_cadencia"]) * proporcion


func _notificar_maniobras(nave: Nave) -> void:
	Dispositivos.registrar_piloto(nave)
	var vuelo: Vuelo = nave.vuelo
	if vuelo.turbo_activo and not _turbo_anterior:
		Dispositivos.vibrar(&"turbo")
	if vuelo.esquivando() and not _tonel_anterior:
		Dispositivos.vibrar(&"tonel")
	_turbo_anterior = vuelo.turbo_activo
	_tonel_anterior = vuelo.esquivando()


func _actualizar_rail(nave: Nave, stick: Vector2, raton: Vector2) -> void:
	var vuelo: Vuelo = nave.vuelo
	var limites: Vector2 = Vector2(float(vuelo.datos["rail_ancho"]), float(vuelo.datos["rail_alto"]))
	if raton != Vector2.ZERO:
		_reticula = (_reticula + raton * RATON_RAIL).clamp(-Vector2.ONE, Vector2.ONE)
		_usa_raton = true
	if stick.length() > 0.001:
		_usa_raton = false
		ejes = stick
		_reticula = vuelo.pos_rail / limites
	elif _usa_raton:
		var objetivo: Vector2 = _reticula * limites
		ejes = ((objetivo - vuelo.pos_rail) / RAIL_ERROR_TOTAL).limit_length(1.0)
		if nave.carril != null:
			mira = nave.carril.global_transform * Vector3(objetivo.x, objetivo.y, -60.0)
	else:
		ejes = Vector2.ZERO


## v1.4 · SOBREVUELO. Con mando: el stick izquierdo sigue girando la nave (como siempre) y el derecho la desplaza despacio
## (lateral / vertical). Con teclado y ratón: el ratón apunta y WASD desplaza.
func _actualizar_hover(nave: Nave, stick_base: Vector2, raton: Vector2, sens: float, invertir: float, invertir_x: float) -> void:
	if Dispositivos.tipo_actual != Dispositivos.TECLADO:
		var giro: Vector2 = (stick_base * sens).limit_length(1.0)
		giro.y *= invertir
		giro.x *= invertir_x
		deriva = _ejes_mira()
		_actualizar_libre(nave, giro, Vector2.ZERO)
		return
	deriva = stick_base
	if not _en_hover:
		# Al entrar, la retícula del ratón parte del morro: soltar WASD no deja la nave girando.
		_apuntado = -nave.vuelo.orientacion.z
		_usa_raton = true
	_actualizar_libre(nave, Vector2.ZERO, raton)


func _actualizar_libre(nave: Nave, stick: Vector2, raton: Vector2) -> void:
	var orientacion: Basis = nave.vuelo.orientacion
	var frente: Vector3 = -orientacion.z
	if raton != Vector2.ZERO:
		if not _usa_raton:
			_apuntado = frente
		_usa_raton = true
		var derecha: Vector3 = orientacion.x
		_apuntado = _apuntado.rotated(orientacion.y, -raton.x * RATON_LIBRE).rotated(derecha, raton.y * RATON_LIBRE).normalized()
		_apuntado = Util3D.girar_hacia(frente, _apuntado, MIRA_MAX)
	if stick.length() > 0.001:
		_usa_raton = false
		ejes = stick
	elif _usa_raton:
		var local: Vector3 = orientacion.inverse() * _apuntado
		var guinada: float = atan2(local.x, -local.z)
		var cabeceo: float = atan2(local.y, Vector2(local.x, local.z).length())
		ejes = Vector2(clampf(guinada * GANANCIA_MIRA, -1.0, 1.0), clampf(cabeceo * GANANCIA_MIRA, -1.0, 1.0))
		if nave.is_inside_tree():
			mira = nave.global_position + _apuntado * 150.0
	else:
		ejes = Vector2.ZERO
