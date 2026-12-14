class_name BarraHud
extends RefCounted
## Barra segmentada del HUD (fase 11): segmentos inclinados con brillo, fantasma (el trozo perdido queda y cae con
## retraso), destello y esquirlas al perder, barrido luminoso al recuperar de golpe, brillo que recorre la barra al
## recargarse poco a poco y parpadeo con tono rojo en crítico. Estado puro: `fijar()` cada frame y `dibujar()`.

const RETRASO_FANTASMA: float = 0.38
const VELOCIDAD_FANTASMA: float = 0.85
const DURACION_DESTELLO: float = 0.3
const DURACION_BARRIDO: float = 0.45
const DURACION_TROZO: float = 0.55
const UMBRAL_CRITICO: float = 0.25
const MAX_TROZOS: int = 4
const SUBIDA_GRANDE: float = 0.04

var valor: float = 1.0
var fantasma: float = 1.0
var destello: float = 0.0
var barrido: float = 0.0
var recargando: float = 0.0
var critico_activo: bool = true
var _iniciada: bool = false
var _espera: float = 0.0
var _barrido_desde: float = 0.0
var _barrido_hasta: float = 0.0
## Esquirlas: [desde, hasta, edad] (edad < 0 = libre).
var _trozos: Array[Vector3] = []
var _lote: EstiloHud.Lote = EstiloHud.Lote.new()


func _init() -> void:
	for i: int in range(MAX_TROZOS):
		_trozos.append(Vector3(0.0, 0.0, -1.0))


func fijar(nuevo: float, delta: float) -> void:
	var v: float = clampf(nuevo, 0.0, 1.0) if is_finite(nuevo) else 0.0
	if not _iniciada:
		_iniciada = true
		valor = v
		fantasma = v
	elif v < valor - 0.0005:
		if valor - v > 0.004:
			destello = 1.0
			_soltar_trozo(v, valor)
		fantasma = maxf(fantasma, valor)
		_espera = RETRASO_FANTASMA
	elif v > valor + 0.0005:
		if v - valor >= SUBIDA_GRANDE:
			_barrido_desde = valor
			_barrido_hasta = v
			barrido = 1.0
		else:
			recargando = 0.3
	valor = v
	_espera = maxf(0.0, _espera - delta)
	if fantasma < valor:
		fantasma = valor
	elif _espera <= 0.0:
		fantasma = move_toward(fantasma, valor, VELOCIDAD_FANTASMA * delta)
	destello = maxf(0.0, destello - delta / DURACION_DESTELLO)
	barrido = maxf(0.0, barrido - delta / DURACION_BARRIDO)
	recargando = maxf(0.0, recargando - delta)
	for i: int in range(_trozos.size()):
		if _trozos[i].z >= 0.0:
			var t: Vector3 = _trozos[i]
			t.z += delta
			_trozos[i] = t if t.z < DURACION_TROZO else Vector3(0.0, 0.0, -1.0)


func critica() -> bool:
	return critico_activo and valor <= UMBRAL_CRITICO


## Hay algo moviéndose: el HUD solo vuelve a dibujar los paneles si cambia algo o si una barra anima.
func animando() -> bool:
	if fantasma > valor + 0.0005 or destello > 0.0 or barrido > 0.0 or recargando > 0.0 or critica():
		return true
	for t: Vector3 in _trozos:
		if t.z >= 0.0:
			return true
	return false


func trozos_activos() -> int:
	var n: int = 0
	for t: Vector3 in _trozos:
		if t.z >= 0.0:
			n += 1
	return n


func _soltar_trozo(desde: float, hasta: float) -> void:
	var libre: int = 0
	var mas_viejo: float = -1.0
	for i: int in range(_trozos.size()):
		if _trozos[i].z < 0.0:
			libre = i
			break
		if _trozos[i].z > mas_viejo:
			mas_viejo = _trozos[i].z
			libre = i
	_trozos[libre] = Vector3(desde, hasta, 0.0)


