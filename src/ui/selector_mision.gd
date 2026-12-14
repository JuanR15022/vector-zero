class_name SelectorMision
extends Control
## Selector de misión (Campaña y Vuelo libre): mapa del sistema con 6 nodos conectados, briefing,
## medalla, récord, núcleos, secretos, opcional, rescate, dificultad y botón Despegar.
## v1.3: en campaña es el selector de "misiones completadas / rejuego": solo se juegan las superadas y la siguiente.

signal despegar(mision: StringName)
signal volver

const POS_NODOS: Array[Vector2] = [
	Vector2(0.11, 0.72),
	Vector2(0.28, 0.44),
	Vector2(0.45, 0.68),
	Vector2(0.61, 0.36),
	Vector2(0.76, 0.58),
	Vector2(0.90, 0.24),
]

var modo_selector: StringName = &"campana"

var _mapa: Control
var _nodos_btn: Array[Button] = []
var _mision_sel: StringName = &"m1"
var _estado_lbl: Label
var _briefing_lbl: Label
var _stats_lbl: Label
var _desafios_lbl: Label
var _dif_btns: Array[Button] = []
var _dif_caja: HBoxContainer
var _dif_aviso: Label
var _patrullas_chk: CheckBox
var _btn_volver: Button
var _btn_despegar: Button


func _ready() -> void:
	RepetidorStick.instalar()
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_construir()
	_seleccionar_inicial()
	_refrescar()


