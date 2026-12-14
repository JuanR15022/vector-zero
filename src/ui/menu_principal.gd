class_name MenuPrincipal
extends Control
## Menú principal (GDD §13.3): fondo con parallax, logo animado, resumen del piloto y navegación completa
## por teclado, ratón y mando.

## v1.4: Jugar y Continuar abren la selección de campaña (&"jugar" | &"continuar"); el flujo carga la ranura elegida.
signal abrir_ranuras(modo_ranuras: StringName)
signal abrir_selector(modo_sel: StringName)
signal iniciar_arcade
signal abrir_extra
signal abrir_relevo
signal abrir_hangar
signal abrir_galeria
signal abrir_cinematicas
signal abrir_diario
signal abrir_records
signal abrir_opciones
signal abrir_creditos
signal salir

var _fondo_img: TextureRect = null
var _logo_img: TextureRect = null
var _logo_txt: Label = null
var _botones: Array[Control] = []
var _btn_continuar: Button = null
var _btn_nueva: Button = null
var _btn_selector: Button = null
var _btn_vuelo: Button = null
var _btn_arcade: Button = null
var _btn_extra: Button = null
var _btn_relevo: Button = null
var _btn_hangar: Button = null
var _btn_galeria: Button = null
var _btn_cinematicas: Button = null
var _btn_diario: Button = null
var _btn_records: Button = null
var _btn_logros: Button = null
var _pantalla_logros: PantallaLogros = null
var _btn_opciones: Button = null
var _btn_creditos: Button = null
var _btn_salir: Button = null
var _reloj: float = 0.0
var _hay_progreso: bool = false


func _ready() -> void:
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	Sonido.musica(&"menu")
	_construir()
	_enfocar_inicial()


