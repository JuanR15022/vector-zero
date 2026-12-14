class_name Hangar
extends Control
## Hangar táctico (GDD §4, §5, §10.3, §13.3): visor 3D con la nave girando y pintura en vivo,
## pestañas Naves (estadísticas en barras + desbloqueos), Mejoras (3 ramas × 5 niveles), Armas (fase 9C: 12 por
## rareza, con marco del color de su rareza; se equipan o se compran), Habilidades (4, con rasgo y acción) y Pinturas
## (10 estilos; los de precio se compran con créditos del juego). v1.2 (naves con créditos): las 6 naves muestran su ficha
## (rareza, estilo, rasgo, barras comparadas), su precio y lo que falta ("te faltan 320 cr"); comprar pide confirmación y
## destella según la rareza. Con el MODO PRUEBA activo la cabecera trae el botón para salir de él.
## Conserva `despegar`, `_ramas` y `_creditos` para compatibilidad con tests/test_hangar.gd.

signal despegar(mision: StringName)
signal volver

const TABS: Array[StringName] = [&"naves", &"mejoras", &"armas", &"pilotos", &"pinturas"]

var _creditos: Label
var _ramas: Dictionary = {}
var _tab_btns: Dictionary = {}
var _contenedores_tab: Dictionary = {}
var _naves_filas: Dictionary = {}
var _pinturas_filas: Dictionary = {}
var _armas_filas: Dictionary = {}
var _pilotos_filas: Dictionary = {}
var _barras_stats: Dictionary = {}
var _rasgo_lbl: Label
var _mision_opt: SelectorCiclo
var _dif_opt: SelectorCiclo
var _btn_volver: Button
var _btn_despegar: Button
var _aviso: Label
var _visor_raiz: Node3D = null
var _modelo_nave: Node3D = null
var _creditos_visibles: int = -1
var _tab_activa: StringName = &"mejoras"
## Nave que muestra el visor 3D (la equipada o la de la fila con el foco en la pestaña Naves).
var _nave_visor: StringName = &""
## v1.2: salir del MODO PRUEBA desde el hangar y confirmación de compra de naves.
var _btn_prueba: Button
var _conf_nave: Control
var _conf_titulo: Label
var _conf_texto: Label
var _conf_resto: Label
var _btn_conf_no: Button
var _btn_conf_si: Button
var _conf_id: StringName = &""


func _ready() -> void:
	# v1.3 M: los tamaños fijos de las fichas pasan por TemaUI.tam_texto (antes no crecían con el texto al 130 %).
	RepetidorStick.instalar()
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_construir()
	_llenar_selectores()
	_refrescar()
	_mostrar_tab(&"mejoras")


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

	# Cabecera: título + créditos siempre visibles.
	var cab: HBoxContainer = HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	raiz.add_child(cab)

	var titulo: Label = Label.new()
	titulo.text = tr("HANGAR_TITULO")
	TemaUI.titulo(titulo, 32)
	titulo.add_theme_color_override("font_color", TemaUI.CIAN)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(titulo)

	_btn_prueba = Button.new()
	_btn_prueba.text = tr("PRUEBA_SALIR")
	_btn_prueba.custom_minimum_size = Vector2(0.0, 44.0)
	TemaUI.boton_acento(_btn_prueba, DatosCodigoPrueba.COLOR_REVERSA)
	TemaUI.conectar_sonido_boton(_btn_prueba)
	_btn_prueba.visible = false
	_btn_prueba.pressed.connect(_salir_modo_prueba)
	cab.add_child(_btn_prueba)

	var caja_cr: PanelContainer = PanelContainer.new()
	caja_cr.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.AMARILLO, 2, 6, 16, 8))
	cab.add_child(caja_cr)
	_creditos = Label.new()
	_creditos.add_theme_font_size_override("font_size", TemaUI.tam_texto(22))
	_creditos.add_theme_color_override("font_color", TemaUI.AMARILLO)
	caja_cr.add_child(_creditos)

	# Cuerpo principal: visor 3D a la izquierda, pestañas a la derecha.
	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 24)
	raiz.add_child(cuerpo)

	var col_visor: VBoxContainer = VBoxContainer.new()
	col_visor.custom_minimum_size = Vector2(460.0, 0.0)
	col_visor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_visor.add_theme_constant_override("separation", 12)
	cuerpo.add_child(col_visor)

	_crear_visor(col_visor)
	_crear_panel_stats(col_visor)

	var col_tabs: VBoxContainer = VBoxContainer.new()
	col_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_tabs.add_theme_constant_override("separation", 12)
	cuerpo.add_child(col_tabs)

	var fila_tabs: HBoxContainer = HBoxContainer.new()
	fila_tabs.add_theme_constant_override("separation", 10)
	col_tabs.add_child(fila_tabs)
	var btns_tab: Array[Control] = []
	for tab: StringName in TABS:
		var tb: Button = Button.new()
		tb.text = tr("HANGAR_TAB_" + String(tab).to_upper())
		tb.custom_minimum_size = Vector2(118.0, 42.0)
		TemaUI.conectar_sonido_boton(tb)
		tb.pressed.connect(_mostrar_tab.bind(tab))
		NavMenu.al_enfocar(tb, _enfocar_tab.bind(tab))
		fila_tabs.add_child(tb)
		_tab_btns[tab] = tb
		btns_tab.append(tb)
	TemaUI.encadenar_foco_horizontal(btns_tab)
	var hueco_tabs: Control = Control.new()
	hueco_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_tabs.add_child(hueco_tabs)
	fila_tabs.add_child(NavMenu.ayuda_pestanas())

	var panel_contenido: PanelContainer = PanelContainer.new()
	panel_contenido.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_tabs.add_child(panel_contenido)

	var pila: Control = Control.new()
	pila.set_anchors_preset(Control.PRESET_FULL_RECT)
	pila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_contenido.add_child(pila)

	_contenedores_tab[&"naves"] = _construir_tab_naves(pila)
	_contenedores_tab[&"mejoras"] = _construir_tab_mejoras(pila)
	_contenedores_tab[&"armas"] = _construir_tab_armas(pila)
	_contenedores_tab[&"pilotos"] = _construir_tab_pilotos(pila)
	_contenedores_tab[&"pinturas"] = _construir_tab_pinturas(pila)

	# Pie: misión rápida, dificultad, aviso y Volver/Despegar.
	var pie: HBoxContainer = HBoxContainer.new()
	pie.add_theme_constant_override("separation", 12)
	raiz.add_child(pie)

	var lbl_m: Label = Label.new()
	lbl_m.text = tr("HANGAR_MISION") + ":"
	pie.add_child(lbl_m)
	# v1.1: selectores de ciclo en vez de desplegables (se cambian con Aceptar; con el mando no se abre ninguna ventana).
	_mision_opt = SelectorCiclo.new()
	_mision_opt.custom_minimum_size = Vector2(300.0, 40.0)
	_mision_opt.clip_text = true
	TemaUI.conectar_sonido_boton(_mision_opt)
	pie.add_child(_mision_opt)

	var lbl_d: Label = Label.new()
	lbl_d.text = tr("HANGAR_DIFICULTAD") + ":"
	pie.add_child(lbl_d)
	_dif_opt = SelectorCiclo.new()
	_dif_opt.custom_minimum_size = Vector2(190.0, 40.0)
	TemaUI.conectar_sonido_boton(_dif_opt)
	_dif_opt.item_selected.connect(_al_elegir_dificultad)
	pie.add_child(_dif_opt)

	_aviso = Label.new()
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
	_aviso.add_theme_color_override("font_color", TemaUI.NARANJA)
	pie.add_child(_aviso)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(140.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)

	_btn_despegar = Button.new()
	_btn_despegar.text = tr("HANGAR_DESPEGAR")
	_btn_despegar.custom_minimum_size = Vector2(190.0, 44.0)
	TemaUI.boton_principal(_btn_despegar, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_despegar)
	_btn_despegar.pressed.connect(_despegar)
	pie.add_child(_btn_despegar)
	_construir_confirmacion_nave()


