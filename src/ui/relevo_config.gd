class_name ConfigRelevo
extends Control
## Pantalla de configuración del modo Relevo (2 jugadores por turnos):
## nombres editables, elección de nave por jugador, rondas configurables y modo de control
## (1 mando compartido, 2 mandos exclusivos o solo teclado).

signal empezar(config: Dictionary)
signal volver

var _nombres: Array[LineEdit] = []
var _naves_sel: Array[SelectorCiclo] = []
var _naves_desc: Array[Label] = []
var _sel_rondas: SelectorCiclo = null
var _sel_entrada: SelectorCiclo = null
var _mandos_lbl: Label = null
var _btn_volver: Button = null
var _btn_empezar: Button = null
var _inicial: Dictionary = {}


func configurar(previa: Dictionary) -> void:
	_inicial = previa.duplicate(true)


func _ready() -> void:
	RepetidorStick.instalar()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_construir()
	_enlazar_foco()
	_refrescar_mandos()
	if not Input.joy_connection_changed.is_connected(_al_cambiar_mando):
		Input.joy_connection_changed.connect(_al_cambiar_mando)
	if _btn_empezar != null:
		_btn_empezar.grab_focus()


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_al_cambiar_mando):
		Input.joy_connection_changed.disconnect(_al_cambiar_mando)


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["margin_left", "margin_right"]:
		margen.add_theme_constant_override(lado, 64)
	for lado: String in ["margin_top", "margin_bottom"]:
		margen.add_theme_constant_override(lado, 32)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 18)
	margen.add_child(raiz)

	var titulo: Label = TemaUI.titulo(Label.new(), 36, TemaUI.CIAN)
	titulo.text = tr("RELEVO_TITULO")
	raiz.add_child(titulo)

	var sub: Label = Label.new()
	sub.text = tr("RELEVO_SUB")
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	raiz.add_child(sub)
	raiz.add_child(TemaUI.subrayado(TemaUI.CIAN, 360.0))

	var fila_jugadores: HBoxContainer = HBoxContainer.new()
	fila_jugadores.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila_jugadores.add_theme_constant_override("separation", 28)
	raiz.add_child(fila_jugadores)

	_nombres.clear()
	_naves_sel.clear()
	_naves_desc.clear()
	var nombres_ini: Array = _inicial.get("nombres", []) as Array
	var naves_ini: Array = _inicial.get("naves", []) as Array
	for idx: int in range(2):
		var col: Color = DatosRelevo.COLORES_JUGADOR[idx]
		var def_nombre: String = tr("RELEVO_J1_DEFECTO") if idx == 0 else tr("RELEVO_J2_DEFECTO")
		var nom_val: String = String(nombres_ini[idx]) if idx < nombres_ini.size() else def_nombre
		var nave_val: StringName = StringName(String(naves_ini[idx])) if idx < naves_ini.size() else &"vector"
		var tarjeta: PanelContainer = _crear_tarjeta_jugador(idx, col, nom_val, nave_val)
		fila_jugadores.add_child(tarjeta)
		TemaUI.aparecer(tarjeta, 0.05 * float(idx), Vector2(0.0, 20.0))

	var panel_opc: PanelContainer = PanelContainer.new()
	panel_opc.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.BORDE, 1, 10, 22, 16))
	raiz.add_child(panel_opc)

	var col_opc: VBoxContainer = VBoxContainer.new()
	col_opc.add_theme_constant_override("separation", 10)
	panel_opc.add_child(col_opc)

	var fila_rondas: HBoxContainer = HBoxContainer.new()
	fila_rondas.add_theme_constant_override("separation", 16)
	col_opc.add_child(fila_rondas)
	var lbl_rondas: Label = Label.new()
	lbl_rondas.text = tr("RELEVO_RONDAS")
	lbl_rondas.custom_minimum_size = Vector2(260.0, 0.0)
	lbl_rondas.add_theme_color_override("font_color", TemaUI.TITANIO)
	fila_rondas.add_child(lbl_rondas)
	_sel_rondas = SelectorCiclo.new()
	_sel_rondas.lateral = true
	_sel_rondas.custom_minimum_size = Vector2(320.0, 42.0)
	TemaUI.conectar_sonido_boton(_sel_rondas, &"ui_mover")
	var rondas_ini: int = int(_inicial.get("rondas", DatosRelevo.RONDAS_DEFECTO))
	for r: int in DatosRelevo.RONDAS_OPCIONES:
		_sel_rondas.add_item(tr("RELEVO_RONDAS_ITEM") % r)
		_sel_rondas.set_item_metadata(_sel_rondas.item_count - 1, r)
	if not _sel_rondas.elegir_meta(rondas_ini):
		_sel_rondas.elegir_meta(DatosRelevo.RONDAS_DEFECTO)
	fila_rondas.add_child(_sel_rondas)

	var fila_ent: HBoxContainer = HBoxContainer.new()
	fila_ent.add_theme_constant_override("separation", 16)
	col_opc.add_child(fila_ent)
	var lbl_ent: Label = Label.new()
	lbl_ent.text = tr("RELEVO_CONTROLES")
	lbl_ent.custom_minimum_size = Vector2(260.0, 0.0)
	lbl_ent.add_theme_color_override("font_color", TemaUI.TITANIO)
	fila_ent.add_child(lbl_ent)
	_sel_entrada = SelectorCiclo.new()
	_sel_entrada.lateral = true
	_sel_entrada.custom_minimum_size = Vector2(320.0, 42.0)
	TemaUI.conectar_sonido_boton(_sel_entrada, &"ui_mover")
	for modo_e: StringName in DatosRelevo.MODOS_ENTRADA:
		_sel_entrada.add_item(tr(DatosRelevo.clave_entrada(modo_e)))
		_sel_entrada.set_item_metadata(_sel_entrada.item_count - 1, modo_e)
	var ent_defecto: StringName = DatosRelevo.ENTRADA_DOS_MANDOS if Input.get_connected_joypads().size() >= 2 else DatosRelevo.ENTRADA_COMPARTIDO
	var ent_ini: StringName = StringName(String(_inicial.get("modo_entrada", ent_defecto)))
	if not _sel_entrada.elegir_meta(ent_ini):
		_sel_entrada.elegir_meta(ent_defecto)
	fila_ent.add_child(_sel_entrada)

	_mandos_lbl = Label.new()
	_mandos_lbl.add_theme_font_size_override("font_size", 14)
	_mandos_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	col_opc.add_child(_mandos_lbl)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.add_theme_constant_override("separation", 18)
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)

	var ayuda: IconosEntrada = IconosEntrada.aviso(&"ui_cancel", "UI_VOLVER")
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(ayuda)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(180.0, 48.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)

	_btn_empezar = Button.new()
	_btn_empezar.text = tr("RELEVO_EMPEZAR")
	_btn_empezar.custom_minimum_size = Vector2(260.0, 48.0)
	TemaUI.boton_principal(_btn_empezar, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_empezar)
	_btn_empezar.pressed.connect(_al_empezar)
	pie.add_child(_btn_empezar)