func _construir() -> void:
	var base: ColorRect = ColorRect.new()
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.color = TemaUI.FONDO
	add_child(base)

	var tex_fondo: Texture2D = TemaUI.cargar_textura("res://assets/ui/fondo_menu.png")
	if tex_fondo != null:
		_fondo_img = TextureRect.new()
		_fondo_img.texture = tex_fondo
		_fondo_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fondo_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_fondo_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fondo_img.offset_left = -36.0
		_fondo_img.offset_right = 36.0
		_fondo_img.offset_top = -24.0
		_fondo_img.offset_bottom = 24.0
		_fondo_img.modulate = Color(0.85, 0.92, 1.0, 0.85)
		add_child(_fondo_img)

	var velo: ColorRect = ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.02, 0.04, 0.08, 0.38)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	# Degradado oscuro a la izquierda: el menú se lee sobre cualquier zona del fondo sin caja plana detrás.
	var sombra: TextureRect = TextureRect.new()
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(0.01, 0.02, 0.05, 0.92), Color(0.01, 0.02, 0.05, 0.55), Color(0.01, 0.02, 0.05, 0.0)])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 4
	sombra.texture = tex
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.stretch_mode = TextureRect.STRETCH_SCALE
	sombra.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	sombra.offset_right = 900.0
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sombra)
	add_child(TemaUI.fondo_pantalla(0.0))

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 64)
	margen.add_theme_constant_override("margin_right", 64)
	margen.add_theme_constant_override("margin_top", 22)
	margen.add_theme_constant_override("margin_bottom", 22)
	add_child(margen)

	var columnas: HBoxContainer = HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 48)
	margen.add_child(columnas)

	var col_izq: VBoxContainer = VBoxContainer.new()
	col_izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_izq.add_theme_constant_override("separation", 6)
	columnas.add_child(col_izq)

	var tex_logo: Texture2D = TemaUI.cargar_textura("res://assets/ui/logo.png")
	if tex_logo != null:
		_logo_img = TextureRect.new()
		_logo_img.texture = tex_logo
		_logo_img.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		_logo_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_logo_img.custom_minimum_size = Vector2(400.0, 88.0)
		_logo_img.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col_izq.add_child(_logo_img)
	else:
		_logo_txt = Label.new()
		_logo_txt.text = "VECTOR ZERO"
		_logo_txt.add_theme_font_size_override("font_size", 54)
		_logo_txt.add_theme_color_override("font_color", TemaUI.CIAN)
		col_izq.add_child(_logo_txt)

	var subtitulo: Label = TemaUI.seccion(Label.new(), 15, TemaUI.TEXTO_TENUE)
	subtitulo.text = tr("MENU_SUBTITULO")
	col_izq.add_child(subtitulo)

	var p: Dictionary = Guardado.datos["progreso"]
	# v1.4: hay "Continuar" si existe alguna campaña guardada (cualquier ranura).
	_hay_progreso = Guardado.hay_campanas()

	var lista_panel: PanelContainer = PanelContainer.new()
	lista_panel.custom_minimum_size = Vector2(380.0, 0.0)
	lista_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var est_lista: CajaHolo = TemaUI.caja(Color(0.02, 0.045, 0.085, 0.6), Color(TemaUI.BORDE, 0.55), 1, 12, 14, 10)
	est_lista.lineas = true
	lista_panel.add_theme_stylebox_override("panel", est_lista)
	col_izq.add_child(lista_panel)

	var lista: VBoxContainer = VBoxContainer.new()
	# v1.3 M: con Diario y Logros la lista no cabía a 1080p (Salir y el pie del expediente se salían por abajo).
	lista.add_theme_constant_override("separation", 2)
	lista_panel.add_child(lista)

	_botones.clear()
	_encabezado(lista, "MENU_GRUPO_JUGAR")
	if _hay_progreso:
		_btn_continuar = _agregar_boton(lista, tr("MENU_CONTINUAR"), true)
		_btn_continuar.pressed.connect(func() -> void: abrir_ranuras.emit(&"continuar"))
	_btn_nueva = _agregar_boton(lista, tr("RAN_MENU_JUGAR"), not _hay_progreso)
	_btn_nueva.pressed.connect(func() -> void: abrir_ranuras.emit(&"jugar"))
	_btn_selector = _agregar_boton(lista, tr("MENU_SELECTOR"))
	_btn_selector.pressed.connect(func() -> void: abrir_selector.emit(&"campana"))
	# v1.3: la campaña es lineal (Continuar / Nueva / misiones completadas); los demás modos van aparte.
	_encabezado(lista, "MENU_GRUPO_OTROS")
	_btn_vuelo = _agregar_boton(lista, tr("MENU_VUELO_LIBRE"))
	_btn_vuelo.pressed.connect(func() -> void: abrir_selector.emit(&"vuelo_libre"))
	_btn_arcade = _agregar_boton(lista, tr("MENU_ARCADE"))
	_btn_arcade.pressed.connect(func() -> void: iniciar_arcade.emit())
	_btn_extra = _agregar_boton(lista, tr("MENU_MODO_EXTRA"))
	_btn_extra.pressed.connect(func() -> void: abrir_extra.emit())
	_btn_relevo = _agregar_boton(lista, tr("MENU_RELEVO"))
	_btn_relevo.pressed.connect(func() -> void: abrir_relevo.emit())
	_encabezado(lista, "MENU_GRUPO_FLOTA")
	_btn_hangar = _agregar_boton(lista, tr("MENU_HANGAR"))
	_btn_hangar.pressed.connect(func() -> void: abrir_hangar.emit())
	_btn_galeria = _agregar_boton(lista, tr("MENU_GALERIA"))
	_btn_galeria.pressed.connect(func() -> void: abrir_galeria.emit())
	_btn_cinematicas = _agregar_boton(lista, tr("MENU_CINEMATICAS"))
	_btn_cinematicas.pressed.connect(func() -> void: abrir_cinematicas.emit())
	_btn_diario = _agregar_boton(lista, tr("MENU_DIARIO"))
	_btn_diario.pressed.connect(func() -> void: abrir_diario.emit())
	_btn_records = _agregar_boton(lista, tr("MENU_RECORDS"))
	_btn_records.pressed.connect(func() -> void: abrir_records.emit())
	_btn_logros = _agregar_boton(lista, tr("MENU_LOGROS"))
	_btn_logros.pressed.connect(_abrir_logros)
	_encabezado(lista, "MENU_GRUPO_SISTEMA")
	_btn_opciones = _agregar_boton(lista, tr("MENU_OPCIONES"))
	_btn_opciones.pressed.connect(func() -> void: abrir_opciones.emit())
	_btn_creditos = _agregar_boton(lista, tr("MENU_CREDITOS"))
	_btn_creditos.pressed.connect(func() -> void: abrir_creditos.emit())
	_btn_salir = _agregar_boton(lista, tr("MENU_SALIR"))
	_btn_salir.pressed.connect(func() -> void: salir.emit())

	TemaUI.encadenar_foco_vertical(_botones)
	TemaUI.aparecer(lista_panel, 0.04, Vector2(-24.0, 0.0))

	var col_der: VBoxContainer = VBoxContainer.new()
	col_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_der.alignment = BoxContainer.ALIGNMENT_END
	columnas.add_child(col_der)

	var tarjeta: PanelContainer = _crear_resumen_piloto(p)
	col_der.add_child(tarjeta)
	TemaUI.aparecer(tarjeta, 0.12, Vector2(24.0, 0.0))

	_crear_version()
	Logros.presencia_menu()


