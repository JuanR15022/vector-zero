class_name MedidorFoco
extends Control
## v1.2 · Medidor del FOCO (cámara lenta); v1.4: SIEMPRE a la vista y con su botón, para que se entienda cómo se activa:
## barra segmentada de cabina (BarraHud) a la derecha de la silueta de daño, con el glifo del botón de fijar (según el
## dispositivo) y la etiqueta "CÁMARA LENTA". Tenue con el medidor lleno y quieto; a plena opacidad mientras se usa, se
## recarga o está agotado (parpadea en ámbar). Con la opción apagada (Accesibilidad) no se dibuja.
## Tutorial (Foco.tutorial_t): "MANTÉN [botón]: CÁMARA LENTA" grande bajo la retícula. Lee el Foco de la nave; no toca nada más.

const SEGMENTOS: int = 12
const ALTO: float = 12.0
const SEPARACION: float = 10.0
const DESVANECER: float = 0.35
const ESPERA_LLENO: float = 1.4
## Opacidad con el medidor lleno y quieto.
const TENUE: float = 0.55
## px a 1080p que deja a su izquierda para la silueta de daño (SiluetaDano.ANCHO + hueco).
const TRAS_SILUETA: float = 106.0
## Tutorial: px a 1080p por debajo del centro de la pantalla.
const TUTORIAL_BAJO: float = 170.0

var foco: Foco = null
var barra: BarraHud = BarraHud.new()
## Opacidad actual (0 = oculto).
var opacidad: float = 0.0
var _tiempo: float = 0.0
var _lleno_t: float = 0.0
var _glifo: IconosEntrada = null
var _tutorial: IconosEntrada = null


static func crear(nave: Nave) -> MedidorFoco:
	var medidor: MedidorFoco = MedidorFoco.new()
	medidor.name = "MedidorFoco"
	medidor.foco = nave.foco
	return medidor


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.critico_activo = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_glifo = IconosEntrada.aviso(&"misil", "MANEJO_FOCO_HUD")
	_glifo.name = "Glifo"
	add_child(_glifo)
	_tutorial = IconosEntrada.aviso(&"misil", "MANEJO_FOCO_TUTORIAL")
	_tutorial.name = "Tutorial"
	_tutorial.visible = false
	_tutorial.top_level = true
	add_child(_tutorial)


## ¿Está en uso, recargando o agotado? (entonces va a plena opacidad).
func debe_verse() -> bool:
	if foco == null or not is_instance_valid(foco) or Ajustes.foco_intensidad() <= 0.0:
		return false
	return foco.activo or foco.bloqueado or foco.medidor < 0.999 or _lleno_t < ESPERA_LLENO


## Opacidad que le toca: 0 con la opción apagada, tenue lleno y quieto, 1 en uso.
func opacidad_objetivo() -> float:
	if foco == null or not is_instance_valid(foco) or Ajustes.foco_intensidad() <= 0.0:
		return 0.0
	return 1.0 if debe_verse() or foco.tutorial_t > 0.0 else TENUE


## ¿Se enseña ahora el tutorial?
func con_tutorial() -> bool:
	return foco != null and is_instance_valid(foco) and foco.tutorial_t > 0.0 and Ajustes.foco_intensidad() > 0.0


func _process(delta: float) -> void:
	_tiempo += delta
	if foco == null or not is_instance_valid(foco):
		visible = false
		return
	if foco.activo or foco.bloqueado or foco.medidor < 0.999:
		_lleno_t = 0.0
	else:
		_lleno_t += delta
	opacidad = move_toward(opacidad, opacidad_objetivo(), delta / DESVANECER)
	visible = opacidad > 0.01
	modulate.a = opacidad
	if _tutorial != null:
		_tutorial.visible = visible and con_tutorial()
	if not visible:
		return
	barra.fijar(foco.medidor, delta)
	var tam: Vector2 = get_viewport_rect().size
	var e: float = DisposicionHud.escala(tam)
	var vitales: Rect2 = DisposicionHud.calcular(tam)["vitales"]
	size = Vector2(vitales.size.x - TRAS_SILUETA * e, (ALTO + 34.0) * e)
	position = Vector2(vitales.position.x + TRAS_SILUETA * e, vitales.position.y - size.y - SEPARACION * e)
	if _glifo != null:
		_glifo.scale = Vector2(e, e) * 0.85
		_glifo.position = Vector2.ZERO
	if _tutorial != null and _tutorial.visible:
		var esc_t: float = e * 1.5
		_tutorial.scale = Vector2(esc_t, esc_t)
		_tutorial.modulate.a = 1.0 if Ajustes.reducir_destellos() else 0.7 + 0.3 * sin(_tiempo * 7.0)
		_tutorial.global_position = Vector2(tam.x * 0.5 - _tutorial.size.x * esc_t * 0.5, tam.y * 0.5 + TUTORIAL_BAJO * e)
	queue_redraw()


func _draw() -> void:
	if opacidad <= 0.01 or foco == null:
		return
	var e: float = DisposicionHud.escala(get_viewport_rect().size)
	var col: Color = Paleta.CIAN_PULSO
	if foco.bloqueado:
		col = Paleta.AMARILLO_BALIZA if fposmod(_tiempo, 0.5) < 0.3 else Paleta.NARANJA_AVISO
	elif foco.activo:
		col = Color(0.55, 0.85, 1.0)
	if foco.bloqueado:
		EstiloHud.texto(self, TemaUI.fuente_dato(), tr("HUD_FOCO_AGOTADO"), Vector2(size.x, 12.0 * e), int(round(11.0 * e)), col, 2)
	var r: Rect2 = Rect2(Vector2(0.0, 30.0 * e), Vector2(size.x, ALTO * e))
	barra.dibujar(self, r, col, e, SEGMENTOS, _tiempo)