## Dibuja la barra en `r` con `segmentos` paralelogramos. `tiempo` anima el parpadeo crítico y el brillo de recarga.
func dibujar(lienzo: CanvasItem, r: Rect2, col: Color, esc: float, segmentos: int, tiempo: float) -> void:
	var n: int = maxi(segmentos, 1)
	var hueco: float = maxf(1.0, 2.0 * esc)
	var incl: float = r.size.y * 0.55
	var ancho_seg: float = (r.size.x - incl - hueco * float(n - 1)) / float(n)
	var critica_ahora: bool = critica()
	var pulso: float = 0.5 + 0.5 * sin(tiempo * 14.0) if critica_ahora else 0.0
	var col_llena: Color = col
	if critica_ahora:
		col_llena = Paleta.ROJO_AMENAZA.lerp(Color(1.0, 0.85, 0.85), pulso * 0.55)
	# Halo detrás de la parte llena.
	if valor > 0.0:
		var ancho_lleno: float = (r.size.x - incl) * valor
		var halo: PackedVector2Array = EstiloHud.paralelogramo(r.position.x - 2.0 * esc, r.position.y - 2.0 * esc,
			ancho_lleno + 4.0 * esc, r.size.y + 4.0 * esc, incl)
		_lote.abanico(halo, EstiloHud.alfa(col_llena, 0.16 + 0.12 * pulso))
	var vacio: Color = EstiloHud.VACIO if not critica_ahora else EstiloHud.alfa(Paleta.ROJO_AMENAZA, 0.12 + 0.12 * pulso)
	var col_fantasma: Color = Color(1.0, 0.93, 0.78, 0.82)
	var brillo_x: float = fposmod(tiempo * 1.6, 1.6) - 0.3
	var y: float = r.position.y
	var alto: float = r.size.y
	var filo: float = maxf(1.0, alto * 0.22)
	var incl_filo: float = incl * filo / alto
	var incl_filo_x: float = incl - incl_filo
	for i: int in range(n):
		var x: float = r.position.x + float(i) * (ancho_seg + hueco)
		var desde_f: float = float(i) / float(n)
		var hasta_f: float = float(i + 1) / float(n)
		var lleno: float = clampf((valor - desde_f) * float(n), 0.0, 1.0)
		var fant: float = clampf((fantasma - desde_f) * float(n), 0.0, 1.0)
		if lleno < 1.0:
			_lote.cuad(x, y, ancho_seg, alto, incl, vacio)
		if fant > lleno:
			_lote.cuad(x, y, ancho_seg * fant, alto, incl, col_fantasma.lerp(Color.WHITE, destello))
		if lleno > 0.0:
			var c_s: Color = col_llena
			var centro_f: float = (desde_f + hasta_f) * 0.5
			if barrido > 0.0 and centro_f >= _barrido_desde - 0.001 and centro_f <= _barrido_hasta + 0.001:
				# Barrido: una banda clara recorre lo recuperado de izquierda a derecha.
				var frente: float = lerpf(_barrido_desde, _barrido_hasta + 0.15, 1.0 - barrido)
				var cerca: float = 1.0 - clampf(absf(frente - centro_f) * 7.0, 0.0, 1.0)
				c_s = c_s.lerp(Color.WHITE, 0.75 * cerca)
				if centro_f > frente:
					c_s = EstiloHud.alfa(c_s, 0.35)
			elif recargando > 0.0:
				var cerca_b: float = 1.0 - clampf(absf(brillo_x - centro_f / maxf(valor, 0.05)) * 5.0, 0.0, 1.0)
				c_s = c_s.lerp(Color.WHITE, 0.45 * cerca_b)
			if destello > 0.0:
				c_s = c_s.lerp(Color.WHITE, destello * 0.45)
			_lote.cuad(x, y, ancho_seg * lleno, alto, incl, c_s)
			# Filo superior brillante: da volumen al segmento.
			_lote.cuad(x + incl_filo_x, y, ancho_seg * lleno, filo, incl_filo, Color(c_s.r + (1.0 - c_s.r) * 0.55,
				c_s.g + (1.0 - c_s.g) * 0.55, c_s.b + (1.0 - c_s.b) * 0.55, 0.75 * c_s.a))
	# Esquirlas del trozo perdido: caen y se apagan.
	for t: Vector3 in _trozos:
		if t.z < 0.0:
			continue
		var k: float = t.z / DURACION_TROZO
		var x0: float = r.position.x + (r.size.x - incl) * t.x
		var w: float = maxf((r.size.x - incl) * (t.y - t.x), 3.0 * esc)
		var caida: float = (k * k) * 26.0 * esc + k * 6.0 * esc
		var c_t: Color = Color(1.0, 0.95, 0.85, (1.0 - k) * 0.9)
		_lote.abanico(EstiloHud.paralelogramo(x0 + k * 8.0 * esc, r.position.y + caida, w * (1.0 - k * 0.5),
			r.size.y * (1.0 - k * 0.4), incl), c_t)
	_lote.pintar(lienzo)
	if critica_ahora:
		var marco: PackedVector2Array = EstiloHud.paralelogramo(r.position.x - 3.0 * esc, r.position.y - 3.0 * esc,
			r.size.x - incl + 6.0 * esc, r.size.y + 6.0 * esc, incl)
		marco.append(marco[0])
		lienzo.draw_polyline(marco, EstiloHud.alfa(Paleta.ROJO_AMENAZA, 0.35 + 0.55 * pulso), maxf(1.0, 1.4 * esc))