func _agregar_boton(padre: VBoxContainer, texto: String, acento: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(348.0, 31.0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 16)
	if acento:
		TemaUI.boton_acento(b, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(b)
	padre.add_child(b)
	_botones.append(b)
	return b


## Encabezado de grupo del menú (MAYÚSCULAS pequeñas con tracking y filo a la derecha).
func _encabezado(lista: VBoxContainer, clave: String) -> void:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	if lista.get_child_count() > 0:
		var hueco: Control = Control.new()
		hueco.custom_minimum_size = Vector2(0.0, 2.0)
		lista.add_child(hueco)
	lista.add_child(fila)
	var lbl: Label = TemaUI.seccion(Label.new(), 12, Color(TemaUI.CIAN, 0.8))
	lbl.text = tr(clave)
	fila.add_child(lbl)
	var linea: Control = TemaUI.subrayado(Color(TemaUI.CIAN, 0.45), 60.0)
	linea.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(linea)


func _crear_resumen_piloto(p: Dictionary) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(400.0, 0.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	var est: CajaHolo = TemaUI.caja(Color(0.02, 0.045, 0.085, 0.82), TemaUI.CIAN, 1, 12, 22, 16)
	est.esquinas = CajaHolo.SD | CajaHolo.II
	panel.add_theme_stylebox_override("panel", est)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	panel.add_child(caja)

	var cab: Label = TemaUI.titulo(Label.new(), 19, TemaUI.CIAN)
	cab.text = tr("MENU_RESUMEN_PILOTO")
	caja.add_child(cab)
	caja.add_child(TemaUI.subrayado(TemaUI.CIAN, 200.0))
	caja.add_child(FichaEquipo.identidad_piloto())

	var nave_id: StringName = StringName(String(p.get("nave", "vector")))
	var nombre_nave: String = tr(String((DatosNaves.FICHAS.get(nave_id, DatosNaves.FICHAS[&"vector"]) as Dictionary)["nombre"]))
	var completadas: int = 0
	for id: StringName in DatosCampana.ORDEN:
		if Progreso.completada(p, id):
			completadas += 1
	var max_nucleos: int = DatosCampana.ORDEN.size() * DatosCampana.NUCLEOS_POR_MISION
	# Dos columnas: dato (tenue) a la izquierda, valor (cifra) a la derecha; créditos en amarillo.
	var filas: Array = [
		[tr("RAN_DATO_ACTIVA"), SelectorRanuras.nombre_ranura(Guardado.ranura), TemaUI.NARANJA if Guardado.ranura == Guardado.RANURA_PRUEBA else TemaUI.CIAN],
		[tr("HANGAR_NAVE"), nombre_nave, TemaUI.TITANIO],
		[tr("MENU_CREDITOS_DATO"), "%s CR" % PanelesHud._miles(int(p.get("creditos", 0))), TemaUI.AMARILLO],
		[tr("MENU_MISIONES_COMP"), "%d / %d" % [completadas, DatosCampana.ORDEN.size()], TemaUI.TITANIO],
		[tr("MENU_NUCLEOS_TOTAL"), "%d / %d" % [Progreso.total_nucleos(p), max_nucleos], TemaUI.TITANIO],
		[tr("MENU_NAVES_DESB"), "%d / %d" % [Progreso.naves_desbloqueadas(p).size(), DatosNaves.ORDEN.size()], TemaUI.TITANIO],
		[tr("MENU_DESAFIOS_TOTAL"), "%d / %d" % [Progreso.total_desafios(p), DatosCampana.ORDEN.size() * DatosDesafios.IDS.size()], TemaUI.TITANIO],
	]
	for f: Array in filas:
		var fila: HBoxContainer = HBoxContainer.new()
		caja.add_child(fila)
		var n: Label = Label.new()
		n.text = String(f[0])
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.add_theme_font_size_override("font_size", 15)
		n.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		fila.add_child(n)
		var v: Label = TemaUI.cifra(Label.new(), 16, f[2] as Color)
		v.text = String(f[1])
		fila.add_child(v)

	var ayuda: HBoxContainer = HBoxContainer.new()
	ayuda.add_theme_constant_override("separation", 18)
	caja.add_child(ayuda)
	ayuda.add_child(IconosEntrada.aviso(&"ui_accept", "MENU_GLIFO_ELEGIR"))
	ayuda.add_child(IconosEntrada.aviso(&"ui_cancel", "UI_VOLVER"))
	return panel


## Versión del juego en la esquina inferior derecha (Ajustes.version() si existe; si no, application/config/version).
static func version_texto() -> String:
	var v: String = ""
	if Ajustes.has_method(&"version"):
		v = String(Ajustes.call(&"version"))
	if v.is_empty():
		v = String(ProjectSettings.get_setting("application/config/version", ""))
	return v


func _crear_version() -> void:
	var v: String = version_texto()
	if v.is_empty():
		return
	var etiqueta: Label = Label.new()
	etiqueta.name = "Version"
	etiqueta.text = tr("MENU_VERSION") % v
	etiqueta.add_theme_font_size_override("font_size", 14)
	etiqueta.add_theme_color_override("font_color", Color(TemaUI.TEXTO_TENUE, 0.7))
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	etiqueta.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	etiqueta.grow_vertical = Control.GROW_DIRECTION_BEGIN
	etiqueta.offset_right = -22.0
	etiqueta.offset_bottom = -12.0
	add_child(etiqueta)


## Pantalla de Logros como capa sobre el menú (no cambia de escena: al volver el foco regresa a su botón).
func _abrir_logros() -> void:
	if _pantalla_logros != null:
		return
	_pantalla_logros = PantallaLogros.new()
	_pantalla_logros.volver.connect(_cerrar_logros)
	add_child(_pantalla_logros)


func _cerrar_logros() -> void:
	if _pantalla_logros != null:
		_pantalla_logros.queue_free()
		_pantalla_logros = null
	if _btn_logros != null:
		_btn_logros.grab_focus()


func _process(delta: float) -> void:
	_reloj += delta
	if _fondo_img != null:
		var dx: float = sin(_reloj * 0.28) * 18.0
		var dy: float = cos(_reloj * 0.21) * 12.0
		_fondo_img.offset_left = -36.0 + dx
		_fondo_img.offset_right = 36.0 + dx
		_fondo_img.offset_top = -24.0 + dy
		_fondo_img.offset_bottom = 24.0 + dy
	var brillo: float = 0.92 + 0.08 * sin(_reloj * 2.4)
	if _logo_img != null:
		_logo_img.modulate = Color(brillo, 0.96 + 0.04 * sin(_reloj * 2.4), 1.0, 1.0)
	elif _logo_txt != null:
		_logo_txt.modulate = Color(brillo, 1.0, 1.0, 1.0)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed(&"ui_cancel"):
		return
	if _btn_salir != null and not _btn_salir.has_focus():
		# "Atrás" en la raíz del menú (Círculo / B / Esc): lleva el foco a Salir, sin salir del juego de un toque.
		_btn_salir.grab_focus()
	get_viewport().set_input_as_handled()


func _enfocar_inicial() -> void:
	if not _botones.is_empty():
		_botones[0].grab_focus()


## ¿Este progreso tiene algo guardable? (lo decide Guardado: es lo que hace que una ranura deje de estar vacía)
static func _tiene_progreso(p: Dictionary) -> bool:
	return Guardado.tiene_progreso(p)
