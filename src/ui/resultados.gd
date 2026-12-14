class_name Resultados
extends CanvasLayer
## Pantalla de resultados (GDD §8, rehecha en la fase 13). Secuencia: la escena se desenfoca; cartel cinematográfico
## "MISIÓN COMPLETADA / FALLIDA" que entra grande y sube a cabecera; el panel entra y el desglose aparece fila a fila
## contando con tics; el TOTAL cuenta con destello; la medalla (dibujada, no texto) cae con rebote, destello, onda,
## chispas y sonido según su tipo; las insignias entran una a una; los créditos ganados cuentan; el récord late.
## Aceptar durante la animación la completa; con todo a la vista, Aceptar continúa. Sin pantalla todo queda en su
## valor final al instante. Conserva `mostrar()`, `texto()` y `_texto` (pruebas de test_hangar y test_menus).

signal continuar
signal reintentar
signal ir_hangar

const FILAS: Array[String] = ["combate", "jefe", "tiempo", "salud", "exploracion"]
const COLOR_ORO: Color = Color(1.0, 0.8, 0.26)
const COLOR_PLATA: Color = Color(0.8, 0.87, 0.95)
const COLOR_BRONCE: Color = Color(0.9, 0.53, 0.27)

var _texto: Label
var _raiz: Control
var _velo: ColorRect
var _cabecera: Control
var _panel: PanelContainer
var _mision_lbl: Label
var _titulo_lbl: Label
var _filas_desglose: Dictionary = {}
var _filas_caja: Dictionary = {}
var _mult_lbl: Label
var _mult_fila: Control
var _total_lbl: Label
var _total_fila: Control
var _medalla: MedallaUI
var _medalla_lbl: Label
var _insignias: HFlowContainer
## v1.2: armas conseguidas en la partida (tarjeta con rareza, estadísticas y "Equípala en el hangar").
var _armas_caja: VBoxContainer
var _exploracion: HBoxContainer
var _creditos_caja: Control
var _creditos_lbl: Label
var _extra_lbl: Label
var _record_badge: PanelContainer
var _pie: HBoxContainer
var _btn_continuar: Button
var _btn_reintentar: Button
var _btn_hangar: Button
var _tween: Tween = null
var _animando: bool = false
var _datos: Dictionary = {}
var _cab_t: float = 0.0
var _completada: bool = true
var _medalla_id: String = ""


func _ready() -> void:
	RepetidorStick.instalar()
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()


