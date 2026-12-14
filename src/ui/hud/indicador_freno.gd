class_name IndicadorFreno
extends Control
## v1.2 · Indicador de AEROFRENOS y ventana de OVERSHOOT, bajo la retícula. Solo se ve cuando hace falta:
## - Frenando: dos paneles dibujados que se abren como los de la nave (mismo ángulo), filos de neón y barra segmentada de
##   apertura con la etiqueta AEROFRENOS.
## - Con un perseguidor a la cola en alcance: regla "COLA" (0 a VENTANA_MAX m detrás) con la ventana marcada, la franja
##   perfecta resaltada y la marca del perseguidor (cian y latiendo dentro de la franja perfecta).
## - Tutorial: "¡FRENA!" en ámbar, parpadeando, la primera vez que se abre la ventana (lo pide Overshoot vía Hud.aviso_frena).
## Lee la nave y el detector de la misión; no toca nada más. Un solo _draw pequeño cuando es visible.

const ANCHO: float = 300.0
const ALTO: float = 64.0
## Distancia (px a 1080p) del centro de la pantalla al borde de arriba del indicador.
const BAJO_RETICULA: float = 86.0
## v1.3 M: a la derecha de la nave (px a 1080p desde el centro hasta el borde izquierdo del indicador). Centrado bajo la
## retícula quedaba ENCIMA de la nave de la cámara de persecución (y más al frenar, que cierra el campo de visión) y sus
## paneles dibujados parecían corchetes alrededor de ella.
const A_LA_DERECHA: float = 210.0

var mision: Mision = null
var opacidad: float = 0.0
## Segundos que le quedan al aviso "¡FRENA!" del tutorial.
var tutorial_t: float = 0.0
var _tiempo: float = 0.0


static func crear(duenia: Mision) -> IndicadorFreno:
	var indicador: IndicadorFreno = IndicadorFreno.new()
	indicador.name = "IndicadorFreno"
	indicador.mision = duenia
	return indicador


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func mostrar_tutorial() -> void:
	tutorial_t = DatosOvershoot.TUTORIAL_T
	Sonido.efecto(&"hud_frena")


func _nave() -> Nave:
	if mision == null or not is_instance_valid(mision) or mision.nave == null or not mision.nave.activa:
		return null
	return mision.nave


func apertura() -> float:
	var nave: Nave = _nave()
	if nave == null or nave.aerofrenos == null:
		return 0.0
	return clampf(nave.aerofrenos.apertura, 0.0, 1.0)


## ¿Hay un perseguidor a la cola dentro del alcance de la regla?
func con_cola() -> bool:
	return _nave() != null and mision.overshoot.perseguidor != null and mision.overshoot.distancia <= DatosOvershoot.VENTANA_MAX


## v1.4: calor de los frenos 0..1 (DatosFreno): con los frenos calientes la nave tarda más en recuperar velocidad.
func calor() -> float:
	var nave: Nave = _nave()
	return nave.vuelo.calor_freno if nave != null else 0.0


func debe_verse() -> bool:
	return tutorial_t > 0.0 or apertura() > DatosAerofrenos.CERRADO or con_cola() or calor() >= DatosFreno.CALOR_AVISO


## Avance sin dibujar (lo llama _process; público para las pruebas).
func avanzar(delta: float) -> void:
	_tiempo += delta
	tutorial_t = maxf(0.0, tutorial_t - delta)
	opacidad = move_toward(opacidad, 1.0 if debe_verse() else 0.0, delta / DatosAerofrenos.HUD_FUNDIDO)


func _process(delta: float) -> void:
	avanzar(delta)
	visible = opacidad > 0.01
	if not visible:
		return
	var tam: Vector2 = get_viewport_rect().size
	var e: float = DisposicionHud.escala(tam)
	size = Vector2(ANCHO, ALTO) * e
	position = Vector2(tam.x * 0.5 + A_LA_DERECHA * e, tam.y * 0.5 + BAJO_RETICULA * e)
	modulate.a = opacidad
	queue_redraw()