static func mision_desbloqueada(p: Dictionary, id: StringName, modo_sel: StringName) -> bool:
	if not id in DatosCampana.ORDEN:
		return false
	if modo_sel == &"vuelo_libre":
		return Progreso.vuelo_libre_disponible(p, id)
	# v1.3: campaña lineal (m1 → m6); el código "juanjose" (MODO PRUEBA) las abre todas.
	return Progreso.mision_desbloqueada(p, id)


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 44)
	margen.add_theme_constant_override("margin_right", 44)
	margen.add_theme_constant_override("margin_top", 28)
	margen.add_theme_constant_override("margin_bottom", 28)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 16)
	margen.add_child(raiz)

	var cab: HBoxContainer = HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	raiz.add_child(cab)

	var titulo_lbl: Label = Label.new()
	titulo_lbl.text = tr("SEL_TITULO_LIBRE" if modo_selector == &"vuelo_libre" else "SEL_TITULO_CAMPANA")
	TemaUI.titulo(titulo_lbl, 32)
	titulo_lbl.add_theme_color_override("font_color", TemaUI.CIAN)
	titulo_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(titulo_lbl)

	var subtitulo_lbl: Label = Label.new()
	subtitulo_lbl.text = tr("SEL_SUB_LIBRE" if modo_selector == &"vuelo_libre" else "SEL_SUB_CAMPANA")
	subtitulo_lbl.add_theme_font_size_override("font_size", 16)
	subtitulo_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	cab.add_child(subtitulo_lbl)
	cab.add_child(NavMenu.ayuda_pestanas("UI_CAMBIAR_MISION"))

	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 24)
	raiz.add_child(cuerpo)

	var panel_mapa: PanelContainer = PanelContainer.new()
	panel_mapa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_mapa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(panel_mapa)

	_mapa = Control.new()
	_mapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mapa.draw.connect(_dibujar_mapa)
	_mapa.resized.connect(_reubicar_nodos)
	panel_mapa.add_child(_mapa)

	_nodos_btn.clear()
	for i: int in range(DatosCampana.ORDEN.size()):
		var id: StringName = DatosCampana.ORDEN[i]
		var b: Button = Button.new()
		b.text = "M%d" % (i + 1)
		b.custom_minimum_size = Vector2(96.0, 56.0)
		b.size = Vector2(96.0, 56.0)
		TemaUI.conectar_sonido_boton(b)
		b.pressed.connect(_elegir_mision.bind(id))
		b.focus_entered.connect(_elegir_mision.bind(id))
		_mapa.add_child(b)
		_nodos_btn.append(b)
	var controles_mapa: Array[Control] = []
	for nb: Button in _nodos_btn:
		controles_mapa.append(nb)
	TemaUI.encadenar_foco_horizontal(controles_mapa)

	var panel_det: PanelContainer = PanelContainer.new()
	panel_det.custom_minimum_size = Vector2(520.0, 0.0)
	panel_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(panel_det)

	var det: VBoxContainer = VBoxContainer.new()
	det.add_theme_constant_override("separation", 10)
	panel_det.add_child(det)

	_estado_lbl = Label.new()
	_estado_lbl.add_theme_font_size_override("font_size", 22)
	det.add_child(_estado_lbl)

	_briefing_lbl = Label.new()
	_briefing_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_lbl.add_theme_font_size_override("font_size", 15)
	_briefing_lbl.add_theme_color_override("font_color", TemaUI.TITANIO)
	_briefing_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	det.add_child(_briefing_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 15)
	_stats_lbl.add_theme_color_override("font_color", TemaUI.CIAN)
	det.add_child(_stats_lbl)

	_desafios_lbl = Label.new()
	_desafios_lbl.add_theme_font_size_override("font_size", 15)
	_desafios_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO)
	det.add_child(_desafios_lbl)

	_dif_caja = HBoxContainer.new()
	_dif_caja.add_theme_constant_override("separation", 8)
	det.add_child(_dif_caja)
	var lbl_dif: Label = Label.new()
	lbl_dif.text = tr("HANGAR_DIFICULTAD") + ":"
	lbl_dif.custom_minimum_size = Vector2(110.0, 0.0)
	_dif_caja.add_child(lbl_dif)

	_dif_btns.clear()
	for dif: StringName in DatosDificultad.ORDEN:
		var db: Button = Button.new()
		db.text = tr(String(DatosDificultad.nivel(dif)["nombre"]))
		db.custom_minimum_size = Vector2(112.0, 38.0)
		TemaUI.conectar_sonido_boton(db)
		db.pressed.connect(_elegir_dificultad.bind(dif))
		_dif_caja.add_child(db)
		_dif_btns.append(db)

	_dif_aviso = Label.new()
	_dif_aviso.add_theme_font_size_override("font_size", 14)
	_dif_aviso.add_theme_color_override("font_color", TemaUI.NARANJA)
	_dif_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	det.add_child(_dif_aviso)

	_patrullas_chk = CheckBox.new()
	_patrullas_chk.text = tr("HANGAR_PATRULLAS")
	_patrullas_chk.button_pressed = Juego.patrullas
	_patrullas_chk.toggled.connect(func(activo: bool) -> void:
		Sonido.efecto(&"ui_aceptar")
		Juego.patrullas = activo
	)
	det.add_child(_patrullas_chk)
	TemaUI.conectar_foco(_patrullas_chk)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.add_theme_constant_override("separation", 16)
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(160.0, 46.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)

	_btn_despegar = Button.new()
	_btn_despegar.text = tr("HANGAR_DESPEGAR")
	_btn_despegar.custom_minimum_size = Vector2(220.0, 46.0)
	TemaUI.boton_principal(_btn_despegar, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_despegar)
	_btn_despegar.pressed.connect(_al_despegar)
	pie.add_child(_btn_despegar)

	TemaUI.encadenar_foco_horizontal([_btn_volver, _btn_despegar])
	_reubicar_nodos()


func _reubicar_nodos() -> void:
	var area: Vector2 = _mapa.size
	if area.x < 40.0 or area.y < 40.0:
		area = Vector2(680.0, 480.0)
	for i: int in range(_nodos_btn.size()):
		var b: Button = _nodos_btn[i]
		var centro: Vector2 = Vector2(POS_NODOS[i].x * area.x, POS_NODOS[i].y * area.y)
		b.position = centro - b.size * 0.5
	_mapa.queue_redraw()