## Confirmación de compra de una nave (velo + panel centrado; el foco no sale de sus dos botones).
func _construir_confirmacion_nave() -> void:
	_conf_nave = Control.new()
	_conf_nave.visible = false
	_conf_nave.set_anchors_preset(Control.PRESET_FULL_RECT)
	_conf_nave.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_conf_nave)
	var velo: ColorRect = ColorRect.new()
	velo.color = Color(0.0, 0.01, 0.03, 0.72)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_conf_nave.add_child(velo)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	panel.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.03, 0.06, 0.1, 0.97), TemaUI.AMARILLO, 2, 10, 28, 22))
	_conf_nave.add_child(panel)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	panel.add_child(caja)
	_conf_titulo = TemaUI.titulo(Label.new(), 24, TemaUI.AMARILLO)
	_conf_titulo.text = tr("HANGAR_NAVE_COMPRAR_TIT")
	caja.add_child(_conf_titulo)
	_conf_texto = Label.new()
	_conf_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conf_texto.add_theme_font_size_override("font_size", TemaUI.tam_texto(19))
	caja.add_child(_conf_texto)
	_conf_resto = Label.new()
	_conf_resto.add_theme_font_size_override("font_size", TemaUI.tam_texto(15))
	_conf_resto.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	caja.add_child(_conf_resto)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_END
	fila.add_theme_constant_override("separation", 12)
	caja.add_child(fila)
	_btn_conf_no = Button.new()
	_btn_conf_no.text = tr("UI_CANCELAR")
	_btn_conf_no.custom_minimum_size = Vector2(150.0, 46.0)
	TemaUI.conectar_sonido_boton(_btn_conf_no, &"ui_volver")
	_btn_conf_no.pressed.connect(_cerrar_confirmacion_nave)
	fila.add_child(_btn_conf_no)
	_btn_conf_si = Button.new()
	_btn_conf_si.text = tr("HANGAR_NAVE_COMPRAR_SI")
	_btn_conf_si.custom_minimum_size = Vector2(200.0, 46.0)
	TemaUI.boton_principal(_btn_conf_si, TemaUI.AMARILLO)
	TemaUI.conectar_sonido_boton(_btn_conf_si)
	_btn_conf_si.pressed.connect(_confirmar_compra_nave)
	fila.add_child(_btn_conf_si)
	TemaUI.encadenar_foco_horizontal([_btn_conf_no, _btn_conf_si])
	for b: Button in [_btn_conf_no, _btn_conf_si]:
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)


func _crear_visor(padre: VBoxContainer) -> void:
	var marco: PanelContainer = PanelContainer.new()
	marco.custom_minimum_size = Vector2(460.0, 270.0)
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	padre.add_child(marco)

	var cont: SubViewportContainer = SubViewportContainer.new()
	cont.stretch = true
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.add_child(cont)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if DisplayServer.get_name() == "headless" else SubViewport.UPDATE_ALWAYS
	cont.add_child(vp)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.045, 0.085)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.48, 0.62)
	env.ambient_light_energy = 0.85
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var luz_clave: DirectionalLight3D = DirectionalLight3D.new()
	luz_clave.rotation_degrees = Vector3(-35.0, 35.0, 0.0)
	luz_clave.light_energy = 1.6
	luz_clave.light_color = Color(0.95, 0.98, 1.0)
	vp.add_child(luz_clave)

	var luz_contra: DirectionalLight3D = DirectionalLight3D.new()
	luz_contra.rotation_degrees = Vector3(20.0, -145.0, 0.0)
	luz_contra.light_energy = 0.9
	luz_contra.light_color = TemaUI.CIAN
	vp.add_child(luz_contra)

	var cam: Camera3D = Camera3D.new()
	cam.position = Vector3(0.0, 2.3, 8.2)
	vp.add_child(cam)
	cam.look_at(Vector3.ZERO, Vector3.UP)

	_visor_raiz = Node3D.new()
	_visor_raiz.rotation_degrees = Vector3(6.0, -28.0, 0.0)
	vp.add_child(_visor_raiz)
	_crear_plataforma(vp)


## Plataforma holográfica bajo la nave del visor: disco oscuro con dos anillos cian emisivos.
func _crear_plataforma(vp: SubViewport) -> void:
	var base: MeshInstance3D = MeshInstance3D.new()
	var disco: CylinderMesh = CylinderMesh.new()
	disco.top_radius = 2.9
	disco.bottom_radius = 3.05
	disco.height = 0.12
	disco.radial_segments = 48
	base.mesh = disco
	var mat_base: StandardMaterial3D = StandardMaterial3D.new()
	mat_base.albedo_color = Color(0.03, 0.06, 0.1)
	mat_base.metallic = 0.6
	mat_base.roughness = 0.3
	base.material_override = mat_base
	base.position = Vector3(0.0, -1.75, 0.0)
	vp.add_child(base)
	for datos: Vector3 in [Vector3(2.75, 2.85, 0.9), Vector3(1.7, 1.75, 0.45)]:
		var anillo: MeshInstance3D = MeshInstance3D.new()
		var toro: TorusMesh = TorusMesh.new()
		toro.inner_radius = datos.x
		toro.outer_radius = datos.y
		toro.rings = 48
		anillo.mesh = toro
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = TemaUI.CIAN
		mat.emission_enabled = true
		mat.emission = TemaUI.CIAN
		mat.emission_energy_multiplier = datos.z
		anillo.material_override = mat
		anillo.position = Vector3(0.0, -1.68, 0.0)
		vp.add_child(anillo)


