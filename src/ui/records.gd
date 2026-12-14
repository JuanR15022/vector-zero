class_name Records
extends Control
## Tabla de récords arcade Top 10 filtrable por dificultad (GDD §10.1), con ingreso de 3 iniciales
## cuando entra una marca nueva (compatible con teclado y mando). Fase 9C: pestañas Arcade / Infinito / Asalto (cada
## modo extra con su propia tabla; la columna de misión pasa a ser la ronda o las etapas).

signal volver

const ALFABETO: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

var _dificultad: StringName = &"normal"
var _dif_btns: Dictionary = {}
var _filas: VBoxContainer
var _vacio_lbl: Label
var _modal: PanelContainer
var _entrada_edit: LineEdit
var _letras_lbl: Array[Label] = []
var _indices_letras: Array[int] = [21, 25, 26] # V, Z, 0 por defecto
var _aviso_iniciales: Label
var _btn_guardar_ini: Button
var _btn_volver: Button
var _foco_iniciales: Control

var _pendiente_dif: StringName = &"normal"
var _pendiente_pos: int = -1
## v1.3 M: "caceria" = mejor tiempo de la Cacería de Presas de vuelo libre en cada misión (Caceria.record).
const TABLAS: Array[StringName] = [&"arcade", &"infinito", &"asalto", &"caceria"]
## Color del puesto en el podio (1.º, 2.º, 3.º).
const PODIO: Array[Color] = [Color("#FFD43B"), Color("#C9D6E3"), Color("#D98A4E")]
var _tabla: StringName = &"arcade"
var _pendiente_tabla: StringName = &"arcade"
var _tabla_btns: Dictionary = {}
var _col_puntaje: Label = null
var _titulo: Label = null
var _col_mision: Label = null


func _ready() -> void:
	RepetidorStick.instalar()
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_construir()
	elegir_tabla(&"arcade")
	_seleccionar_dificultad(&"normal")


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
	raiz.add_theme_constant_override("separation", 16)
	margen.add_child(raiz)

	var cab: HBoxContainer = HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	raiz.add_child(cab)

	var tit: Label = Label.new()
	tit.text = tr("REC_TITULO")
	TemaUI.titulo(tit, 32)
	tit.add_theme_color_override("font_color", TemaUI.CIAN)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	_titulo = tit

	var fila_tablas: HBoxContainer = HBoxContainer.new()
	fila_tablas.add_theme_constant_override("separation", 10)
	raiz.add_child(fila_tablas)
	var ctrls_t: Array[Control] = []
	for tabla: StringName in TABLAS:
		var tb: Button = Button.new()
		tb.text = tr("REC_TAB_" + String(tabla).to_upper())
		tb.custom_minimum_size = Vector2(150.0, 38.0)
		TemaUI.conectar_sonido_boton(tb)
		tb.pressed.connect(elegir_tabla.bind(tabla))
		NavMenu.al_enfocar(tb, _enfocar_tabla.bind(tabla))
		fila_tablas.add_child(tb)
		_tabla_btns[tabla] = tb
		ctrls_t.append(tb)
	TemaUI.encadenar_foco_horizontal(ctrls_t)
	var hueco_tablas: Control = Control.new()
	hueco_tablas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_tablas.add_child(hueco_tablas)
	fila_tablas.add_child(NavMenu.ayuda_pestanas("UI_CAMBIAR_TABLA"))

	_dif_btns.clear()
	var ctrls_d: Array[Control] = []
	for dif: StringName in DatosDificultad.ORDEN:
		var b: Button = Button.new()
		b.text = tr(String(DatosDificultad.nivel(dif)["nombre"]))
		b.custom_minimum_size = Vector2(140.0, 40.0)
		TemaUI.conectar_sonido_boton(b)
		b.pressed.connect(_seleccionar_dificultad.bind(dif))
		NavMenu.al_enfocar(b, _enfocar_dificultad.bind(dif))
		cab.add_child(b)
		_dif_btns[dif] = b
		ctrls_d.append(b)
	TemaUI.encadenar_foco_horizontal(ctrls_d)

	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(panel)

	var cont: VBoxContainer = VBoxContainer.new()
	cont.add_theme_constant_override("separation", 8)
	panel.add_child(cont)

	var cab_tabla: HBoxContainer = _fila_tabla("#", tr("REC_COL_INICIALES"), tr("REC_COL_PUNTAJE"),
		tr("HANGAR_NAVE").to_upper(), tr("HANGAR_MISION").to_upper(), tr("REC_COL_FECHA"), TemaUI.CIAN)
	# Mismo margen que las bandas de las filas para que las columnas queden alineadas.
	var cab_panel: PanelContainer = PanelContainer.new()
	cab_panel.add_theme_stylebox_override("panel", TemaUI.caja(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 1, 4, 8, 4))
	cab_panel.add_child(cab_tabla)
	cont.add_child(cab_panel)
	_col_mision = cab_tabla.get_child(4) as Label
	_col_puntaje = cab_tabla.get_child(2) as Label

	_filas = VBoxContainer.new()
	_filas.add_theme_constant_override("separation", 6)
	cont.add_child(_filas)

	_vacio_lbl = Label.new()
	_vacio_lbl.text = tr("REC_VACIO")
	_vacio_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vacio_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vacio_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	# Estado vacío con forma (fase 13): placa tenue con líneas de escaneo en vez de una línea suelta de texto.
	_vacio_lbl.custom_minimum_size = Vector2(0.0, 150.0)
	_vacio_lbl.add_theme_font_size_override("font_size", 19)
	var est_vacio: CajaHolo = TemaUI.caja(Color(0.03, 0.06, 0.1, 0.55), Color(TemaUI.BORDE, 0.5), 1, 10, 24, 18)
	est_vacio.lineas = true
	_vacio_lbl.add_theme_stylebox_override("normal", est_vacio)
	cont.add_child(_vacio_lbl)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(170.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)

	_construir_modal_iniciales()


