class_name DiarioMision
extends Control
## v1.3 · Diario de misión: la historia hasta ahora, en resúmenes claros que se llenan al avanzar (DatosDiario). Se abre
## desde la pausa (capa sobre la partida) y desde el menú principal. Navegable con mando: arriba/abajo recorre las entradas
## (el texto cambia al mover el foco, sin confirmar) y Círculo/B vuelve.

signal volver

## Con fondo opaco propio (menú) o velo translúcido (pausa).
var en_pausa: bool = false

var _botones: Array[Control] = []
var _boton_por_id: Dictionary = {}
var _titulo_lbl: Label = null
var _estado_lbl: Label = null
var _texto_lbl: Label = null
var _progreso_lbl: Label = null
var _btn_volver: Button = null
var _actual: StringName = &""


func _ready() -> void:
	RepetidorStick.instalar()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()
	var inicial: StringName = DatosDiario.entrada_inicial(_progreso())
	_mostrar(inicial)
	var boton: Button = _boton_por_id.get(inicial) as Button
	if boton != null:
		boton.grab_focus()
	elif not _botones.is_empty():
		_botones[0].grab_focus()


func _progreso() -> Dictionary:
	var p: Variant = Guardado.datos.get("progreso")
	return p as Dictionary if p is Dictionary else Progreso.nuevo()


func _construir() -> void:
	if en_pausa:
		var velo: ColorRect = ColorRect.new()
		velo.set_anchors_preset(Control.PRESET_FULL_RECT)
		velo.color = Color(0.01, 0.02, 0.05, 0.9)
		add_child(velo)
	else:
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
	raiz.add_theme_constant_override("separation", 14)
	margen.add_child(raiz)

	var cab: HBoxContainer = HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	raiz.add_child(cab)
	var tit: Label = TemaUI.titulo(Label.new(), 32, TemaUI.CIAN)
	tit.text = tr("DIARIO_TIT")
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	_progreso_lbl = TemaUI.seccion(Label.new(), 16, TemaUI.TEXTO_TENUE)
	cab.add_child(_progreso_lbl)

	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 24)
	raiz.add_child(cuerpo)

	var lista_panel: PanelContainer = PanelContainer.new()
	lista_panel.custom_minimum_size = Vector2(400.0, 0.0)
	lista_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(lista_panel)
	var desliz: ScrollContainer = ScrollContainer.new()
	desliz.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desliz.follow_focus = true
	lista_panel.add_child(desliz)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	desliz.add_child(lista)

	var p: Dictionary = _progreso()
	_botones.clear()
	_boton_por_id.clear()
	for id: StringName in DatosDiario.ORDEN:
		var estado: StringName = DatosDiario.estado(p, id)
		if estado == DatosDiario.BLOQUEADA:
			var bloq: Label = Label.new()
			if DatosDiario.es_mision(id):
				bloq.text = "  %s · ???" % tr(DatosDiario.clave_titulo(id)).get_slice(" · ", 0)
			else:
				bloq.text = "  " + tr("DIARIO_BLOQUEADA")
			# v1.3 M: antes 15 px en el gris de deshabilitado: casi no se leía (ahora tenue pero legible).
			bloq.add_theme_font_size_override("font_size", 16)
			bloq.add_theme_color_override("font_color", Color(TemaUI.TEXTO_TENUE, 0.7))
			lista.add_child(bloq)
			continue
		var b: Button = Button.new()
		b.text = _texto_boton(id, estado)
		b.custom_minimum_size = Vector2(0.0, 42.0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		TemaUI.conectar_sonido_boton(b)
		b.focus_entered.connect(_mostrar.bind(id))
		b.pressed.connect(_mostrar.bind(id))
		lista.add_child(b)
		_botones.append(b)
		_boton_por_id[id] = b

	var det_panel: PanelContainer = PanelContainer.new()
	det_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	det_panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.BORDE, 1, 8, 22, 16))
	cuerpo.add_child(det_panel)
	var det: VBoxContainer = VBoxContainer.new()
	det.add_theme_constant_override("separation", 10)
	det_panel.add_child(det)
	_titulo_lbl = TemaUI.titulo(Label.new(), 28, TemaUI.CIAN)
	_titulo_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	det.add_child(_titulo_lbl)
	_estado_lbl = TemaUI.seccion(Label.new(), 14, TemaUI.AMARILLO)
	det.add_child(_estado_lbl)
	var desliz_txt: ScrollContainer = ScrollContainer.new()
	desliz_txt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desliz_txt.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	det.add_child(desliz_txt)
	_texto_lbl = Label.new()
	_texto_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# v1.3 M: 18 px se quedaba pequeño para una pantalla de lectura (y el panel, casi vacío).
	_texto_lbl.add_theme_font_size_override("font_size", 22)
	_texto_lbl.add_theme_constant_override("line_spacing", 6)
	_texto_lbl.add_theme_color_override("font_color", TemaUI.TITANIO)
	desliz_txt.add_child(_texto_lbl)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	pie.add_theme_constant_override("separation", 18)
	raiz.add_child(pie)
	pie.add_child(IconosEntrada.aviso(&"ui_cancel", "UI_VOLVER"))
	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(180.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)
	_botones.append(_btn_volver)
	TemaUI.encadenar_foco_vertical(_botones)
	_progreso_lbl.text = "%d / %d" % [DatosDiario.disponibles(p), DatosDiario.ORDEN.size()]


func _texto_boton(id: StringName, estado: StringName) -> String:
	var titulo: String = tr(DatosDiario.clave_titulo(id))
	if DatosDiario.es_mision(id):
		return "%s  ·  %s" % [titulo, tr("DIARIO_EN_CURSO" if estado == DatosDiario.EN_CURSO else "DIARIO_COMPLETADA")]
	return titulo


## Muestra una entrada (texto según el progreso; nunca una bloqueada).
func _mostrar(id: StringName) -> void:
	var p: Dictionary = _progreso()
	var estado: StringName = DatosDiario.estado(p, id)
	if estado == DatosDiario.BLOQUEADA:
		return
	_actual = id
	_titulo_lbl.text = tr(DatosDiario.clave_titulo(id))
	_estado_lbl.visible = DatosDiario.es_mision(id)
	_estado_lbl.text = tr("DIARIO_EN_CURSO" if estado == DatosDiario.EN_CURSO else "DIARIO_COMPLETADA")
	_estado_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO if estado == DatosDiario.EN_CURSO else TemaUI.VERDE)
	_texto_lbl.text = texto_entrada(p, id)


## Texto completo de una entrada (párrafos separados por una línea en blanco).
static func texto_entrada(p: Dictionary, id: StringName) -> String:
	var partes: PackedStringArray = PackedStringArray()
	for clave: String in DatosDiario.claves_texto(p, id):
		partes.append(String(TranslationServer.translate(clave)))
	return "\n\n".join(partes)


func entrada_actual() -> StringName:
	return _actual


func _unhandled_input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if evento.is_action_pressed(&"ui_cancel") or (en_pausa and evento.is_action_pressed(&"pausa")):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