func _crear_panel_stats(padre: VBoxContainer) -> void:
	var panel: PanelContainer = PanelContainer.new()
	padre.add_child(panel)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	panel.add_child(caja)

	caja.add_child(FichaEquipo.identidad_piloto())
	for clave: String in ["vida", "escudo", "velocidad", "giro", "laser"]:
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 10)
		caja.add_child(fila)
		var lbl: Label = Label.new()
		lbl.text = tr("STAT_" + clave.to_upper())
		lbl.custom_minimum_size = Vector2(115.0, 0.0)
		lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		fila.add_child(lbl)
		var barra: ProgressBar = ProgressBar.new()
		barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barra.custom_minimum_size = Vector2(0.0, 14.0)
		barra.max_value = 100.0
		barra.show_percentage = false
		fila.add_child(barra)
		var val_lbl: Label = Label.new()
		val_lbl.custom_minimum_size = Vector2(72.0, 0.0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		fila.add_child(val_lbl)
		_barras_stats[clave] = [barra, val_lbl]

	_rasgo_lbl = Label.new()
	_rasgo_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rasgo_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
	_rasgo_lbl.add_theme_color_override("font_color", TemaUI.CIAN)
	caja.add_child(_rasgo_lbl)


func _construir_tab_naves(padre: Control) -> Control:
	var desplazar: ScrollContainer = _desplazable(padre)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", 12)
	desplazar.add_child(caja)

	var controles: Array[Control] = []
	for id: StringName in DatosNaves.ORDEN:
		var rareza_id: StringName = FichaEquipo.rareza_nave(id)
		var color_r: Color = DatosRareza.color_rareza(rareza_id)
		var fila_panel: PanelContainer = PanelContainer.new()
		fila_panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.BORDE, 1, 6, 14, 10))
		caja.add_child(fila_panel)

		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 14)
		fila_panel.add_child(fila)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		fila.add_child(info)

		var cab: HBoxContainer = HBoxContainer.new()
		cab.add_theme_constant_override("separation", 8)
		info.add_child(cab)
		var nombre_lbl: Label = Label.new()
		nombre_lbl.text = tr(String((DatosNaves.FICHAS[id] as Dictionary)["nombre"]))
		nombre_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(20))
		cab.add_child(nombre_lbl)
		cab.add_child(FichaEquipo.chip_rareza(rareza_id))

		var estilo_lbl: Label = Label.new()
		estilo_lbl.text = tr("HANGAR_ESTILO") % tr(String((DatosNaves.FICHAS[id] as Dictionary)["estilo"]))
		estilo_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		estilo_lbl.add_theme_color_override("font_color", color_r)
		info.add_child(estilo_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = tr("GALERIA_" + String(id).to_upper())
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		desc_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		info.add_child(desc_lbl)

		var cond_lbl: Label = Label.new()
		cond_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cond_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		cond_lbl.add_theme_color_override("font_color", TemaUI.NARANJA)
		info.add_child(cond_lbl)

		# Precio en créditos y lo que falta (solo mientras la nave está bloqueada).
		var precio_lbl: Label = Label.new()
		precio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		precio_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(15))
		precio_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO)
		info.add_child(precio_lbl)

		# Barras de estadísticas de ESTA nave; la flecha compara con la nave equipada.
		var stats: VBoxContainer = VBoxContainer.new()
		stats.custom_minimum_size = Vector2(250.0, 0.0)
		stats.add_theme_constant_override("separation", 3)
		fila.add_child(stats)
		var barras: Array = []
		for clave: String in FichaEquipo.ESTADISTICAS_NAVE:
			var f_stat: HBoxContainer = HBoxContainer.new()
			f_stat.add_theme_constant_override("separation", 6)
			stats.add_child(f_stat)
			var etiqueta: Label = Label.new()
			etiqueta.text = tr("STAT_ARMAMENTO" if clave == "laser" else "STAT_" + clave.to_upper())
			etiqueta.custom_minimum_size = Vector2(82.0, 0.0)
			etiqueta.add_theme_font_size_override("font_size", TemaUI.tam_texto(12))
			etiqueta.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
			f_stat.add_child(etiqueta)
			var barra: ProgressBar = ProgressBar.new()
			barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			barra.custom_minimum_size = Vector2(0.0, 9.0)
			barra.max_value = 100.0
			barra.show_percentage = false
			f_stat.add_child(barra)
			var delta_lbl: Label = Label.new()
			delta_lbl.custom_minimum_size = Vector2(74.0, 0.0)
			delta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			delta_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(12))
			f_stat.add_child(delta_lbl)
			barras.append([barra, delta_lbl])

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(140.0, 44.0)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		TemaUI.conectar_sonido_boton(btn)
		btn.pressed.connect(_elegir_nave.bind(id))
		btn.focus_entered.connect(_previsualizar_nave.bind(id))
		fila.add_child(btn)
		controles.append(btn)
		_naves_filas[id] = [nombre_lbl, cond_lbl, btn, barras, precio_lbl, fila_panel]
	TemaUI.encadenar_foco_vertical(controles)
	return desplazar


func _construir_tab_mejoras(padre: Control) -> VBoxContainer:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.add_theme_constant_override("separation", 14)
	padre.add_child(caja)

	var controles: Array[Control] = []
	for rama: String in DatosMejoras.RAMAS:
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.BORDE, 1, 6, 14, 12))
		caja.add_child(panel)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 16)
		panel.add_child(hbox)

		var izq: VBoxContainer = VBoxContainer.new()
		izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		izq.add_theme_constant_override("separation", 6)
		hbox.add_child(izq)

		var etiqueta: Label = Label.new()
		etiqueta.add_theme_font_size_override("font_size", TemaUI.tam_texto(20))
		izq.add_child(etiqueta)

		var barra: ProgressBar = ProgressBar.new()
		barra.max_value = float(DatosMejoras.NIVEL_MAX)
		barra.custom_minimum_size = Vector2(0.0, 14.0)
		barra.show_percentage = false
		izq.add_child(barra)

		var detalle: Label = Label.new()
		detalle.add_theme_font_size_override("font_size", TemaUI.tam_texto(15))
		detalle.add_theme_color_override("font_color", TemaUI.CIAN)
		detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		izq.add_child(detalle)

		var boton: Button = Button.new()
		boton.custom_minimum_size = Vector2(210.0, 48.0)
		TemaUI.conectar_sonido_boton(boton, &"ui_comprar")
		boton.pressed.connect(_comprar.bind(rama))
		hbox.add_child(boton)
		controles.append(boton)
		# Índices 0 y 1 respetan el contrato de test_hangar.gd: [etiqueta, boton, barra, detalle].
		_ramas[rama] = [etiqueta, boton, barra, detalle]
	TemaUI.encadenar_foco_vertical(controles)
	return caja


