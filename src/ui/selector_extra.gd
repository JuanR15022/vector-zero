class_name SelectorExtra
extends Control
## Modo extra (fase 9C): elige Infinito o Asalto, la dificultad y ve tu mejor marca de cada uno. El equipo (nave, armas,
## habilidad y estilo) es el del hangar. Navegable con teclado, ratón y mando.

signal jugar(modo: StringName)
signal abrir_records(modo: StringName)
signal volver

var _tarjetas: Dictionary = {}
var _dif_btns: Array[Button] = []
var _equipo_lbl: Label = null
var _btn_volver: Button = null
var _primero: Button = null
var _emblemas: Array[Control] = []
var _reloj: float = 0.0


func _ready() -> void:
	RepetidorStick.instalar()
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_construir()
	_refrescar()
	if _primero != null:
		_primero.grab_focus()


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["margin_left", "margin_right"]:
		margen.add_theme_constant_override(lado, 60)
	for lado: String in ["margin_top", "margin_bottom"]:
		margen.add_theme_constant_override(lado, 34)
	add_child(margen)
	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 18)
	margen.add_child(raiz)

	var titulo: Label = Label.new()
	titulo.text = tr("EXTRA_TITULO")
	TemaUI.titulo(titulo, 34)
	titulo.add_theme_color_override("font_color", TemaUI.CIAN)
	raiz.add_child(titulo)
	var sub: Label = Label.new()
	sub.text = tr("EXTRA_SUB")
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	raiz.add_child(sub)

	var fila_dif: HBoxContainer = HBoxContainer.new()
	fila_dif.add_theme_constant_override("separation", 8)
	raiz.add_child(fila_dif)
	var lbl_dif: Label = Label.new()
	lbl_dif.text = tr("HANGAR_DIFICULTAD") + ":"
	fila_dif.add_child(lbl_dif)
	var p: Dictionary = Guardado.datos["progreso"]
	for dif: StringName in DatosDificultad.ORDEN:
		var db: Button = Button.new()
		db.text = tr(String(DatosDificultad.nivel(dif)["nombre"]))
		db.custom_minimum_size = Vector2(130.0, 38.0)
		db.disabled = not Progreso.dificultad_disponible(p, dif)
		db.set_meta(&"dif", dif)
		TemaUI.conectar_sonido_boton(db)
		db.pressed.connect(_elegir_dificultad.bind(dif))
		fila_dif.add_child(db)
		_dif_btns.append(db)

	var tarjetas: HBoxContainer = HBoxContainer.new()
	tarjetas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tarjetas.add_theme_constant_override("separation", 28)
	raiz.add_child(tarjetas)
	var colores: Dictionary = {&"infinito": DatosRareza.color_rareza(&"epica"), &"asalto": TemaUI.NARANJA}
	var demora: float = 0.0
	for modo: StringName in DatosModoExtra.MODOS:
		var tarjeta: PanelContainer = _tarjeta(modo, colores[modo] as Color)
		tarjetas.add_child(tarjeta)
		TemaUI.aparecer(tarjeta, demora, Vector2(0.0, 24.0))
		demora += 0.08

	_equipo_lbl = Label.new()
	_equipo_lbl.add_theme_font_size_override("font_size", 15)
	_equipo_lbl.add_theme_color_override("font_color", TemaUI.TITANIO)
	raiz.add_child(_equipo_lbl)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)
	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(170.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)
	_enlazar_foco()


