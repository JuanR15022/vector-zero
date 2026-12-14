class_name PantallaLogros
extends Control
## Pantalla de Logros (v1.2): lista de DatosLogros con progreso (12/30), filtro por categoría (pestañas con L1/R1 o Q/E,
## como Récords) y los ocultos como "???" hasta conseguirlos. Cada fila recibe el foco, así el mando recorre la lista y
## el desplazamiento la sigue. "Atrás" (Esc / Círculo / B) emite `volver`. El rombo y la tarjeta del aviso (toast) están en
## AvisoLogro, aparte, para que el autoload Logros no dependa de esta pantalla (dos scripts que se citan entre sí no se liberan).

signal volver

## Categoría mostrada: &"todos" o una de DatosLogros.CATEGORIAS.
var _categoria: StringName = &"todos"
var _tab_btns: Dictionary = {}
var _filas: VBoxContainer = null
var _desplazamiento: ScrollContainer = null
var _progreso_lbl: Label = null
var _btn_volver: Button = null
var _raiz: Dictionary = {}


func _ready() -> void:
	# Ya está en el árbol: anclas Y márgenes a pantalla completa.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	if _raiz.is_empty():
		_raiz = Guardado.datos
	_construir()
	elegir_categoria(&"todos")
	(_tab_btns[&"todos"] as Button).grab_focus()


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 60)
	margen.add_theme_constant_override("margin_right", 60)
	margen.add_theme_constant_override("margin_top", 32)
	margen.add_theme_constant_override("margin_bottom", 32)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 14)
	margen.add_child(raiz)

	var cab: HBoxContainer = HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	raiz.add_child(cab)
	var tit: Label = TemaUI.titulo(Label.new(), 32, TemaUI.CIAN)
	tit.text = tr("LOGROS_TITULO")
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	_progreso_lbl = TemaUI.cifra(Label.new(), 20, TemaUI.AMARILLO)
	cab.add_child(_progreso_lbl)

	var fila_tabs: HBoxContainer = HBoxContainer.new()
	fila_tabs.add_theme_constant_override("separation", 8)
	raiz.add_child(fila_tabs)
	var ctrls: Array[Control] = []
	var categorias: Array[StringName] = [&"todos"]
	categorias.append_array(DatosLogros.CATEGORIAS)
	for cat: StringName in categorias:
		var tb: Button = Button.new()
		tb.text = tr("LOGROS_CAT_" + String(cat).to_upper())
		tb.custom_minimum_size = Vector2(110.0, 36.0)
		tb.add_theme_font_size_override("font_size", 15)
		TemaUI.conectar_sonido_boton(tb)
		tb.pressed.connect(elegir_categoria.bind(cat))
		NavMenu.al_enfocar(tb, elegir_categoria.bind(cat))
		fila_tabs.add_child(tb)
		_tab_btns[cat] = tb
		ctrls.append(tb)
	TemaUI.encadenar_foco_horizontal(ctrls)
	var hueco: Control = Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_tabs.add_child(hueco)
	fila_tabs.add_child(NavMenu.ayuda_pestanas("UI_CAMBIAR_CATEGORIA"))

	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(panel)
	_desplazamiento = ScrollContainer.new()
	_desplazamiento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_desplazamiento)
	_filas = VBoxContainer.new()
	_filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filas.add_theme_constant_override("separation", 6)
	_desplazamiento.add_child(_filas)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	pie.add_theme_constant_override("separation", 18)
	raiz.add_child(pie)
	pie.add_child(IconosEntrada.aviso(&"ui_cancel", "UI_VOLVER"))
	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(160.0, 40.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)


## Ids del catálogo que entran en la categoría elegida, en el orden del catálogo.
func ids_visibles() -> Array[StringName]:
	var lista: Array[StringName] = []
	for l: Dictionary in DatosLogros.LOGROS:
		if _categoria == &"todos" or l["cat"] == _categoria:
			lista.append(l["id"] as StringName)
	return lista