func _construir_tab_pinturas(padre: Control) -> Control:
	var desplazar: ScrollContainer = _desplazable(padre)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", 10)
	desplazar.add_child(caja)

	var controles: Array[Control] = []
	for id: StringName in DatosNaves.PINTURAS_ORDEN:
		var def: Dictionary = DatosNaves.pintura(id)
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.BORDE, 1, 6, 12, 8))
		caja.add_child(panel)

		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		panel.add_child(fila)

		var muestra_casco: ColorRect = ColorRect.new()
		muestra_casco.custom_minimum_size = Vector2(26.0, 28.0)
		muestra_casco.color = def["casco"] as Color
		fila.add_child(muestra_casco)

		var muestra_acento: ColorRect = ColorRect.new()
		muestra_acento.custom_minimum_size = Vector2(14.0, 28.0)
		muestra_acento.color = def["acento"] as Color
		fila.add_child(muestra_acento)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(info)

		var nombre_lbl: Label = Label.new()
		nombre_lbl.text = tr(String(def["nombre"]))
		nombre_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(19))
		info.add_child(nombre_lbl)

		var cond_lbl: Label = Label.new()
		cond_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		cond_lbl.add_theme_color_override("font_color", TemaUI.NARANJA)
		info.add_child(cond_lbl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(150.0, 38.0)
		TemaUI.conectar_sonido_boton(btn)
		btn.pressed.connect(_elegir_pintura.bind(id))
		fila.add_child(btn)
		controles.append(btn)
		_pinturas_filas[id] = [cond_lbl, btn, panel]
	TemaUI.encadenar_foco_vertical(controles)
	return desplazar


func _desplazable(padre: Control) -> ScrollContainer:
	var desplazar: ScrollContainer = ScrollContainer.new()
	desplazar.set_anchors_preset(Control.PRESET_FULL_RECT)
	desplazar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazar.follow_focus = true
	padre.add_child(desplazar)
	return desplazar


## Armas por rareza (fase 9C): marco y franja del color de la rareza, ranura, efecto y cómo se consigue.
func _construir_tab_armas(padre: Control) -> Control:
	var desplazar: ScrollContainer = _desplazable(padre)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", 8)
	desplazar.add_child(caja)
	var controles: Array[Control] = []
	for id: StringName in DatosRareza.ORDEN:
		var def: Dictionary = DatosRareza.arma(id)
		var rareza_id: StringName = StringName(def.get("rareza", &"comun"))
		var color: Color = DatosRareza.color_rareza(rareza_id)
		var grosor: int = 2 if DatosRareza.orden_rareza(id) >= 2 else 1
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, color, grosor, 6, 12, 8))
		caja.add_child(panel)
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		panel.add_child(fila)
		var franja: ColorRect = ColorRect.new()
		franja.custom_minimum_size = Vector2(8.0, 52.0)
		franja.color = color
		fila.add_child(franja)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(info)
		var nombre_lbl: Label = Label.new()
		var ranura: String = tr("HANGAR_PRIMARIA" if StringName(def["ranura"]) == &"primaria" else "HANGAR_SECUNDARIA")
		nombre_lbl.text = "%s  ·  %s · %s" % [tr(String(def["nombre"])), tr(String(DatosRareza.rareza(rareza_id)["nombre"])), ranura]
		nombre_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(19))
		nombre_lbl.add_theme_color_override("font_color", color)
		info.add_child(nombre_lbl)
		var desc_lbl: Label = Label.new()
		desc_lbl.text = tr(String(def["desc"]))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(15))
		desc_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		info.add_child(desc_lbl)
		var cmp_rtl: RichTextLabel = FichaEquipo.etiqueta_comparacion("", 14)
		info.add_child(cmp_rtl)
		var cond_lbl: Label = Label.new()
		cond_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cond_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		cond_lbl.add_theme_color_override("font_color", TemaUI.NARANJA)
		info.add_child(cond_lbl)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(170.0, 40.0)
		TemaUI.conectar_sonido_boton(btn)
		btn.pressed.connect(_accion_arma.bind(id))
		fila.add_child(btn)
		controles.append(btn)
		_armas_filas[id] = [cond_lbl, btn, panel, cmp_rtl]
	TemaUI.encadenar_foco_vertical(controles)
	return desplazar


## Habilidades de Mateo: rasgo pasivo, acción y procedencia. Se desbloquean jugando o con créditos.
func _construir_tab_pilotos(padre: Control) -> Control:
	var desplazar: ScrollContainer = _desplazable(padre)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", 10)
	desplazar.add_child(caja)
	var controles: Array[Control] = []
	for id: StringName in DatosPilotos.ORDEN:
		var ficha_p: Dictionary = DatosPilotos.ficha(id)
		var color: Color = ficha_p.get("color", TemaUI.CIAN) as Color
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, color, 1, 6, 12, 10))
		caja.add_child(panel)
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 14)
		panel.add_child(fila)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(info)
		var cab_p: HBoxContainer = HBoxContainer.new()
		cab_p.add_theme_constant_override("separation", 8)
		info.add_child(cab_p)
		var nombre_lbl: Label = Label.new()
		nombre_lbl.text = tr(String(ficha_p["nombre"]))
		nombre_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nombre_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nombre_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(20))
		nombre_lbl.add_theme_color_override("font_color", color)
		cab_p.add_child(nombre_lbl)
		var rareza: PanelContainer = FichaEquipo.chip_rareza(FichaEquipo.rareza_piloto(id))
		rareza.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cab_p.add_child(rareza)
		var fuente_habilidad: HBoxContainer = HBoxContainer.new()
		info.add_child(fuente_habilidad)
		var retrato: TextureRect = TextureRect.new()
		retrato.custom_minimum_size = Vector2(24.0, 24.0)
		retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		retrato.texture = TemaUI.cargar_textura(String(ficha_p["retrato_mentor"]))
		fuente_habilidad.add_child(retrato)
		var mentor: Label = Label.new()
		mentor.text = tr("HANGAR_HABILIDAD_MENTOR") % tr(String(ficha_p["mentor"]))
		mentor.add_theme_font_size_override("font_size", TemaUI.tam_texto(13))
		mentor.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		fuente_habilidad.add_child(mentor)
		var estilo_p: Label = Label.new()
		estilo_p.text = tr("HANGAR_ESTILO_REC") % tr(String(ficha_p["estilo"]))
		estilo_p.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		estilo_p.add_theme_color_override("font_color", TemaUI.CIAN)
		info.add_child(estilo_p)
		# Rasgo pasivo (siempre activo) y habilidad activa (con su botón).
		var cap_pasivo: Label = Label.new()
		cap_pasivo.text = tr("HANGAR_PILOTO_PASIVO")
		cap_pasivo.add_theme_font_size_override("font_size", TemaUI.tam_texto(12))
		cap_pasivo.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		info.add_child(cap_pasivo)
		var lbl_rasgo: Label = Label.new()
		lbl_rasgo.text = tr(String(ficha_p["rasgo"]))
		lbl_rasgo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_rasgo.add_theme_font_size_override("font_size", TemaUI.tam_texto(15))
		lbl_rasgo.add_theme_color_override("font_color", TemaUI.TITANIO)
		info.add_child(lbl_rasgo)
		var cab_act: HBoxContainer = HBoxContainer.new()
		cab_act.add_theme_constant_override("separation", 8)
		info.add_child(cab_act)
		var cap_activa: Label = Label.new()
		cap_activa.text = tr("HANGAR_PILOTO_ACTIVA")
		cap_activa.add_theme_font_size_override("font_size", TemaUI.tam_texto(12))
		cap_activa.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		cab_act.add_child(cap_activa)
		cab_act.add_child(IconosEntrada.aviso(&"habilidad", "HANGAR_PILOTO_BOTON"))
		var lbl_hab: Label = Label.new()
		var clave_hab: String = String(ficha_p["habilidad"])
		# La habilidad ya no se dispara sola con el jugador: texto sin "(se activa con...)" si existe.
		if TranslationServer.translate(clave_hab + "_BOTON") != clave_hab + "_BOTON":
			clave_hab += "_BOTON"
		lbl_hab.text = tr(clave_hab)
		lbl_hab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_hab.add_theme_font_size_override("font_size", TemaUI.tam_texto(15))
		lbl_hab.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		info.add_child(lbl_hab)
		var cond_lbl: Label = Label.new()
		cond_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cond_lbl.add_theme_font_size_override("font_size", TemaUI.tam_texto(14))
		cond_lbl.add_theme_color_override("font_color", TemaUI.NARANJA)
		info.add_child(cond_lbl)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(170.0, 42.0)
		TemaUI.conectar_sonido_boton(btn)
		btn.pressed.connect(_accion_piloto.bind(id))
		fila.add_child(btn)
		controles.append(btn)
		_pilotos_filas[id] = [cond_lbl, btn, panel]
	TemaUI.encadenar_foco_vertical(controles)
	return desplazar