func _crear_tarjeta_jugador(idx: int, col: Color, nombre_ini: String, nave_ini: StringName) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var est: CajaHolo = TemaUI.caja(Color(col.r * 0.06, col.g * 0.08, col.b * 0.12, 0.9), col, 2, 12, 22, 18)
	est.esquinas = CajaHolo.SI | CajaHolo.ID
	panel.add_theme_stylebox_override("panel", est)

	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	panel.add_child(caja)

	var cab: Label = TemaUI.titulo(Label.new(), 24, col)
	cab.text = tr("RELEVO_JUGADOR_N") % (idx + 1)
	caja.add_child(cab)
	caja.add_child(TemaUI.subrayado(col, 180.0))

	var lbl_nom: Label = TemaUI.seccion(Label.new(), 13, TemaUI.TEXTO_TENUE)
	lbl_nom.text = tr("RELEVO_NOMBRE_LBL")
	caja.add_child(lbl_nom)

	var edit: LineEdit = LineEdit.new()
	edit.text = nombre_ini
	edit.max_length = DatosRelevo.NOMBRE_MAX_LARGO
	edit.placeholder_text = tr("RELEVO_J1_DEFECTO") if idx == 0 else tr("RELEVO_J2_DEFECTO")
	edit.custom_minimum_size = Vector2(0.0, 44.0)
	edit.add_theme_font_size_override("font_size", 20)
	TemaUI.conectar_foco(edit)
	caja.add_child(edit)
	_nombres.append(edit)

	var lbl_nave: Label = TemaUI.seccion(Label.new(), 13, TemaUI.TEXTO_TENUE)
	lbl_nave.text = tr("HANGAR_NAVE")
	caja.add_child(lbl_nave)

	var sel_nave: SelectorCiclo = SelectorCiclo.new()
	sel_nave.lateral = true
	sel_nave.custom_minimum_size = Vector2(0.0, 44.0)
	TemaUI.conectar_sonido_boton(sel_nave, &"ui_mover")
	for nave_id: StringName in DatosRelevo.NAVES:
		var ficha: Dictionary = DatosNaves.FICHAS[nave_id] as Dictionary
		sel_nave.add_item(tr(String(ficha["nombre"])))
		sel_nave.set_item_metadata(sel_nave.item_count - 1, nave_id)
	if not sel_nave.elegir_meta(nave_ini):
		sel_nave.select(0)
	caja.add_child(sel_nave)
	_naves_sel.append(sel_nave)

	var desc: Label = Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	caja.add_child(desc)
	_naves_desc.append(desc)

	sel_nave.item_selected.connect(func(_i: int) -> void: _actualizar_desc_nave(idx))
	_actualizar_desc_nave(idx)
	return panel