func _fila_tabla(puesto: String, ini: String, pts: String, nave: String, mision: String, fecha: String, color: Color) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var datos: Array[Array] = [
		[puesto, 48.0, HORIZONTAL_ALIGNMENT_CENTER],
		[ini, 110.0, HORIZONTAL_ALIGNMENT_CENTER],
		[pts, 140.0, HORIZONTAL_ALIGNMENT_RIGHT],
		[nave, 180.0, HORIZONTAL_ALIGNMENT_LEFT],
		[mision, 240.0, HORIZONTAL_ALIGNMENT_LEFT],
		[fecha, 160.0, HORIZONTAL_ALIGNMENT_RIGHT],
	]
	for item: Array in datos:
		var lbl: Label = Label.new()
		lbl.text = String(item[0])
		lbl.custom_minimum_size = Vector2(float(item[1]), 0.0)
		lbl.horizontal_alignment = item[2] as HorizontalAlignment
		lbl.add_theme_color_override("font_color", color)
		lbl.add_theme_font_size_override("font_size", 19)
		if float(item[1]) >= 180.0:
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(lbl)
	return h


func _construir_modal_iniciales() -> void:
	_modal = PanelContainer.new()
	_modal.visible = false
	_modal.set_anchors_preset(Control.PRESET_CENTER)
	_modal.custom_minimum_size = Vector2(460.0, 290.0)
	_modal.offset_left = -230.0
	_modal.offset_right = 230.0
	_modal.offset_top = -145.0
	_modal.offset_bottom = 145.0
	_modal.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.AMARILLO, 2, 10, 24, 20))
	add_child(_modal)

	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	_modal.add_child(caja)

	var tit: Label = Label.new()
	tit.text = tr("REC_INGRESAR_INICIALES")
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_color", TemaUI.AMARILLO)
	caja.add_child(tit)

	var ruedas: HBoxContainer = HBoxContainer.new()
	ruedas.alignment = BoxContainer.ALIGNMENT_CENTER
	ruedas.add_theme_constant_override("separation", 18)
	caja.add_child(ruedas)

	_letras_lbl.clear()
	var fila_arriba: Array[Control] = []
	var fila_abajo: Array[Control] = []
	for pos_l: int in range(3):
		var col_l: VBoxContainer = VBoxContainer.new()
		col_l.alignment = BoxContainer.ALIGNMENT_CENTER
		ruedas.add_child(col_l)

		var arriba: Button = Button.new()
		arriba.text = "▲"
		arriba.custom_minimum_size = Vector2(54.0, 32.0)
		TemaUI.conectar_sonido_boton(arriba, &"ui_mover")
		arriba.pressed.connect(_rotar_letra.bind(pos_l, 1))
		col_l.add_child(arriba)
		fila_arriba.append(arriba)

		var lbl_l: Label = Label.new()
		lbl_l.text = "V"
		lbl_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_l.add_theme_font_size_override("font_size", 28)
		lbl_l.add_theme_color_override("font_color", TemaUI.CIAN)
		col_l.add_child(lbl_l)
		_letras_lbl.append(lbl_l)

		var abajo: Button = Button.new()
		abajo.text = "▼"
		abajo.custom_minimum_size = Vector2(54.0, 32.0)
		TemaUI.conectar_sonido_boton(abajo, &"ui_mover")
		abajo.pressed.connect(_rotar_letra.bind(pos_l, -1))
		col_l.add_child(abajo)
		fila_abajo.append(abajo)

	_entrada_edit = LineEdit.new()
	_entrada_edit.max_length = 3
	_entrada_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entrada_edit.placeholder_text = "VZ0"
	_entrada_edit.text_changed.connect(_al_escribir_iniciales)
	caja.add_child(_entrada_edit)

	_aviso_iniciales = Label.new()
	_aviso_iniciales.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_iniciales.add_theme_font_size_override("font_size", 14)
	_aviso_iniciales.add_theme_color_override("font_color", TemaUI.ROJO)
	caja.add_child(_aviso_iniciales)

	_btn_guardar_ini = Button.new()
	_btn_guardar_ini.text = tr("REC_GUARDAR_INICIALES")
	_btn_guardar_ini.custom_minimum_size = Vector2(220.0, 42.0)
	TemaUI.boton_acento(_btn_guardar_ini, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_guardar_ini)
	_btn_guardar_ini.pressed.connect(_confirmar_iniciales)
	caja.add_child(_btn_guardar_ini)
	_foco_iniciales = fila_arriba[0]
	TemaUI.encadenar_foco_horizontal(fila_arriba)
	TemaUI.encadenar_foco_horizontal(fila_abajo)
	for i: int in range(fila_arriba.size()):
		var primero: Control = fila_arriba[i]
		var segundo: Control = fila_abajo[i]
		primero.focus_neighbor_top = primero.get_path_to(_btn_guardar_ini)
		primero.focus_neighbor_bottom = primero.get_path_to(segundo)
		segundo.focus_neighbor_top = segundo.get_path_to(primero)
		segundo.focus_neighbor_bottom = segundo.get_path_to(_entrada_edit)
	TemaUI.encadenar_foco_vertical([fila_abajo[0], _entrada_edit, _btn_guardar_ini], false)
	fila_abajo[0].focus_neighbor_top = fila_abajo[0].get_path_to(fila_arriba[0])
	_btn_guardar_ini.focus_neighbor_bottom = _btn_guardar_ini.get_path_to(_foco_iniciales)