func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = TemaUI.obtener()
	add_child(_raiz)

	_velo = TemaUI.velo_desenfoque(0.6)
	_raiz.add_child(_velo)

	_texto = Label.new()
	_texto.visible = false
	_raiz.add_child(_texto)

	# Cabecera cinematográfica (dibujada): título grande que entra en el centro y sube.
	_cabecera = Control.new()
	_cabecera.name = "Cabecera"
	_cabecera.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cabecera.draw.connect(_dibujar_cabecera)
	_raiz.add_child(_cabecera)
	_mision_lbl = Label.new()
	_mision_lbl.visible = false
	_raiz.add_child(_mision_lbl)
	_titulo_lbl = Label.new()
	_titulo_lbl.visible = false
	_raiz.add_child(_titulo_lbl)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_top", 196)
	margen.add_theme_constant_override("margin_bottom", 56)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(margen)
	var centro: CenterContainer = CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_child(centro)

	var columna: VBoxContainer = VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	centro.add_child(columna)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1080.0, 0.0)
	var estilo: CajaHolo = TemaUI.caja(Color(0.025, 0.05, 0.09, 0.9), TemaUI.CIAN, 2, 12, 34, 26)
	estilo.esquinas = CajaHolo.SI | CajaHolo.ID
	_panel.add_theme_stylebox_override("panel", estilo)
	columna.add_child(_panel)

	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 34)
	_panel.add_child(cuerpo)

	# --- Izquierda: desglose ---
	var izq: VBoxContainer = VBoxContainer.new()
	izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izq.add_theme_constant_override("separation", 6)
	cuerpo.add_child(izq)
	izq.add_child(TemaUI.seccion(Label.new(), 15, TemaUI.CIAN))
	(izq.get_child(0) as Label).text = tr("RES_DESGLOSE")
	izq.add_child(TemaUI.subrayado(TemaUI.CIAN, 200.0))
	_filas_desglose.clear()
	_filas_caja.clear()
	for clave: String in FILAS:
		var fila: HBoxContainer = _fila(izq, tr("RES_FILA_" + clave.to_upper()), 21, TemaUI.TITANIO)
		_filas_desglose[clave] = fila.get_child(2) as Label
		_filas_caja[clave] = fila
	_mult_fila = _fila(izq, tr("RES_FILA_MULT"), 19, TemaUI.TEXTO_TENUE)
	_mult_lbl = _mult_fila.get_child(2) as Label
	var sep: Control = TemaUI.subrayado(Color(TemaUI.CIAN.r, TemaUI.CIAN.g, TemaUI.CIAN.b, 0.5), 200.0)
	izq.add_child(sep)
	_total_fila = _fila(izq, tr("RES_FILA_TOTAL"), 44, TemaUI.CIAN)
	_total_lbl = _total_fila.get_child(2) as Label
	(_total_fila.get_child(0) as Label).add_theme_font_size_override("font_size", 22)
	(_total_fila.get_child(0) as Label).add_theme_color_override("font_color", TemaUI.CIAN)
	_total_lbl.add_theme_color_override("font_shadow_color", Color(TemaUI.CIAN.r, TemaUI.CIAN.g, TemaUI.CIAN.b, 0.35))
	_total_lbl.add_theme_constant_override("shadow_outline_size", 12)
	_total_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_total_lbl.add_theme_constant_override("shadow_offset_y", 0)
	_exploracion = HBoxContainer.new()
	_exploracion.add_theme_constant_override("separation", 8)
	izq.add_child(_exploracion)

	# Separador vertical luminoso.
	var linea_v: ColorRect = ColorRect.new()
	linea_v.custom_minimum_size = Vector2(1.0, 0.0)
	linea_v.color = Color(TemaUI.CIAN.r, TemaUI.CIAN.g, TemaUI.CIAN.b, 0.28)
	cuerpo.add_child(linea_v)

	# --- Derecha: medalla, insignias y créditos ---
	var der: VBoxContainer = VBoxContainer.new()
	der.custom_minimum_size = Vector2(380.0, 0.0)
	der.add_theme_constant_override("separation", 10)
	cuerpo.add_child(der)
	var tit_med: Label = TemaUI.seccion(Label.new(), 15, TemaUI.CIAN)
	tit_med.text = tr("RES_MEDALLA_TIT")
	tit_med.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	der.add_child(tit_med)
	_medalla = MedallaUI.new()
	_medalla.custom_minimum_size = Vector2(0.0, 220.0)
	der.add_child(_medalla)
	_medalla_lbl = TemaUI.titulo(Label.new(), 26, TemaUI.TEXTO_TENUE)
	_medalla_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	der.add_child(_medalla_lbl)
	_insignias = HFlowContainer.new()
	_insignias.alignment = FlowContainer.ALIGNMENT_CENTER
	_insignias.add_theme_constant_override("h_separation", 8)
	_insignias.add_theme_constant_override("v_separation", 6)
	der.add_child(_insignias)
	_armas_caja = VBoxContainer.new()
	_armas_caja.name = "ArmasObtenidas"
	_armas_caja.add_theme_constant_override("separation", 6)
	_armas_caja.visible = false
	der.add_child(_armas_caja)
	var hueco: Control = Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	der.add_child(hueco)
	var caja_cr: PanelContainer = PanelContainer.new()
	var est_cr: CajaHolo = TemaUI.caja(Color(0.02, 0.1, 0.07, 0.85), TemaUI.VERDE, 1, 6, 16, 10)
	est_cr.lineas = true
	caja_cr.add_theme_stylebox_override("panel", est_cr)
	der.add_child(caja_cr)
	var fila_cr: HBoxContainer = HBoxContainer.new()
	caja_cr.add_child(fila_cr)
	var cr_tit: Label = TemaUI.seccion(Label.new(), 14, TemaUI.VERDE)
	cr_tit.text = tr("RES_CREDITOS_TIT")
	cr_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr_tit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila_cr.add_child(cr_tit)
	_creditos_lbl = TemaUI.cifra(Label.new(), 30, TemaUI.VERDE)
	fila_cr.add_child(_creditos_lbl)
	_creditos_caja = caja_cr

	# Récord: placa dorada sobre la esquina del panel.
	_record_badge = PanelContainer.new()
	_record_badge.visible = false
	var est_rec: CajaHolo = TemaUI.caja(Color(0.2, 0.14, 0.0, 0.95), TemaUI.AMARILLO, 2, 6, 16, 6)
	_record_badge.add_theme_stylebox_override("panel", est_rec)
	var rec_lbl: Label = TemaUI.titulo(Label.new(), 19, TemaUI.AMARILLO)
	rec_lbl.text = "★ " + tr("RES_NUEVO_RECORD")
	_record_badge.add_child(rec_lbl)
	_record_badge.top_level = true
	_raiz.add_child(_record_badge)

	_extra_lbl = Label.new()
	_extra_lbl.add_theme_font_size_override("font_size", 17)
	_extra_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO)
	_extra_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(_extra_lbl)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.add_theme_constant_override("separation", 12)
	columna.add_child(pie)
	_pie = pie
	var ayuda: IconosEntrada = IconosEntrada.aviso(&"ui_accept", "RES_BTN_CONTINUAR")
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(ayuda)

	_btn_hangar = Button.new()
	_btn_hangar.text = tr("RES_BTN_HANGAR")
	_btn_hangar.custom_minimum_size = Vector2(170.0, 48.0)
	TemaUI.conectar_sonido_boton(_btn_hangar, &"ui_volver")
	_btn_hangar.pressed.connect(func() -> void: ir_hangar.emit())
	pie.add_child(_btn_hangar)

	_btn_reintentar = Button.new()
	_btn_reintentar.text = tr("RES_BTN_REINTENTAR")
	_btn_reintentar.custom_minimum_size = Vector2(180.0, 48.0)
	TemaUI.conectar_sonido_boton(_btn_reintentar)
	_btn_reintentar.pressed.connect(func() -> void: reintentar.emit())
	pie.add_child(_btn_reintentar)

	_btn_continuar = Button.new()
	_btn_continuar.text = tr("RES_BTN_CONTINUAR")
	_btn_continuar.custom_minimum_size = Vector2(220.0, 48.0)
	TemaUI.boton_principal(_btn_continuar, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_continuar)
	_btn_continuar.pressed.connect(func() -> void: continuar.emit())
	pie.add_child(_btn_continuar)

	TemaUI.encadenar_foco_horizontal([_btn_hangar, _btn_reintentar, _btn_continuar])


