class_name RepetidorStick
extends Node
## Stick izquierdo y cruceta en los menús (v1.2; reescrito en la v1.5, B-063). El motor manda ui_up/down/left/right al
## stick (zona muerta 0,5) y a la cruceta, pero cada evento de movimiento cuenta como un paso, mantenido no repite y el
## rebote del muelle al soltar el stick da un paso al revés. Este nodo, que vive en la raíz y solo actúa mientras un
## control de menú tiene el foco, convierte stick y cruceta en pasos limpios:
## - un empujón o un toque = UN paso; mantenido repite tras RETARDO cada INTERVALO, en tiempo real (la cámara lenta del
##   foco o el hit-stop no lo frenan: delta deshecho de Engine.time_scale);
## - umbral radial: una diagonal clara navega por el eje dominante (sin dobles);
## - al soltar, la dirección contraria queda bloqueada REBOTE segundos (el muelle cruza al otro lado);
## - manda un solo mando: el ruido de otro en reposo no corta la repetición; al desconectar se borran sus ejes;
## - la cruceta manda sobre el stick mientras está pulsada (stick y cruceta a la vez no dan dobles).
## No interviene al remapear controles (Ajustes.atajos_pantalla falso) ni en vuelo (sin foco de interfaz).

const ENTRADA: float = 0.5
const SALIDA: float = 0.38
const RETARDO: float = 0.40
const INTERVALO: float = 0.12
## Tras soltar una dirección, la contraria del mismo eje no cuenta durante estos segundos (rebote del muelle del stick).
const REBOTE: float = 0.12
## Un eje solo le quita la dirección a otro si lo supera por este factor (evita rebotes en la diagonal).
const VENTAJA: float = 1.25
## Si un tirón deja atrás varios pasos de repetición, no se recuperan todos de golpe: como mucho estos.
const MAX_PASOS_ATRASADOS: int = 2
const OPUESTA: Dictionary = {&"ui_up": &"ui_down", &"ui_down": &"ui_up", &"ui_left": &"ui_right", &"ui_right": &"ui_left"}
const CRUCETA: Dictionary = {JOY_BUTTON_DPAD_UP: &"ui_up", JOY_BUTTON_DPAD_DOWN: &"ui_down",
	JOY_BUTTON_DPAD_LEFT: &"ui_left", JOY_BUTTON_DPAD_RIGHT: &"ui_right"}
const FUENTE_NINGUNA: int = 0
const FUENTE_STICK: int = 1
const FUENTE_CRUCETA: int = 2
const MAX_REGISTRO: int = 64

static var _instancia: RepetidorStick = null

## Pruebas: no empuja eventos al viewport (solo los anota en `pasos`) y actúa aunque no haya foco.
var solo_registrar: bool = false
var forzar_activo: bool = false
## Últimos pasos dados (para pruebas y diagnóstico).
var pasos: Array[StringName] = []

var _valores: Dictionary = {}
var _dispositivo: int = -1
## Botones de cruceta pulsados, en orden: Vector2i(mando, botón). Manda el último.
var _cruceta: Array[Vector2i] = []
## Al volver a estar activo (se abre un menú con el stick ya inclinado, p. ej. pilotando), el stick no cuenta hasta que
## vuelva al centro: abrir la pausa no mueve el foco solo (revisión Codex).
var _esperar_neutro: bool = false
var _accion: StringName = &""
var _fuente: int = FUENTE_NINGUNA
var _proximo: float = 0.0
var _soltada: StringName = &""
var _soltada_en: float = -1000.0
## Reloj propio en segundos sin escalar: suma el delta de cada frame deshecho de Engine.time_scale (como efectos.gd y
## foco.gd), así la cámara lenta no frena la repetición y las pruebas en headless siguen siendo deterministas.
var _reloj: float = 0.0


## Instala el repetidor una sola vez (en diferido: se puede llamar desde cualquier _init o _ready).
static func instalar() -> void:
	if _instancia != null and is_instance_valid(_instancia):
		return
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		return
	_instancia = RepetidorStick.new()
	_instancia.name = "RepetidorStick"
	arbol.root.add_child.call_deferred(_instancia)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Input.joy_connection_changed.is_connected(al_conectar):
		Input.joy_connection_changed.connect(al_conectar)


func _exit_tree() -> void:
	if _instancia == self:
		_instancia = null
	if Input.joy_connection_changed.is_connected(al_conectar):
		Input.joy_connection_changed.disconnect(al_conectar)


