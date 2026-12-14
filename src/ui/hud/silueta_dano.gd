class_name SiluetaDano
extends Control
## Silueta de la nave en el HUD (v1.3) con las zonas de daño (alas, motor, cabina) y el anillo del escudo. Cada zona se
## colorea por su estado: verde intacta, amarillo humea, naranja arde, rojo destruida (con una X y parpadeo, para no depender
## solo del color). Pequeña, encima del panel de vitales; en la nave sana queda tenue. Solo se redibuja cuando cambia el estado.
## `nave` lo pone el HUD cada frame. No-op en headless (no se dibuja).

const ANCHO: float = 96.0
const ALTO: float = 128.0
## Contornos de cada zona en una cuadrícula de 100 x 120 (x -50..50, y -60..60; el morro arriba).
## v1.4: el morro es la zona de armas; la cabina queda detrás.
const ARMAS: PackedVector2Array = [Vector2(0, -58), Vector2(9, -36), Vector2(-9, -36)]
const CABINA: PackedVector2Array = [Vector2(9, -33), Vector2(9, -10), Vector2(-9, -10), Vector2(-9, -33)]
const MOTOR: PackedVector2Array = [Vector2(-9, -8), Vector2(9, -8), Vector2(12, 30), Vector2(6, 46), Vector2(-6, 46), Vector2(-12, 30)]
const ALA_IZQ: PackedVector2Array = [Vector2(-11, -6), Vector2(-46, 24), Vector2(-46, 38), Vector2(-12, 28)]
const ALA_DER: PackedVector2Array = [Vector2(11, -6), Vector2(46, 24), Vector2(46, 38), Vector2(12, 28)]

var nave: Nave = null
var _firma: String = ""
var _tiempo: float = 0.0
var _lectura: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		set_process(false)


## Rectángulo del widget: encima del panel de vitales (DisposicionHud), sin pisar el radar ni las armas.
static func rect_hud(tam: Vector2) -> Rect2:
	var e: float = DisposicionHud.escala(tam)
	var vitales: Rect2 = (DisposicionHud.calcular(tam)["vitales"]) as Rect2
	var r: Vector2 = Vector2(ANCHO, ALTO) * e
	return Rect2(Vector2(vitales.position.x, vitales.position.y - 10.0 * e - r.y), r)


## Lectura del estado de la nave para dibujar y para probar: {zona: {"estado": 0..3, "color": Color}, "escudo": 0..1,
## "dano": bool}. Sin nave devuelve todo intacto.
static func leer(n: Nave) -> Dictionary:
	var salida: Dictionary = {"escudo": 1.0, "dano": false}
	for zona: StringName in DatosDanoZonas.ZONAS:
		var e: int = 0
		if n != null and n.danos != null:
			e = n.danos.estado(zona)
		salida[zona] = {"estado": e, "color": DatosDanoZonas.color_estado(e)}
		if e > 0:
			salida["dano"] = true
	if n != null and n.salud != null and n.salud.escudo_max > 0.0:
		salida["escudo"] = clampf(n.salud.escudo / n.salud.escudo_max, 0.0, 1.0)
	elif n != null:
		salida["escudo"] = 0.0
	return salida


func _process(delta: float) -> void:
	_tiempo += delta
	_lectura = leer(nave if is_instance_valid(nave) and nave.activa else null)
	var firma: String = ""
	for zona: StringName in DatosDanoZonas.ZONAS:
		firma += str(int((_lectura[zona] as Dictionary)["estado"]))
	var parpadea: bool = "2" in firma or "3" in firma
	firma += "_%d" % roundi(float(_lectura["escudo"]) * 24.0)
	visible = is_instance_valid(nave) and nave.activa
	if firma != _firma or parpadea:
		_firma = firma
		queue_redraw()


func _draw() -> void:
	if _lectura.is_empty() or size.x <= 1.0:
		return
	var esc: float = DisposicionHud.escala(size)
	var r: Rect2 = rect_hud(size)
	var dano: bool = bool(_lectura["dano"])
	var tenue: float = 1.0 if dano else 0.55
	EstiloHud.panel(self, r, Paleta.CIAN_PULSO, esc, EstiloHud.SI | EstiloHud.ID, tenue)
	var centro: Vector2 = r.position + Vector2(r.size.x * 0.5, r.size.y * 0.47)
	var k: float = minf(r.size.x / 118.0, r.size.y / 150.0)
	# Anillo del escudo: arco que se vacía con el escudo.
	var escudo: float = float(_lectura["escudo"])
	if escudo > 0.0:
		draw_arc(centro, 62.0 * k, -PI * 0.5, -PI * 0.5 + TAU * escudo, 40, EstiloHud.alfa(Paleta.AZUL_ESCUDO, 0.8 * tenue), maxf(2.0, 2.4 * k))
	else:
		draw_arc(centro, 62.0 * k, 0.0, TAU, 32, EstiloHud.alfa(Paleta.ROJO_AMENAZA, 0.18), maxf(1.0, 1.4 * k))
	var parpadeo: float = 0.55 + 0.45 * absf(sin(_tiempo * 6.0))
	var formas: Dictionary = {DatosDanoZonas.CABINA: CABINA, DatosDanoZonas.MOTOR: MOTOR, DatosDanoZonas.ALA_IZQ: ALA_IZQ,
		DatosDanoZonas.ALA_DER: ALA_DER, DatosDanoZonas.ARMAS: ARMAS}
	for zona: StringName in formas:
		var ficha: Dictionary = _lectura[zona] as Dictionary
		var estado: int = int(ficha["estado"])
		var col: Color = ficha["color"] as Color
		var pts: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in (formas[zona] as PackedVector2Array):
			pts.append(centro + p * k)
		var relleno: Color = EstiloHud.alfa(col, (0.30 if estado == 0 else 0.6) * tenue)
		if estado >= 2:
			relleno.a *= parpadeo
		draw_colored_polygon(pts, relleno)
		var cerrado: PackedVector2Array = pts.duplicate()
		cerrado.append(pts[0])
		draw_polyline(cerrado, EstiloHud.alfa(col, 0.95 * tenue), maxf(1.2, 1.6 * k))
		if estado >= 3:
			var c: Vector2 = Vector2.ZERO
			for p: Vector2 in pts:
				c += p
			c /= float(pts.size())
			var b: float = 7.0 * k
			draw_line(c + Vector2(-b, -b), c + Vector2(b, b), Paleta.TITANIO, maxf(1.6, 2.0 * k))
			draw_line(c + Vector2(-b, b), c + Vector2(b, -b), Paleta.TITANIO, maxf(1.6, 2.0 * k))
	# Línea inferior: la zona en peor estado, o "intacta".
	var fuente: Font = ThemeDB.fallback_font
	var peor: StringName = &""
	var peor_estado: int = 0
	for zona: StringName in DatosDanoZonas.ZONAS:
		var e: int = int((_lectura[zona] as Dictionary)["estado"])
		if e > peor_estado:
			peor_estado = e
			peor = zona
	var texto: String = tr("HUD_ZONAS_OK") if peor == &"" else tr(String(DatosDanoZonas.NOMBRES[peor]))
	var col_texto: Color = DatosDanoZonas.color_estado(peor_estado) if peor != &"" else EstiloHud.TEXTO_TENUE
	EstiloHud.texto(self, fuente, texto, Vector2(r.position.x + r.size.x * 0.5, r.end.y - 6.0 * esc), maxi(9, roundi(11.0 * esc)), col_texto, 1)