func _tarjeta(modo: StringName, color: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, color, 2, 10, 22, 18))
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	panel.add_child(caja)
	var d: Dictionary = DatosModoExtra.datos(modo)
	var nombre: Label = Label.new()
	nombre.text = tr(String(d["nombre"])).to_upper()
	nombre.add_theme_font_size_override("font_size", 30)
	nombre.add_theme_color_override("font_color", color)
	caja.add_child(nombre)
	# Emblema holográfico del modo (bucle de Infinito / ruta de 5 etapas del Asalto): ocupa el alto libre.
	var emblema: Control = Control.new()
	emblema.custom_minimum_size = Vector2(0.0, 150.0)
	emblema.size_flags_vertical = Control.SIZE_EXPAND_FILL
	emblema.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblema.draw.connect(_dibujar_emblema.bind(emblema, modo, color))
	caja.add_child(emblema)
	_emblemas.append(emblema)
	var desc: Label = Label.new()
	desc.text = tr(String(d["desc"]))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", TemaUI.TITANIO)
	caja.add_child(desc)
	var datos_fila: HBoxContainer = HBoxContainer.new()
	datos_fila.add_theme_constant_override("separation", 10)
	caja.add_child(datos_fila)
	for par: Array in _datos_modo(modo, d):
		datos_fila.add_child(_ficha_dato(String(par[0]), String(par[1]), color))
	var marca: Label = Label.new()
	marca.add_theme_font_size_override("font_size", 16)
	marca.add_theme_color_override("font_color", TemaUI.AMARILLO)
	caja.add_child(marca)
	var botones: HBoxContainer = HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	caja.add_child(botones)
	var b_jugar: Button = Button.new()
	b_jugar.text = tr("EXTRA_JUGAR")
	b_jugar.custom_minimum_size = Vector2(170.0, 46.0)
	TemaUI.boton_acento(b_jugar, color)
	TemaUI.conectar_sonido_boton(b_jugar)
	b_jugar.pressed.connect(func() -> void: jugar.emit(modo))
	botones.add_child(b_jugar)
	var b_rec: Button = Button.new()
	b_rec.text = tr("EXTRA_RECORDS")
	b_rec.custom_minimum_size = Vector2(160.0, 46.0)
	TemaUI.conectar_sonido_boton(b_rec)
	b_rec.pressed.connect(func() -> void: abrir_records.emit(modo))
	botones.add_child(b_rec)
	if _primero == null:
		_primero = b_jugar
	_tarjetas[modo] = [marca, b_jugar, b_rec, panel, color]
	for b: Button in [b_jugar, b_rec]:
		b.focus_entered.connect(_resaltar_tarjeta.bind(modo))
		b.mouse_entered.connect(_resaltar_tarjeta.bind(modo))
	return panel


## Datos clave del modo en fichas: vidas, jefes, comerciante y cartera inicial de la partida.
func _datos_modo(modo: StringName, d: Dictionary) -> Array:
	var jefe: String = tr("EXTRA_JEFE_CADA") % int(d.get("cada_jefe", 3))
	var tienda: String = tr("EXTRA_TIENDA_RONDAS")
	if modo == &"asalto":
		jefe = tr("EXTRA_JEFE_FINAL") % int(d.get("total_etapas", 5))
		var etapas: PackedStringArray = []
		for e: Variant in d.get("tiendas_tras_etapa", []):
			etapas.append(str(int(e)))
		tienda = tr("EXTRA_TIENDA_ETAPAS") % (" " + tr("EXTRA_Y") + " ").join(etapas)
	return [["EXTRA_DATO_VIDAS", str(int(d.get("vidas", 1)))], ["EXTRA_DATO_JEFE", jefe], ["EXTRA_DATO_TIENDA", tienda],
		["EXTRA_DATO_CARTERA", "%d cr" % int(DatosModoExtra.ECONOMIA["cartera_inicial"])]]


func _ficha_dato(clave: String, valor: String, color: Color) -> PanelContainer:
	var ficha: PanelContainer = PanelContainer.new()
	ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ficha.add_theme_stylebox_override("panel", TemaUI.caja(Color(color.r * 0.08, color.g * 0.1, color.b * 0.14, 0.9),
		Color(color.r, color.g, color.b, 0.45), 1, 5, 10, 6))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	ficha.add_child(v)
	var t: Label = Label.new()
	t.text = tr(clave).to_upper()
	t.add_theme_font_size_override("font_size", 12)
	t.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	v.add_child(t)
	var val: Label = Label.new()
	val.text = valor
	val.add_theme_font_size_override("font_size", 16)
	val.add_theme_color_override("font_color", TemaUI.TITANIO)
	v.add_child(val)
	return ficha


