class_name Pausa
extends CanvasLayer
## Menú de pausa real (GDD §13.3): pausa el árbol, oscurece/desenfoca el fondo y ofrece Reanudar,
## Reiniciar punto de control, Diario de misión (v1.3), Opciones y Volver al hangar (con confirmación).

signal reanudar
signal reiniciar_checkpoint
signal volver_hangar

var _raiz: Control
var _velo: ColorRect
var _panel_menu: PanelContainer
var _panel_conf: PanelContainer
var _mision_lbl: Label
var _estado: HBoxContainer
var _btn_reanudar: Button
var _btn_checkpoint: Button
var _btn_opciones: Button
## v1.3: diario de misión (la historia hasta ahora) como capa sobre la pausa.
var _btn_diario: Button
var _diario: DiarioMision = null
var _btn_hangar: Button
## Código de prueba (pedido de Juan): apartado "Código", interruptor para desactivarlo y animación a pantalla completa.
var _btn_codigo: Button
var _btn_prueba_off: Button
var _cartel_prueba: Label
var _codigo: CodigoPrueba = null
var _efecto: EfectoPrueba = null
var _btn_conf_no: Button
var _btn_conf_si: Button
var _opciones: Opciones = null
## v1.2: mapa de la zona libre a la derecha del menú (solo si la misión está en una zona libre).
var _mapa: MapaZona = null


func _ready() -> void:
	RepetidorStick.instalar()
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_construir()


