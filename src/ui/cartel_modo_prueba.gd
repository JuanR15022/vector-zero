class_name CartelModoPrueba
extends CanvasLayer
## Cartel "MODO PRUEBA" (código de la pausa): una etiqueta de cabina, abajo y al centro, que late despacio y se ve encima de
## la pausa, los resultados, el hangar y el menú mientras el modo esté activo. No recibe ratón ni foco.

var _panel: PanelContainer
var _tween: Tween = null


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var raiz: Control = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = TemaUI.obtener()
	add_child(raiz)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_top = -62.0
	_panel.offset_bottom = -14.0
	var estilo: CajaHolo = TemaUI.caja(Color(0.07, 0.04, 0.01, 0.82), DatosCodigoPrueba.COLOR_REVERSA, 2, 10, 18, 5)
	estilo.esquinas = CajaHolo.ID
	_panel.add_theme_stylebox_override("panel", estilo)
	raiz.add_child(_panel)

	var fila: HBoxContainer = HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 14)
	_panel.add_child(fila)
	var titulo: Label = TemaUI.titulo(Label.new(), 20, DatosCodigoPrueba.COLOR_REVERSA)
	titulo.text = tr("PRUEBA_CARTEL")
	titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(titulo)
	var sub: Label = TemaUI.seccion(Label.new(), 12, TemaUI.TEXTO_TENUE)
	sub.text = tr("PRUEBA_CARTEL_SUB")
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(sub)

	if DisplayServer.get_name() != "headless":
		_tween = create_tween().set_loops()
		_tween.tween_property(_panel, "modulate:a", 0.62, 1.1).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(_panel, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)


func texto_titulo() -> String:
	return tr("PRUEBA_CARTEL")