func _dibujar_mapa() -> void:
	var area: Vector2 = _mapa.size
	if area.x < 40.0 or area.y < 40.0:
		return
	var p: Dictionary = Guardado.datos["progreso"]
	# Rejilla sutil del sistema Helión.
	for gx: int in range(1, 6):
		var x: float = area.x * float(gx) / 6.0
		_mapa.draw_line(Vector2(x, 12.0), Vector2(x, area.y - 12.0), Color(0.10, 0.20, 0.30, 0.35), 1.0)
	for gy: int in range(1, 5):
		var y: float = area.y * float(gy) / 5.0
		_mapa.draw_line(Vector2(12.0, y), Vector2(area.x - 12.0, y), Color(0.10, 0.20, 0.30, 0.35), 1.0)
	# Ruta conectando los 6 sectores.
	for i: int in range(DatosCampana.ORDEN.size() - 1):
		var a: Vector2 = Vector2(POS_NODOS[i].x * area.x, POS_NODOS[i].y * area.y)
		var b: Vector2 = Vector2(POS_NODOS[i + 1].x * area.x, POS_NODOS[i + 1].y * area.y)
		var abierta: bool = mision_desbloqueada(p, DatosCampana.ORDEN[i + 1], modo_selector)
		var color_linea: Color = TemaUI.CIAN if abierta else Color(0.25, 0.32, 0.42, 0.55)
		_mapa.draw_line(a, b, color_linea, 3.0 if abierta else 2.0)
	var fuente: Font = ThemeDB.fallback_font
	for i: int in range(DatosCampana.ORDEN.size()):
		var id: StringName = DatosCampana.ORDEN[i]
		var centro: Vector2 = Vector2(POS_NODOS[i].x * area.x, POS_NODOS[i].y * area.y)
		var desbloqueada: bool = mision_desbloqueada(p, id, modo_selector)
		var comp: bool = Progreso.completada(p, id)
		var sel: bool = id == _mision_sel
		var radio: float = 38.0 if sel else 32.0
		var color_aro: Color = TemaUI.CIAN if sel else (TemaUI.VERDE if comp else (TemaUI.TITANIO if desbloqueada else TemaUI.DESHABILITADO))
		if sel:
			_mapa.draw_circle(centro, radio + 10.0, Color(TemaUI.CIAN, 0.07))
			_mapa.draw_arc(centro, radio + 7.0, 0.0, TAU, 32, Color(TemaUI.CIAN, 0.25), 6.0)
		_mapa.draw_arc(centro, radio, 0.0, TAU, 32, color_aro, 3.0 if sel else 1.5, true)
		# Nombre completo bajo el nodo (sin el código "M1 ·", que ya va en el botón), con contorno: nunca se corta.
		var nombre_m: String = tr(String(DatosCampana.ficha(id)["nombre"]))
		var partes: PackedStringArray = nombre_m.split(" · ")
		nombre_m = partes[partes.size() - 1]
		var tam_f: int = 15 if sel else 14
		var ancho_n: float = fuente.get_string_size(nombre_m, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f).x
		var pos_n: Vector2 = centro + Vector2(-ancho_n * 0.5, radio + 20.0)
		pos_n.x = clampf(pos_n.x, 6.0, area.x - ancho_n - 6.0)
		_mapa.draw_string_outline(fuente, pos_n, nombre_m, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, 4, Color(0.0, 0.02, 0.05, 0.9))
		_mapa.draw_string(fuente, pos_n, nombre_m, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, color_aro)


func _seleccionar_inicial() -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	_mision_sel = DatosCampana.ORDEN[0]
	if modo_selector == &"campana":
		_mision_sel = Progreso.siguiente_mision(p)
	else:
		for id: StringName in DatosCampana.ORDEN:
			if mision_desbloqueada(p, id, modo_selector):
				_mision_sel = id
	if not _nodos_btn.is_empty():
		var idx: int = maxi(0, DatosCampana.ORDEN.find(_mision_sel))
		_nodos_btn[idx].grab_focus()


func _elegir_mision(id: StringName) -> void:
	_mision_sel = id
	_refrescar()


func _elegir_dificultad(dif: StringName) -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	if not Progreso.dificultad_disponible(p, dif):
		Sonido.efecto(&"ui_error")
		return
	p["dificultad"] = String(dif)
	Juego.dificultad = dif
	Guardado.guardar()
	_refrescar()


