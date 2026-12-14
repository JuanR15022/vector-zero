class_name Transicion
extends CanvasLayer
## Transición de pantalla completa (fase 13): dos hojas oscuras con degradado se cierran desde arriba y abajo con un
## filo de luz cian (núcleo + halo) en cada borde; al juntarse destella un emblema de chevrones en el centro, se
## cambia la pantalla y las hojas se abren. En headless ejecuta la acción sin esperar.
## v1.5: máquina de estados propia (sin Tween) movida con tiempo real: siempre termina, no pierde pedidos y tapa la
## entrada mientras dura. API: cambiar(accion, duracion), fundir_entrada(duracion), esta_ocupada(), avanzar(dt).

const LIBRE: int = 0
const CERRANDO: int = 1
const CERRADA: int = 2
const ABRIENDO: int = 3
## Segundos de animación que avanza un frame como mucho (un frame largo no se come la animación).
const PASO_MAX: float = 0.05
## Con las hojas juntas, antes de abrir: con PASO_MAX da al menos dos frames a la pantalla nueva para maquetarse.
const PAUSA_CERRADA: float = 0.07

## v1.5 (revisión Codex): cierto mientras alguna transición tapa la pantalla. La entrada no llega a las pantallas, pero el
## estado global de Input sí cambia: lo que lee Input directo (saltar una cinemática) mira esto.
static var bloqueando: bool = false

## LIBRE | CERRANDO | CERRADA | ABRIENDO
var estado: int = LIBRE:
	set(valor):
		estado = valor
		bloqueando = valor != LIBRE
## Pruebas: anima también sin pantalla (se avanza a mano con avanzar()).
var forzar_animacion: bool = false
var _telon: ColorRect
var _hoja_arriba: Control
var _hoja_abajo: Control
var _emblema: Control
var _cola: Array[Callable] = []
var _dur_cerrar: float = 0.22
var _dur_abrir: float = 0.275
var _cierre_ini: float = 0.0
var _t: float = 0.0
var _pausa_cerrada: float = 0.0
var _reloj_us: int = 0
var _tween: Tween = null
var _cierre: float = 0.0
var _destello: float = 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Telón de fundido (fundir_entrada) y bloqueo de clics durante la transición.
	_telon = ColorRect.new()
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.color = Color(0.015, 0.025, 0.055, 0.0)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_telon)
	_hoja_arriba = _crear_hoja(true)
	_hoja_abajo = _crear_hoja(false)
	_emblema = Control.new()
	_emblema.set_anchors_preset(Control.PRESET_FULL_RECT)
	_emblema.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblema.draw.connect(_dibujar_emblema)
	add_child(_emblema)
	_aplicar(0.0)
	_reloj_us = Time.get_ticks_usec()


func _crear_hoja(arriba: bool) -> Control:
	var hoja: Control = Control.new()
	hoja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hoja.set_anchors_preset(Control.PRESET_FULL_RECT)
	hoja.draw.connect(_dibujar_hoja.bind(hoja, arriba))
	add_child(hoja)
	return hoja


func _exit_tree() -> void:
	bloqueando = false
	if _tween != null and _tween.is_valid():
		_tween.kill()


func esta_ocupada() -> bool:
	return estado != LIBRE


## Grado de cierre 0 (abierto) .. 1 (cerrado).
func _aplicar(cierre: float) -> void:
	_cierre = cierre
	if _hoja_arriba != null:
		_hoja_arriba.visible = cierre > 0.001
		_hoja_abajo.visible = cierre > 0.001
		_hoja_arriba.queue_redraw()
		_hoja_abajo.queue_redraw()


func _fijar_destello(v: float) -> void:
	_destello = v
	_emblema.queue_redraw()


func _dibujar_hoja(hoja: Control, arriba: bool) -> void:
	var tam: Vector2 = hoja.size
	var mitad: float = tam.y * 0.5
	var alto: float = mitad * _cierre + 2.0
	var y0: float = 0.0 if arriba else tam.y - alto
	var y_filo: float = alto if arriba else tam.y - alto
	var oscuro: Color = Color(0.012, 0.02, 0.045, 1.0)
	var cerca: Color = Color(0.03, 0.07, 0.12, 1.0)
	var pts: PackedVector2Array = PackedVector2Array([Vector2(0.0, y0), Vector2(tam.x, y0), Vector2(tam.x, y0 + alto), Vector2(0.0, y0 + alto)])
	var cols: PackedColorArray = PackedColorArray([oscuro, oscuro, cerca, cerca]) if arriba else PackedColorArray([cerca, cerca, oscuro, oscuro])
	hoja.draw_polygon(pts, cols)
	# Líneas de escaneo tenues sobre la hoja.
	var segs: PackedVector2Array = PackedVector2Array()
	var y: float = y0 + 2.0
	while y < y0 + alto:
		segs.append(Vector2(0.0, y))
		segs.append(Vector2(tam.x, y))
		y += 4.0
	if not segs.is_empty():
		hoja.draw_multiline(segs, Color(0.0, 0.9, 1.0, 0.025), 1.0)
	# Filo de luz: halo ancho + núcleo, más brillante en el centro.
	var cian: Color = TemaUI.CIAN
	var dir: float = 1.0 if arriba else -1.0
	for capa: Array in [[14.0, 0.10], [5.0, 0.35], [1.6, 1.0]]:
		var g: float = float(capa[0])
		var a: float = float(capa[1])
		var y_a: float = y_filo - dir * g * 0.5
		var y_b: float = y_filo + dir * g * 0.5
		hoja.draw_polygon(PackedVector2Array([Vector2(0.0, y_a), Vector2(tam.x * 0.5, y_a), Vector2(tam.x, y_a), Vector2(tam.x, y_b), Vector2(tam.x * 0.5, y_b), Vector2(0.0, y_b)]),
			PackedColorArray([Color(cian, a * 0.2), Color(cian, a), Color(cian, a * 0.2), Color(cian, a * 0.2), Color(cian, a), Color(cian, a * 0.2)]))


