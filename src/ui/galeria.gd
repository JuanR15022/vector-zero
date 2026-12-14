class_name Galeria
extends Control
## Galería de Modelos 3D (GDD §10.3): 19 fichas (3 naves, 10 enemigos, 6 jefes) con visor orbitable,
## filtros por categoría, ficha de lore/estadísticas y condición de desbloqueo si está bloqueada. La categoría Archivo
## guarda los 30 fragmentos de los Núcleos de Datos (DatosArchivo) y, al final, una entrada oculta con los 30 reunidos.

signal volver

const CATEGORIAS: Array[StringName] = [&"todas", &"nave", &"enemigo", &"jefe", &"archivo"]

var _categoria: StringName = &"todas"
var _cat_btns: Dictionary = {}
var _lista: VBoxContainer
var _lista_btns: Array[Button] = []
var _nombre_lbl: Label
var _clase_lbl: Label
var _lore_lbl: Label
var _stats_lbl: Label
var _visor_raiz: Node3D = null
var _modelo_actual: Node3D = null
var _arrastrando: bool = false
var _auto_giro: bool = true
var _rot_orbita: Vector2 = Vector2(0.18, -0.55)
var _cam: Camera3D = null
var _btn_volver: Button


func _ready() -> void:
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_construir()
	_poblar_lista()
	_mostrar_ficha(&"vector")


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 38)
	margen.add_theme_constant_override("margin_right", 38)
	margen.add_theme_constant_override("margin_top", 24)
	margen.add_theme_constant_override("margin_bottom", 24)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 14)
	margen.add_child(raiz)

	var cab: HBoxContainer = HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	raiz.add_child(cab)

	var titulo: Label = Label.new()
	titulo.text = tr("GAL_TITULO")
	TemaUI.titulo(titulo, 32)
	titulo.add_theme_color_override("font_color", TemaUI.CIAN)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(titulo)

	var btns_cat: Array[Control] = []
	for cat: StringName in CATEGORIAS:
		var b: Button = Button.new()
		b.text = tr("GAL_CAT_" + String(cat).to_upper())
		b.custom_minimum_size = Vector2(120.0, 38.0)
		TemaUI.conectar_sonido_boton(b)
		b.pressed.connect(_cambiar_categoria.bind(cat))
		NavMenu.al_enfocar(b, _enfocar_categoria.bind(cat))
		cab.add_child(b)
		_cat_btns[cat] = b
		btns_cat.append(b)
	TemaUI.encadenar_foco_horizontal(btns_cat)
	cab.add_child(NavMenu.ayuda_pestanas("UI_CAMBIAR_CATEGORIA"))

	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 20)
	raiz.add_child(cuerpo)

	var panel_lista: PanelContainer = PanelContainer.new()
	panel_lista.custom_minimum_size = Vector2(320.0, 0.0)
	panel_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(panel_lista)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_lista.add_child(scroll)

	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 6)
	scroll.add_child(_lista)

	var col_der: VBoxContainer = VBoxContainer.new()
	col_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_der.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_der.add_theme_constant_override("separation", 12)
	cuerpo.add_child(col_der)

	_crear_visor(col_der)

	var panel_ficha: PanelContainer = PanelContainer.new()
	col_der.add_child(panel_ficha)
	var caja_f: VBoxContainer = VBoxContainer.new()
	caja_f.add_theme_constant_override("separation", 6)
	panel_ficha.add_child(caja_f)

	var fila_tit: HBoxContainer = HBoxContainer.new()
	caja_f.add_child(fila_tit)
	_nombre_lbl = Label.new()
	_nombre_lbl.add_theme_font_size_override("font_size", 24)
	_nombre_lbl.add_theme_color_override("font_color", TemaUI.CIAN)
	_nombre_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_tit.add_child(_nombre_lbl)

	_clase_lbl = Label.new()
	_clase_lbl.add_theme_font_size_override("font_size", 15)
	_clase_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	fila_tit.add_child(_clase_lbl)

	_lore_lbl = Label.new()
	_lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_lbl.add_theme_font_size_override("font_size", 16)
	caja_f.add_child(_lore_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO)
	caja_f.add_child(_stats_lbl)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	pie.add_theme_constant_override("separation", 12)
	raiz.add_child(pie)

	var ayuda: Label = Label.new()
	ayuda.text = tr("GAL_AYUDA_ORBITA")
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ayuda.add_theme_font_size_override("font_size", 14)
	ayuda.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	pie.add_child(ayuda)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(160.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)


