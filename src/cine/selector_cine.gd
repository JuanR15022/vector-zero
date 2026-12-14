class_name SelectorCinematicas
extends Control
## Selector de Extras / Cinemáticas: permite volver a ver las cinemáticas de historia e informes de misión ya vistos.

signal reproducir(id: StringName)
signal volver

var _btns: Array[Control] = []
var _botones_por_id: Dictionary = {}
var _titulo_lbl: Label = null
var _estado_lbl: Label = null
var _req_lbl: Label = null
var _extra_lbl: Label = null
var _btn_volver: Button = null


func _ready() -> void:
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_construir()
	_refrescar()
	if not _btns.is_empty():
		_btns[0].grab_focus()


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 48)
	margen.add_theme_constant_override("margin_right", 48)
	margen.add_theme_constant_override("margin_top", 28)
	margen.add_theme_constant_override("margin_bottom", 28)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 16)
	margen.add_child(raiz)

	var cab: HBoxContainer = HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	raiz.add_child(cab)

	var tit: Label = Label.new()
	tit.text = tr("CINE_EXTRAS_TIT")
	TemaUI.titulo(tit, 32)
	tit.add_theme_color_override("font_color", TemaUI.CIAN)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)

	var sub: Label = Label.new()
	sub.text = tr("CINE_EXTRAS_SUB")
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	cab.add_child(sub)

	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 24)
	raiz.add_child(cuerpo)

	_btns.clear()
	_botones_por_id.clear()

	_crear_columna(cuerpo, tr("CINE_CAT_HISTORIA"), DatosCinematicas.ORDEN_HISTORIA)
	_crear_columna(cuerpo, tr("CINE_CAT_BRIEFINGS"), DatosCinematicas.ORDEN_BRIEFINGS)
	# v1.3: cierres de misión y escenas de hangar (10 entradas: la columna se desplaza siguiendo el foco).
	_crear_columna(cuerpo, tr("CINE_CAT_ESCENAS"), DatosCinematicas.ORDEN_ESCENAS, true)

	var detalle: PanelContainer = PanelContainer.new()
	detalle.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.BORDE, 1, 8, 18, 12))
	raiz.add_child(detalle)

	var caja_det: HBoxContainer = HBoxContainer.new()
	caja_det.add_theme_constant_override("separation", 20)
	detalle.add_child(caja_det)

	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.add_theme_constant_override("separation", 4)
	caja_det.add_child(info_box)

	_titulo_lbl = Label.new()
	_titulo_lbl.add_theme_font_size_override("font_size", 20)
	_titulo_lbl.add_theme_color_override("font_color", TemaUI.CIAN)
	info_box.add_child(_titulo_lbl)

	_req_lbl = Label.new()
	_req_lbl.add_theme_font_size_override("font_size", 15)
	_req_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	info_box.add_child(_req_lbl)

	# Pista de la versión ampliada de la escena poscréditos (solo se enseña con esa entrada enfocada).
	_extra_lbl = Label.new()
	_extra_lbl.add_theme_font_size_override("font_size", 15)
	_extra_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO)
	_extra_lbl.visible = false
	info_box.add_child(_extra_lbl)

	_estado_lbl = Label.new()
	_estado_lbl.add_theme_font_size_override("font_size", 16)
	caja_det.add_child(_estado_lbl)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(180.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)
	_btns.append(_btn_volver)

	TemaUI.encadenar_foco_vertical(_btns)


func _crear_columna(padre: HBoxContainer, encabezado: String, lista: Array[StringName], desplazable: bool = false) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	padre.add_child(panel)

	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	if desplazable:
		var desliz: ScrollContainer = ScrollContainer.new()
		desliz.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		desliz.follow_focus = true
		panel.add_child(desliz)
		caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desliz.add_child(caja)
	else:
		panel.add_child(caja)

	var cab: Label = Label.new()
	cab.text = encabezado
	cab.add_theme_font_size_override("font_size", 20)
	cab.add_theme_color_override("font_color", TemaUI.AMARILLO)
	caja.add_child(cab)

	for id: StringName in lista:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0.0, 44.0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		TemaUI.conectar_sonido_boton(b)
		b.pressed.connect(_al_pulsar.bind(id))
		b.focus_entered.connect(_mostrar_info.bind(id))
		caja.add_child(b)
		_botones_por_id[id] = b
		_btns.append(b)


func _al_pulsar(id: StringName) -> void:
	reproducir.emit(id)


func _refrescar() -> void:
	var p: Dictionary = Guardado.datos["progreso"] as Dictionary
	for id: StringName in DatosCinematicas.ORDEN_TODAS:
		if not _botones_por_id.has(id):
			continue
		var b: Button = _botones_por_id[id] as Button
		var f: Dictionary = DatosCinematicas.ficha(id)
		var dur: int = roundi(DatosCinematicas.duracion_total(id))
		var vista: bool = Progreso.cinematica_vista(p, id)
		var estado_txt: String = tr("CINE_VISTA" if vista else "CINE_BLOQUEADA")
		b.text = "%s  (%d s) — %s" % [tr(String(f.get("titulo", ""))), dur, estado_txt]
		b.disabled = not vista
	_mostrar_info(&"intro")


func _mostrar_info(id: StringName) -> void:
	var f: Dictionary = DatosCinematicas.ficha(id)
	var p: Dictionary = Guardado.datos["progreso"] as Dictionary
	var vista: bool = Progreso.cinematica_vista(p, id)
	_titulo_lbl.text = "%s · %s" % [tr(String(f.get("subtitulo", ""))), tr(String(f.get("titulo", "")))]
	_req_lbl.text = tr(String(f.get("requisito", "")))
	_estado_lbl.text = tr("CINE_REPRODUCIR" if vista else "CINE_BLOQUEADA")
	_estado_lbl.add_theme_color_override("font_color", TemaUI.VERDE if vista else TemaUI.NARANJA)
	_extra_lbl.visible = id == &"poscreditos"
	if _extra_lbl.visible:
		if Progreso.final_verdadero_disponible(p):
			_extra_lbl.text = tr("CINE_POS_AMPLIADA_OK")
		else:
			_extra_lbl.text = tr("CINE_POS_AMPLIADA_BLOQ") % [Progreso.nucleos_campana(p), DatosArchivo.TOTAL]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
