class_name EstiloHud
extends RefCounted
## Estilo holográfico de caza del HUD (fase 11): paneles biselados con degradado y borde con brillo, textos con contorno
## (legibles sobre cualquier cielo) e íconos vectoriales (escudo, casco, turbo, misil, bengala, EMP, aviso...).
## Todo se dibuja con primitivas de CanvasItem: sin texturas ni nodos nuevos.

const FONDO: Color = Color(0.012, 0.035, 0.066, 0.62)
const TEXTO: Color = Color(0.93, 0.97, 1.0)
const TEXTO_TENUE: Color = Color(0.60, 0.74, 0.85)
const CONTORNO: Color = Color(0.0, 0.015, 0.04, 0.9)
const VACIO: Color = Color(0.55, 0.75, 0.9, 0.13)

## Lote de triángulos: muchos polígonos convexos (o en estrella desde su primer punto) en UNA llamada al servidor
## de render, sin la triangulación por polígono de draw_colored_polygon (que era lo caro del HUD).
class Lote:
	extends RefCounted
	var puntos: PackedVector2Array = PackedVector2Array()
	var colores: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	func abanico(pts: PackedVector2Array, col: Color) -> void:
		if pts.size() < 3 or col.a <= 0.0:
			return
		var base: int = puntos.size()
		for q: Vector2 in pts:
			puntos.append(q)
			colores.append(col)
		for k: int in range(1, pts.size() - 1):
			indices.append(base)
			indices.append(base + k)
			indices.append(base + k + 1)

	## Paralelogramo (segmento de barra) sin arrays temporales: borde superior desplazado `incl` a la derecha.
	func cuad(x: float, y: float, ancho: float, alto: float, incl: float, col: Color) -> void:
		var base: int = puntos.size()
		puntos.append(Vector2(x + incl, y))
		puntos.append(Vector2(x + incl + ancho, y))
		puntos.append(Vector2(x + ancho, y + alto))
		puntos.append(Vector2(x, y + alto))
		colores.append(col)
		colores.append(col)
		colores.append(col)
		colores.append(col)
		indices.append(base)
		indices.append(base + 1)
		indices.append(base + 2)
		indices.append(base)
		indices.append(base + 2)
		indices.append(base + 3)

	func degradado(pts: PackedVector2Array, cols: PackedColorArray) -> void:
		var base: int = puntos.size()
		puntos.append_array(pts)
		colores.append_array(cols)
		for k: int in range(1, pts.size() - 1):
			indices.append(base)
			indices.append(base + k)
			indices.append(base + k + 1)

	func pintar(lienzo: CanvasItem) -> void:
		if not indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(lienzo.get_canvas_item(), indices, puntos, colores)
		puntos.clear()
		colores.clear()
		indices.clear()


static var _lote: Lote = Lote.new()


## Rellena un polígono convexo o en estrella desde su primer punto con una sola llamada (sin triangular).
static func abanico(lienzo: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	_lote.abanico(pts, col)
	_lote.pintar(lienzo)


## Polígono convexo con un color por vértice, en una llamada.
static func degradado(lienzo: CanvasItem, pts: PackedVector2Array, cols: PackedColorArray) -> void:
	_lote.degradado(pts, cols)
	_lote.pintar(lienzo)


## Esquinas con chaflán (bits): sup-izq, sup-der, inf-der, inf-izq.
const SI: int = 1
const SD: int = 2
const ID: int = 4
const II: int = 8


static func alfa(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))


static func biselado(r: Rect2, chaflan: float, esquinas: int = SI | ID) -> PackedVector2Array:
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	var c: float = minf(chaflan, minf(r.size.x, r.size.y) * 0.5)
	var pts: PackedVector2Array = PackedVector2Array()
	if esquinas & SI:
		pts.append(Vector2(a.x, a.y + c))
		pts.append(Vector2(a.x + c, a.y))
	else:
		pts.append(a)
	if esquinas & SD:
		pts.append(Vector2(b.x - c, a.y))
		pts.append(Vector2(b.x, a.y + c))
	else:
		pts.append(Vector2(b.x, a.y))
	if esquinas & ID:
		pts.append(Vector2(b.x, b.y - c))
		pts.append(Vector2(b.x - c, b.y))
	else:
		pts.append(b)
	if esquinas & II:
		pts.append(Vector2(a.x + c, b.y))
		pts.append(Vector2(a.x, b.y - c))
	else:
		pts.append(Vector2(a.x, b.y))
	return pts