func elegir_categoria(cat: StringName) -> void:
	if _filas == null:
		return
	_categoria = cat
	for c: Variant in _tab_btns:
		var b: Button = _tab_btns[c] as Button
		if c == cat:
			TemaUI.boton_acento(b, TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(b)
	_progreso_lbl.text = tr("LOGROS_PROGRESO") % [Logros.total_conseguidos(_raiz), DatosLogros.LOGROS.size()]
	for h: Node in _filas.get_children():
		_filas.remove_child(h)
		h.queue_free()
	var botones: Array[Control] = []
	for id: StringName in ids_visibles():
		var fila: Button = _crear_fila(id)
		_filas.add_child(fila)
		botones.append(fila)
	botones.append(_btn_volver)
	TemaUI.encadenar_foco_vertical(botones, false)
	if not botones.is_empty():
		# Desde las pestañas se baja a la primera fila; desde la primera se sube a la pestaña activa.
		botones[0].focus_neighbor_top = botones[0].get_path_to(_tab_btns[cat] as Control)
		for c: Variant in _tab_btns:
			(_tab_btns[c] as Control).focus_neighbor_bottom = (_tab_btns[c] as Control).get_path_to(botones[0])
	_desplazamiento.scroll_vertical = 0


func _crear_fila(id: StringName) -> Button:
	var ficha: Dictionary = DatosLogros.ficha(id)
	var conseguido: bool = Logros.conseguido_en(_raiz, id)
	var oculto: bool = bool(ficha["oculto"]) and not conseguido
	var acento: Color = DatosLogros.color(id)
	var fila: Button = Button.new()
	fila.custom_minimum_size = Vector2(0.0, 76.0)
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.focus_mode = Control.FOCUS_ALL
	fila.name = "Logro_" + String(id)
	TemaUI.conectar_sonido_boton(fila, &"ui_mover")
	var contenido: HBoxContainer = HBoxContainer.new()
	contenido.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenido.offset_left = 16.0
	contenido.offset_right = -16.0
	contenido.add_theme_constant_override("separation", 16)
	contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(contenido)
	contenido.add_child(AvisoLogro.insignia(acento, conseguido, oculto, 52.0))

	var textos: VBoxContainer = VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", 2)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido.add_child(textos)
	var nombre: Label = Label.new()
	nombre.text = tr("LOGROS_OCULTO_N") if oculto else tr(DatosLogros.clave_nombre(id))
	nombre.add_theme_font_size_override("font_size", 20)
	nombre.add_theme_color_override("font_color", TemaUI.TITANIO if conseguido else (TemaUI.TEXTO_TENUE if not oculto else TemaUI.DESHABILITADO))
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.add_child(nombre)
	var desc: Label = Label.new()
	desc.text = tr("LOGROS_OCULTO_D") if oculto else tr(DatosLogros.clave_desc(id))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE if not oculto else TemaUI.DESHABILITADO)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.add_child(desc)

	var derecha: Label = TemaUI.cifra(Label.new(), 18, acento if conseguido else TemaUI.TEXTO_TENUE)
	derecha.custom_minimum_size = Vector2(150.0, 0.0)
	derecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	derecha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pr: Vector2i = Logros.progreso_id(_raiz, id)
	if conseguido:
		derecha.text = tr("LOGROS_CONSEGUIDO")
	elif not oculto and pr.y > 1:
		derecha.text = tr("LOGROS_PROG_FILA") % [mini(pr.x, pr.y), pr.y]
	contenido.add_child(derecha)
	if not conseguido:
		contenido.modulate = Color(1.0, 1.0, 1.0, 0.8)
	return fila


func _unhandled_input(evento: InputEvent) -> void:
	var paso: int = NavMenu.paso_pestana(evento)
	if paso != 0:
		var cats: Array[StringName] = [&"todos"]
		cats.append_array(DatosLogros.CATEGORIAS)
		Sonido.efecto(&"ui_mover")
		var nueva: StringName = NavMenu.ciclar(cats, _categoria, paso)
		elegir_categoria(nueva)
		# Con la fila enfocada el cambio de pestaña sigue ahí; si el foco estaba en una pestaña, la acompaña.
		if _tab_btns.has(nueva) and get_viewport().gui_get_focus_owner() in _tab_btns.values():
			(_tab_btns[nueva] as Button).grab_focus()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