func _refrescar() -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	var desbloqueada: bool = mision_desbloqueada(p, _mision_sel, modo_selector)
	var ficha_m: Dictionary = DatosCampana.ficha(_mision_sel)
	var ficha_p: Dictionary = Progreso.ficha(p, _mision_sel)
	var nombre_m: String = tr(String(ficha_m["nombre"]))

	for i: int in range(DatosCampana.ORDEN.size()):
		var id_n: StringName = DatosCampana.ORDEN[i]
		var nb: Button = _nodos_btn[i]
		var ab: bool = mision_desbloqueada(p, id_n, modo_selector)
		var comp_n: bool = Progreso.completada(p, id_n)
		var med_n: String = String(Progreso.ficha(p, id_n).get("medalla", ""))
		var marca: String = " ★" if med_n == "oro" else (" ●" if comp_n else ("" if ab else " 🔒"))
		nb.text = ("M%d" % (i + 1)) + marca
		if id_n == _mision_sel:
			TemaUI.boton_acento(nb, TemaUI.CIAN if ab else TemaUI.NARANJA)
		else:
			TemaUI.quitar_acento(nb)

	if desbloqueada:
		var comp: bool = Progreso.completada(p, _mision_sel)
		_estado_lbl.text = "%s · %s" % [nombre_m, tr("SEL_COMPLETADA" if comp else "SEL_DISPONIBLE")]
		_estado_lbl.add_theme_color_override("font_color", TemaUI.VERDE if comp else TemaUI.CIAN)
	else:
		_estado_lbl.text = "%s · %s" % [nombre_m, tr("SEL_BLOQUEADA")]
		_estado_lbl.add_theme_color_override("font_color", TemaUI.NARANJA)

	if not desbloqueada and modo_selector == &"vuelo_libre":
		_briefing_lbl.text = tr("HANGAR_VUELO_BLOQUEADO")
	elif not desbloqueada:
		var idx: int = DatosCampana.ORDEN.find(_mision_sel)
		var previa: String = tr(String(DatosCampana.ficha(DatosCampana.ORDEN[maxi(0, idx - 1)])["nombre"]))
		_briefing_lbl.text = tr("SEL_REQ_MISION") % previa
	else:
		_briefing_lbl.text = tr("brief_" + String(_mision_sel))
		if modo_selector == &"campana":
			var aviso: String = tr("SEL_REJUEGO_TXT") if Progreso.completada(p, _mision_sel) else tr("SEL_SIGUIENTE")
			_briefing_lbl.text += "\n\n" + aviso

	var medalla_str: String = String(ficha_p.get("medalla", ""))
	var clave_med: String = "MEDALLA_" + (medalla_str.to_upper() if not medalla_str.is_empty() else "NINGUNA")
	var nucleos_ok: int = 0
	for tomado: Variant in (ficha_p.get("nucleos", []) as Array):
		if tomado is bool and tomado:
			nucleos_ok += 1
	var difs_ok: PackedStringArray = []
	for d: Variant in (ficha_p.get("completada", []) as Array):
		difs_ok.append(tr(String(DatosDificultad.nivel(StringName(String(d)))["nombre"])))
	var difs_txt: String = ", ".join(difs_ok) if not difs_ok.is_empty() else tr("MEDALLA_NINGUNA")
	var opc_txt: String = tr("UI_SI" if bool(ficha_p.get("opcional", false)) else "UI_NO")
	var res_txt: String = tr("UI_SI" if bool(ficha_p.get("rescate", false)) else "UI_NO")

	_stats_lbl.text = "%s: %s  |  %s: %d\n%s: %s\n%s: %d/%d  ·  %s: %d/3  ·  %s: %s  ·  %s: %s" % [
		tr("SEL_MEJOR_MEDALLA"), tr(clave_med),
		tr("SEL_MEJOR_PUNTAJE"), int(ficha_p.get("record", 0)),
		tr("SEL_DIFICULTADES"), difs_txt,
		tr("SEL_NUCLEOS"), nucleos_ok, DatosCampana.NUCLEOS_POR_MISION,
		tr("SEL_SECRETOS"), (ficha_p.get("secretos", []) as Array).size(),
		tr("SEL_OPCIONAL"), opc_txt,
		tr("SEL_RESCATE"), res_txt,
	]

	var libre: bool = modo_selector == &"vuelo_libre"
	_dif_caja.visible = not libre
	_dif_aviso.visible = not libre
	_patrullas_chk.visible = libre
	if libre:
		var hechos: Array = ficha_p.get("desafios", []) as Array
		var txt_anillos: String = tr("UI_SI" if "anillos" in hechos else "UI_NO")
		var txt_balizas: String = tr("UI_SI" if "balizas" in hechos else "UI_NO")
		_desafios_lbl.visible = true
		_desafios_lbl.text = "%s: %s  ·  %s: %s" % [tr("DESAFIO_ANILLOS"), txt_anillos, tr("DESAFIO_BALIZAS"), txt_balizas]
	else:
		_desafios_lbl.visible = false
		var dif_actual: StringName = StringName(String(p.get("dificultad", "normal")))
		if not Progreso.dificultad_disponible(p, dif_actual):
			dif_actual = &"normal"
			p["dificultad"] = "normal"
		for i: int in range(DatosDificultad.ORDEN.size()):
			var d_id: StringName = DatosDificultad.ORDEN[i]
			var db: Button = _dif_btns[i]
			var disp: bool = Progreso.dificultad_disponible(p, d_id)
			db.disabled = not disp
			if d_id == dif_actual:
				TemaUI.boton_acento(db, TemaUI.CIAN)
			else:
				TemaUI.quitar_acento(db)
		_dif_aviso.text = "" if Progreso.dificultad_disponible(p, &"pesadilla") else tr("SEL_PESADILLA_REQ")

	_btn_despegar.disabled = not desbloqueada
	_enlazar_foco_selector(libre)
	_mapa.queue_redraw()