## v1.1: tabla y dificultad cambian con solo mover el foco (mando o teclado); con el modal de iniciales abierto, no.
func _enfocar_tabla(tabla: StringName) -> void:
	if tabla != _tabla and not _modal.visible:
		elegir_tabla(tabla)


func _enfocar_dificultad(dif: StringName) -> void:
	if dif != _dificultad and not _modal.visible:
		_seleccionar_dificultad(dif)


## De las dificultades (arriba) se baja a la tabla activa, de las tablas a Volver, y al revés.
func _enlazar_foco_records() -> void:
	if _btn_volver == null or not _tabla_btns.has(_tabla) or not _dif_btns.has(_dificultad):
		return
	var tabla_activa: Button = _tabla_btns[_tabla] as Button
	var dif_activa: Button = _dif_btns[_dificultad] as Button
	for d_id: StringName in DatosDificultad.ORDEN:
		var db: Button = _dif_btns[d_id] as Button
		db.focus_neighbor_bottom = db.get_path_to(tabla_activa)
		db.focus_neighbor_top = db.get_path_to(_btn_volver)
	for t: StringName in TABLAS:
		var tb: Button = _tabla_btns[t] as Button
		tb.focus_neighbor_top = tb.get_path_to(dif_activa)
		tb.focus_neighbor_bottom = tb.get_path_to(_btn_volver)
	_btn_volver.focus_neighbor_top = _btn_volver.get_path_to(tabla_activa)
	_btn_volver.focus_neighbor_bottom = _btn_volver.get_path_to(dif_activa)