func _actualizar_desc_nave(idx: int) -> void:
	if idx < 0 or idx >= _naves_sel.size():
		return
	var nave_id: StringName = _naves_sel[idx].meta_actual() as StringName
	var ficha: Dictionary = DatosNaves.FICHAS.get(nave_id, DatosNaves.FICHAS[&"vector"]) as Dictionary
	var stats: Dictionary = DatosNaves.nave(nave_id)
	_naves_desc[idx].text = "%s · %s %d / %s %d" % [
		tr(String(ficha.get("estilo", "ESTILO_NAVE_VECTOR"))),
		tr("HUD_VIDA"), roundi(float(stats["vida"])),
		tr("HUD_ESCUDO"), roundi(float(stats["escudo"]))]


func _al_cambiar_mando(_id: int, _conectado: bool) -> void:
	_refrescar_mandos()


func _refrescar_mandos() -> void:
	if _mandos_lbl == null:
		return
	var lista: Array[int] = Input.get_connected_joypads()
	if lista.size() >= 2:
		_mandos_lbl.text = tr("RELEVO_MANDOS_DOS") % lista.size()
		_mandos_lbl.add_theme_color_override("font_color", TemaUI.VERDE)
	elif lista.size() == 1:
		_mandos_lbl.text = tr("RELEVO_MANDOS_UNO")
		_mandos_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO)
	else:
		_mandos_lbl.text = tr("RELEVO_MANDOS_CERO")
		_mandos_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)


func _enlazar_foco() -> void:
	# Cadena vertical completa que incluye ambas tarjetas (LineEdit y SelectorCiclo capturan izquierda/derecha)
	# y enlaza los dos botones del pie horizontalmente.
	var cadena: Array[Control] = [
		_nombres[0], _naves_sel[0], _nombres[1], _naves_sel[1], _sel_rondas, _sel_entrada, _btn_empezar,
	]
	TemaUI.encadenar_foco_vertical(cadena, true)
	TemaUI.encadenar_foco_horizontal([_btn_volver, _btn_empezar], true)
	_btn_volver.focus_neighbor_top = _btn_volver.get_path_to(_sel_entrada)
	_btn_volver.focus_neighbor_bottom = _btn_volver.get_path_to(_nombres[0])


func config_actual() -> Dictionary:
	var pads: Array[int] = Input.get_connected_joypads()
	var m0: int = pads[0] if pads.size() > 0 else 0
	var m1: int = pads[1] if pads.size() > 1 else 1
	var modo_ent: StringName = _sel_entrada.meta_actual() as StringName
	if modo_ent == DatosRelevo.ENTRADA_DOS_MANDOS and pads.size() < 2:
		modo_ent = DatosRelevo.ENTRADA_COMPARTIDO
	return {
		"nombres": [
			PartidaRelevo.limpiar_nombre(_nombres[0].text, tr("RELEVO_J1_DEFECTO")),
			PartidaRelevo.limpiar_nombre(_nombres[1].text, tr("RELEVO_J2_DEFECTO")),
		],
		"naves": [
			_naves_sel[0].meta_actual() as StringName,
			_naves_sel[1].meta_actual() as StringName,
		],
		"rondas": int(_sel_rondas.meta_actual()),
		"modo_entrada": modo_ent,
		"mandos": [m0, m1],
	}


func _al_empezar() -> void:
	empezar.emit(config_actual())


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