## Panel holográfico: fondo translúcido con degradado del acento arriba, borde fino con halo y marcas en las esquinas.
static func panel(lienzo: CanvasItem, r: Rect2, acento: Color, esc: float, esquinas: int = SI | ID, opacidad: float = 1.0) -> void:
	var pts: PackedVector2Array = biselado(r, 14.0 * esc, esquinas)
	var colores: PackedColorArray = PackedColorArray()
	for p: Vector2 in pts:
		var t: float = clampf((p.y - r.position.y) / maxf(r.size.y, 1.0), 0.0, 1.0)
		var c: Color = FONDO.lerp(Color(acento.r * 0.16, acento.g * 0.2, acento.b * 0.26, FONDO.a), 1.0 - t)
		c.a *= opacidad
		colores.append(c)
	_lote.degradado(pts, colores)
	_lote.pintar(lienzo)
	var cerrado: PackedVector2Array = pts.duplicate()
	cerrado.append(pts[0])
	lienzo.draw_polyline(cerrado, alfa(acento, 0.10 * opacidad), 5.0 * esc)
	lienzo.draw_polyline(cerrado, alfa(acento, 0.42 * opacidad), maxf(1.0, 1.1 * esc), true)
	# Marcas brillantes en las esquinas sin chaflán (escuadras) y trazo grueso sobre los chaflanes.
	var largo: float = 12.0 * esc
	var col_marca: Color = alfa(acento.lightened(0.25), 0.9 * opacidad)
	var g: float = maxf(1.5, 2.0 * esc)
	if not (esquinas & SD):
		lienzo.draw_line(Vector2(r.end.x - largo, r.position.y), Vector2(r.end.x, r.position.y), col_marca, g)
		lienzo.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y + largo), col_marca, g)
	if not (esquinas & II):
		lienzo.draw_line(Vector2(r.position.x, r.end.y - largo), Vector2(r.position.x, r.end.y), col_marca, g)
		lienzo.draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x + largo, r.end.y), col_marca, g)
	if not (esquinas & SI):
		lienzo.draw_line(r.position, r.position + Vector2(largo, 0.0), col_marca, g)
		lienzo.draw_line(r.position, r.position + Vector2(0.0, largo), col_marca, g)
	if not (esquinas & ID):
		lienzo.draw_line(r.end, r.end - Vector2(largo, 0.0), col_marca, g)
		lienzo.draw_line(r.end, r.end - Vector2(0.0, largo), col_marca, g)


## Texto con contorno oscuro (alineación: 0 izquierda, 1 centro, 2 derecha; `pos` es la línea base).
static func texto(lienzo: CanvasItem, fuente: Font, s: String, pos: Vector2, tam: int, col: Color, alineacion: int = 0, contorno: int = -1) -> float:
	var ancho: float = fuente.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p: Vector2 = pos
	if alineacion == 1:
		p.x -= ancho * 0.5
	elif alineacion == 2:
		p.x -= ancho
	var grosor: int = contorno if contorno >= 0 else maxi(2, roundi(float(tam) * 0.22))
	if grosor > 0:
		lienzo.draw_string_outline(fuente, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, grosor, alfa(CONTORNO, CONTORNO.a * col.a))
	lienzo.draw_string(fuente, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)
	return ancho


## Barrido de luz (fase 13): banda inclinada blanca con bordes que se desvanecen (centro `x`, de `y0` a `y1`).
static func barrido(lienzo: CanvasItem, x: float, y0: float, y1: float, ancho: float, inclinacion: float, a: float) -> void:
	if a <= 0.005:
		return
	var w: float = ancho * 0.5
	var pts: PackedVector2Array = PackedVector2Array([Vector2(x - w, y0), Vector2(x, y0), Vector2(x + w, y0),
		Vector2(x + w - inclinacion, y1), Vector2(x - inclinacion, y1), Vector2(x - w - inclinacion, y1)])
	var claro: Color = Color(1.0, 1.0, 1.0, a)
	var nada: Color = Color(1.0, 1.0, 1.0, 0.0)
	lienzo.draw_polygon(pts, PackedColorArray([nada, claro, nada, nada, claro, nada]))


