class_name CajaHolo
extends StyleBox
## Caja holográfica de la interfaz (fase 13), coherente con el HUD de cabina (EstiloHud): esquinas cortadas en chaflán,
## degradado vertical translúcido, borde fino con halo de brillo, líneas de escaneo sutiles, escuadras luminosas en
## las esquinas sin cortar y, opcional, barra de acento a la izquierda (foco). Sustituye a los rectángulos planos de
## StyleBoxFlat en toda la UI (TemaUI.caja y el tema). Solo dibuja cuando el control se redibuja: sin coste por frame.
## Mantiene los nombres de StyleBoxFlat que usa el proyecto (bg_color, border_color, set_border_width_all,
## set_corner_radius_all) para ser un reemplazo directo.

const SI: int = 1
const SD: int = 2
const ID: int = 4
const II: int = 8
const PASO_LINEAS: float = 3.0

@export var bg_color: Color = Color(0.051, 0.086, 0.141, 0.88):
	set(v):
		bg_color = v
		emit_changed()
## Color inferior del degradado (alfa < 0: se deriva de bg_color, más oscuro).
@export var bg_color_2: Color = Color(0.0, 0.0, 0.0, -1.0):
	set(v):
		bg_color_2 = v
		emit_changed()
@export var border_color: Color = Color(0.18, 0.36, 0.52, 0.85):
	set(v):
		border_color = v
		emit_changed()
@export var border_width: int = 1:
	set(v):
		border_width = v
		emit_changed()
@export var chaflan: float = 10.0:
	set(v):
		chaflan = v
		emit_changed()
@export var esquinas: int = SI | ID:
	set(v):
		esquinas = v
		emit_changed()
## Halo alrededor del borde (0 = sin halo, 1 = máximo).
@export var brillo: float = 0.0:
	set(v):
		brillo = v
		emit_changed()
@export var lineas: bool = false:
	set(v):
		lineas = v
		emit_changed()
@export var marcas: bool = true:
	set(v):
		marcas = v
		emit_changed()
## Barra de acento en el borde izquierdo (alfa 0 = sin barra).
@export var barra: Color = Color(0.0, 0.0, 0.0, 0.0):
	set(v):
		barra = v
		emit_changed()


func set_border_width_all(ancho: int) -> void:
	border_width = ancho


## Compatibilidad con StyleBoxFlat: el "radio" pasa a ser el tamaño del chaflán.
func set_corner_radius_all(radio: int) -> void:
	chaflan = float(radio) * 1.4


static func contorno(r: Rect2, c: float, mascara: int) -> PackedVector2Array:
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	var pts: PackedVector2Array = PackedVector2Array()
	if mascara & SI:
		pts.append(Vector2(a.x, a.y + c))
		pts.append(Vector2(a.x + c, a.y))
	else:
		pts.append(a)
	if mascara & SD:
		pts.append(Vector2(b.x - c, a.y))
		pts.append(Vector2(b.x, a.y + c))
	else:
		pts.append(Vector2(b.x, a.y))
	if mascara & ID:
		pts.append(Vector2(b.x, b.y - c))
		pts.append(Vector2(b.x - c, b.y))
	else:
		pts.append(b)
	if mascara & II:
		pts.append(Vector2(a.x + c, b.y))
		pts.append(Vector2(a.x, b.y - c))
	else:
		pts.append(Vector2(a.x, b.y))
	return pts