## Condición de desbloqueo legible (las claves nuevas de la fase 9C se traducen aquí).
static func texto_condicion(condicion: Dictionary) -> String:
	var partes: PackedStringArray = []
	var resto: Dictionary = condicion.duplicate()
	var asalto: bool = resto.has("asalto_completo")
	var tienda: bool = resto.has("tienda")
	resto.erase("asalto_completo")
	resto.erase("tienda")
	var base: String = TemaUI.formatear_condicion(resto)
	if not base.is_empty():
		partes.append(base)
	if asalto:
		partes.append(TranslationServer.translate("COND_ASALTO"))
	if tienda and partes.is_empty():
		partes.append(TranslationServer.translate("COND_TIENDA"))
	return (" " + TranslationServer.translate("COND_O") + " ").join(partes)


func _accion_arma(id: StringName) -> void:
	var p: Dictionary = _progreso()
	var ok: bool = false
	var compra: bool = not String(id) in (p.get("armas", []) as Array)
	if not compra:
		ok = Progreso.equipar_arma(p, id)
	else:
		ok = Progreso.comprar_arma(p, id, true)
	if not ok:
		Sonido.efecto(&"ui_error")
		return
	Guardado.guardar()
	_refrescar()
	TemaUI.destello_rareza((_armas_filas[id] as Array)[2] as Control, DatosRareza.color_de_arma(id),
		StringName(DatosRareza.arma(id).get("rareza", &"comun")), compra)


func _accion_piloto(id: StringName) -> void:
	var p: Dictionary = _progreso()
	var ok: bool = false
	var compra: bool = not String(id) in (p.get("pilotos", []) as Array)
	if not compra:
		ok = Progreso.equipar_piloto(p, id)
	else:
		ok = Progreso.comprar_piloto(p, id, true)
	if not ok:
		Sonido.efecto(&"ui_error")
		return
	# El equipado queda en el guardado (Progreso.equipar_piloto); Juego.piloto_elegido es solo para --piloto= del bot y
	# escribirlo aquí lo arrastraba a "Nueva campaña" (B-036).
	Guardado.guardar()
	_refrescar()
	# Comprar una habilidad suena como una épica; cambiar la equipada, como equipar.
	TemaUI.destello_rareza((_pilotos_filas[id] as Array)[2] as Control, DatosPilotos.ficha(id).get("color", TemaUI.CIAN) as Color,
		&"epica" if compra else &"comun", compra)


func _llenar_selectores() -> void:
	var p: Dictionary = _progreso()
	# v1.3 campaña lineal: solo las misiones abiertas; empieza en la siguiente de la historia (las superadas se rejuegan).
	var siguiente: StringName = Progreso.siguiente_mision(p)
	for id: StringName in Progreso.misiones_abiertas(p):
		if not DatosCampana.tiene_nivel(id):
			continue
		var nombre_m: String = tr(String(DatosCampana.ficha(id)["nombre"]))
		if id == siguiente and not Progreso.completada(p, id):
			nombre_m = tr("HANGAR_MISION_SIGUIENTE") % nombre_m
		elif Progreso.completada(p, id):
			nombre_m = tr("HANGAR_MISION_REJUEGO") % nombre_m
		_mision_opt.add_item(nombre_m)
		_mision_opt.set_item_metadata(_mision_opt.item_count - 1, id)
		if id == siguiente:
			_mision_opt.select(_mision_opt.item_count - 1)
	for dif: StringName in Progreso.dificultades(p):
		_dif_opt.add_item(tr(String(DatosDificultad.nivel(dif)["nombre"])))
		_dif_opt.set_item_metadata(_dif_opt.item_count - 1, dif)
		if String(dif) == String(p.get("dificultad", "normal")):
			_dif_opt.select(_dif_opt.item_count - 1)


func _progreso() -> Dictionary:
	return Guardado.datos["progreso"]


## El foco (mando o teclado) llegó a una pestaña: su contenido se muestra al instante, sin confirmar.
func _enfocar_tab(tab: StringName) -> void:
	if tab != _tab_activa:
		_mostrar_tab(tab)