## Fila del desglose: nombre (mayúsculas pequeñas, tenue) · puntos guía · valor (cifra a la derecha).
## v1.4: nota bajo los créditos que no cambia los botones (lo que costaron las naves perdidas en campaña).
func poner_nota(texto_nota: String) -> void:
	if texto_nota.is_empty() or _extra_lbl == null:
		return
	_extra_lbl.visible = true
	_extra_lbl.text = texto_nota
	_extra_lbl.add_theme_color_override("font_color", TemaUI.NARANJA)


func _fila(padre: VBoxContainer, nombre: String, tam: int, col: Color) -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	padre.add_child(fila)
	var lbl: Label = TemaUI.seccion(Label.new(), 16, TemaUI.TEXTO_TENUE)
	lbl.text = nombre
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(lbl)
	var guia: Control = Control.new()
	guia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guia.draw.connect(func() -> void:
		var y: float = guia.size.y * 0.62
		var x: float = 6.0
		while x < guia.size.x - 6.0:
			guia.draw_rect(Rect2(x, y, 2.0, 2.0), Color(TemaUI.CIAN.r, TemaUI.CIAN.g, TemaUI.CIAN.b, 0.22))
			x += 7.0
	)
	fila.add_child(guia)
	var valor: Label = TemaUI.cifra(Label.new(), tam, col)
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(valor)
	return fila


## `creditos`: desglose de Progreso.registrar ({} si no aplica). `extra`: líneas propias del modo (arcade/extra).
func mostrar(r: Dictionary, creditos: Dictionary, extra: String, nuevo_record: bool = false) -> void:
	_texto.text = texto(r, creditos, extra)
	_datos = {"r": r, "creditos": creditos, "record": nuevo_record}
	_completada = bool(r.get("completada", false))
	var ficha: Dictionary = DatosCampana.ficha(StringName(String(r.get("mision", "prueba"))))
	_mision_lbl.text = tr(String(ficha["nombre"]))
	_titulo_lbl.text = tr("RES_COMPLETADA" if _completada else "RES_FALLIDA")
	var acento: Color = TemaUI.VERDE if _completada else TemaUI.ROJO
	_titulo_lbl.add_theme_color_override("font_color", acento)
	var estilo: CajaHolo = _panel.get_theme_stylebox("panel") as CajaHolo
	if estilo != null:
		estilo.border_color = TemaUI.CIAN if _completada else TemaUI.ROJO.lerp(TemaUI.NARANJA, 0.3)

	var d: Dictionary = r.get("desglose", {})
	_mult_lbl.text = "×%s" % ("%.2f" % float(d.get("multiplicador", 1.0)))
	_medalla_id = String(r.get("medalla", ""))
	_medalla.configurar(_medalla_id, "as" in (r.get("insignias", []) as Array))
	_medalla_lbl.text = tr("MEDALLA_" + _medalla_id.to_upper()) if not _medalla_id.is_empty() else tr("RES_SIN_MEDALLA")
	_medalla_lbl.add_theme_color_override("font_color", color_medalla(_medalla_id))
	_medalla_lbl.add_theme_color_override("font_shadow_color", Color(color_medalla(_medalla_id), 0.35))

	for hijo: Node in _insignias.get_children():
		hijo.queue_free()
	for ins: Variant in (r.get("insignias", []) as Array):
		_insignias.add_child(_chip_insignia(String(ins)))
	_llenar_armas_obtenidas(r)
	for hijo2: Node in _exploracion.get_children():
		hijo2.queue_free()
	_exploracion.add_child(_chip_dato(tr("RES_NUCLEOS"), "%d/%d" % [(r.get("nucleos", []) as Array).size(), DatosCampana.NUCLEOS_POR_MISION], TemaUI.AMARILLO))
	_exploracion.add_child(_chip_dato(tr("RES_SECRETOS"), str((r.get("secretos", []) as Array).size()), TemaUI.CIAN))
	_exploracion.add_child(_chip_dato(tr("RES_OPCIONALES"), str((r.get("opcionales", []) as Array).size()), TemaUI.VERDE))
	_exploracion.add_child(_chip_dato(tr("RES_RESCATES"), str((r.get("rescates", []) as Array).size()), TemaUI.TITANIO))

	_creditos_caja.visible = not creditos.is_empty()
	_extra_lbl.visible = not extra.is_empty()
	_extra_lbl.text = extra
	_btn_reintentar.visible = extra.is_empty()
	_btn_continuar.grab_focus()
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_completar(false)
		return
	_animar()


## Lista de las armas halladas en la partida (r["armas_halladas"]): una tarjeta por arma, con su rareza y estadísticas.
func _llenar_armas_obtenidas(r: Dictionary) -> void:
	for hijo: Node in _armas_caja.get_children():
		_armas_caja.remove_child(hijo)
		hijo.queue_free()
	var ids: Array[StringName] = []
	for arma_id: Variant in (r.get("armas_halladas", []) as Array):
		var id: StringName = StringName(String(arma_id))
		if DatosRareza.existe(id) and not id in ids:
			ids.append(id)
	_armas_caja.visible = not ids.is_empty()
	if ids.is_empty():
		return
	var tit: Label = TemaUI.seccion(Label.new(), 13, TemaUI.TEXTO_TENUE)
	tit.text = tr("RES_ARMAS_OBTENIDAS")
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_armas_caja.add_child(tit)
	var datos: Dictionary = Juego.datos_nave()
	for i: int in range(mini(ids.size(), 3)):
		_armas_caja.add_child(FichaEquipo.tarjeta_arma(ids[i], datos, false))