## Pausa (fase 13): la escena se desenfoca y oscurece; a la izquierda, un panel de cabina a toda la altura con la
## misión en curso, el título, las opciones (foco inconfundible con mando) y el estado de la partida; abajo, el glifo
## para reanudar. La confirmación de salir es un panel naranja centrado.
func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = TemaUI.obtener()
	add_child(_raiz)

	_velo = TemaUI.velo_desenfoque(0.5)
	_raiz.add_child(_velo)

	_panel_menu = PanelContainer.new()
	_panel_menu.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_panel_menu.offset_left = 0.0
	_panel_menu.offset_right = 600.0
	var estilo: CajaHolo = TemaUI.caja(Color(0.02, 0.045, 0.085, 0.86), TemaUI.CIAN, 1, 18, 84, 0)
	estilo.esquinas = CajaHolo.ID
	estilo.lineas = true
	estilo.brillo = 0.6
	estilo.bg_color_2 = Color(0.01, 0.02, 0.04, 0.8)
	_panel_menu.add_theme_stylebox_override("panel", estilo)
	_raiz.add_child(_panel_menu)

	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel_menu.add_child(caja)

	_mision_lbl = TemaUI.seccion(Label.new(), 16, TemaUI.TEXTO_TENUE)
	caja.add_child(_mision_lbl)
	var tit: Label = TemaUI.titulo(Label.new(), 64, TemaUI.CIAN)
	tit.text = tr("HUD_PAUSA")
	caja.add_child(tit)
	caja.add_child(TemaUI.subrayado(TemaUI.CIAN, 380.0))
	# Cartel del modo prueba (solo visible mientras esté activo).
	_cartel_prueba = TemaUI.seccion(Label.new(), 16, DatosCodigoPrueba.COLOR_REVERSA)
	_cartel_prueba.text = tr("PRUEBA_CARTEL") + " · " + tr("PRUEBA_CARTEL_SUB")
	_cartel_prueba.visible = false
	caja.add_child(_cartel_prueba)
	var hueco: Control = Control.new()
	hueco.custom_minimum_size = Vector2(0.0, 18.0)
	caja.add_child(hueco)

	_btn_reanudar = _boton(caja, tr("PAUSA_REANUDAR"), true)
	_btn_reanudar.pressed.connect(func() -> void:
		cerrar()
		reanudar.emit()
	)
	_btn_checkpoint = _boton(caja, tr("PAUSA_CHECKPOINT"))
	_btn_checkpoint.pressed.connect(func() -> void:
		cerrar()
		reiniciar_checkpoint.emit()
	)
	_btn_diario = _boton(caja, tr("PAUSA_DIARIO"))
	_btn_diario.pressed.connect(_abrir_diario)
	_btn_opciones = _boton(caja, tr("MENU_OPCIONES"))
	_btn_opciones.pressed.connect(_abrir_opciones)
	_btn_codigo = _boton(caja, tr("PAUSA_CODIGO"))
	_btn_codigo.pressed.connect(_abrir_codigo)
	_btn_prueba_off = _boton(caja, tr("PRUEBA_DESACTIVAR"))
	TemaUI.boton_acento(_btn_prueba_off, DatosCodigoPrueba.COLOR_REVERSA)
	_btn_prueba_off.visible = false
	_btn_prueba_off.pressed.connect(_pedir_desactivar)
	_btn_hangar = _boton(caja, tr("PAUSA_HANGAR"))
	_btn_hangar.pressed.connect(_abrir_confirmacion)
	_encadenar_menu()

	var hueco2: Control = Control.new()
	hueco2.custom_minimum_size = Vector2(0.0, 26.0)
	caja.add_child(hueco2)
	var est_tit: Label = TemaUI.seccion(Label.new(), 13, TemaUI.TEXTO_TENUE)
	est_tit.text = tr("PAUSA_ESTADO")
	caja.add_child(est_tit)
	_estado = HBoxContainer.new()
	_estado.add_theme_constant_override("separation", 8)
	caja.add_child(_estado)
	var hueco3: Control = Control.new()
	hueco3.custom_minimum_size = Vector2(0.0, 18.0)
	caja.add_child(hueco3)
	var atajo: IconosEntrada = IconosEntrada.aviso(&"pausa", "PAUSA_REANUDAR")
	caja.add_child(atajo)

	_mapa = MapaZona.new()
	_mapa.visible = false
	_mapa.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_mapa.anchor_left = 1.0
	_mapa.anchor_right = 1.0
	_mapa.offset_left = -560.0
	_mapa.offset_right = -40.0
	_mapa.offset_top = -280.0
	_mapa.offset_bottom = 280.0
	_raiz.add_child(_mapa)

	_codigo = CodigoPrueba.new()
	_raiz.add_child(_codigo)
	_codigo.aceptado.connect(_codigo_aceptado)
	_codigo.desactivar_pedido.connect(_pedir_desactivar)
	_codigo.cerrado.connect(_cerrar_codigo)

	_panel_conf = PanelContainer.new()
	_panel_conf.visible = false
	_panel_conf.set_anchors_preset(Control.PRESET_CENTER)
	_panel_conf.custom_minimum_size = Vector2(520.0, 190.0)
	_panel_conf.offset_left = -260.0
	_panel_conf.offset_right = 260.0
	_panel_conf.offset_top = -95.0
	_panel_conf.offset_bottom = 95.0
	_panel_conf.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.07, 0.04, 0.02, 0.96), TemaUI.NARANJA, 2, 10, 26, 20))
	_raiz.add_child(_panel_conf)

	var c_conf: VBoxContainer = VBoxContainer.new()
	c_conf.add_theme_constant_override("separation", 14)
	_panel_conf.add_child(c_conf)

	var tit_conf: Label = TemaUI.titulo(Label.new(), 22, TemaUI.NARANJA)
	tit_conf.text = tr("PAUSA_HANGAR")
	c_conf.add_child(tit_conf)
	var txt_conf: Label = Label.new()
	txt_conf.text = tr("PAUSA_CONFIRMAR_HANGAR")
	txt_conf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt_conf.add_theme_font_size_override("font_size", 17)
	txt_conf.add_theme_color_override("font_color", TemaUI.TITANIO)
	c_conf.add_child(txt_conf)

	var fila_conf: HBoxContainer = HBoxContainer.new()
	fila_conf.alignment = BoxContainer.ALIGNMENT_END
	fila_conf.add_theme_constant_override("separation", 12)
	c_conf.add_child(fila_conf)

	_btn_conf_no = Button.new()
	_btn_conf_no.text = tr("UI_CANCELAR")
	_btn_conf_no.custom_minimum_size = Vector2(150.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_conf_no, &"ui_volver")
	_btn_conf_no.pressed.connect(_cerrar_confirmacion)
	fila_conf.add_child(_btn_conf_no)

	_btn_conf_si = Button.new()
	_btn_conf_si.text = tr("PAUSA_CONFIRMAR_SALIR")
	_btn_conf_si.custom_minimum_size = Vector2(180.0, 44.0)
	TemaUI.boton_principal(_btn_conf_si, TemaUI.ROJO)
	TemaUI.conectar_sonido_boton(_btn_conf_si)
	_btn_conf_si.pressed.connect(func() -> void:
		cerrar()
		volver_hangar.emit()
	)
	fila_conf.add_child(_btn_conf_si)
	TemaUI.encadenar_foco_horizontal([_btn_conf_no, _btn_conf_si])