## Dirección de interfaz que corresponde a los dos ejes del stick, o &"" si está en reposo. Cruzar al lado contrario
## del mismo eje cuenta como soltar (lo vuelve a coger la ventana de rebote).
static func direccion(x: float, y: float, actual: StringName = &"") -> StringName:
	var ax: float = absf(x)
	var ay: float = absf(y)
	var umbral: float = SALIDA if actual != &"" else ENTRADA
	if Vector2(x, y).length() < umbral:
		return &""
	var candidata: StringName
	if ax >= ay:
		candidata = &"ui_right" if x > 0.0 else &"ui_left"
	else:
		candidata = &"ui_down" if y > 0.0 else &"ui_up"
	if actual != &"" and candidata != actual:
		if candidata == OPUESTA.get(actual, &""):
			return &""
		var eje_actual: float = ax if actual in [&"ui_left", &"ui_right"] else ay
		var eje_nuevo: float = ax if candidata in [&"ui_left", &"ui_right"] else ay
		if eje_actual >= umbral * 0.5 and eje_nuevo < eje_actual * VENTAJA:
			return actual
	return candidata


func _stick(dispositivo: int) -> Vector2:
	return Vector2(float(_valores.get(Vector2i(dispositivo, JOY_AXIS_LEFT_X), 0.0)),
			float(_valores.get(Vector2i(dispositivo, JOY_AXIS_LEFT_Y), 0.0)))


func _ahora() -> float:
	return _reloj


func _input(evento: InputEvent) -> void:
	if evento is InputEventJoypadMotion:
		var mov: InputEventJoypadMotion = evento as InputEventJoypadMotion
		if mov.axis != JOY_AXIS_LEFT_X and mov.axis != JOY_AXIS_LEFT_Y:
			return
		# El motor no debe sumar sus propios pasos: los da este nodo.
		if _activo():
			get_viewport().set_input_as_handled()
		mover_eje(mov.device, mov.axis, mov.axis_value, _ahora())
	elif evento is InputEventJoypadButton:
		var boton: InputEventJoypadButton = evento as InputEventJoypadButton
		if not CRUCETA.has(boton.button_index):
			return
		if _activo():
			get_viewport().set_input_as_handled()
		pulsar_cruceta(boton.device, boton.button_index, boton.pressed, _ahora())


func _process(delta: float) -> void:
	_reloj += delta / maxf(Engine.time_scale, 0.05)
	tic(_reloj)


## Movimiento de un eje del stick izquierdo (`ahora`: segundos del reloj propio).
func mover_eje(dispositivo: int, eje: int, valor: float, ahora: float) -> void:
	_valores[Vector2i(dispositivo, eje)] = valor
	if not _activo():
		_reiniciar()
		if _stick(dispositivo).length() >= SALIDA:
			_dispositivo = dispositivo
			_esperar_neutro = true
		elif dispositivo == _dispositivo:
			_esperar_neutro = false
		return
	if _dispositivo >= 0 and dispositivo != _dispositivo:
		# Otro mando: solo toma el mando si lo empujan de verdad (su ruido en reposo no cuenta).
		if _stick(dispositivo).length() < ENTRADA:
			return
		_dispositivo = dispositivo
		# El empujón de otro mando es deliberado: no hereda la espera de centrado ni el rebote del anterior.
		_esperar_neutro = false
		_soltada = &""
		if _fuente == FUENTE_STICK:
			_reiniciar()
	_dispositivo = dispositivo
	if _esperar_neutro and _stick(dispositivo).length() < SALIDA:
		_esperar_neutro = false
	if _fuente == FUENTE_CRUCETA:
		return
	_evaluar_stick(ahora)


