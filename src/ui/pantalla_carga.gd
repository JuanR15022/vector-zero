class_name PantallaCarga
extends CanvasLayer
## Pantalla de carga "Preparando el vuelo…" (fase 13). La muestra Precalentado mientras precalienta la misión: fondo
## holográfico animado, misión en curso (operación + nombre), indicador giratorio de anillos con barrido, barra de
## progreso indeterminada y un consejo de vuelo en un panel de cabina. Elige el consejo sin tocar Juego.rng.
## Sin pantalla solo crea los nodos (no se ve ni anima).

const CONSEJOS: int = 6
const FUNDIDO: float = 0.22

## v1.5: misión cuyo nombre se muestra (&"" = la que tenga Efectos) y capa (Flujo la pone bajo la transición).
var id_mision: StringName = &""
var preparando_graficos: bool = false
var capa: int = 120
var _t: float = 0.0
var _giro: Control = null
var _raiz: Control = null
var _cerrando: float = -1.0
var _reloj_us: int = 0


func _ready() -> void:
	layer = capa
	process_mode = Node.PROCESS_MODE_ALWAYS
	_reloj_us = Time.get_ticks_usec()
	var raiz: Control = Control.new()
	_raiz = raiz
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = TemaUI.obtener()
	add_child(raiz)
	raiz.add_child(TemaUI.fondo_pantalla())

	var centro: VBoxContainer = VBoxContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	centro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	centro.grow_vertical = Control.GROW_DIRECTION_BOTH
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_theme_constant_override("separation", 10)
	raiz.add_child(centro)

	var m: Mision = Efectos.mision_actual if is_instance_valid(Efectos.mision_actual) else null
	var id_nombre: StringName = id_mision if id_mision != &"" else (m.id_mision if m != null else &"")
	var nombre: String = tr(String(DatosCampana.ficha(id_nombre)["nombre"])) if id_nombre != &"" else ""
	var partes: PackedStringArray = nombre.split(" · ")
	var ante: Label = TemaUI.seccion(Label.new(), 16, TemaUI.CIAN)
	ante.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ante.text = tr("CARTEL_OPERACION") % partes[0] if partes.size() >= 2 else ""
	centro.add_child(ante)
	var titulo: Label = TemaUI.titulo(Label.new(), 52, TemaUI.TITANIO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.text = partes[partes.size() - 1] if not nombre.is_empty() else "VECTOR ZERO"
	centro.add_child(titulo)
	var linea: Control = TemaUI.subrayado(TemaUI.CIAN, 420.0)
	linea.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	centro.add_child(linea)

	_giro = Control.new()
	_giro.custom_minimum_size = Vector2(0.0, 150.0)
	_giro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_giro.draw.connect(_dibujar_giro)
	centro.add_child(_giro)

	var texto: Label = TemaUI.seccion(Label.new(), 18, TemaUI.TITANIO)
	texto.text = tr("CARGA_GRAFICOS") if preparando_graficos else tr("CARGA_PREPARANDO")
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centro.add_child(texto)
	if preparando_graficos:
		return

	# Consejo abajo, en un panel de cabina.
	var consejo: PanelContainer = PanelContainer.new()
	consejo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	consejo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	consejo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	consejo.offset_bottom = -64.0
	consejo.custom_minimum_size = Vector2(860.0, 0.0)
	consejo.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.02, 0.05, 0.09, 0.85), TemaUI.BORDE, 1, 10, 24, 14))
	raiz.add_child(consejo)
	var fila: VBoxContainer = VBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	consejo.add_child(fila)
	var c_tit: Label = TemaUI.seccion(Label.new(), 13, TemaUI.AMARILLO)
	c_tit.text = tr("CARGA_CONSEJO_TIT")
	fila.add_child(c_tit)
	var c_txt: Label = Label.new()
	c_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_txt.add_theme_font_size_override("font_size", 18)
	c_txt.add_theme_color_override("font_color", TemaUI.TITANIO)
	c_txt.text = tr("CARGA_CONSEJO_%d" % (1 + int(Time.get_ticks_msec() / 997) % CONSEJOS))
	fila.add_child(c_txt)


func _process(_delta: float) -> void:
	# Tiempo real (el árbol puede estar en pausa y los frames de carga son irregulares): el giro no pega saltos.
	var ahora: int = Time.get_ticks_usec()
	var dt: float = minf(float(ahora - _reloj_us) / 1000000.0, 0.1)
	_reloj_us = ahora
	_t += dt
	if _giro != null:
		_giro.queue_redraw()
	if _cerrando >= 0.0:
		_cerrando += dt
		_raiz.modulate.a = clampf(1.0 - _cerrando / FUNDIDO, 0.0, 1.0)
		if _cerrando >= FUNDIDO:
			queue_free()


## Se va con un fundido corto y se libera sola.
func cerrar() -> void:
	if _cerrando < 0.0:
		_cerrando = 0.0


## Indicador: tres anillos que giran a distinto ritmo, rombo central que late y barra indeterminada debajo.
func _dibujar_giro() -> void:
	var c: Vector2 = Vector2(_giro.size.x * 0.5, 62.0)
	var cian: Color = TemaUI.CIAN
	_giro.draw_circle(c, 54.0, Color(cian, 0.05))
	_giro.draw_arc(c, 50.0, _t * 2.4, _t * 2.4 + 2.2, 32, cian, 3.0, true)
	_giro.draw_arc(c, 50.0, _t * 2.4 + PI, _t * 2.4 + PI + 1.1, 24, Color(cian, 0.5), 3.0, true)
	_giro.draw_arc(c, 40.0, -_t * 3.4, -_t * 3.4 + 1.6, 24, Color(TemaUI.AZUL, 0.9), 2.0, true)
	_giro.draw_arc(c, 31.0, _t * 1.3, _t * 1.3 + TAU * 0.7, 32, Color(cian, 0.25), 1.5, true)
	var latido: float = 0.75 + 0.25 * sin(_t * 6.0)
	var s: float = 10.0 * latido
	_giro.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -s), c + Vector2(s, 0.0), c + Vector2(0.0, s), c + Vector2(-s, 0.0)]),
		Color(TemaUI.TITANIO, 0.9))
	var w: float = 320.0
	var r: Rect2 = Rect2(Vector2(c.x - w * 0.5, 132.0), Vector2(w, 3.0))
	_giro.draw_rect(r, Color(cian, 0.15))
	var pos: float = fposmod(_t * 0.9, 1.4) - 0.2
	var x0: float = r.position.x + clampf(pos, 0.0, 1.0) * w
	var x1: float = r.position.x + clampf(pos + 0.22, 0.0, 1.0) * w
	if x1 > x0:
		_giro.draw_rect(Rect2(x0, r.position.y - 1.0, x1 - x0, 5.0), cian)
