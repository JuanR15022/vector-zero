class_name ResultadosRelevo
extends CanvasLayer
## Pantalla final del modo Relevo: anuncia el ganador (o empate), compara puntos,
## misiones superadas, mejor racha y derribos de ambos jugadores, y ofrece revancha en 1 botón.

signal revancha
signal configurar
signal ir_menu

var _raiz: Control
var _titulo_lbl: Label
var _sub_lbl: Label
var _tarjetas: Array[PanelContainer] = []
var _filas_lbl: Array[Label] = []
var _pie_info: Label
var _btn_revancha: Button
var _btn_config: Button
var _btn_menu: Button


func _ready() -> void:
	RepetidorStick.instalar()
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()


func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = TemaUI.obtener()
	add_child(_raiz)

	_raiz.add_child(TemaUI.fondo_pantalla(0.96))

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["margin_left", "margin_right"]:
		margen.add_theme_constant_override(lado, 72)
	for lado: String in ["margin_top", "margin_bottom"]:
		margen.add_theme_constant_override(lado, 36)
	_raiz.add_child(margen)

	var raiz_v: VBoxContainer = VBoxContainer.new()
	raiz_v.add_theme_constant_override("separation", 18)
	margen.add_child(raiz_v)

	_titulo_lbl = TemaUI.titulo(Label.new(), 44, TemaUI.AMARILLO)
	_titulo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz_v.add_child(_titulo_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 18)
	_sub_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	raiz_v.add_child(_sub_lbl)
	raiz_v.add_child(TemaUI.subrayado(TemaUI.CIAN, 420.0))

	var fila_t: HBoxContainer = HBoxContainer.new()
	fila_t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila_t.add_theme_constant_override("separation", 28)
	raiz_v.add_child(fila_t)

	_tarjetas.clear()
	_filas_lbl.clear()
	for idx: int in range(2):
		var p: PanelContainer = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila_t.add_child(p)
		_tarjetas.append(p)
		var lbl: Label = Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 20)
		p.add_child(lbl)
		_filas_lbl.append(lbl)

	_pie_info = Label.new()
	_pie_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pie_info.add_theme_font_size_override("font_size", 16)
	_pie_info.add_theme_color_override("font_color", TemaUI.AMARILLO)
	raiz_v.add_child(_pie_info)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 16)
	raiz_v.add_child(pie)

	_btn_revancha = Button.new()
	_btn_revancha.text = tr("RELEVO_REVANCHA")
	_btn_revancha.custom_minimum_size = Vector2(240.0, 50.0)
	TemaUI.boton_principal(_btn_revancha, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_revancha)
	_btn_revancha.pressed.connect(func() -> void: revancha.emit())
	pie.add_child(_btn_revancha)

	_btn_config = Button.new()
	_btn_config.text = tr("RELEVO_CONFIGURAR")
	_btn_config.custom_minimum_size = Vector2(220.0, 50.0)
	TemaUI.conectar_sonido_boton(_btn_config)
	_btn_config.pressed.connect(func() -> void: configurar.emit())
	pie.add_child(_btn_config)

	_btn_menu = Button.new()
	_btn_menu.text = tr("RELEVO_MENU")
	_btn_menu.custom_minimum_size = Vector2(220.0, 50.0)
	TemaUI.conectar_sonido_boton(_btn_menu, &"ui_volver")
	_btn_menu.pressed.connect(func() -> void: ir_menu.emit())
	pie.add_child(_btn_menu)

	TemaUI.encadenar_foco_horizontal([_btn_revancha, _btn_config, _btn_menu], true)


func mostrar(partida: PartidaRelevo) -> void:
	var res_g: Dictionary = partida.ganador()
	var g_idx: int = int(res_g["indice"])
	if bool(res_g["empate"]):
		TemaUI.titulo(_titulo_lbl, 44, TemaUI.AMARILLO)
		_titulo_lbl.text = tr("RELEVO_EMPATE")
		_sub_lbl.text = tr("RELEVO_SUB_EMPATE") % partida.rondas_total
	else:
		var col_g: Color = DatosRelevo.COLORES_JUGADOR[g_idx]
		TemaUI.titulo(_titulo_lbl, 44, col_g)
		_titulo_lbl.text = tr("RELEVO_GANADOR") % partida.nombres[g_idx]
		_sub_lbl.text = tr("RELEVO_SUB_GANADOR") % partida.rondas_total
		Sonido.efecto(&"medalla_oro")

	for idx: int in range(2):
		var ficha: Dictionary = partida.jugadores[idx]
		var col: Color = DatosRelevo.COLORES_JUGADOR[idx]
		var es_g: bool = idx == g_idx
		var grosor: int = 3 if es_g else 1
		var borde: Color = col if es_g else Color(col, 0.55)
		_tarjetas[idx].add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, borde, grosor, 12, 24, 20))
		var corona: String = tr("RELEVO_CORONA") if es_g else ""
		var nombre_nave: String = tr(String((DatosNaves.FICHAS[partida.naves[idx]] as Dictionary)["nombre"]))
		_filas_lbl[idx].text = "%s%s\n%s\n\n%s: %s\n%s: %d\n%s: %d\n%s: %d" % [
			partida.nombres[idx],
			corona,
			nombre_nave,
			tr("HUD_PUNTAJE"), PanelesHud._miles(int(ficha["puntos"])),
			tr("RELEVO_SUPERADAS"), int(ficha["superadas"]),
			tr("RELEVO_MEJOR_RACHA"), int(ficha["mejor_racha"]),
			tr("RELEVO_DERRIBOS"), int(ficha["derribos"]),
		]
		_filas_lbl[idx].add_theme_color_override("font_color", col if es_g else TemaUI.TITANIO)

	_pie_info.text = tr("RELEVO_NIVEL_ALCANZADO") % partida.nivel_maximo
	_btn_revancha.grab_focus()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		if _btn_menu != null and not _btn_menu.has_focus():
			_btn_menu.grab_focus()
		else:
			ir_menu.emit()
		get_viewport().set_input_as_handled()