## Cruceta pulsada o soltada.
func pulsar_cruceta(dispositivo: int, boton: int, pulsado: bool, ahora: float) -> void:
	if not CRUCETA.has(boton):
		return
	var clave: Vector2i = Vector2i(dispositivo, boton)
	if pulsado:
		if not clave in _cruceta:
			_cruceta.append(clave)
	else:
		_cruceta.erase(clave)
	if not _activo():
		_reiniciar()
		return
	if not _cruceta.is_empty():
		var manda: StringName = CRUCETA[_cruceta.back().y] as StringName
		if manda == _accion:
			_fuente = FUENTE_CRUCETA
			return
		_empezar(manda, FUENTE_CRUCETA, ahora)
		return
	if _fuente != FUENTE_CRUCETA:
		return
	# Cruceta soltada: si el stick sigue en la misma dirección, sigue él sin dar otro paso.
	var del_stick: StringName = direccion(_stick(_dispositivo).x, _stick(_dispositivo).y, _accion) if _dispositivo >= 0 else &""
	if del_stick != &"" and del_stick == _accion and not _esperar_neutro:
		_fuente = FUENTE_STICK
		return
	_soltar(ahora)
	# La cruceta no tiene muelle: soltarla no arma la ventana de rebote del stick.
	_soltada = &""


## Pruebas que empujan el stick más rápido que una mano: olvida la ventana de rebote de la instancia instalada.
static func olvidar_rebote() -> void:
	if _instancia != null and is_instance_valid(_instancia):
		_instancia._soltada = &""


## Mando conectado o desconectado: sus ejes se borran (un stick inclinado al desconectar no sigue navegando).
func al_conectar(dispositivo: int, _conectado: bool) -> void:
	_valores.erase(Vector2i(dispositivo, JOY_AXIS_LEFT_X))
	_valores.erase(Vector2i(dispositivo, JOY_AXIS_LEFT_Y))
	var tenia_cruceta: bool = _cruceta.any(func(c: Vector2i) -> bool: return c.x == dispositivo)
	_cruceta = _cruceta.filter(func(c: Vector2i) -> bool: return c.x != dispositivo)
	if _fuente == FUENTE_CRUCETA and tenia_cruceta:
		# Si otro mando sigue pulsando la cruceta, sigue él (sin paso nuevo); si no, se suelta.
		if _cruceta.is_empty():
			_reiniciar()
		else:
			_accion = CRUCETA[_cruceta.back().y] as StringName
	if dispositivo == _dispositivo:
		_dispositivo = -1
		_esperar_neutro = false
		_soltada = &""
		if _fuente == FUENTE_STICK:
			_reiniciar()


## Repetición y rebote, en tiempo real (`ahora`: segundos).
func tic(ahora: float) -> void:
	if not _activo():
		_reiniciar()
		_esperar_neutro = _dispositivo >= 0 and _stick(_dispositivo).length() >= SALIDA
		return
	if _accion == &"":
		if _dispositivo >= 0:
			_evaluar_stick(ahora)
		return
	if ahora - _proximo > INTERVALO * MAX_PASOS_ATRASADOS:
		_proximo = ahora - INTERVALO * MAX_PASOS_ATRASADOS
	while ahora >= _proximo:
		_proximo += INTERVALO
		_paso(_accion)


func _evaluar_stick(ahora: float) -> void:
	var stick: Vector2 = _stick(_dispositivo)
	if _esperar_neutro:
		if stick.length() >= SALIDA:
			return
		_esperar_neutro = false
	var actual: StringName = _accion if _fuente == FUENTE_STICK else &""
	var nueva: StringName = direccion(stick.x, stick.y, actual)
	if nueva == actual and _fuente != FUENTE_NINGUNA:
		return
	if nueva == &"":
		if _accion != &"":
			_soltar(ahora)
		return
	if nueva == OPUESTA.get(_soltada, &"") and ahora - _soltada_en < REBOTE:
		return
	_empezar(nueva, FUENTE_STICK, ahora)


func _empezar(accion: StringName, fuente: int, ahora: float) -> void:
	_accion = accion
	_fuente = fuente
	_proximo = ahora + RETARDO
	_paso(accion)


func _soltar(ahora: float) -> void:
	_soltada = _accion
	_soltada_en = ahora
	_accion = &""
	_fuente = FUENTE_NINGUNA


func _reiniciar() -> void:
	_accion = &""
	_fuente = FUENTE_NINGUNA


func _activo() -> bool:
	if forzar_activo:
		return true
	return Ajustes.atajos_pantalla and is_inside_tree() and get_viewport().gui_get_focus_owner() != null


func _paso(accion: StringName) -> void:
	pasos.append(accion)
	if pasos.size() > MAX_REGISTRO:
		pasos.pop_front()
	if solo_registrar or not is_inside_tree():
		return
	var a: InputEventAction = InputEventAction.new()
	a.action = accion
	a.pressed = true
	a.strength = 1.0
	get_viewport().push_input(a)
