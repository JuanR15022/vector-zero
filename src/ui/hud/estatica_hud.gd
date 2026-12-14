class_name EstaticaHud
extends Control
## v1.4 · Estática del HUD con la CABINA dañada (DatosDanoZonas.EFECTOS "cabina_estatica_*"): a ráfagas, el HUD parpadea
## (`alfa_hud`, que el Hud aplica a sus paneles) y se cruzan franjas de ruido; más seguidas cuanto peor está la cabina.
## Con "reducir destellos" (Accesibilidad) no hay parpadeo ni franjas: el HUD solo queda algo atenuado, fijo.
## Sin azar de juego: el ruido sale del reloj (no toca Juego.rng). La lógica (`avanzar`) corre igual sin pantalla.

var nave: Nave = null
## Opacidad que le toca al resto del HUD ahora (1 = normal).
var alfa_hud: float = 1.0
## Estática adicional pedida desde fuera (p. ej. el borde del corredor en v1.4); se mezcla por máximo con la cabina.
var extra: float = 0.0
## Segundos que quedan de la ráfaga en curso y ráfagas en total (pruebas).
var rafaga_t: float = 0.0
var rafagas: int = 0
var _espera: float = -1.0
var _tiempo: float = 0.0
var _severidad: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Ruido determinista 0..1 a partir de un número (sin RandomNumberGenerator).
static func ruido(x: float) -> float:
	return fposmod(sin(x * 12.9898) * 43758.5453, 1.0)


## Un paso de `delta` s con la severidad (0..1) de la cabina. Pública para las pruebas.
func avanzar(delta: float, severidad: float, reducido: bool) -> void:
	_tiempo += delta
	_severidad = clampf(severidad, 0.0, 1.0)
	var e: Dictionary = DatosDanoZonas.EFECTOS
	if _severidad <= 0.0:
		rafaga_t = 0.0
		_espera = -1.0
		alfa_hud = 1.0
		return
	if reducido:
		rafaga_t = 0.0
		alfa_hud = lerpf(1.0, float(e["cabina_estatica_reducida"]), _severidad)
		return
	if rafaga_t > 0.0:
		rafaga_t = maxf(0.0, rafaga_t - delta)
		# Parpadeo rápido entre atenuado y normal mientras dura la ráfaga.
		var bajo: float = lerpf(1.0, float(e["cabina_estatica_alfa"]), _severidad)
		alfa_hud = bajo if fposmod(_tiempo, 0.09) < 0.055 else 1.0
		if rafaga_t <= 0.0:
			alfa_hud = 1.0
		return
	alfa_hud = 1.0
	if _espera < 0.0:
		var cada: float = lerpf(float(e["cabina_estatica_cada_max"]), float(e["cabina_estatica_cada_min"]), _severidad)
		_espera = cada * (0.6 + 0.5 * ruido(_tiempo + float(rafagas)))
	_espera -= delta
	if _espera <= 0.0:
		_espera = -1.0
		rafaga_t = float(e["cabina_estatica_duracion"]) * (0.7 + 0.6 * _severidad)
		rafagas += 1


func _process(delta: float) -> void:
	var severidad: float = 0.0
	if nave != null and is_instance_valid(nave) and nave.activa:
		severidad = nave.danos.estatica()
	avanzar(delta, maxf(severidad, extra), Ajustes.reducir_destellos())
	var dibuja: bool = rafaga_t > 0.0
	if dibuja or visible:
		visible = dibuja
		queue_redraw()


func _draw() -> void:
	if rafaga_t <= 0.0 or size.x <= 1.0:
		return
	var cuadro: float = floorf(_tiempo * 24.0)
	var franjas: int = 3 + int(round(5.0 * _severidad))
	for i: int in range(franjas):
		var y: float = ruido(cuadro * 1.7 + float(i) * 3.1) * size.y
		var alto: float = (2.0 + ruido(cuadro + float(i)) * 14.0) * maxf(size.y / 1080.0, 0.6)
		var x: float = ruido(cuadro * 0.37 + float(i) * 7.7) * size.x * 0.4
		var ancho: float = size.x * (0.3 + 0.7 * ruido(cuadro * 2.3 + float(i)))
		var claro: float = 0.05 + 0.13 * ruido(cuadro * 5.1 + float(i) * 1.3) * _severidad
		draw_rect(Rect2(Vector2(x, y), Vector2(ancho, alto)), Color(0.75, 0.92, 1.0, claro))