func _mostrar_tab(tab: StringName) -> void:
	_tab_activa = tab
	var equipada: StringName = StringName(String(_progreso().get("nave", "vector")))
	if tab != &"naves" and _nave_visor != equipada and _visor_raiz != null:
		_actualizar_modelo_3d(Progreso.pintura_equipada(_progreso()), equipada)
	for t: StringName in TABS:
		var cont: Control = _contenedores_tab[t] as Control
		cont.visible = t == tab
		var tb: Button = _tab_btns[t] as Button
		if t == tab:
			TemaUI.boton_acento(tb, TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(tb)
	_enlazar_foco_hangar()
	(_tab_btns[tab] as Button).grab_focus()


func _enlazar_foco_hangar() -> void:
	var tab: Button = _tab_btns[_tab_activa] as Button
	var panel: Control = _contenedores_tab[_tab_activa] as Control
	var columna: Array[Control] = []
	if _btn_prueba != null and _btn_prueba.visible:
		columna.append(_btn_prueba)
	columna.append(tab)
	for nodo: Node in panel.find_children("*", "Button", true, false):
		var accion: Button = nodo as Button
		if not accion.disabled:
			columna.append(accion)
	columna.append(_mision_opt)
	columna.append(_btn_despegar)
	TemaUI.encadenar_foco_vertical(columna)
	var fila: Array[Control] = [_mision_opt, _dif_opt, _btn_volver, _btn_despegar]
	TemaUI.encadenar_foco_horizontal(fila)
	for control_pie: Control in [_dif_opt, _btn_volver]:
		control_pie.focus_neighbor_top = control_pie.get_path_to(columna[columna.size() - 3])


func _process(delta: float) -> void:
	if _visor_raiz != null and DisplayServer.get_name() != "headless":
		_visor_raiz.rotate_y(delta * 0.6)


func _refrescar() -> void:
	var p: Dictionary = _progreso()
	var cr_actual: int = int(p.get("creditos", 0))
	_btn_prueba.visible = ModoPrueba.en_progreso(p)
	if _creditos_visibles < 0 or DisplayServer.get_name() == "headless":
		_creditos.text = tr("HANGAR_CREDITOS") % cr_actual
	else:
		TemaUI.contar(_creditos, _creditos_visibles, cr_actual, tr("HANGAR_CREDITOS"), 0.35)
	_creditos_visibles = cr_actual

	var niveles: Dictionary = Progreso.niveles(p)
	for rama: String in DatosMejoras.RAMAS:
		var nivel: int = int(niveles[rama])
		var fila: Array = _ramas[rama] as Array
		var etiqueta: Label = fila[0] as Label
		var boton: Button = fila[1] as Button
		var barra: ProgressBar = fila[2] as ProgressBar
		var detalle: Label = fila[3] as Label
		etiqueta.text = "%s  %s" % [tr("RAMA_" + rama.to_upper()), tr("HANGAR_NIVEL") % [nivel, DatosMejoras.NIVEL_MAX]]
		var coste: int = DatosMejoras.coste(nivel)
		boton.text = tr("HANGAR_TOPE") if coste < 0 else tr("HANGAR_MEJORAR") % coste
		boton.disabled = coste < 0 or cr_actual < coste
		if DisplayServer.get_name() == "headless" or not barra.is_inside_tree():
			barra.value = float(nivel)
		else:
			var tw: Tween = barra.create_tween()
			tw.tween_property(barra, "value", float(nivel), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		detalle.text = _texto_siguiente_mejora(rama, nivel)

	var nave_sel: StringName = StringName(String(p.get("nave", "vector")))
	var desb_naves: Array[StringName] = Progreso.naves_desbloqueadas(p)
	for id: StringName in DatosNaves.ORDEN:
		var fn: Array = _naves_filas[id] as Array
		var nombre_lbl: Label = fn[0] as Label
		var cond_lbl: Label = fn[1] as Label
		var btn: Button = fn[2] as Button
		var abierta: bool = id in desb_naves
		var equipada: bool = id == nave_sel
		nombre_lbl.add_theme_color_override("font_color", TemaUI.CIAN if equipada else (TemaUI.TEXTO if abierta else TemaUI.DESHABILITADO))
		var precio_n: int = Progreso.precio_nave(id)
		var precio_lbl_n: Label = fn[4] as Label
		cond_lbl.visible = not abierta
		precio_lbl_n.visible = not abierta and precio_n > 0
		if not abierta:
			cond_lbl.text = tr("HANGAR_DESBLOQUEO") % FichaEquipo.progreso_condicion(p, (DatosNaves.FICHAS[id] as Dictionary)["desbloqueo"] as Dictionary)
			if precio_n > 0:
				precio_lbl_n.text = FichaEquipo.texto_precio(precio_n, cr_actual)
				precio_lbl_n.add_theme_color_override("font_color", TemaUI.VERDE if cr_actual >= precio_n else TemaUI.AMARILLO)
		var puede_comprar: bool = not abierta and precio_n > 0 and cr_actual >= precio_n
		btn.disabled = (not abierta and not puede_comprar) or equipada
		btn.text = tr("HANGAR_EQUIPADA" if equipada else ("HANGAR_EQUIPAR" if abierta else "SEL_BLOQUEADA"))
		if not abierta and precio_n > 0:
			btn.text = tr("HANGAR_COMPRAR") % precio_n
		var comparacion: Array[Dictionary] = FichaEquipo.comparar_nave(id, nave_sel, p)
		for i: int in range(comparacion.size()):
			var barra_s: ProgressBar = ((fn[3] as Array)[i] as Array)[0] as ProgressBar
			var delta_s: Label = ((fn[3] as Array)[i] as Array)[1] as Label
			var clave_s: String = String(comparacion[i]["clave"])
			barra_s.value = clampf(float(comparacion[i]["valor"]) / float(DatosNaves.TOPES_STATS[clave_s]) * 100.0, 0.0, 100.0)
			delta_s.text = String(comparacion[i]["delta"])
			delta_s.add_theme_color_override("font_color", FichaEquipo.color_signo(int(comparacion[i]["signo"])))
			barra_s.tooltip_text = String(comparacion[i]["texto"])

	var pint_sel: StringName = Progreso.pintura_equipada(p)
	var desb_pint: Array[StringName] = Progreso.pinturas_desbloqueadas(p)
	for pid: StringName in DatosNaves.PINTURAS_ORDEN:
		var fp: Array = _pinturas_filas[pid] as Array
		var cond_p: Label = fp[0] as Label
		var btn_p: Button = fp[1] as Button
		var abierta_p: bool = pid in desb_pint
		var equipada_p: bool = pid == pint_sel
		var precio_p: int = int(DatosNaves.pintura(pid).get("precio", 0))
		cond_p.visible = not abierta_p
		if not abierta_p:
			cond_p.text = texto_condicion((DatosNaves.PINTURAS[pid] as Dictionary)["desbloqueo"] as Dictionary)
		btn_p.disabled = equipada_p or (not abierta_p and (precio_p <= 0 or cr_actual < precio_p))
		_marcar_equipado(btn_p, fp[2] as PanelContainer, DatosNaves.pintura(pid)["acento"] as Color, equipada_p, 1, TemaUI.BORDE)
		btn_p.text = tr("HANGAR_EQUIPADA" if equipada_p else ("HANGAR_EQUIPAR" if abierta_p else "SEL_BLOQUEADA"))
		if not abierta_p and precio_p > 0:
			btn_p.text = tr("HANGAR_COMPRAR") % precio_p

	var armas_p: Array = p.get("armas", []) as Array
	var datos_nave_h: Dictionary = FichaEquipo.datos_de_nave(nave_sel, p)
	for aid: StringName in DatosRareza.ORDEN:
		var fa: Array = _armas_filas[aid] as Array
		var cond_a: Label = fa[0] as Label
		var btn_a: Button = fa[1] as Button
		var tiene_a: bool = String(aid) in armas_p
		var ranura_a: StringName = StringName(DatosRareza.arma(aid)["ranura"])
		var equipada_a: bool = Progreso.arma_equipada(p, ranura_a) == aid
		var precio_a: int = int(DatosRareza.arma(aid).get("precio", 0))
		cond_a.visible = not tiene_a
		if not tiene_a:
			cond_a.text = tr("HANGAR_HALLAZGO") % FichaEquipo.donde_se_consigue(aid)
		var cmp_a: RichTextLabel = fa[3] as RichTextLabel
		var bb_cmp: String = FichaEquipo.bbcode_comparacion(aid, Progreso.arma_equipada(p, ranura_a), datos_nave_h)
		cmp_a.text = bb_cmp if equipada_a else tr("CMP_FRENTE") + " " + bb_cmp
		btn_a.disabled = equipada_a or (not tiene_a and (precio_a <= 0 or cr_actual < precio_a))
		_marcar_equipado(btn_a, fa[2] as PanelContainer, DatosRareza.color_de_arma(aid), equipada_a, 2 if DatosRareza.orden_rareza(aid) >= 2 else 1)
		btn_a.text = tr("HANGAR_EQUIPADO" if equipada_a else ("HANGAR_EQUIPAR" if tiene_a else "SEL_BLOQUEADA"))
		if not tiene_a and precio_a > 0:
			btn_a.text = tr("HANGAR_COMPRAR") % precio_a

	var pilotos_p: Array = p.get("pilotos", []) as Array
	var piloto_sel: StringName = Progreso.piloto_equipado(p)
	for plid: StringName in DatosPilotos.ORDEN:
		var fpl: Array = _pilotos_filas[plid] as Array
		var cond_pl: Label = fpl[0] as Label
		var btn_pl: Button = fpl[1] as Button
		var tiene_pl: bool = String(plid) in pilotos_p
		var precio_pl: int = int(DatosPilotos.ficha(plid).get("precio", 0))
		cond_pl.visible = not tiene_pl
		if not tiene_pl:
			cond_pl.text = tr("HANGAR_DESBLOQUEO") % FichaEquipo.progreso_condicion(p, DatosPilotos.ficha(plid).get("desbloqueo", {}) as Dictionary)
		btn_pl.disabled = plid == piloto_sel or (not tiene_pl and (precio_pl <= 0 or cr_actual < precio_pl))
		_marcar_equipado(btn_pl, fpl[2] as PanelContainer, DatosPilotos.ficha(plid).get("color", TemaUI.CIAN) as Color, plid == piloto_sel, 1)
		btn_pl.text = tr("HANGAR_EQUIPADO" if plid == piloto_sel else ("HANGAR_EQUIPAR" if tiene_pl else "SEL_BLOQUEADA"))
		if not tiene_pl and precio_pl > 0:
			btn_pl.text = tr("HANGAR_COMPRAR") % precio_pl

	_enlazar_foco_hangar()
	_actualizar_stats(nave_sel, niveles)
	_actualizar_modelo_3d(pint_sel, nave_sel)
	_aviso.text = tr("HANGAR_ARCADE_AYUDA") if Juego.modo == &"arcade" else ""


## Lo equipado se ve encendido (fila con fondo y borde de su color, botón "Equipado" con su color y ✓) en vez de un
## botón deshabilitado gris; lo demás vuelve a su marco normal. Se llama tras poner el texto del botón.
func _marcar_equipado(btn: Button, panel: PanelContainer, color: Color, equipado: bool, grosor: int, borde: Color = Color(0, 0, 0, 0)) -> void:
	var marco: Color = color if borde.a <= 0.0 else borde
	if equipado:
		panel.add_theme_stylebox_override("panel", TemaUI.caja(Color(color.r * 0.12, color.g * 0.14, color.b * 0.2, 0.96), color, 3, 6, 12, 8))
		btn.add_theme_stylebox_override("disabled", TemaUI.caja(Color(color.r * 0.2, color.g * 0.24, color.b * 0.3, 0.95), color, 2, 6, 14, 9))
		btn.add_theme_color_override("font_disabled_color", color.lightened(0.35))
	else:
		panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, marco, grosor, 6, 12, 8))
		btn.remove_theme_stylebox_override("disabled")
		btn.remove_theme_color_override("font_disabled_color")