func _draw() -> void:
	if opacidad <= 0.01:
		return
	var e: float = DisposicionHud.escala(get_viewport_rect().size)
	var fuente: Font = TemaUI.fuente_dato()
	var f: float = apertura()
	var ventana: bool = mision != null and mision.overshoot.ventana_abierta()
	var neon: Color = DatosAerofrenos.NEON_COLOR_VENTANA if ventana else DatosAerofrenos.NEON_COLOR
	var cx: float = size.x * 0.5
	if tutorial_t > 0.0:
		var parpadeo: float = 1.0 if Ajustes.reducir_destellos() else 0.55 + 0.45 * sin(_tiempo * 14.0)
		EstiloHud.texto(self, fuente, tr("HUD_FRENA"), Vector2(cx, -10.0 * e), int(round(26.0 * e)),
			EstiloHud.alfa(Paleta.AMARILLO_BALIZA, parpadeo), 1)
	if f > DatosAerofrenos.CERRADO:
		_dibujar_paneles(e, f, neon)
		EstiloHud.texto(self, fuente, tr("HUD_AEROFRENOS"), Vector2(cx, 14.0 * e), int(round(12.0 * e)),
			EstiloHud.alfa(neon.lerp(Color.WHITE, 0.25), 0.95), 1)
		var segmentos: int = DatosAerofrenos.HUD_SEGMENTOS
		var ancho_seg: float = 10.0 * e
		var hueco: float = 3.0 * e
		var x0: float = cx - (ancho_seg + hueco) * float(segmentos) * 0.5
		for i: int in range(segmentos):
			var lleno: bool = (float(i) + 0.5) / float(segmentos) <= f
			draw_rect(Rect2(Vector2(x0 + float(i) * (ancho_seg + hueco), 20.0 * e), Vector2(ancho_seg, 6.0 * e)),
				EstiloHud.alfa(neon, 0.95 if lleno else 0.18))
	if con_cola():
		_dibujar_cola(e, fuente)
	var calor_actual: float = calor()
	if calor_actual > 0.05 and (f > DatosAerofrenos.CERRADO or calor_actual >= DatosFreno.CALOR_AVISO):
		# v1.4: barra fina de calor bajo la de apertura; al rojo avisa con texto.
		var caliente: bool = calor_actual >= DatosFreno.CALOR_AVISO
		var col_calor: Color = Paleta.AMARILLO_BALIZA.lerp(Paleta.ROJO_AMENAZA, clampf(calor_actual, 0.0, 1.0))
		var ancho_c: float = 127.0 * e
		draw_rect(Rect2(Vector2(cx - ancho_c * 0.5, 29.0 * e), Vector2(ancho_c, 3.0 * e)), EstiloHud.alfa(col_calor, 0.2))
		draw_rect(Rect2(Vector2(cx - ancho_c * 0.5, 29.0 * e), Vector2(ancho_c * clampf(calor_actual, 0.0, 1.0), 3.0 * e)), col_calor)
		if caliente and not con_cola():
			EstiloHud.texto(self, fuente, tr("MANEJO_FRENOS_CALIENTES"), Vector2(cx, 48.0 * e), int(round(11.0 * e)), col_calor, 1)


## Dos paneles por lado (arriba / abajo) que se abren con el ángulo real de los de la nave.
func _dibujar_paneles(e: float, f: float, neon: Color) -> void:
	var angulo: float = f * DatosAerofrenos.ANGULO_MAX
	var largo: float = 17.0 * e
	var grosor: float = maxf(1.5, 2.2 * e)
	for lado: float in [-1.0, 1.0]:
		var bisagra: Vector2 = Vector2(size.x * 0.5 + lado * 96.0 * e, 22.0 * e)
		draw_line(bisagra - Vector2(lado * 10.0 * e, 0.0), bisagra, EstiloHud.alfa(Color.WHITE, 0.55), grosor)
		for signo: float in [-1.0, 1.0]:
			var punta: Vector2 = bisagra + Vector2(lado * cos(angulo), signo * sin(angulo)) * largo
			draw_line(bisagra, punta, EstiloHud.alfa(neon, 0.35), grosor * 2.6)
			draw_line(bisagra, punta, neon, grosor)
			draw_circle(punta, grosor * 0.9, Color.WHITE)


## Regla de cola: la nave a la izquierda y la distancia detrás crece hacia la derecha (ventana en ámbar, perfecta en cian).
func _dibujar_cola(e: float, fuente: Font) -> void:
	var y: float = 46.0 * e
	var x0: float = 40.0 * e
	var x1: float = size.x - 16.0 * e
	var maximo: float = DatosOvershoot.VENTANA_MAX
	EstiloHud.texto(self, fuente, tr("HUD_COLA"), Vector2(x0 - 6.0 * e, y + 4.0 * e), int(round(11.0 * e)),
		EstiloHud.alfa(EstiloHud.TEXTO_TENUE, 0.9), 2)
	draw_line(Vector2(x0, y), Vector2(x1, y), EstiloHud.alfa(Color.WHITE, 0.25), maxf(1.0, 2.0 * e))
	var v0: float = _x_de(DatosOvershoot.VENTANA_MIN, x0, x1, maximo)
	draw_rect(Rect2(Vector2(v0, y - 3.0 * e), Vector2(x1 - v0, 6.0 * e)), EstiloHud.alfa(DatosAerofrenos.NEON_COLOR, 0.22))
	var p0: float = _x_de(DatosOvershoot.PERFECTO_MIN, x0, x1, maximo)
	var p1: float = _x_de(DatosOvershoot.PERFECTO_MAX, x0, x1, maximo)
	var perfecta: bool = mision.overshoot.perfecta()
	var latido: float = 0.5 + 0.5 * sin(_tiempo * 12.0) if perfecta else 0.0
	draw_rect(Rect2(Vector2(p0, y - 4.0 * e), Vector2(p1 - p0, 8.0 * e)),
		EstiloHud.alfa(DatosAerofrenos.NEON_COLOR_VENTANA, 0.35 + 0.4 * latido))
	var xm: float = _x_de(mision.overshoot.distancia, x0, x1, maximo)
	var col: Color = DatosAerofrenos.NEON_COLOR_VENTANA if perfecta else (DatosAerofrenos.NEON_COLOR if mision.overshoot.ventana_abierta()
		else Paleta.ROJO_AMENAZA)
	var t: float = 7.0 * e
	draw_colored_polygon(PackedVector2Array([Vector2(xm, y - 3.0 * e), Vector2(xm - t, y - 3.0 * e - t * 1.4),
		Vector2(xm + t, y - 3.0 * e - t * 1.4)]), col)
	draw_circle(Vector2(x0, y), 3.5 * e, Color.WHITE)


static func _x_de(d: float, x0: float, x1: float, maximo: float) -> float:
	return lerpf(x0, x1, clampf(d / maximo, 0.0, 1.0))