## La tarjeta con el foco (mando/teclado) o el ratón encima se enciende: borde grueso y fondo del color del modo.
func _resaltar_tarjeta(modo_activo: StringName) -> void:
	for modo: StringName in DatosModoExtra.MODOS:
		var t: Array = _tarjetas[modo] as Array
		var panel: PanelContainer = t[3] as PanelContainer
		var color: Color = t[4] as Color
		if modo == modo_activo:
			panel.add_theme_stylebox_override("panel", TemaUI.caja(Color(color.r * 0.07, color.g * 0.08, color.b * 0.13, 0.97), color, 3, 10, 22, 18))
		else:
			panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, Color(color.r, color.g, color.b, 0.5), 1, 10, 22, 18))


func _process(delta: float) -> void:
	_reloj += delta
	if DisplayServer.get_name() == "headless":
		return
	for e: Control in _emblemas:
		e.queue_redraw()


## Infinito: lemniscata con pulsos que la recorren. Asalto: 5 etapas unidas, la última es el jefe (rombo que late) y
## monedas ámbar donde llega el comerciante.
func _dibujar_emblema(lienzo: Control, modo: StringName, color: Color) -> void:
	var tam: Vector2 = lienzo.size
	if tam.x < 10.0 or tam.y < 10.0:
		return
	var c: Vector2 = tam * 0.5
	var tenue: Color = Color(color.r, color.g, color.b, 0.06)
	var paso: float = 26.0
	var x: float = fposmod(c.x, paso)
	while x < tam.x:
		lienzo.draw_line(Vector2(x, 0.0), Vector2(x, tam.y), tenue, 1.0)
		x += paso
	var y: float = fposmod(c.y, paso)
	while y < tam.y:
		lienzo.draw_line(Vector2(0.0, y), Vector2(tam.x, y), tenue, 1.0)
		y += paso
	if modo == &"infinito":
		var radio: float = minf(tam.x * 0.36, tam.y * 1.1)
		var pts: PackedVector2Array = []
		for i: int in range(97):
			pts.append(c + _lemniscata(TAU * float(i) / 96.0, radio))
		lienzo.draw_polyline(pts, Color(color.r, color.g, color.b, 0.18), 12.0, true)
		lienzo.draw_polyline(pts, color, 3.0, true)
		for k: int in range(3):
			var p: Vector2 = c + _lemniscata(fposmod(_reloj * 1.3 + float(k) * TAU / 3.0, TAU), radio)
			lienzo.draw_circle(p, 9.0, Color(color.r, color.g, color.b, 0.3))
			lienzo.draw_circle(p, 4.5, Color.WHITE)
		return
	var n: int = int(DatosModoExtra.ASALTO["total_etapas"])
	var ancho: float = minf(tam.x * 0.8, 520.0)
	var x0: float = c.x - ancho * 0.5
	var tiendas: Array = DatosModoExtra.ASALTO["tiendas_tras_etapa"] as Array
	lienzo.draw_line(Vector2(x0, c.y), Vector2(x0 + ancho, c.y), Color(color.r, color.g, color.b, 0.35), 3.0, true)
	lienzo.draw_line(Vector2(x0, c.y), Vector2(x0 + ancho * fposmod(_reloj * 0.35, 1.0), c.y), color, 3.0, true)
	var fuente: Font = ThemeDB.fallback_font
	for i: int in range(n):
		var px: float = x0 + ancho * float(i) / float(n - 1)
		var centro: Vector2 = Vector2(px, c.y)
		if i == n - 1:
			var r: float = 22.0 + 3.0 * sin(_reloj * 4.0)
			var rombo: PackedVector2Array = [centro + Vector2(0, -r), centro + Vector2(r, 0), centro + Vector2(0, r), centro + Vector2(-r, 0)]
			lienzo.draw_colored_polygon(rombo, Color(TemaUI.ROJO.r, TemaUI.ROJO.g, TemaUI.ROJO.b, 0.3))
			rombo.append(rombo[0])
			lienzo.draw_polyline(rombo, TemaUI.ROJO, 3.0, true)
		else:
			lienzo.draw_circle(centro, 15.0, Color(0.03, 0.05, 0.09, 1.0))
			lienzo.draw_arc(centro, 15.0, 0.0, TAU, 32, color, 3.0, true)
			lienzo.draw_string(fuente, centro + Vector2(-15.0, 6.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 30.0, 16, TemaUI.TITANIO)
		if i + 1 in tiendas:
			var mx: float = px + ancho / float(n - 1) * 0.5
			lienzo.draw_line(Vector2(mx, c.y - 19.0), Vector2(mx, c.y - 4.0), Color(TemaUI.AMARILLO.r, TemaUI.AMARILLO.g, TemaUI.AMARILLO.b, 0.6), 2.0)
			lienzo.draw_circle(Vector2(mx, c.y - 26.0), 8.0, TemaUI.AMARILLO)
			lienzo.draw_arc(Vector2(mx, c.y - 26.0), 4.5, 0.0, TAU, 16, TemaUI.FONDO, 1.5, true)


static func _lemniscata(a: float, radio: float) -> Vector2:
	var den: float = 1.0 + sin(a) * sin(a)
	return Vector2(radio * cos(a) / den, radio * 0.9 * sin(a) * cos(a) / den)


func _dificultad() -> StringName:
	var p: Dictionary = Guardado.datos["progreso"]
	var dif: StringName = StringName(String(p.get("dificultad", "normal")))
	return dif if Progreso.dificultad_disponible(p, dif) else &"normal"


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
	var dif: StringName = _dificultad()
	for db: Button in _dif_btns:
		if StringName(db.get_meta(&"dif")) == dif:
			TemaUI.boton_acento(db, TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(db)
	for modo: StringName in DatosModoExtra.MODOS:
		var marca: Label = (_tarjetas[modo] as Array)[0] as Label
		var lista: Array = Progreso.records_modo(p, modo, dif)
		if lista.is_empty():
			marca.text = tr("EXTRA_SIN_MARCA")
		else:
			var mejor: Dictionary = lista[0] as Dictionary
			var ronda_max: int = 0
			for e: Variant in lista:
				ronda_max = maxi(ronda_max, int((e as Dictionary).get("ronda", 0)))
			marca.text = "%s\n%s" % [tr("EXTRA_MEJOR") % int(mejor.get("puntaje", 0)), tr("EXTRA_MEJOR_RONDA") % ronda_max]
	_equipo_lbl.text = tr("EXTRA_EQUIPO") % [
		tr(String(DatosRareza.arma(Progreso.arma_equipada(p, &"primaria"))["nombre"])),
		tr(String(DatosRareza.arma(Progreso.arma_equipada(p, &"secundaria"))["nombre"])),
		tr(String(DatosPilotos.ficha(Progreso.piloto_equipado(p))["nombre"]))]


func _enlazar_foco() -> void:
	var arriba: Array[Control] = []
	for db: Button in _dif_btns:
		if not db.disabled:
			arriba.append(db)
	TemaUI.encadenar_foco_horizontal(arriba)
	var medio: Array[Control] = []
	for modo: StringName in DatosModoExtra.MODOS:
		var t: Array = _tarjetas[modo] as Array
		medio.append(t[1] as Control)
		medio.append(t[2] as Control)
	TemaUI.encadenar_foco_horizontal(medio)
	for c: Control in arriba:
		c.focus_neighbor_bottom = c.get_path_to(medio[0])
	for c: Control in medio:
		c.focus_neighbor_top = c.get_path_to(arriba[0] if not arriba.is_empty() else medio[0])
		c.focus_neighbor_bottom = c.get_path_to(_btn_volver)
	_btn_volver.focus_neighbor_top = _btn_volver.get_path_to(medio[0])


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