## Paralelogramo inclinado (segmentos de barra, cintas). `inclinacion` desplaza el borde superior a la derecha.
static func paralelogramo(x: float, y: float, ancho: float, alto: float, inclinacion: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x + inclinacion, y), Vector2(x + inclinacion + ancho, y),
		Vector2(x + ancho, y + alto), Vector2(x, y + alto),
	])


# --- Íconos vectoriales (centro c, radio r) -------------------------------------------------------------------

static func icono(lienzo: CanvasItem, id: StringName, c: Vector2, r: float, col: Color, relleno: bool = true) -> void:
	var g: float = maxf(1.2, r * 0.16)
	match id:
		&"escudo":
			var pts_e: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r), c + Vector2(r * 0.85, -r * 0.62), c + Vector2(r * 0.72, r * 0.22),
				c + Vector2(0.0, r), c + Vector2(-r * 0.72, r * 0.22), c + Vector2(-r * 0.85, -r * 0.62)])
			_forma(lienzo, pts_e, col, relleno, g)
			lienzo.draw_line(c + Vector2(0.0, -r * 0.55), c + Vector2(0.0, r * 0.55), alfa(Color.BLACK, 0.35 * col.a), g)
		&"casco":
			var pts_c: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r), c + Vector2(r * 0.28, -r * 0.2), c + Vector2(r, r * 0.45), c + Vector2(r * 0.25, r * 0.38),
				c + Vector2(r * 0.18, r * 0.9), c + Vector2(-r * 0.18, r * 0.9), c + Vector2(-r * 0.25, r * 0.38),
				c + Vector2(-r, r * 0.45), c + Vector2(-r * 0.28, -r * 0.2)])
			_forma(lienzo, pts_c, col, relleno, g)
		&"turbo":
			for k: int in range(2):
				var dx: float = (float(k) - 0.5) * r * 0.85
				lienzo.draw_polyline(PackedVector2Array([c + Vector2(dx - r * 0.38, -r * 0.75), c + Vector2(dx + r * 0.38, 0.0),
					c + Vector2(dx - r * 0.38, r * 0.75)]), col, g * 1.4)
		&"misil":
			_misil(lienzo, c, r, col, relleno, g)
		&"bengala":
			lienzo.draw_circle(c, r * 0.32, col)
			for k: int in range(8):
				var a: float = float(k) * TAU / 8.0
				var largo: float = r if k % 2 == 0 else r * 0.62
				lienzo.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.42, c + Vector2(cos(a), sin(a)) * largo, col, g)
		&"emp":
			_forma(lienzo, _poligono_regular(c, r, 6, PI / 6.0), col, false, g)
			lienzo.draw_polyline(PackedVector2Array([c + Vector2(r * 0.12, -r * 0.62), c + Vector2(-r * 0.25, r * 0.06),
				c + Vector2(r * 0.18, r * 0.06), c + Vector2(-r * 0.12, r * 0.62)]), col, g * 1.2)
		&"laser":
			lienzo.draw_line(c + Vector2(-r, r * 0.35), c + Vector2(r, -r * 0.35), col, g * 1.6)
			lienzo.draw_line(c + Vector2(-r, r * 0.35), c + Vector2(r, -r * 0.35), alfa(Color.WHITE, 0.8 * col.a), g * 0.6)
			lienzo.draw_circle(c + Vector2(r, -r * 0.35), g * 1.3, col)
		&"aviso":
			var tri: PackedVector2Array = PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)])
			_forma(lienzo, tri, col, relleno, g)
			var tinta: Color = alfa(Color(0.05, 0.03, 0.02), col.a) if relleno else col
			lienzo.draw_line(c + Vector2(0.0, -r * 0.35), c + Vector2(0.0, r * 0.28), tinta, g * 1.3)
			lienzo.draw_circle(c + Vector2(0.0, r * 0.55), g * 0.8, tinta)
		&"fijacion":
			_forma(lienzo, _poligono_regular(c, r, 4, 0.0), col, false, g)
			for k: int in range(4):
				var a2: float = float(k) * PI * 0.5
				lienzo.draw_line(c + Vector2(cos(a2), sin(a2)) * r * 1.25, c + Vector2(cos(a2), sin(a2)) * r * 0.55, col, g)
			lienzo.draw_circle(c, g, col)
		&"check":
			lienzo.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.8, 0.0), c + Vector2(-r * 0.2, r * 0.6), c + Vector2(r * 0.85, -r * 0.6)]), col, g * 1.6)
		&"reloj":
			lienzo.draw_arc(c, r * 0.85, 0.0, TAU, 20, col, g)
			lienzo.draw_line(c, c + Vector2(0.0, -r * 0.55), col, g)
			lienzo.draw_line(c, c + Vector2(r * 0.4, 0.0), col, g)
		&"nucleo":
			_forma(lienzo, _poligono_regular(c, r, 4, 0.0), col, relleno, g)
		&"vida":
			_forma(lienzo, PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r * 0.7, r * 0.7), c + Vector2(0.0, r * 0.35), c + Vector2(-r * 0.7, r * 0.7)]), col, relleno, g)
		&"sobrecarga":
			_forma(lienzo, PackedVector2Array([c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.55, r * 0.12), c + Vector2(-r * 0.02, r * 0.12),
				c + Vector2(-r * 0.2, r), c + Vector2(r * 0.55, -r * 0.12), c + Vector2(r * 0.02, -r * 0.12)]), col, relleno, g)
		&"reparacion":
			var w: float = r * 0.32
			_forma(lienzo, PackedVector2Array([c + Vector2(-w, -r), c + Vector2(w, -r), c + Vector2(w, -w), c + Vector2(r, -w), c + Vector2(r, w),
				c + Vector2(w, w), c + Vector2(w, r), c + Vector2(-w, r), c + Vector2(-w, w), c + Vector2(-r, w), c + Vector2(-r, -w), c + Vector2(-w, -w)]), col, relleno, g)
		&"frenesi":
			_forma(lienzo, PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r * 0.6, r * 0.1), c + Vector2(r * 0.3, r * 0.1),
				c + Vector2(r * 0.55, r), c + Vector2(-r * 0.55, r), c + Vector2(-r * 0.3, r * 0.1), c + Vector2(-r * 0.6, r * 0.1)]), col, relleno, g)
		&"barrido":
			lienzo.draw_arc(c, r * 0.85, -PI * 0.9, PI * 0.1, 16, col, g * 1.5)
			lienzo.draw_arc(c, r * 0.45, -PI * 0.9, PI * 0.1, 10, col, g)
			lienzo.draw_circle(c, g, col)
		_:
			_forma(lienzo, _poligono_regular(c, r, 5, -PI * 0.5), col, relleno, g)