func _crear_visor(padre: VBoxContainer) -> void:
	var marco: PanelContainer = PanelContainer.new()
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.gui_input.connect(_al_input_visor)
	padre.add_child(marco)

	var cont: SubViewportContainer = SubViewportContainer.new()
	cont.stretch = true
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.add_child(cont)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if DisplayServer.get_name() == "headless" else SubViewport.UPDATE_ALWAYS
	cont.add_child(vp)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.04, 0.075)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.50, 0.65)
	env.ambient_light_energy = 0.9
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var luz1: DirectionalLight3D = DirectionalLight3D.new()
	luz1.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
	luz1.light_energy = 1.6
	vp.add_child(luz1)

	var luz2: DirectionalLight3D = DirectionalLight3D.new()
	luz2.rotation_degrees = Vector3(25.0, -140.0, 0.0)
	luz2.light_energy = 0.85
	luz2.light_color = TemaUI.CIAN
	vp.add_child(luz2)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 2.0, 9.0)
	vp.add_child(_cam)
	_cam.look_at(Vector3.ZERO, Vector3.UP)

	_visor_raiz = Node3D.new()
	vp.add_child(_visor_raiz)


## El foco (mando o teclado) llegó a una categoría: la lista se filtra al instante, sin confirmar.
func _enfocar_categoria(cat: StringName) -> void:
	if cat != _categoria:
		_cambiar_categoria(cat)


func _cambiar_categoria(cat: StringName) -> void:
	_categoria = cat
	_poblar_lista()
	if not _lista_btns.is_empty():
		var primero: StringName = StringName(_lista_btns[0].get_meta(&"ficha_id"))
		_mostrar_ficha(primero)


func _poblar_lista() -> void:
	for hijo: Node in _lista.get_children():
		# Fuera del árbol ya (no al final del frame): los botones nuevos conservan su nombre y el foco no queda en uno viejo.
		_lista.remove_child(hijo)
		hijo.queue_free()
	_lista_btns.clear()
	for cat: StringName in CATEGORIAS:
		var tb: Button = _cat_btns[cat] as Button
		if cat == _categoria:
			TemaUI.boton_acento(tb, TemaUI.CIAN)
		else:
			for estilo: String in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
				tb.remove_theme_stylebox_override(estilo)
			tb.remove_theme_color_override("font_color")
			tb.remove_theme_color_override("font_hover_color")
			tb.remove_theme_font_override("font")
	var p: Dictionary = Guardado.datos["progreso"]
	var controles: Array[Control] = []
	var ids: Array[StringName] = []
	if _categoria == &"archivo":
		ids.append_array(DatosArchivo.ids())
		ids.append(DatosArchivo.ID_FINAL)
	else:
		for id_ficha: StringName in DatosGaleria.ORDEN:
			if _categoria == &"todas" or DatosGaleria.ficha(id_ficha)["clase"] == _categoria:
				ids.append(id_ficha)
	for id: StringName in ids:
		var abierta: bool = _archivo_abierto(p, id) if _categoria == &"archivo" else Progreso.ficha_galeria_desbloqueada(p, id)
		var b: Button = Button.new()
		if _categoria == &"archivo":
			b.text = _texto_boton_archivo(p, id, abierta)
		else:
			var f: Dictionary = DatosGaleria.ficha(id)
			b.text = tr(String(f["nombre"])) if abierta else ("🔒 " + tr("GAL_OCULTO"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0.0, 36.0)
		if not abierta:
			# Archivo bloqueado: apagado (sigue enfocable para leer cómo se desbloquea).
			b.add_theme_color_override("font_color", TemaUI.DESHABILITADO)
		b.name = "Ficha_%s" % id
		b.set_meta(&"ficha_id", id)
		TemaUI.conectar_sonido_boton(b)
		b.pressed.connect(_mostrar_ficha.bind(id))
		b.focus_entered.connect(_mostrar_ficha.bind(id))
		_lista.add_child(b)
		_lista_btns.append(b)
		controles.append(b)
	var categoria: Button = _cat_btns[_categoria] as Button
	controles.push_front(categoria)
	controles.append(_btn_volver)
	TemaUI.encadenar_foco_vertical(controles, false)
	categoria.grab_focus()


func _mostrar_ficha(id: StringName) -> void:
	if id == DatosArchivo.ID_FINAL or DatosArchivo.existe(id):
		_mostrar_archivo(id)
		return
	var p: Dictionary = Guardado.datos["progreso"]
	var f: Dictionary = DatosGaleria.ficha(id)
	if f.is_empty():
		return
	var abierta: bool = Progreso.ficha_galeria_desbloqueada(p, id)
	_clase_lbl.text = tr("GAL_CAT_" + String(f["clase"]).to_upper())
	if _modelo_actual != null:
		_visor_raiz.remove_child(_modelo_actual)
		_modelo_actual.queue_free()
		_modelo_actual = null

	if not abierta:
		_nombre_lbl.text = "🔒 " + tr("GAL_OCULTO")
		_lore_lbl.text = tr("GAL_BLOQUEADO_TXT")
		_stats_lbl.text = TemaUI.formatear_condicion(DatosGaleria.desbloqueo(id))
		return

	_nombre_lbl.text = tr(String(f["nombre"]))
	_lore_lbl.text = tr(String(f["texto"]))
	_stats_lbl.text = _texto_stats(id, StringName(f["clase"]))

	var visual_id: StringName = StringName(f["modelo"])
	if f["clase"] == &"jefe":
		visual_id = StringName("jefe_" + String(visual_id))
	# v1.3 M: cada nave con su silueta propia (antes todas salían con el modelo base).
	_modelo_actual = Modelos.visual_nave(id) if f["clase"] == &"nave" else Modelos.visual(visual_id)
	var datos_v: Dictionary = Modelos.VISUALES.get(visual_id, {})
	var tam: float = maxf(float(datos_v.get("tamano", 6.4)), 1.0)
	_modelo_actual.scale = Vector3.ONE * (5.6 / tam)
	if id in DatosNaves.ORDEN:
		TemaUI.aplicar_pintura_visual(_modelo_actual, Progreso.pintura_equipada(p))
	_visor_raiz.add_child(_modelo_actual)


# --- Categoría Archivo: fragmentos de los Núcleos de Datos -------------------------------------------------------

func _archivo_abierto(p: Dictionary, id: StringName) -> bool:
	if id == DatosArchivo.ID_FINAL:
		return Progreso.final_verdadero_disponible(p)
	return Progreso.fragmento_disponible(p, id)


func _nombre_fragmento(id: StringName) -> String:
	var partes: Dictionary = DatosArchivo.partir(id)
	return tr("ARCH_NOMBRE") % [String(partes["mision"]).to_upper(), int(partes["indice"])]


func _texto_boton_archivo(p: Dictionary, id: StringName, abierta: bool) -> String:
	if id == DatosArchivo.ID_FINAL:
		return tr("ARCH_FINAL_NOMBRE") if abierta else "🔒 ???"
	if not abierta:
		return "🔒 %s · %s" % [_nombre_fragmento(id), tr("ARCH_SIN_RECUPERAR")]
	if not Progreso.fragmento_leido(p, id):
		return "%s · %s" % [_nombre_fragmento(id), tr("ARCH_NUEVO")]
	return _nombre_fragmento(id)


func _mostrar_archivo(id: StringName) -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	_clase_lbl.text = tr("GAL_CAT_ARCHIVO")
	if _modelo_actual != null:
		_visor_raiz.remove_child(_modelo_actual)
		_modelo_actual.queue_free()
		_modelo_actual = null
	var abierta: bool = _archivo_abierto(p, id)
	var es_final: bool = id == DatosArchivo.ID_FINAL
	if es_final:
		_nombre_lbl.text = tr("ARCH_FINAL_NOMBRE") if abierta else "🔒 ???"
		_lore_lbl.text = tr("ARCH_FINAL_TXT") if abierta else tr("ARCH_FINAL_BLOQ")
		_stats_lbl.text = tr("ARCH_FINAL_PROGRESO") % [Progreso.nucleos_campana(p), DatosArchivo.TOTAL]
	elif abierta:
		var partes: Dictionary = DatosArchivo.partir(id)
		var ficha_mision: Dictionary = DatosCampana.ficha(StringName(partes["mision"]))
		_nombre_lbl.text = _nombre_fragmento(id)
		_lore_lbl.text = tr(DatosArchivo.clave_texto(id))
		_stats_lbl.text = tr("ARCH_ORIGEN") % [int(partes["indice"]), tr(String(ficha_mision["nombre"]))]
		if Progreso.marcar_fragmento_leido(p, id):
			Guardado.guardar()
			_refrescar_boton_archivo(p, id)
	else:
		var partes_b: Dictionary = DatosArchivo.partir(id)
		_nombre_lbl.text = "🔒 " + _nombre_fragmento(id)
		_lore_lbl.text = tr("ARCH_BLOQUEADO_TXT") % [int(partes_b["indice"]), String(partes_b["mision"]).to_upper()]
		_stats_lbl.text = ""
	if abierta:
		var cristal: MeshInstance3D = MeshInstance3D.new()
		var prisma: PrismMesh = PrismMesh.new()
		prisma.size = Vector3(2.2, 2.8, 2.2)
		cristal.mesh = prisma
		cristal.material_override = Materiales.obtener(&"aviso")
		cristal.scale = Vector3.ONE * (2.0 if es_final else 1.5)
		_modelo_actual = cristal
		_visor_raiz.add_child(_modelo_actual)


## Quita la marca NUEVO del botón de un fragmento recién leído.
func _refrescar_boton_archivo(p: Dictionary, id: StringName) -> void:
	for b: Button in _lista_btns:
		if StringName(b.get_meta(&"ficha_id")) == id:
			b.text = _texto_boton_archivo(p, id, true)
			return


func _texto_stats(id: StringName, clase: StringName) -> String:
	if clase == &"nave":
		var n: Dictionary = DatosNaves.nave(id)
		return "%s %d · %s %d · %s %d m/s · %s %d" % [
			tr("HUD_VIDA"), roundi(float(n["vida"])),
			tr("HUD_ESCUDO"), roundi(float(n["escudo"])),
			tr("STAT_VELOCIDAD"), roundi(float(n["velocidad_turbo"])),
			tr("RAMA_ARMAS"), roundi(float(n["laser_dano"]) * 2.0),
		]
	if clase == &"enemigo" and DatosEnemigos.TIPOS.has(id):
		var e: Dictionary = DatosEnemigos.tipo(id)
		return "%s %d · %s %d m/s · %s %d" % [
			tr("HUD_VIDA"), roundi(float(e["vida"])),
			tr("STAT_VELOCIDAD"), roundi(float(e.get("velocidad", 0.0))),
			tr("HUD_PUNTAJE"), int(e["puntaje"]),
		]
	if clase == &"jefe" and DatosJefes.tiene(id):
		var j: Dictionary = DatosJefes.jefe(id)
		var total_hp: float = 0.0
		for parte: Variant in (j.get("partes", []) as Array):
			total_hp += float((parte as Dictionary).get("vida", 0.0))
		return "%s %d · %s: %d" % [
			tr("HUD_VIDA"), roundi(total_hp),
			tr("GAL_PARTES"), (j.get("partes", []) as Array).size(),
		]
	return ""


func _al_input_visor(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		var mb: InputEventMouseButton = evento as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando = mb.pressed
			if mb.pressed:
				_auto_giro = false
		elif mb.pressed and _cam != null:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_cam.position.z = maxf(4.5, _cam.position.z - 0.8)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_cam.position.z = minf(16.0, _cam.position.z + 0.8)
	elif evento is InputEventMouseMotion and _arrastrando:
		var mm: InputEventMouseMotion = evento as InputEventMouseMotion
		_rot_orbita.y += mm.relative.x * 0.01
		_rot_orbita.x = clampf(_rot_orbita.x + mm.relative.y * 0.01, -1.1, 1.1)


func _process(delta: float) -> void:
	if _visor_raiz == null or DisplayServer.get_name() == "headless":
		return
	if _auto_giro:
		_rot_orbita.y += delta * 0.55
	var orbita_x: float = ControlJugador.ejes_mira_mando().x
	if Dispositivos.tipo_actual == Dispositivos.TECLADO and not _lista_btns.any(func(b: Button) -> bool: return b.has_focus()):
		orbita_x = Input.get_axis(&"guinada_izq", &"guinada_der")
	if absf(orbita_x) > 0.0:
		_auto_giro = false
		_rot_orbita.y += orbita_x * delta * 1.8
	_visor_raiz.rotation = Vector3(_rot_orbita.x, _rot_orbita.y, 0.0)


func _unhandled_input(evento: InputEvent) -> void:
	var paso: int = NavMenu.paso_pestana(evento)
	if paso != 0:
		Sonido.efecto(&"ui_mover")
		_cambiar_categoria(NavMenu.ciclar(CATEGORIAS, _categoria, paso))
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