## Cadena de foco del menú solo con los botones visibles (Reiniciar punto de control no existe en arcade y el interruptor del
## modo prueba solo con el modo activo).
func _encadenar_menu() -> void:
	var lista: Array[Control] = []
	for b: Button in [_btn_reanudar, _btn_checkpoint, _btn_diario, _btn_opciones, _btn_codigo, _btn_prueba_off, _btn_hangar]:
		if b.visible:
			lista.append(b)
	TemaUI.encadenar_foco_vertical(lista)


func _boton(padre: VBoxContainer, texto: String, acento: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(420.0, 52.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 21)
	if acento:
		TemaUI.boton_acento(b, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(b)
	padre.add_child(b)
	return b


## Fichas de estado (puntaje, tiempo, núcleos) de la misión en curso.
func _rellenar_estado() -> void:
	for hijo: Node in _estado.get_children():
		hijo.queue_free()
	var m: Mision = Efectos.mision_actual if is_instance_valid(Efectos.mision_actual) else null
	_mision_lbl.text = tr(String(DatosCampana.ficha(m.id_mision)["nombre"])) if m != null else ""
	if m == null:
		return
	var segs: int = maxi(0, int(m.tiempo))
	var datos: Array = [[tr("HUD_PUNTAJE"), PanelesHud._miles(m.marcador.puntos if m.marcador != null else 0), TemaUI.TITANIO],
		[tr("PAUSA_TIEMPO"), "%02d:%02d" % [int(floorf(float(segs) / 60.0)), segs % 60], TemaUI.CIAN],
		[tr("RES_NUCLEOS"), "%d/%d" % [m.nucleos.size(), DatosCampana.NUCLEOS_POR_MISION], TemaUI.AMARILLO]]
	for d: Array in datos:
		var chip: PanelContainer = PanelContainer.new()
		chip.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.03, 0.07, 0.12, 0.8), Color(TemaUI.BORDE, 0.7), 1, 5, 12, 6))
		var col: VBoxContainer = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		chip.add_child(col)
		var n: Label = TemaUI.seccion(Label.new(), 11, TemaUI.TEXTO_TENUE)
		n.text = String(d[0])
		col.add_child(n)
		var v: Label = TemaUI.cifra(Label.new(), 22, d[2] as Color)
		v.text = String(d[1])
		col.add_child(v)
		_estado.add_child(chip)


func abrir(es_arcade: bool) -> void:
	visible = true
	get_tree().paused = true
	Juego.pausado = true
	_panel_menu.visible = true
	_panel_conf.visible = false
	_btn_checkpoint.visible = not es_arcade
	_actualizar_prueba()
	_rellenar_estado()
	var m_mapa: Mision = Efectos.mision_actual if is_instance_valid(Efectos.mision_actual) else null
	_mapa.configurar(m_mapa)
	_mapa.visible = MapaZona.disponible(m_mapa)
	Sonido.efecto(&"ui_pausa")
	TemaUI.animar_velo(_velo, 0.28)
	TemaUI.aparecer(_panel_menu, 0.0, Vector2(-70.0, 0.0), 0.28)
	_btn_reanudar.grab_focus()


func cerrar() -> void:
	if visible:
		Sonido.efecto(&"ui_reanudar")
	_cerrar_opciones()
	_cerrar_diario(false)
	_panel_conf.visible = false
	_codigo.visible = false
	_quitar_efecto()
	visible = false
	get_tree().paused = false
	Juego.pausado = false


# --- Código de prueba (apartado "Código") ----------------------------------------------------------------------------

func _mision_actual() -> Mision:
	return Efectos.mision_actual if is_instance_valid(Efectos.mision_actual) else null


## Muestra el cartel y el interruptor del modo prueba solo cuando está activo.
func _actualizar_prueba() -> void:
	var activo: bool = ModoPrueba.activo()
	_cartel_prueba.visible = activo
	_btn_prueba_off.visible = activo
	_encadenar_menu()


func _abrir_codigo() -> void:
	if _efecto != null:
		return
	_panel_menu.visible = false
	_mapa.visible = false
	_codigo.abrir(_mision_actual())


func _cerrar_codigo() -> void:
	_codigo.visible = false
	_panel_menu.visible = true
	_mapa.visible = MapaZona.disponible(_mapa.mision)
	_actualizar_prueba()
	_btn_codigo.grab_focus()


