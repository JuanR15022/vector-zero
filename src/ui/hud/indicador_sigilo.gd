class_name IndicadorSigilo
extends Control
## v1.4 · Indicador de SOBREVUELO (hover) y SIGILO, bajo la retícula, a la izquierda de la nave (el de aerofrenos va a la
## derecha). Solo se ve cuando hace falta:
## - Sobrevuelo: mientras se carga (freno a fondo sostenido) una barra que se llena; ya suspendida, "SOBREVUELO" fijo y
##   cómo desplazarse / salir.
## - Sigilo (DatosSigilo): "A CUBIERTO" con la barra de lo que falta para que te pierdan, "TE BUSCAN" (ámbar, latiendo),
##   "OCULTO" (verde) y "¡DETECTADO!" (rojo, un momento al ser redescubierto). En campo abierto y detectado no se dibuja.
## Lee la nave y su detector (Nave.sigilo); no toca nada más. Un solo _draw pequeño cuando es visible.

const ANCHO: float = 260.0
const ALTO: float = 64.0
const BAJO_RETICULA: float = 86.0
## px a 1080p desde el centro hasta el borde derecho del indicador.
const A_LA_IZQUIERDA: float = 210.0
## "A cubierto" solo se enseña con la pérdida ya avanzada (un enemigo que pasa un instante tras una roca no lo enciende).
const CUBIERTO_MIN: float = 0.2

var mision: Mision = null
var opacidad: float = 0.0
var _tiempo: float = 0.0
var _estado_prev: StringName = DatosSigilo.LIBRE


static func crear(duenia: Mision) -> IndicadorSigilo:
	var indicador: IndicadorSigilo = IndicadorSigilo.new()
	indicador.name = "IndicadorSigilo"
	indicador.mision = duenia
	return indicador


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _nave() -> Nave:
	if mision == null or not is_instance_valid(mision) or mision.nave == null or not mision.nave.activa:
		return null
	return mision.nave


## Estado de sigilo que toca enseñar ahora (&"" = ninguno).
func estado_visible() -> StringName:
	var nave: Nave = _nave()
	if nave == null or nave.sigilo == null:
		return &""
	var s: Sigilo = nave.sigilo
	if s.detectado_t > 0.0:
		return DatosSigilo.DETECTADO
	if s.estado == DatosSigilo.BUSCADO or s.estado == DatosSigilo.OCULTO:
		return s.estado
	if s.estado == DatosSigilo.CUBIERTO and s.progreso >= CUBIERTO_MIN:
		return DatosSigilo.CUBIERTO
	return &""


## 0..1: carga del sobrevuelo (1 = suspendida).
func hover() -> float:
	var nave: Nave = _nave()
	if nave == null:
		return 0.0
	return 1.0 if nave.vuelo.hover else nave.vuelo.hover_carga


func debe_verse() -> bool:
	return hover() > 0.05 or estado_visible() != &""


## Clave tr() del texto de un estado de sigilo.
static func texto_estado(estado: StringName) -> String:
	match estado:
		DatosSigilo.DETECTADO:
			return "MANEJO_SIGILO_DETECTADO"
		DatosSigilo.CUBIERTO:
			return "MANEJO_SIGILO_CUBIERTO"
		DatosSigilo.BUSCADO:
			return "MANEJO_SIGILO_BUSCADO"
		DatosSigilo.OCULTO:
			return "MANEJO_SIGILO_OCULTO"
	return ""


static func color_estado(estado: StringName) -> Color:
	match estado:
		DatosSigilo.DETECTADO:
			return Paleta.ROJO_AMENAZA
		DatosSigilo.CUBIERTO:
			return Paleta.AMARILLO_BALIZA
		DatosSigilo.BUSCADO:
			return Paleta.NARANJA_AVISO
	return Paleta.VERDE_VITAL


## Avance sin dibujar (lo llama _process; público para las pruebas).
func avanzar(delta: float) -> void:
	_tiempo += delta
	var estado: StringName = estado_visible()
	if estado != _estado_prev:
		if estado == DatosSigilo.DETECTADO:
			Sonido.efecto(&"hud_detectado")
		elif estado == DatosSigilo.BUSCADO or (estado == DatosSigilo.OCULTO and _estado_prev != DatosSigilo.BUSCADO):
			Sonido.efecto(&"hud_oculto")
		_estado_prev = estado
	opacidad = move_toward(opacidad, 1.0 if debe_verse() else 0.0, delta / DatosAerofrenos.HUD_FUNDIDO)


func _process(delta: float) -> void:
	avanzar(delta)
	visible = opacidad > 0.01
	if not visible:
		return
	var tam: Vector2 = get_viewport_rect().size
	var e: float = DisposicionHud.escala(tam)
	size = Vector2(ANCHO, ALTO) * e
	position = Vector2(tam.x * 0.5 - (A_LA_IZQUIERDA + ANCHO) * e, tam.y * 0.5 + BAJO_RETICULA * e)
	modulate.a = opacidad
	queue_redraw()


func _draw() -> void:
	if opacidad <= 0.01:
		return
	var e: float = DisposicionHud.escala(get_viewport_rect().size)
	var fuente: Font = TemaUI.fuente_dato()
	var derecha: float = size.x
	var h: float = hover()
	if h > 0.05:
		var suspendida: bool = h >= 1.0
		var col: Color = Paleta.CIAN_PULSO if suspendida else EstiloHud.alfa(Paleta.CIAN_PULSO, 0.75)
		EstiloHud.texto(self, fuente, tr("MANEJO_HOVER") if suspendida else tr("MANEJO_HOVER_CARGA"), Vector2(derecha, 14.0 * e),
			int(round(13.0 * e)), col, 2)
		var ancho: float = 150.0 * e
		var r: Rect2 = Rect2(Vector2(derecha - ancho, 19.0 * e), Vector2(ancho, 5.0 * e))
		draw_rect(r, EstiloHud.alfa(Paleta.CIAN_PULSO, 0.18))
		draw_rect(Rect2(r.position + Vector2(ancho * (1.0 - h), 0.0), Vector2(ancho * h, r.size.y)), col)
		if suspendida:
			EstiloHud.texto(self, fuente, tr("MANEJO_HOVER_AYUDA"), Vector2(derecha, 36.0 * e), int(round(10.0 * e)),
				EstiloHud.alfa(EstiloHud.TEXTO_TENUE, 0.95), 2)
	var estado: StringName = estado_visible()
	if estado == &"":
		return
	var y: float = 56.0 * e
	var col_estado: Color = color_estado(estado)
	var latido: float = 1.0
	if (estado == DatosSigilo.BUSCADO or estado == DatosSigilo.DETECTADO) and not Ajustes.reducir_destellos():
		latido = 0.6 + 0.4 * sin(_tiempo * (12.0 if estado == DatosSigilo.DETECTADO else 6.0))
	EstiloHud.texto(self, fuente, tr(texto_estado(estado)), Vector2(derecha, y), int(round(15.0 * e)), EstiloHud.alfa(col_estado, latido), 2)
	if estado == DatosSigilo.CUBIERTO:
		var p: float = clampf(_nave().sigilo.progreso, 0.0, 1.0)
		var ancho_p: float = 150.0 * e
		draw_rect(Rect2(Vector2(derecha - ancho_p, y + 4.0 * e), Vector2(ancho_p, 4.0 * e)), EstiloHud.alfa(col_estado, 0.2))
		draw_rect(Rect2(Vector2(derecha - ancho_p * p, y + 4.0 * e), Vector2(ancho_p * p, 4.0 * e)), col_estado)