func _enlazar_foco_selector(libre: bool) -> void:
	var opciones: Array[Control] = []
	if libre:
		opciones.append(_patrullas_chk)
	else:
		for dificultad: Button in _dif_btns:
			if not dificultad.disabled:
				opciones.append(dificultad)
		TemaUI.encadenar_foco_horizontal(opciones)
	var indice: int = maxi(0, DatosCampana.ORDEN.find(_mision_sel))
	var mision_en_foco: Button = _nodos_btn[indice]
	var despegar_o_volver: Button = _btn_volver if _btn_despegar.disabled else _btn_despegar
	for mision_btn: Button in _nodos_btn:
		mision_btn.focus_neighbor_bottom = mision_btn.get_path_to(opciones[0])
	for opcion: Control in opciones:
		opcion.focus_neighbor_top = opcion.get_path_to(mision_en_foco)
		opcion.focus_neighbor_bottom = opcion.get_path_to(despegar_o_volver)
	for pie: Button in [_btn_volver, _btn_despegar]:
		pie.focus_neighbor_top = pie.get_path_to(opciones[0])


func _al_despegar() -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	if not mision_desbloqueada(p, _mision_sel, modo_selector):
		Sonido.efecto(&"ui_error")
		return
	Juego.modo = modo_selector
	Juego.nave_elegida = StringName(String(p.get("nave", "vector")))
	Juego.dificultad = StringName(String(p.get("dificultad", "normal")))
	Juego.patrullas = _patrullas_chk.button_pressed
	despegar.emit(_mision_sel)


func _unhandled_input(evento: InputEvent) -> void:
	var paso: int = NavMenu.paso_pestana(evento)
	if paso != 0:
		# L1/R1 (Q/E): misión anterior / siguiente del mapa, desde cualquier control de la pantalla.
		var indice: int = posmod(maxi(DatosCampana.ORDEN.find(_mision_sel), 0) + paso, _nodos_btn.size())
		_nodos_btn[indice].grab_focus()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