## Emblema central: dos chevrones que se cierran sobre un rombo, con destello al juntarse las hojas.
func _dibujar_emblema() -> void:
	if _destello <= 0.01:
		return
	var c: Vector2 = _emblema.size * 0.5
	var a: float = _destello
	var cian: Color = TemaUI.CIAN
	var abre: float = (1.0 - a) * 30.0
	_emblema.draw_circle(c, 70.0, Color(cian, 0.06 * a))
	_emblema.draw_arc(c, 46.0 + abre, 0.0, TAU, 48, Color(cian, 0.35 * a), 2.0, true)
	for lado: float in [-1.0, 1.0]:
		var x: float = c.x + lado * (26.0 + abre)
		_emblema.draw_polyline(PackedVector2Array([Vector2(x + lado * 12.0, c.y - 20.0), Vector2(x - lado * 4.0, c.y), Vector2(x + lado * 12.0, c.y + 20.0)]),
			Color(cian, a), 4.0, true)
	_emblema.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -11.0), c + Vector2(11.0, 0.0), c + Vector2(0.0, 11.0), c + Vector2(-11.0, 0.0)]),
		Color(TemaUI.TITANIO, a))


## Pide un cambio de pantalla: las hojas se cierran, se ejecuta `accion` y se abren. Nunca se pierde un pedido ni se
## queda a medias (v1.5):
## - libre o abriendo → empieza a cerrar desde donde esté;
## - cerrando → la acción se suma a la cola y corre al cerrarse (tras la que ya esperaba);
## - cerrada (dentro de otra acción) → corre ya, con las hojas todavía cerradas.
## Mientras no esté libre, la entrada del jugador (teclas, botones, clics) no llega a las pantallas: un doble toque no
## dispara dos cargas ni activa lo que aparece debajo.
func cambiar(accion: Callable, duracion: float = 0.20) -> void:
	if not _con_animacion():
		if accion.is_valid():
			accion.call()
		return
	match estado:
		CERRADA:
			if accion.is_valid():
				accion.call()
		CERRANDO:
			_cola.append(accion)
		_:
			_cola.append(accion)
			_dur_cerrar = maxf(duracion, 0.16) * 1.1
			_dur_abrir = _dur_cerrar * 1.25
			_cierre_ini = _cierre
			_t = 0.0
			estado = CERRANDO
			_telon.mouse_filter = Control.MOUSE_FILTER_STOP
			Sonido.efecto(&"transicion_whoosh")
			set_process(true)


func _con_animacion() -> bool:
	return forzar_animacion or (DisplayServer.get_name() != "headless" and is_inside_tree())


func _process(_delta: float) -> void:
	# Tiempo real con tope por frame: tras un frame largo (se construyó una pantalla pesada) la animación sigue desde
	# donde iba en vez de saltarse entera.
	var ahora: int = Time.get_ticks_usec()
	var real: float = float(ahora - _reloj_us) / 1000000.0
	_reloj_us = ahora
	avanzar(clampf(real, 0.0, PASO_MAX))


## Avanza la animación `dt` segundos (lo llama _process; las pruebas, a mano).
func avanzar(dt: float) -> void:
	match estado:
		CERRANDO:
			_t += dt / _dur_cerrar
			var u: float = clampf(_t, 0.0, 1.0)
			_aplicar(lerpf(_cierre_ini, 1.0, u * u * u))
			if _t >= 1.0:
				estado = CERRADA
				_fijar_destello(1.0)
				# Las acciones pueden pedir otros cambios: con las hojas cerradas corren en el acto (ver cambiar()).
				while not _cola.is_empty():
					var accion: Callable = _cola.pop_front()
					if accion.is_valid():
						accion.call()
				_pausa_cerrada = PAUSA_CERRADA
		CERRADA:
			_pausa_cerrada -= dt
			if _pausa_cerrada <= 0.0:
				estado = ABRIENDO
				_t = 0.0
		ABRIENDO:
			_t += dt / _dur_abrir
			var v: float = 1.0 - clampf(_t, 0.0, 1.0)
			_aplicar(v * v * v)
			_fijar_destello(clampf(1.0 - _t / 0.88, 0.0, 1.0))
			if _t >= 1.0:
				_aplicar(0.0)
				_fijar_destello(0.0)
				_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				estado = LIBRE
		_:
			pass


## Con la transición en marcha, la entrada no llega a las pantallas (ni a sus botones ni a sus _unhandled_input).
func _input(evento: InputEvent) -> void:
	if estado == LIBRE:
		return
	if evento is InputEventKey or evento is InputEventJoypadButton or evento is InputEventJoypadMotion \
			or evento is InputEventMouseButton:
		get_viewport().set_input_as_handled()


func fundir_entrada(duracion: float = 0.28) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_telon.color.a = 0.0
		return
	_telon.color.a = 1.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_telon, "color:a", 0.0, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