func _actualizar_stats(nave_id: StringName, niveles: Dictionary) -> void:
	var p_st: Dictionary = _progreso()
	var datos: Dictionary = DatosPilotos.aplicar_pasivo(DatosMejoras.aplicar(DatosNaves.nave(nave_id), niveles),
		Progreso.piloto_equipado(p_st))
	var arma_st: Dictionary = DatosRareza.arma(Progreso.arma_equipada(p_st, &"primaria"))
	var vida: float = float(datos["vida"])
	var escudo: float = float(datos["escudo"])
	var vel: float = float(datos["velocidad_turbo"])
	var giro_deg: float = rad_to_deg(float(datos["giro_guinada"]))
	var dps: float = float(datos["laser_dano"]) * 2.0 * float(datos["laser_cadencia"]) * float(arma_st.get("dano_factor", 1.0)) * float(arma_st.get("cadencia_factor", 1.0))
	dps *= float(arma_st.get("pulsos_rafaga", 1)) * (float(arma_st.get("perdigones", 2)) / 2.0)
	_poner_stat("vida", vida, 200.0, "%d" % roundi(vida))
	_poner_stat("escudo", escudo, 300.0, "%d" % roundi(escudo))
	_poner_stat("velocidad", vel, 160.0, "%d m/s" % roundi(vel))
	_poner_stat("giro", giro_deg, 160.0, "%d°/s" % roundi(giro_deg))
	_poner_stat("laser", dps, 420.0, "%d DPS" % roundi(dps))
	var equipo_txt: String = tr("EXTRA_EQUIPO") % [tr(String(arma_st["nombre"])),
		tr(String(DatosRareza.arma(Progreso.arma_equipada(p_st, &"secundaria"))["nombre"])),
		tr(String(DatosPilotos.ficha(Progreso.piloto_equipado(p_st))["nombre"]))]
	_rasgo_lbl.text = "%s · %s%s%s" % [tr(String((DatosNaves.FICHAS[nave_id] as Dictionary)["nombre"])),
		tr("RASGO_" + String(nave_id).to_upper()), "\n", equipo_txt]


func _poner_stat(clave: String, valor: float, tope: float, texto: String) -> void:
	var par: Array = _barras_stats[clave] as Array
	var barra: ProgressBar = par[0] as ProgressBar
	var lbl: Label = par[1] as Label
	barra.value = clampf(valor / tope * 100.0, 0.0, 100.0)
	lbl.text = texto


## Vista previa de la nave de la fila con el foco (la equipada vuelve al cambiar de pestaña o al refrescar).
func _previsualizar_nave(id: StringName) -> void:
	if id != _nave_visor:
		_actualizar_modelo_3d(Progreso.pintura_equipada(_progreso()), id)