func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var c: float = minf(chaflan, minf(rect.size.x, rect.size.y) * 0.45)
	var pts: PackedVector2Array = contorno(rect, c, esquinas)
	# Relleno con degradado vertical (arriba algo más claro, abajo más oscuro).
	if bg_color.a > 0.0:
		var abajo: Color = bg_color_2
		if abajo.a < 0.0:
			abajo = Color(bg_color.r * 0.55, bg_color.g * 0.6, bg_color.b * 0.7, bg_color.a)
		var arriba: Color = Color(minf(bg_color.r * 1.25 + 0.01, 1.0), minf(bg_color.g * 1.25 + 0.012, 1.0), minf(bg_color.b * 1.2 + 0.02, 1.0), bg_color.a)
		var cols: PackedColorArray = PackedColorArray()
		for p: Vector2 in pts:
			cols.append(arriba.lerp(abajo, clampf((p.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
		RenderingServer.canvas_item_add_polygon(item, pts, cols)
		if lineas and rect.size.y > 12.0:
			_lineas_escaneo(item, rect, c)
	if border_color.a <= 0.0 or border_width <= 0:
		_barra(item, rect, c)
		return
	var cerrado: PackedVector2Array = pts.duplicate()
	cerrado.append(pts[0])
	if brillo > 0.0:
		RenderingServer.canvas_item_add_polyline(item, cerrado, PackedColorArray([_alfa(border_color, 0.10 * brillo)]), float(border_width) + 7.0, true)
		RenderingServer.canvas_item_add_polyline(item, cerrado, PackedColorArray([_alfa(border_color, 0.22 * brillo)]), float(border_width) + 3.0, true)
	RenderingServer.canvas_item_add_polyline(item, cerrado, PackedColorArray([border_color]), float(border_width), true)
	if marcas:
		_escuadras(item, rect, c)
	_barra(item, rect, c)


## Líneas horizontales cada 3 px recortadas al contorno con chaflanes (una sola llamada).
func _lineas_escaneo(item: RID, rect: Rect2, c: float) -> void:
	var segs: PackedVector2Array = PackedVector2Array()
	var y: float = rect.position.y + 2.0
	var arriba: float = rect.position.y
	var abajo: float = rect.end.y
	while y < abajo - 1.0:
		var izq: float = 0.0
		var der: float = 0.0
		if esquinas & SI and y < arriba + c:
			izq = c - (y - arriba)
		if esquinas & II and y > abajo - c:
			izq = maxf(izq, c - (abajo - y))
		if esquinas & SD and y < arriba + c:
			der = c - (y - arriba)
		if esquinas & ID and y > abajo - c:
			der = maxf(der, c - (abajo - y))
		segs.append(Vector2(rect.position.x + izq + 1.0, y))
		segs.append(Vector2(rect.end.x - der - 1.0, y))
		y += PASO_LINEAS
	if not segs.is_empty():
		var tinte: Color = Color(border_color.r, border_color.g, border_color.b, 0.045 * bg_color.a)
		RenderingServer.canvas_item_add_multiline(item, segs, PackedColorArray([tinte]), 1.0)


## Escuadras brillantes en las esquinas sin cortar y trazo grueso sobre los chaflanes.
func _escuadras(item: RID, rect: Rect2, c: float) -> void:
	var largo: float = minf(14.0, minf(rect.size.x, rect.size.y) * 0.22)
	var col: Color = Color(minf(border_color.r * 1.25 + 0.1, 1.0), minf(border_color.g * 1.25 + 0.1, 1.0), minf(border_color.b * 1.2 + 0.1, 1.0), minf(border_color.a * 1.1, 1.0))
	var g: float = float(border_width) + 1.0
	var a: Vector2 = rect.position
	var b: Vector2 = rect.end
	var segs: PackedVector2Array = PackedVector2Array()
	if not (esquinas & SD):
		segs.append_array([Vector2(b.x - largo, a.y), Vector2(b.x, a.y), Vector2(b.x, a.y), Vector2(b.x, a.y + largo)])
	if not (esquinas & II):
		segs.append_array([Vector2(a.x, b.y - largo), Vector2(a.x, b.y), Vector2(a.x, b.y), Vector2(a.x + largo, b.y)])
	if not (esquinas & SI):
		segs.append_array([a, a + Vector2(largo, 0.0), a, a + Vector2(0.0, largo)])
	if not (esquinas & ID):
		segs.append_array([b, b - Vector2(largo, 0.0), b, b - Vector2(0.0, largo)])
	if esquinas & SI:
		segs.append_array([Vector2(a.x, a.y + c), Vector2(a.x + c, a.y)])
	if esquinas & ID:
		segs.append_array([Vector2(b.x, b.y - c), Vector2(b.x - c, b.y)])
	if not segs.is_empty():
		RenderingServer.canvas_item_add_multiline(item, segs, PackedColorArray([col]), g)


func _barra(item: RID, rect: Rect2, c: float) -> void:
	if barra.a <= 0.0:
		return
	var y0: float = rect.position.y + c * 0.6 + 3.0
	var y1: float = rect.end.y - c * 0.6 - 3.0
	if y1 - y0 < 4.0:
		y0 = rect.position.y + 3.0
		y1 = rect.end.y - 3.0
	var x: float = rect.position.x + 4.0
	RenderingServer.canvas_item_add_rect(item, Rect2(x - 2.0, y0 - 1.0, 7.0, y1 - y0 + 2.0), _alfa(barra, barra.a * 0.25))
	RenderingServer.canvas_item_add_rect(item, Rect2(x, y0, 3.0, y1 - y0), barra)


static func _alfa(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))