func _chip_insignia(id: String) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.16, 0.12, 0.0, 0.9), TemaUI.AMARILLO, 1, 4, 12, 5))
	var lbl: Label = TemaUI.seccion(Label.new(), 14, TemaUI.AMARILLO)
	var clave: String = "INSIGNIA_" + id.to_upper()
	var txt: String = tr(clave)
	lbl.text = "★ " + (txt if txt != clave else id.capitalize())
	chip.add_child(lbl)
	return chip


func _chip_dato(nombre: String, valor: String, col: Color) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.03, 0.06, 0.1, 0.75), Color(col.r, col.g, col.b, 0.45), 1, 4, 10, 5))
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	chip.add_child(fila)
	var v: Label = TemaUI.cifra(Label.new(), 16, col)
	v.text = valor
	fila.add_child(v)
	var n: Label = TemaUI.seccion(Label.new(), 12, TemaUI.TEXTO_TENUE)
	n.text = nombre
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(n)
	return chip


# --- Animación ------------------------------------------------------------------------------------------------------

func animando() -> bool:
	return _animando


func _animar() -> void:
	_animando = true
	var r: Dictionary = _datos["r"] as Dictionary
	var d: Dictionary = r.get("desglose", {})
	TemaUI.animar_velo(_velo, 0.45)
	Sonido.efecto(&"ui_cartel_mision" if _completada else &"ui_derribado")
	_cab_t = 0.0
	_panel.modulate.a = 0.0
	_pie.modulate.a = 0.0
	_extra_lbl.modulate.a = 0.0
	for clave: String in FILAS:
		(_filas_caja[clave] as Control).modulate.a = 0.0
		(_filas_desglose[clave] as Label).text = "0"
	_mult_fila.modulate.a = 0.0
	_total_fila.modulate.a = 0.0
	_total_lbl.text = "0"
	_exploracion.modulate.a = 0.0
	_medalla.modulate.a = 0.0
	_medalla_lbl.modulate.a = 0.0
	for chip: Node in _insignias.get_children():
		(chip as Control).modulate.a = 0.0
	_creditos_caja.modulate.a = 0.0
	_creditos_lbl.text = "+0"
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	# 0 → 1,25 s: cartel en el centro que sube a cabecera.
	_tween.tween_method(_fijar_cabecera, 0.0, 1.0, 1.25)
	_tween.parallel().tween_callback(_aparecer_panel).set_delay(0.85)
	# Filas del desglose, una a una.
	for i: int in range(FILAS.size()):
		var clave_f: String = FILAS[i]
		_tween.tween_callback(_entrar_fila.bind(_filas_caja[clave_f] as Control))
		_tween.tween_method(_contar_lbl.bind(_filas_desglose[clave_f] as Label, "%s"), 0.0, float(d.get(clave_f, 0)), 0.2)
	_tween.tween_callback(_entrar_fila.bind(_mult_fila))
	_tween.tween_interval(0.12)
	_tween.tween_callback(_entrar_fila.bind(_total_fila))
	_tween.tween_method(_contar_lbl.bind(_total_lbl, "%s"), 0.0, float(r.get("puntaje", 0)), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_fin_total)
	_tween.tween_callback(_entrar_fila.bind(_exploracion))
	_tween.tween_interval(0.15)
	_tween.tween_callback(_soltar_medalla)
	_tween.tween_interval(0.55)
	for chip2: Node in _insignias.get_children():
		_tween.tween_callback(_entrar_insignia.bind(chip2 as Control))
		_tween.tween_interval(0.16)
	if _creditos_caja.visible:
		_tween.tween_callback(_entrar_fila.bind(_creditos_caja))
		_tween.tween_method(_contar_lbl.bind(_creditos_lbl, "+%s CR"), 0.0, float((_datos["creditos"] as Dictionary).get("total", 0)), 0.6)
		_tween.tween_callback(func() -> void: Sonido.efecto(&"ui_comprar"))
	_tween.tween_callback(_entrar_fila.bind(_extra_lbl))
	_tween.tween_callback(_mostrar_record)
	_tween.tween_callback(func() -> void: _animando = false)


func _fijar_cabecera(v: float) -> void:
	_cab_t = v
	_cabecera.queue_redraw()


func _aparecer_panel() -> void:
	TemaUI.aparecer(_panel, 0.0, Vector2(0.0, 26.0), 0.4)
	TemaUI.aparecer(_pie, 0.15, Vector2(0.0, 12.0), 0.35)