func _seleccionar_dificultad(dif: StringName) -> void:
	_dificultad = dif
	for d_id: StringName in DatosDificultad.ORDEN:
		var b: Button = _dif_btns[d_id] as Button
		if d_id == dif:
			TemaUI.boton_acento(b, TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(b)
	_refrescar_tabla()
	_enlazar_foco_records()
	if not _modal.visible:
		(_dif_btns[dif] as Button).grab_focus()


func _refrescar_tabla() -> void:
	for hijo: Node in _filas.get_children():
		hijo.queue_free()
	var p: Dictionary = Guardado.datos["progreso"]
	if _tabla == &"caceria":
		_refrescar_caceria()
		return
	var lista: Array = Progreso.records_modo(p, _tabla, _dificultad)
	_vacio_lbl.visible = lista.is_empty()
	for i: int in range(lista.size()):
		var r: Dictionary = lista[i] as Dictionary
		var nave_id: StringName = StringName(String(r.get("nave_id", "vector")))
		var nave_nom: String = tr(String((DatosNaves.FICHAS.get(nave_id, DatosNaves.FICHAS[&"vector"]) as Dictionary)["nombre"]))
		var mis_id: StringName = StringName(String(r.get("mision_max", "m1")))
		var mis_nom: String = tr(String(DatosCampana.ficha(mis_id)["nombre"]))
		if _tabla == &"infinito":
			mis_nom = str(int(r.get("ronda", 0)))
		elif _tabla == &"asalto":
			mis_nom = "%d/%d%s" % [int(r.get("ronda", 0)), int(DatosModoExtra.ASALTO["total_etapas"]),
				" ★" if bool(r.get("completa", false)) else ""]
		var fecha: String = String(r.get("fecha_iso", "")).left(10)
		var destacado: bool = _pendiente_pos == i and _pendiente_dif == _dificultad and _pendiente_tabla == _tabla
		var color: Color = TemaUI.AMARILLO if destacado else (TemaUI.TITANIO if i == 0 else TemaUI.TEXTO)
		var fila: HBoxContainer = _fila_tabla(
			str(i + 1),
			String(r.get("iniciales", "VZ0")),
			str(int(r.get("puntaje", 0))),
			nave_nom,
			mis_nom,
			fecha,
			color
		)
		# Bandas alternas y podio (oro, plata, bronce) para que la tabla se lea de un vistazo.
		var banda: PanelContainer = PanelContainer.new()
		var podio: Color = PODIO[i] if i < PODIO.size() else Color(0, 0, 0, 0)
		var fondo_b: Color = Color(0.07, 0.12, 0.19, 0.9) if i % 2 == 0 else Color(0.045, 0.075, 0.12, 0.7)
		if destacado:
			fondo_b = Color(0.22, 0.18, 0.04, 0.95)
		banda.add_theme_stylebox_override("panel", TemaUI.caja(fondo_b, podio if i < PODIO.size() else fondo_b, 1, 4, 8, 4))
		if i < PODIO.size():
			(fila.get_child(0) as Label).add_theme_color_override("font_color", podio)
		banda.add_child(fila)
		_filas.add_child(banda)


## v1.3 M: récords de la Cacería de Presas (mejor tiempo por misión; no dependen de la dificultad).
func _refrescar_caceria() -> void:
	var filas: Array[Array] = []
	for id: StringName in DatosCampana.ORDEN:
		var tiempo: float = Caceria.record(id)
		if tiempo > 0.0:
			filas.append([id, tiempo])
	_vacio_lbl.visible = filas.is_empty()
	for i: int in range(filas.size()):
		var id_m: StringName = filas[i][0]
		var fila: HBoxContainer = _fila_tabla(str(i + 1), "—", Caceria.formato_tiempo(float(filas[i][1])), "",
			tr(String(DatosCampana.ficha(id_m)["nombre"])), "", TemaUI.TITANIO)
		var banda: PanelContainer = PanelContainer.new()
		var fondo_b: Color = Color(0.07, 0.12, 0.19, 0.9) if i % 2 == 0 else Color(0.045, 0.075, 0.12, 0.7)
		banda.add_theme_stylebox_override("panel", TemaUI.caja(fondo_b, fondo_b, 1, 4, 8, 4))
		banda.add_child(fila)
		_filas.add_child(banda)


## Filas que muestra ahora la tabla (pruebas).
func filas_visibles() -> int:
	var n: int = 0
	for hijo: Node in _filas.get_children():
		if not hijo.is_queued_for_deletion():
			n += 1
	return n


## Cambia de tabla (arcade | infinito | asalto | caceria) y la redibuja.
func elegir_tabla(tabla: StringName) -> void:
	_tabla = tabla if tabla in TABLAS else &"arcade"
	for t: StringName in TABLAS:
		var b: Button = _tabla_btns[t] as Button
		if t == _tabla:
			TemaUI.boton_acento(b, TemaUI.AMARILLO)
		else:
			TemaUI.quitar_acento(b)
	_titulo.text = tr(String({&"arcade": "REC_TITULO", &"infinito": "REC_TITULO_INFINITO", &"asalto": "REC_TITULO_ASALTO",
		&"caceria": "REC_TITULO_CACERIA"}[_tabla]))
	_col_mision.text = tr(String({&"arcade": "HANGAR_MISION", &"infinito": "REC_COL_RONDA", &"asalto": "REC_COL_ETAPA",
		&"caceria": "HANGAR_MISION"}[_tabla])).to_upper()
	_col_puntaje.text = tr("REC_COL_TIEMPO") if _tabla == &"caceria" else tr("REC_COL_PUNTAJE")
	_refrescar_tabla()
	_enlazar_foco_records()


func pedir_iniciales(dificultad: StringName, puesto: int, tabla: StringName = &"arcade") -> void:
	_pendiente_dif = dificultad
	_pendiente_pos = puesto
	_pendiente_tabla = tabla
	elegir_tabla(tabla)
	_seleccionar_dificultad(dificultad)
	var p: Dictionary = Guardado.datos["progreso"]
	var base: String = String(p.get("iniciales", "VZ0"))
	if not Progreso.iniciales_validas(base):
		base = "VZ0"
	_sincronizar_ruedas_desde_texto(base)
	_entrada_edit.text = base
	_aviso_iniciales.text = ""
	_modal.visible = true
	TemaUI.aparecer(_modal, 0.0, Vector2(0.0, 12.0), 0.18)
	if Dispositivos.tipo_actual == Dispositivos.TECLADO:
		_entrada_edit.grab_focus()
	else:
		_foco_iniciales.grab_focus()


func _rotar_letra(pos_l: int, delta_idx: int) -> void:
	_indices_letras[pos_l] = posmod(_indices_letras[pos_l] + delta_idx, ALFABETO.length())
	_letras_lbl[pos_l].text = ALFABETO[_indices_letras[pos_l]]
	var texto: String = ""
	for i: int in range(3):
		texto += ALFABETO[_indices_letras[i]]
	_entrada_edit.text = texto


func _al_escribir_iniciales(nuevo: String) -> void:
	var mayus: String = nuevo.to_upper()
	if mayus != nuevo:
		_entrada_edit.text = mayus
		_entrada_edit.caret_column = mayus.length()
	if mayus.length() == 3:
		_sincronizar_ruedas_desde_texto(mayus)


func _sincronizar_ruedas_desde_texto(texto: String) -> void:
	var limpio: String = Progreso.limpiar_iniciales(texto)
	if limpio.is_empty():
		return
	for i: int in range(3):
		var idx: int = ALFABETO.find(limpio[i])
		if idx >= 0:
			_indices_letras[i] = idx
			_letras_lbl[i].text = limpio[i]


func _confirmar_iniciales() -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	if not Progreso.poner_iniciales_modo(p, _pendiente_tabla, _pendiente_dif, _pendiente_pos, _entrada_edit.text):
		Sonido.efecto(&"ui_error")
		_aviso_iniciales.text = tr("REC_INICIALES_ERR")
		return
	Guardado.guardar()
	_modal.visible = false
	_refrescar_tabla()
	_pendiente_pos = -1
	_btn_volver.grab_focus()


func _unhandled_input(evento: InputEvent) -> void:
	var paso: int = NavMenu.paso_pestana(evento)
	if paso != 0 and not _modal.visible:
		Sonido.efecto(&"ui_mover")
		elegir_tabla(NavMenu.ciclar(TABLAS, _tabla, paso))
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		if _modal.visible:
			_modal.visible = false
			_btn_volver.grab_focus()
		else:
			volver.emit()
		get_viewport().set_input_as_handled()