## El código era correcto: activa el modo prueba o, si ya estaba activo, lo desactiva (escribirlo otra vez).
func _codigo_aceptado() -> void:
	if ModoPrueba.activo():
		_pedir_desactivar()
	else:
		_lanzar_efecto(false)


func _pedir_desactivar() -> void:
	if _efecto != null or not ModoPrueba.activo():
		return
	_lanzar_efecto(true)


## Lanza la animación (a pantalla completa, saltable) y aplica el cambio en su estallido. Sin pantalla (headless) o con la
## animación ya en marcha, el cambio es inmediato.
func _lanzar_efecto(inverso: bool) -> void:
	if _efecto != null:
		return
	_codigo.visible = false
	if DisplayServer.get_name() == "headless":
		_aplicar_prueba(inverso)
		_fin_efecto()
		return
	_panel_menu.visible = false
	_mapa.visible = false
	_efecto = EfectoPrueba.new()
	_efecto.configurar(_centro_nave(), _raiz.get_viewport_rect().size, inverso)
	_raiz.add_child(_efecto)
	_efecto.impacto.connect(_aplicar_prueba.bind(inverso))
	_efecto.terminado.connect(_fin_efecto)


func _aplicar_prueba(inverso: bool) -> void:
	if inverso:
		ModoPrueba.desactivar(_mision_actual())
	else:
		ModoPrueba.activar(_mision_actual())
	_actualizar_prueba()
	_rellenar_estado()


func _fin_efecto() -> void:
	_quitar_efecto()
	_panel_menu.visible = true
	_mapa.visible = MapaZona.disponible(_mapa.mision)
	_actualizar_prueba()
	TemaUI.aparecer(_panel_menu, 0.0, Vector2(-40.0, 0.0), 0.25)
	(_btn_prueba_off if ModoPrueba.activo() else _btn_codigo).grab_focus()


func _quitar_efecto() -> void:
	if _efecto != null:
		_efecto.queue_free()
		_efecto = null


## Dónde está la nave en pantalla (el torrente de datos se cierra sobre ella); si no se ve, abajo y al centro.
func _centro_nave() -> Vector2:
	var vista: Vector2 = _raiz.get_viewport_rect().size
	var m: Mision = _mision_actual()
	var cam: Camera3D = get_viewport().get_camera_3d()
	if m != null and m.nave != null and cam != null and not cam.is_position_behind(m.nave.global_position):
		var p: Vector2 = cam.unproject_position(m.nave.global_position)
		if Rect2(Vector2.ZERO, vista).grow(-60.0).has_point(p):
			return p
	return Vector2(vista.x * 0.5, vista.y * 0.6)


func _abrir_opciones() -> void:
	if _opciones != null:
		return
	_panel_menu.visible = false
	_mapa.visible = false
	_opciones = Opciones.new()
	_raiz.add_child(_opciones)
	_opciones.volver.connect(_cerrar_opciones)


func _cerrar_opciones() -> void:
	if _opciones != null:
		_opciones.queue_free()
		_opciones = null
		_panel_menu.visible = true
		_mapa.visible = MapaZona.disponible(_mapa.mision)
		_btn_opciones.grab_focus()


func _abrir_diario() -> void:
	if _diario != null:
		return
	_panel_menu.visible = false
	_mapa.visible = false
	_diario = DiarioMision.new()
	_diario.en_pausa = true
	_raiz.add_child(_diario)
	_diario.volver.connect(_cerrar_diario)


func _cerrar_diario(enfocar: bool = true) -> void:
	if _diario == null:
		return
	_diario.queue_free()
	_diario = null
	_panel_menu.visible = true
	_mapa.visible = MapaZona.disponible(_mapa.mision)
	if enfocar:
		_btn_diario.grab_focus()


func _abrir_confirmacion() -> void:
	_panel_menu.visible = false
	_mapa.visible = false
	_panel_conf.visible = true
	TemaUI.aparecer(_panel_conf, 0.0, Vector2(0.0, 14.0), 0.18)
	_btn_conf_no.grab_focus()


func _cerrar_confirmacion() -> void:
	_panel_conf.visible = false
	_panel_menu.visible = true
	_mapa.visible = MapaZona.disponible(_mapa.mision)
	_btn_hangar.grab_focus()


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if _opciones != null or _diario != null or _efecto != null or _codigo.visible:
		return
	if evento.is_action_pressed(&"pausa") or evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		if _panel_conf.visible:
			_cerrar_confirmacion()
		else:
			cerrar()
			reanudar.emit()
		get_viewport().set_input_as_handled()