func _entrar_fila(nodo: Control) -> void:
	if not is_instance_valid(nodo):
		return
	nodo.modulate = Color(1.6, 1.8, 2.0, 0.0)
	var tw: Tween = nodo.create_tween().set_parallel(true)
	tw.tween_property(nodo, "modulate", Color.WHITE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sonido.efecto(&"ui_mover")


func _contar_lbl(valor: float, etiqueta: Label, formato: String) -> void:
	if not is_instance_valid(etiqueta):
		return
	var nuevo: String = formato % PanelesHud._miles(roundi(valor))
	if nuevo != etiqueta.text:
		etiqueta.text = nuevo
		Sonido.efecto(&"ui_conteo")


func _fin_total() -> void:
	Sonido.efecto(&"ui_conteo_fin")
	_total_lbl.pivot_offset = _total_lbl.size * Vector2(1.0, 0.5)
	_total_lbl.scale = Vector2(1.18, 1.18)
	_total_lbl.modulate = Color(1.8, 2.0, 2.0)
	var tw: Tween = _total_lbl.create_tween().set_parallel(true)
	tw.tween_property(_total_lbl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_total_lbl, "modulate", Color.WHITE, 0.45)


func _soltar_medalla() -> void:
	_medalla.modulate.a = 1.0
	_medalla.soltar()
	var tw: Tween = _medalla_lbl.create_tween()
	tw.tween_interval(0.32)
	tw.tween_property(_medalla_lbl, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_callback(_sonar_medalla)


func _sonar_medalla() -> void:
	var insignias: Array = (_datos["r"] as Dictionary).get("insignias", []) as Array
	if "as" in insignias:
		Sonido.efecto(&"medalla_as")
	elif _medalla_id == "oro":
		Sonido.efecto(&"medalla_oro")
	elif _medalla_id == "plata":
		Sonido.efecto(&"medalla_plata")
	elif _medalla_id == "bronce":
		Sonido.efecto(&"medalla_bronce")
	if not _medalla_id.is_empty():
		Sonido.efecto(&"ui_medalla_impacto")


func _entrar_insignia(chip: Control) -> void:
	if not is_instance_valid(chip):
		return
	chip.pivot_offset = chip.size * 0.5
	chip.scale = Vector2(1.5, 1.5)
	chip.modulate = Color(2.0, 2.0, 1.4, 0.0)
	var tw: Tween = chip.create_tween().set_parallel(true)
	tw.tween_property(chip, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(chip, "modulate", Color.WHITE, 0.3)
	Sonido.efecto(&"ui_insignia")


func _mostrar_record() -> void:
	if not bool(_datos.get("record", false)):
		return
	_colocar_record()
	_record_badge.visible = true
	if DisplayServer.get_name() == "headless":
		return
	_record_badge.pivot_offset = _record_badge.size * 0.5
	_record_badge.scale = Vector2(1.6, 1.6)
	var tw: Tween = _record_badge.create_tween()
	tw.tween_property(_record_badge, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		var latido: Tween = _record_badge.create_tween().set_loops()
		latido.tween_property(_record_badge, "modulate", Color(1.35, 1.3, 1.0), 0.6).set_trans(Tween.TRANS_SINE)
		latido.tween_property(_record_badge, "modulate", Color.WHITE, 0.6).set_trans(Tween.TRANS_SINE)
	)
	Sonido.efecto(&"medalla_oro")


func _colocar_record() -> void:
	var r_panel: Rect2 = _panel.get_global_rect()
	_record_badge.reset_size()
	_record_badge.global_position = Vector2(r_panel.end.x - _record_badge.size.x + 10.0, r_panel.position.y - _record_badge.size.y * 0.5)


## Deja todo en su valor final (Aceptar durante la animación, o sin pantalla).
func _completar(con_sonido: bool = true) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_animando = false
	var r: Dictionary = _datos.get("r", {}) as Dictionary
	var d: Dictionary = r.get("desglose", {})
	_cab_t = 1.0
	_cabecera.queue_redraw()
	if _velo.material is ShaderMaterial:
		(_velo.material as ShaderMaterial).set_shader_parameter(&"fuerza", 1.0)
	for clave: String in FILAS:
		(_filas_caja[clave] as Control).modulate = Color.WHITE
		(_filas_desglose[clave] as Label).text = PanelesHud._miles(int(d.get(clave, 0)))
	for nodo: Control in [_panel, _pie, _mult_fila, _total_fila, _exploracion, _medalla_lbl, _creditos_caja, _extra_lbl]:
		nodo.modulate = Color.WHITE
	_total_lbl.text = PanelesHud._miles(int(r.get("puntaje", 0)))
	_total_lbl.scale = Vector2.ONE
	_creditos_lbl.text = "+%s CR" % PanelesHud._miles(int((_datos.get("creditos", {}) as Dictionary).get("total", 0)))
	for chip: Node in _insignias.get_children():
		(chip as Control).modulate = Color.WHITE
		(chip as Control).scale = Vector2.ONE
	_medalla.modulate.a = 1.0
	_medalla.fijar_final()
	if con_sonido:
		Sonido.efecto(&"ui_conteo_fin")
	if bool(_datos.get("record", false)):
		_record_badge.visible = true
		if is_inside_tree():
			_colocar_record.call_deferred()


func medalla_mostrada() -> String:
	return _medalla_id


func _input(evento: InputEvent) -> void:
	if _animando and (evento.is_action_pressed(&"ui_accept") or evento.is_action_pressed(&"ui_cancel")):
		_completar()
		get_viewport().set_input_as_handled()
	elif not _animando and visible and evento.is_action_pressed(&"ui_cancel") and _btn_hangar != null \
			and _btn_hangar.is_visible_in_tree() and not _btn_hangar.has_focus():
		# "Atrás" en resultados (Círculo / B / Esc): el foco va a "Hangar"; salir sigue pidiendo confirmar con Aceptar.
		_btn_hangar.grab_focus()
		get_viewport().set_input_as_handled()


# --- Cabecera cinematográfica ---------------------------------------------------------------------------------------

func _dibujar_cabecera() -> void:
	var tam: Vector2 = _cabecera.size
	if tam.x < 2.0:
		return
	var t: float = _cab_t
	var acento: Color = TemaUI.VERDE if _completada else TemaUI.ROJO
	# Entra en el centro (0..0,35), se queda, y sube a cabecera (0,6..1).
	var entra: float = 1.0 - pow(1.0 - clampf(t / 0.3, 0.0, 1.0), 3.0)
	var sube: float = clampf((t - 0.55) / 0.45, 0.0, 1.0)
	sube = sube * sube * (3.0 - 2.0 * sube)
	# Destino: justo encima del panel (ya maquetado), sin hueco muerto entre cabecera y contenido.
	var destino: float = 150.0
	if _panel.size.y > 10.0:
		destino = maxf(96.0, _panel.get_global_rect().position.y - 82.0)
	var y: float = lerpf(tam.y * 0.45, destino, sube)
	var f_tit: int = roundi(lerpf(76.0, 48.0, sube))
	var fuente: Font = TemaUI.fuente_titulo()
	var titulo: String = _titulo_lbl.text.to_upper()
	var ancho: float = fuente.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tit).x
	var semi: float = (ancho * 0.5 + 260.0) * entra
	var alto: float = lerpf(150.0, 104.0, sube)
	var fondo: Color = Color(acento.r * 0.05, acento.g * 0.07, acento.b * 0.07 + 0.02, 0.75 * entra)
	var nada: Color = Color(fondo.r, fondo.g, fondo.b, 0.0)
	var cx: float = tam.x * 0.5
	for lado: float in [-1.0, 1.0]:
		var xb: float = cx + lado * semi
		_cabecera.draw_polygon(PackedVector2Array([Vector2(cx, y - alto * 0.5), Vector2(xb, y - alto * 0.5), Vector2(xb, y + alto * 0.5), Vector2(cx, y + alto * 0.5)]),
			PackedColorArray([fondo, nada, nada, fondo]))
		for y_f: float in [y - alto * 0.5, y + alto * 0.5]:
			_cabecera.draw_polygon(PackedVector2Array([Vector2(cx, y_f - 1.2), Vector2(xb, y_f - 1.2), Vector2(xb, y_f + 1.2), Vector2(cx, y_f + 1.2)]),
				PackedColorArray([acento, Color(acento, 0.0), Color(acento, 0.0), acento]))
	var a_txt: float = clampf((t - 0.05) / 0.25, 0.0, 1.0)
	var golpe: float = 1.0 + 0.25 * (1.0 - entra)
	_cabecera.draw_set_transform(Vector2(cx, y), 0.0, Vector2(golpe, golpe))
	var base: Vector2 = Vector2(-ancho * 0.5, float(f_tit) * 0.34)
	_cabecera.draw_string_outline(fuente, base, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tit, 18, Color(acento, 0.18 * a_txt))
	_cabecera.draw_string_outline(fuente, base, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tit, 4, Color(0.0, 0.02, 0.04, 0.9 * a_txt))
	_cabecera.draw_string(fuente, base, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tit, Color(acento.lightened(0.35), a_txt))
	_cabecera.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Nombre de la misión arriba, con tracking.
	var nombre: String = _mision_lbl.text.to_upper()
	var f_n: int = 17
	var ancho_n: float = fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, f_n).x
	var y_n: float = y - float(f_tit) * 0.62 - 10.0
	_cabecera.draw_string(fuente, Vector2(cx - ancho_n * 0.5, y_n), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, f_n, Color(TemaUI.TEXTO_TENUE, a_txt))
	# Barrido de luz al entrar.
	var fase: float = (t - 0.12) / 0.4
	if fase >= 0.0 and fase <= 1.0:
		var bx: float = lerpf(cx - ancho * 0.6, cx + ancho * 0.6, fase)
		EstiloHud.barrido(_cabecera, bx, y - float(f_tit) * 0.62, y + float(f_tit) * 0.5, 70.0, float(f_tit) * 0.45,
			0.22 * (1.0 - absf(fase - 0.5) * 2.0))


static func color_medalla(medalla: String) -> Color:
	match medalla:
		"oro":
			return COLOR_ORO
		"plata":
			return COLOR_PLATA
		"bronce":
			return COLOR_BRONCE
		_:
			return TemaUI.TEXTO_TENUE


static func _color_medalla(medalla: String) -> Color:
	return color_medalla(medalla)


static func texto(r: Dictionary, creditos: Dictionary, extra: String) -> String:
	var lineas: PackedStringArray = []
	var ficha: Dictionary = DatosCampana.ficha(StringName(String(r.get("mision", "prueba"))))
	lineas.append(TranslationServer.translate(String(ficha["nombre"])))
	lineas.append(TranslationServer.translate("RES_COMPLETADA" if bool(r.get("completada", false)) else "RES_FALLIDA"))
	lineas.append("")
	var d: Dictionary = r.get("desglose", {})
	for clave: String in FILAS:
		lineas.append(TranslationServer.translate("RES_" + clave.to_upper()) % int(d.get(clave, 0)))
	lineas.append(TranslationServer.translate("RES_MULTIPLICADOR") % ("%.2f" % float(d.get("multiplicador", 1.0))))
	lineas.append(TranslationServer.translate("RES_TOTAL") % int(r.get("puntaje", 0)))
	var medalla: String = String(r.get("medalla", ""))
	lineas.append(TranslationServer.translate("RES_MEDALLA") % TranslationServer.translate(
		"MEDALLA_" + (medalla.to_upper() if not medalla.is_empty() else "NINGUNA")))
	var insignias: PackedStringArray = []
	for insignia: Variant in r.get("insignias", []):
		insignias.append(TranslationServer.translate("INSIGNIA_" + String(insignia).to_upper()))
	if not insignias.is_empty():
		lineas.append(TranslationServer.translate("RES_INSIGNIAS") % ", ".join(insignias))
	lineas.append("")
	lineas.append(TranslationServer.translate("RES_EXPLORACION_DETALLE") % [(r.get("nucleos", []) as Array).size(),
		DatosCampana.NUCLEOS_POR_MISION, (r.get("secretos", []) as Array).size(), (r.get("opcionales", []) as Array).size(),
		(r.get("rescates", []) as Array).size()])
	if not creditos.is_empty():
		lineas.append(TranslationServer.translate("RES_CREDITOS") % int(creditos.get("total", 0)))
	if not extra.is_empty():
		lineas.append(extra)
	lineas.append("")
	lineas.append(TranslationServer.translate("RES_CONTINUAR" if extra.is_empty() else "RES_CONTINUAR_ARCADE"))
	return "\n".join(lineas)


## Medalla dibujada por código: cinta, disco con degradado, aro con marcas, estrella central y brillo. Al soltarla cae
## desde arriba con rebote; al tocar: destello, onda y chispas del color. Oro y As siguen con un brillo que recorre.
class MedallaUI:
	extends Control

	var medalla: String = ""
	var as_: bool = false
	var _t: float = 99.0
	var _chispas: Array[Dictionary] = []
	var _brillo_t: float = 0.0

	func configurar(id: String, es_as: bool) -> void:
		medalla = id
		as_ = es_as
		_t = 99.0
		queue_redraw()

	func soltar() -> void:
		_t = 0.0
		_chispas.clear()
		set_process(true)

	func fijar_final() -> void:
		_t = 99.0
		_chispas.clear()
		queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func _process(delta: float) -> void:
		var antes: float = _t
		_t += delta
		_brillo_t += delta
		if antes < 0.32 and _t >= 0.32 and not medalla.is_empty():
			_crear_chispas()
		var vivas: Array[Dictionary] = []
		for c: Dictionary in _chispas:
			c["p"] = (c["p"] as Vector2) + (c["v"] as Vector2) * delta
			c["v"] = (c["v"] as Vector2) * (1.0 - 2.2 * delta) + Vector2(0.0, 160.0 * delta)
			c["vida"] = float(c["vida"]) - delta
			if float(c["vida"]) > 0.0:
				vivas.append(c)
		_chispas = vivas
		queue_redraw()
		# Tras la caída solo sigue animando el brillo del oro/As (barato: un Control pequeño).
		if _t > 1.6 and _chispas.is_empty() and not (medalla == "oro" or as_):
			set_process(false)

	func _crear_chispas() -> void:
		var col: Color = Resultados.color_medalla(medalla)
		for k: int in range(28):
			var a: float = float(k) / 28.0 * TAU + 0.11 * float(k % 3)
			var vel: float = 180.0 + 140.0 * float((k * 37) % 11) / 10.0
			_chispas.append({"p": size * 0.5, "v": Vector2(cos(a), sin(a)) * vel, "vida": 0.5 + 0.4 * float((k * 13) % 7) / 6.0,
				"col": col.lightened(0.3 * float(k % 2))})

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.32
		var col: Color = Resultados.color_medalla(medalla)
		if medalla.is_empty():
			# Sin medalla: aro punteado apagado.
			for k: int in range(24):
				var a0: float = float(k) / 24.0 * TAU
				draw_arc(c, r, a0, a0 + TAU / 48.0, 4, Color(col, 0.5), 2.0, true)
			draw_line(c - Vector2(r * 0.3, 0.0), c + Vector2(r * 0.3, 0.0), Color(col, 0.6), 3.0)
			return
		# Caída: de arriba (y −120) a su sitio con rebote; escala 1,6 → 1.
		var u: float = clampf(_t / 0.32, 0.0, 1.0)
		var caida: float = 1.0 - u * u
		var rebote: float = 0.0
		if _t > 0.32 and _t < 0.7:
			rebote = sin((_t - 0.32) / 0.38 * PI) * 10.0 * (1.0 - (_t - 0.32) / 0.38)
		var desplaz: Vector2 = Vector2(0.0, -140.0 * caida - rebote)
		var esc: float = lerpf(1.0, 1.6, caida)
		var a_m: float = clampf(_t / 0.12, 0.0, 1.0)
		# Destello y onda al tocar.
		var tras: float = _t - 0.32
		if tras > 0.0 and tras < 0.8:
			var k_o: float = tras / 0.8
			draw_arc(c, r * (1.0 + k_o * 1.4), 0.0, TAU, 48, Color(col, (1.0 - k_o) * 0.8), 3.0 + 6.0 * (1.0 - k_o), true)
			draw_circle(c, r * (1.1 + 0.4 * k_o), Color(col.lightened(0.5), 0.35 * (1.0 - k_o)))
		# Rayos giratorios detrás (oro/As), muy suaves.
		if (medalla == "oro" or as_) and _t > 0.3:
			var giro: float = _brillo_t * 0.35
			for k2: int in range(12):
				var a2: float = giro + float(k2) * TAU / 12.0
				var p1: Vector2 = c + Vector2(cos(a2 - 0.07), sin(a2 - 0.07)) * r * 1.05
				var p2: Vector2 = c + Vector2(cos(a2), sin(a2)) * r * 1.38
				var p3: Vector2 = c + Vector2(cos(a2 + 0.07), sin(a2 + 0.07)) * r * 1.05
				draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Color(col, 0.1))
		draw_set_transform(c + desplaz, 0.0, Vector2(esc, esc))
		var o: Vector2 = Vector2.ZERO
		# Cinta detrás (dos bandas inclinadas).
		var cinta_c: Color = Color(0.0, 0.55, 0.75, a_m) if not as_ else Color(0.8, 0.12, 0.2, a_m)
		for lado: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([o + Vector2(lado * r * 0.15, -r * 0.2), o + Vector2(lado * r * 0.62, -r * 0.2),
				o + Vector2(lado * r * 0.95, r * 1.35), o + Vector2(lado * r * 0.62, r * 1.18), o + Vector2(lado * r * 0.45, r * 1.35)]), cinta_c)
			draw_line(o + Vector2(lado * r * 0.38, -r * 0.2), o + Vector2(lado * r * 0.72, r * 1.25), Color(1.0, 1.0, 1.0, 0.35 * a_m), 2.0)
		# Disco: aro exterior oscuro, aro de color, degradado por anillos, marcas.
		draw_circle(o, r * 1.04, Color(0.0, 0.0, 0.0, 0.55 * a_m))
		draw_circle(o, r, Color(col.darkened(0.45), a_m))
		for k3: int in range(6):
			var f: float = 1.0 - float(k3) * 0.12
			draw_circle(o + Vector2(-r * 0.05, -r * 0.05) * float(k3) * 0.2, r * 0.9 * f, Color(col.darkened(0.25 - float(k3) * 0.07), a_m))
		draw_arc(o, r * 0.93, 0.0, TAU, 56, Color(col.lightened(0.45), a_m), 2.5, true)
		draw_arc(o, r * 0.78, 0.0, TAU, 48, Color(col.darkened(0.4), 0.8 * a_m), 1.5, true)
		for k4: int in range(24):
			var a4: float = float(k4) / 24.0 * TAU
			draw_line(o + Vector2(cos(a4), sin(a4)) * r * 0.8, o + Vector2(cos(a4), sin(a4)) * r * 0.88, Color(col.lightened(0.3), 0.7 * a_m), 1.5)
		# Estrella central (5 puntas) con contorno.
		var estrella: PackedVector2Array = PackedVector2Array()
		for k5: int in range(10):
			var a5: float = -PI * 0.5 + float(k5) * PI / 5.0
			var rr: float = r * (0.52 if k5 % 2 == 0 else 0.22)
			estrella.append(o + Vector2(cos(a5), sin(a5)) * rr)
		draw_colored_polygon(estrella, Color(col.lightened(0.55), a_m))
		var cerrada: PackedVector2Array = estrella.duplicate()
		cerrada.append(estrella[0])
		draw_polyline(cerrada, Color(col.darkened(0.35), a_m), 2.0, true)
		if as_:
			# Alas del As a los lados del disco.
			for lado2: float in [-1.0, 1.0]:
				for k6: int in range(3):
					var y6: float = -r * 0.25 + float(k6) * r * 0.22
					draw_colored_polygon(PackedVector2Array([o + Vector2(lado2 * r * 0.98, y6), o + Vector2(lado2 * r * (1.55 - float(k6) * 0.14), y6 - r * 0.1),
						o + Vector2(lado2 * r * 0.98, y6 + r * 0.16)]), Color(col.lightened(0.2), 0.9 * a_m))
		# Brillo especular arriba a la izquierda y barrido que recorre el disco.
		draw_arc(o, r * 0.7, PI * 1.1, PI * 1.45, 16, Color(1.0, 1.0, 1.0, 0.45 * a_m), 4.0, true)
		var fase: float = fposmod(_brillo_t, 2.6) / 0.9
		if fase <= 1.0 and _t > 0.4:
			var bx: float = lerpf(-r, r, fase)
			draw_line(o + Vector2(bx - r * 0.3, r * 0.7), o + Vector2(bx + r * 0.3, -r * 0.7), Color(1.0, 1.0, 1.0, 0.28 * (1.0 - absf(fase - 0.5) * 2.0)), r * 0.16)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for ch: Dictionary in _chispas:
			var p: Vector2 = ch["p"] as Vector2
			var vida: float = float(ch["vida"])
			var cc: Color = ch["col"] as Color
			var s: float = 3.0 + 2.0 * vida
			draw_colored_polygon(PackedVector2Array([p + Vector2(0.0, -s), p + Vector2(s * 0.5, 0.0), p + Vector2(0.0, s), p + Vector2(-s * 0.5, 0.0)]),
				Color(cc, clampf(vida * 1.6, 0.0, 1.0)))