func _actualizar_modelo_3d(pintura_id: StringName, nave_id: StringName = &"") -> void:
	if _visor_raiz == null:
		return
	if nave_id == &"":
		nave_id = StringName(String(_progreso().get("nave", "vector")))
	_nave_visor = nave_id
	if _modelo_nave != null:
		_visor_raiz.remove_child(_modelo_nave)
		_modelo_nave.queue_free()
		_modelo_nave = null
	_modelo_nave = Modelos.visual_nave(_nave_visor)
	TemaUI.aplicar_pintura_visual(_modelo_nave, pintura_id)
	_visor_raiz.add_child(_modelo_nave)
	# Centrada en el eje de giro (el origen del modelo está en la cabina, no en el centro).
	var caja: AABB = _caja_modelo(_modelo_nave)
	if caja.size != Vector3.ZERO:
		_modelo_nave.position = -caja.get_center()


static func _caja_modelo(raiz: Node3D) -> AABB:
	var caja: AABB = AABB()
	var primera: bool = true
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla: MeshInstance3D = nodo as MeshInstance3D
		if malla.mesh == null:
			continue
		var local: AABB = (raiz.global_transform.affine_inverse() * malla.global_transform) * malla.get_aabb() \
			if malla.is_inside_tree() else malla.transform * malla.get_aabb()
		caja = local if primera else caja.merge(local)
		primera = false
	return caja


func _texto_siguiente_mejora(rama: String, nivel: int) -> String:
	if nivel >= DatosMejoras.NIVEL_MAX:
		return tr("HANGAR_TOPE")
	var eff: Dictionary = DatosMejoras.efecto(rama, nivel + 1)
	var partes: PackedStringArray = []
	for k: Variant in eff:
		var clave: String = String(k)
		var v: Variant = eff[k]
		if v is bool:
			partes.append(tr("MEJ_SALVAGUARDA"))
		elif clave in ["laser", "misil", "escudo", "casco", "velocidad", "barra", "giro", "recarga_barra", "recarga_misil"]:
			partes.append("%s %+d%%" % [tr("MEJ_" + clave.to_upper()), roundi(float(v) * 100.0)])
		elif clave in ["espera", "barrel"]:
			partes.append("%s %+.1fs" % [tr("MEJ_" + clave.to_upper()), float(v)])
		else:
			partes.append("%s %+d" % [tr("MEJ_" + clave.to_upper()), int(v)])
	return tr("HANGAR_SIGUIENTE") + ": " + " · ".join(partes)


func _elegir_nave(id: StringName) -> void:
	var p: Dictionary = _progreso()
	# Nave bloqueada con precio y créditos de sobra: pide confirmación (no se compra de un toque).
	if not id in Progreso.naves_desbloqueadas(p) and Progreso.precio_nave(id) > 0:
		_pedir_compra_nave(id)
		return
	if Progreso.elegir_nave(p, id):
		Guardado.guardar()
		_refrescar()
	else:
		Sonido.efecto(&"ui_error")


func _pedir_compra_nave(id: StringName) -> void:
	var p: Dictionary = _progreso()
	var precio: int = Progreso.precio_nave(id)
	if precio <= 0 or int(p.get("creditos", 0)) < precio:
		Sonido.efecto(&"ui_error")
		return
	_conf_id = id
	var color_r: Color = DatosRareza.color_rareza(FichaEquipo.rareza_nave(id))
	_conf_titulo.add_theme_color_override("font_color", color_r)
	_conf_texto.text = tr("HANGAR_NAVE_COMPRAR_TXT") % [tr(String((DatosNaves.FICHAS[id] as Dictionary)["nombre"])),
		FichaEquipo.nombre_rareza(FichaEquipo.rareza_nave(id)), PanelesHud._miles(precio)]
	_conf_resto.text = tr("HANGAR_NAVE_COMPRAR_RESTO") % PanelesHud._miles(int(p.get("creditos", 0)) - precio)
	_conf_nave.visible = true
	TemaUI.aparecer(_conf_nave, 0.0, Vector2(0.0, 12.0), 0.18)
	_btn_conf_no.grab_focus()


func _cerrar_confirmacion_nave() -> void:
	_conf_nave.visible = false
	var fila: Variant = _naves_filas.get(_conf_id)
	if fila != null and not ((fila as Array)[2] as Button).disabled:
		((fila as Array)[2] as Button).grab_focus()
	else:
		(_tab_btns[&"naves"] as Button).grab_focus()


## Compra confirmada: descuenta, equipa la nave, guarda y destella según su rareza.
func _confirmar_compra_nave() -> void:
	var p: Dictionary = _progreso()
	var id: StringName = _conf_id
	if not Progreso.comprar_nave(p, id, true):
		Sonido.efecto(&"ui_error")
		_cerrar_confirmacion_nave()
		return
	Guardado.guardar()
	_conf_nave.visible = false
	_refrescar()
	(_tab_btns[&"naves"] as Button).grab_focus()
	var rareza_id: StringName = FichaEquipo.rareza_nave(id)
	TemaUI.destello_rareza((_naves_filas[id] as Array)[5] as Control, DatosRareza.color_rareza(rareza_id), rareza_id, true)


func _salir_modo_prueba() -> void:
	ModoPrueba.desactivar(null)
	_refrescar()


func _elegir_pintura(id: StringName) -> void:
	var p: Dictionary = _progreso()
	var ok: bool = Progreso.equipar_pintura(p, id)
	var compra: bool = false
	if not ok and not String(id) in (p.get("pinturas", []) as Array):
		ok = Progreso.comprar_pintura(p, id, true)
		compra = ok
	if ok:
		Guardado.guardar()
		_refrescar()
		TemaUI.destello_rareza((_pinturas_filas[id] as Array)[2] as Control, DatosNaves.pintura(id)["acento"] as Color,
			&"rara" if compra else &"comun", compra)
	else:
		Sonido.efecto(&"ui_error")


func _al_elegir_dificultad(_indice: int) -> void:
	if _dif_opt.selected < 0:
		return
	var dif: StringName = StringName(_dif_opt.get_item_metadata(_dif_opt.selected))
	_progreso()["dificultad"] = String(dif)
	Guardado.guardar()
	_refrescar()


func _comprar(rama: String) -> void:
	if Progreso.comprar_mejora(_progreso(), rama):
		Guardado.guardar()
	else:
		Sonido.efecto(&"ui_error")
	_refrescar()


func _despegar() -> void:
	var p: Dictionary = _progreso()
	var mision: StringName = &"m1"
	if _mision_opt.selected >= 0:
		mision = StringName(_mision_opt.get_item_metadata(_mision_opt.selected))
	Juego.nave_elegida = StringName(String(p.get("nave", "vector")))
	Juego.dificultad = StringName(String(p.get("dificultad", "normal")))
	despegar.emit(mision)


func _unhandled_input(evento: InputEvent) -> void:
	if _conf_nave != null and _conf_nave.visible:
		if evento.is_action_pressed(&"ui_cancel"):
			Sonido.efecto(&"ui_volver")
			_cerrar_confirmacion_nave()
		get_viewport().set_input_as_handled()
		return
	var paso: int = NavMenu.paso_pestana(evento)
	if paso != 0:
		Sonido.efecto(&"ui_mover")
		_mostrar_tab(NavMenu.ciclar(TABS, _tab_activa, paso))
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