static func _misil(lienzo: CanvasItem, c: Vector2, r: float, col: Color, relleno: bool, g: float) -> void:
	# Vertical, punta arriba.
	var w: float = r * 0.26
	var cuerpo: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -r), c + Vector2(w, -r * 0.55), c + Vector2(w, r * 0.45), c + Vector2(w * 2.2, r * 0.95),
		c + Vector2(w * 0.6, r * 0.78), c + Vector2(-w * 0.6, r * 0.78), c + Vector2(-w * 2.2, r * 0.95), c + Vector2(-w, r * 0.45),
		c + Vector2(-w, -r * 0.55)])
	_forma(lienzo, cuerpo, col, relleno, g * 0.8)


static func _forma(lienzo: CanvasItem, pts: PackedVector2Array, col: Color, relleno: bool, g: float) -> void:
	if relleno:
		# Abanico desde el centro: las formas de los íconos son estrelladas respecto a él.
		var centro: Vector2 = Vector2.ZERO
		for q: Vector2 in pts:
			centro += q
		centro /= float(pts.size())
		var con_centro: PackedVector2Array = PackedVector2Array([centro])
		con_centro.append_array(pts)
		con_centro.append(pts[0])
		abanico(lienzo, con_centro, col)
	var cerrado: PackedVector2Array = pts.duplicate()
	cerrado.append(pts[0])
	lienzo.draw_polyline(cerrado, col if not relleno else alfa(col.lightened(0.3), col.a), g, true)


static func _poligono_regular(c: Vector2, r: float, lados: int, giro: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for k: int in range(lados):
		var a: float = giro + float(k) * TAU / float(lados)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts
