class_name Opciones
extends Control
## Opciones completas (GDD §13.3): Audio (4 buses con prueba), Gráficos (preset bajo/medio/alto/Ultra (NVIDIA), modo de
## ventana (ventana / pantalla completa sin bordes / exclusiva), resolución, VSync, motion blur y la GPU en uso),
## v1.1: las pestañas cambian con solo mover el foco (mando o teclado) y con L1/R1 o Q/E; todo se recorre con el mando.
## Controles (sensibilidad, invertir X e Y, remapeo teclado/ratón y mando con detección de conflicto, restaurar), Accesibilidad
## (v1.2: tamaño de texto y de subtítulos, daltonismo, destellos, sacudida, modo asistido, pausa automática) e Idioma.
## v1.2 en Gráficos: GPU detectada con "Volver a detectar", límite de fps, escala 3D, brillo, contraste y contador de fps;
## en Audio, el volumen de la interfaz.

signal volver

const TABS: Array[StringName] = [&"audio", &"graficos", &"controles", &"accesibilidad", &"idioma"]
const PRESETS: Array[StringName] = [&"bajo", &"medio", &"alto", &"ultra"]
const CAPTURA_TIMEOUT: float = 8.0

var _tab_actual: StringName = &"audio"
var _tab_btns: Dictionary = {}
var _paneles: Dictionary = {}
var _sliders_audio: Dictionary = {}
var _val_audio: Dictionary = {}
var _preset_btns: Dictionary = {}
var _sel_modo: SelectorCiclo
var _sel_res: SelectorCiclo
## Último control de cada pestaña (el botón Volver sube a él).
var _ultimo_por_tab: Dictionary = {}
var _ultima_prueba_ms: int = 0
var _chk_vsync: CheckBox
var _chk_blur: CheckBox
var _lbl_gpu: Label
var _lbl_deteccion: Label
var _btn_detectar: Button
var _sel_fps: SelectorCiclo
var _slider_escala: HSlider
var _val_escala: Label
var _slider_brillo: HSlider
var _val_brillo: Label
var _slider_contraste: HSlider
var _val_contraste: Label
var _chk_fps: CheckBox
var _chk_invertir_x: CheckBox
var _sel_texto: SelectorCiclo
var _sel_subtitulos: SelectorCiclo
var _sel_copiloto: SelectorCiclo
var _chk_subt_fondo: CheckBox
var _chk_subt_activos: CheckBox
var _sel_dalt: SelectorCiclo
var _fila_muestras: HBoxContainer
var _chk_destellos: CheckBox
var _slider_sacudida: HSlider
var _val_sacudida: Label
var _slider_foco: HSlider
var _val_foco: Label
var _chk_asistido: CheckBox
var _chk_pausa_auto: CheckBox
var _slider_sens: HSlider
var _val_sens: Label
var _chk_invertir: CheckBox
var _slider_zona: HSlider
var _val_zona: Label
var _chk_vibracion: CheckBox
var _slider_vibracion: HSlider
var _val_vibracion: Label
var _remap_btns: Dictionary = {}
var _estado_remap: Label
var _btn_restaurar: Button
var _idioma_btns: Dictionary = {}
var _btn_volver: Button

var _capturando: bool = false
var _cap_accion: StringName = &""
var _cap_mando: bool = false
var _ejes_ocupados: Dictionary = {}
var _escape_desde: int = 0
var _start_desde: int = 0
var _cap_tiempo: float = 0.0


func _ready() -> void:
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = TemaUI.obtener()
	_construir()
	_refrescar_valores()
	_mostrar_tab(_tab_actual)
	Dispositivos.dispositivo_cambiado.connect(func(_tipo: StringName) -> void: _refrescar_remapeo())
	Ajustes.cambiado.connect(_al_cambiar_ajuste)


## Alt+Enter / F11 con Opciones abierta: el selector de modo de ventana se pone al día.
func _al_cambiar_ajuste(clave: String) -> void:
	if clave == "modo_ventana" and _sel_modo != null and is_instance_valid(_sel_modo):
		_sel_modo.elegir_meta(String(Ajustes.modo_ventana()))


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla(0.96)
	add_child(fondo)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 48)
	margen.add_theme_constant_override("margin_right", 48)
	margen.add_theme_constant_override("margin_top", 28)
	margen.add_theme_constant_override("margin_bottom", 28)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 14)
	margen.add_child(raiz)

	var titulo_lbl: Label = Label.new()
	titulo_lbl.text = tr("OPC_TITULO")
	TemaUI.titulo(titulo_lbl, 32)
	titulo_lbl.add_theme_color_override("font_color", TemaUI.CIAN)
	raiz.add_child(titulo_lbl)

	var fila_tabs: HBoxContainer = HBoxContainer.new()
	fila_tabs.add_theme_constant_override("separation", 10)
	raiz.add_child(fila_tabs)
	_tab_btns.clear()
	var tab_ctrls: Array[Control] = []
	for t: StringName in TABS:
		var tb: Button = Button.new()
		tb.text = tr("OPC_TAB_" + String(t).to_upper())
		tb.custom_minimum_size = Vector2(150.0, 40.0)
		TemaUI.conectar_sonido_boton(tb)
		tb.pressed.connect(_mostrar_tab.bind(t))
		NavMenu.al_enfocar(tb, _enfocar_tab.bind(t))
		fila_tabs.add_child(tb)
		_tab_btns[t] = tb
		tab_ctrls.append(tb)
	TemaUI.encadenar_foco_horizontal(tab_ctrls)
	var hueco_tabs: Control = Control.new()
	hueco_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_tabs.add_child(hueco_tabs)
	fila_tabs.add_child(NavMenu.ayuda_pestanas())

	var marco: PanelContainer = PanelContainer.new()
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(marco)

	var pila: Control = Control.new()
	pila.set_anchors_preset(Control.PRESET_FULL_RECT)
	pila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.add_child(pila)

	_paneles.clear()
	_paneles[&"audio"] = _construir_audio(pila)
	_paneles[&"graficos"] = _construir_graficos(pila)
	_paneles[&"controles"] = _construir_controles(pila)
	_paneles[&"accesibilidad"] = _construir_accesibilidad(pila)
	_paneles[&"idioma"] = _construir_idioma(pila)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(170.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)
	pie.add_child(IconosEntrada.aviso(&"ui_cancel", "UI_VOLVER"))
	pie.move_child(pie.get_child(pie.get_child_count() - 1), 0)
	_enlazar_foco_controles()
	_enlazar_foco_tabs()


func _construir_audio(padre: Control) -> VBoxContainer:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.add_theme_constant_override("separation", 18)
	padre.add_child(caja)

	_sliders_audio.clear()
	_val_audio.clear()
	var buses_info: Array[Array] = [
		[&"Master", "OPC_VOL_MASTER", &"ui_aceptar"],
		[&"Musica", "OPC_VOL_MUSICA", &"ui_mover"],
		[&"Efectos", "OPC_VOL_EFECTOS", &"laser"],
		[&"Voces", "OPC_VOL_VOCES", &"radio_beep_clara"],
		[&"Interfaz", "OPC_VOL_INTERFAZ", &"ui_mover"],
		# v1.4: voz del copiloto (volumen propio dentro del bus de Voces; Ajustes.volumen_copiloto()).
		[&"Copiloto", "COP_OPC_VOL", &"ui_mover"],
	]
	var ctrls: Array[Control] = []
	for info: Array in buses_info:
		var bus: StringName = info[0] as StringName
		var clave_tr: String = String(info[1])
		var sfx_prueba: StringName = info[2] as StringName
		var clave_cfg: String = "vol_" + String(bus).to_lower()

		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 16)
		caja.add_child(fila)

		var lbl: Label = Label.new()
		lbl.text = tr(clave_tr)
		lbl.custom_minimum_size = Vector2(220.0, 0.0)
		fila.add_child(lbl)

		var slider: HSlider = HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size = Vector2(260.0, 28.0)
		TemaUI.conectar_foco(slider)
		slider.value_changed.connect(func(v: float) -> void:
			Ajustes.cambiar(clave_cfg, v)
			(_val_audio[clave_cfg] as Label).text = "%d%%" % roundi(v * 100.0)
			# Con mando o teclado no hay "soltar": la muestra suena al cambiar (como mucho unas pocas por segundo).
			var ahora: int = Time.get_ticks_msec()
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and ahora - _ultima_prueba_ms >= 280:
				_ultima_prueba_ms = ahora
				_probar_sonido_bus(bus, sfx_prueba)
		)
		slider.drag_ended.connect(func(cambio: bool) -> void:
			if cambio:
				_probar_sonido_bus(bus, sfx_prueba)
		)
		fila.add_child(slider)
		ctrls.append(slider)

		var val: Label = Label.new()
		val.custom_minimum_size = Vector2(64.0, 0.0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		fila.add_child(val)

		var probar: Button = Button.new()
		probar.text = tr("OPC_PROBAR")
		probar.custom_minimum_size = Vector2(110.0, 34.0)
		# Solo ratón: con mando el deslizador ya usa izquierda/derecha y la muestra suena sola al cambiar el volumen.
		probar.focus_mode = Control.FOCUS_NONE
		probar.pressed.connect(_probar_sonido_bus.bind(bus, sfx_prueba))
		fila.add_child(probar)

		_sliders_audio[clave_cfg] = slider
		_val_audio[clave_cfg] = val
	# v1.4: cuánto habla el copiloto (completo / solo lo esencial / apagado).
	_sel_copiloto = _fila_selector(caja, "COP_OPC_NIVEL")
	for nivel: int in [DatosCopiloto.NIVEL_COMPLETO, DatosCopiloto.NIVEL_ESENCIAL, DatosCopiloto.NIVEL_APAGADO]:
		_sel_copiloto.add_item(tr(DatosCopiloto.NIVELES[nivel]))
		_sel_copiloto.set_item_metadata(_sel_copiloto.item_count - 1, nivel)
	_sel_copiloto.item_selected.connect(func(_i: int) -> void:
		Ajustes.cambiar("copiloto_nivel", int(_sel_copiloto.meta_actual()))
	)
	return caja


func _probar_sonido_bus(bus: StringName, sfx_prueba: StringName) -> void:
	if bus == &"Copiloto":
		Copiloto.probar()
	elif bus == &"Voces":
		# v1.2: con voces, una línea de muestra (sin archivo de voz, el beep de siempre).
		if Sonido.reproducir_voz(DatosVoces.MUESTRA_OPCIONES) <= 0.0:
			Sonido.beep_radio(740.0, 0.0, sfx_prueba)
	else:
		Sonido.efecto(sfx_prueba)


func _construir_graficos(padre: Control) -> Control:
	var scroll: ScrollContainer = _crear_scroll(padre)
	var caja: VBoxContainer = _caja_scroll(scroll, 12)

	var fila_p: HBoxContainer = HBoxContainer.new()
	fila_p.add_theme_constant_override("separation", 12)
	caja.add_child(fila_p)

	var lbl_p: Label = Label.new()
	lbl_p.text = tr("OPC_PRESET")
	lbl_p.custom_minimum_size = Vector2(220.0, 0.0)
	fila_p.add_child(lbl_p)

	_preset_btns.clear()
	var ctrls_p: Array[Control] = []
	for p_id: StringName in PRESETS:
		var b: Button = Button.new()
		b.text = tr("OPC_PRESET_" + String(p_id).to_upper())
		b.custom_minimum_size = Vector2(130.0, 40.0)
		TemaUI.conectar_sonido_boton(b)
		b.pressed.connect(func() -> void:
			Ajustes.cambiar("preset", String(p_id))
			_refrescar_valores()
		)
		fila_p.add_child(b)
		_preset_btns[p_id] = b
		ctrls_p.append(b)
	# v1.2: "Volver a detectar" al final de la fila de presets (así la pestaña sigue bajando a preset y después a modo).
	_btn_detectar = Button.new()
	_btn_detectar.text = tr("OPC_REDETECTAR")
	_btn_detectar.custom_minimum_size = Vector2(210.0, 40.0)
	TemaUI.conectar_sonido_boton(_btn_detectar)
	_btn_detectar.pressed.connect(_redetectar)
	fila_p.add_child(_btn_detectar)
	ctrls_p.append(_btn_detectar)
	TemaUI.encadenar_foco_horizontal(ctrls_p)

	_lbl_deteccion = Label.new()
	_lbl_deteccion.add_theme_font_size_override("font_size", TemaUI.T_NOTA)
	_lbl_deteccion.add_theme_color_override("font_color", TemaUI.CIAN)
	_lbl_deteccion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(_lbl_deteccion)

	# Modo de ventana y resolución (v1.1): selectores que se cambian con izquierda/derecha o Aceptar.
	_sel_modo = _fila_selector(caja, "OPC_VENTANA_MODO")
	for modo: StringName in Ajustes.MODOS_VENTANA:
		_sel_modo.add_item(tr("OPC_MODO_" + String(modo).to_upper()))
		_sel_modo.set_item_metadata(_sel_modo.item_count - 1, String(modo))
	_sel_modo.item_selected.connect(func(_i: int) -> void:
		Ajustes.cambiar("modo_ventana", String(_sel_modo.meta_actual()))
	)
	_sel_res = _fila_selector(caja, "OPC_RESOLUCION")
	var pantalla: Vector2i = Vector2i.ZERO
	if DisplayServer.get_name() != "headless":
		pantalla = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	for res: String in Ajustes.resoluciones_disponibles(pantalla):
		var texto_res: String = res.replace("x", " × ")
		if res == Ajustes.RESOLUCION_NATIVA:
			texto_res = tr("OPC_RES_NATIVA") if pantalla == Vector2i.ZERO else "%s (%d × %d)" % [tr("OPC_RES_NATIVA"), pantalla.x, pantalla.y]
		_sel_res.add_item(texto_res)
		_sel_res.set_item_metadata(_sel_res.item_count - 1, res)
	_sel_res.item_selected.connect(func(_i: int) -> void:
		Ajustes.cambiar("resolucion", String(_sel_res.meta_actual()))
	)
	var lbl_atajo: Label = Label.new()
	lbl_atajo.text = tr("OPC_ATAJO_PANTALLA")
	lbl_atajo.add_theme_font_size_override("font_size", TemaUI.T_NOTA)
	lbl_atajo.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	lbl_atajo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(lbl_atajo)

	# v1.2: límite de fps, escala 3D propia, brillo y contraste.
	_sel_fps = _fila_selector(caja, "OPC_FPS_LIMITE")
	for limite: int in DatosGpu.LIMITES_FPS:
		_sel_fps.add_item(tr("OPC_FPS_SIN_LIMITE") if limite == 0 else "%d" % limite)
		_sel_fps.set_item_metadata(_sel_fps.item_count - 1, limite)
	_sel_fps.item_selected.connect(func(_i: int) -> void:
		Ajustes.cambiar("limite_fps", int(_sel_fps.meta_actual()))
	)
	var escala: Array[Control] = _fila_control(caja, "OPC_ESCALA_3D", "escala_3d", float(DatosGpu.ESCALA_3D_MIN),
		float(DatosGpu.ESCALA_3D_MAX), float(DatosGpu.ESCALA_3D_PASO), 1.0)
	_slider_escala = escala[0] as HSlider
	_val_escala = escala[1] as Label
	var lbl_escala: Label = Label.new()
	lbl_escala.text = tr("OPC_ESCALA_3D_NOTA")
	lbl_escala.add_theme_font_size_override("font_size", TemaUI.T_NOTA)
	lbl_escala.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	lbl_escala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(lbl_escala)
	var brillo: Array[Control] = _fila_control(caja, "OPC_BRILLO", "brillo", Ajustes.IMAGEN_MIN, Ajustes.IMAGEN_MAX, 0.05)
	_slider_brillo = brillo[0] as HSlider
	_val_brillo = brillo[1] as Label
	var contraste: Array[Control] = _fila_control(caja, "OPC_CONTRASTE", "contraste", Ajustes.IMAGEN_MIN, Ajustes.IMAGEN_MAX, 0.05)
	_slider_contraste = contraste[0] as HSlider
	_val_contraste = contraste[1] as Label

	_chk_vsync = _casilla(caja, "OPC_VSYNC", "vsync")
	_chk_blur = _casilla(caja, "OPC_MOTION_BLUR", "motion_blur")
	_chk_fps = _casilla(caja, "OPC_FPS_MOSTRAR", "mostrar_fps")

	# GPU en uso (fase 9B): el portátil tiene Intel Iris Xe + RTX 4060 (Optimus).
	_lbl_gpu = Label.new()
	_lbl_gpu.add_theme_font_size_override("font_size", 16)
	_lbl_gpu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_gpu.text = texto_gpu()
	if es_gpu_integrada(RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name()):
		_lbl_gpu.add_theme_color_override("font_color", TemaUI.AMARILLO)
	caja.add_child(_lbl_gpu)
	return scroll


## Contenedor con desplazamiento para las pestañas largas (Gráficos y Accesibilidad): nada se sale del marco ni se solapa
## con el pie, tampoco a 1280×800 (Steam Deck); con mando el desplazamiento sigue al foco.
func _crear_scroll(padre: Control) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	padre.add_child(scroll)
	return scroll


func _caja_scroll(scroll: ScrollContainer, separacion: int) -> VBoxContainer:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", separacion)
	scroll.add_child(caja)
	return caja


## Casilla que guarda su ajuste al marcarla (con el sonido de interfaz).
func _casilla(caja: VBoxContainer, clave_tr: String, ajuste: String) -> CheckBox:
	var casilla: CheckBox = CheckBox.new()
	casilla.text = tr(clave_tr)
	casilla.toggled.connect(func(activo: bool) -> void:
		Sonido.efecto(&"ui_aceptar")
		Ajustes.cambiar(ajuste, activo)
	)
	caja.add_child(casilla)
	TemaUI.conectar_foco(casilla)
	return casilla


## "Detectado: <GPU> → preset X" (+ el motivo de la regla) para un perfil de Ajustes.deteccion_actual()/deteccion_de().
static func texto_deteccion(perfil: Dictionary) -> String:
	var gpu: String = String(perfil.get("gpu", ""))
	if gpu.is_empty():
		gpu = "—"
	var nivel: String = TranslationServer.translate("OPC_PRESET_" + String(perfil["preset"]).to_upper())
	return TranslationServer.translate("OPC_DETECTADO") % [gpu, nivel] + "\n" + TranslationServer.translate(String(perfil["motivo"]))


## "Volver a detectar": mira otra vez la tarjeta de vídeo y aplica su perfil (preset, escala 3D y límite de fps).
func _redetectar() -> void:
	Ajustes.aplicar_deteccion()
	Sonido.efecto(&"ui_aceptar")
	_refrescar_valores()


## "GPU en uso: <adaptador> (<API>)" y, si es la integrada, el aviso para cambiar a la NVIDIA.
static func texto_gpu() -> String:
	var nombre: String = RenderingServer.get_video_adapter_name()
	if nombre.is_empty():
		nombre = "—"
	var api: String = RenderingServer.get_video_adapter_api_version()
	var driver: String = RenderingServer.get_current_rendering_driver_name()
	var texto: String = TranslationServer.translate("OPC_GPU") % (nombre + ("" if api.is_empty() else " (%s %s)" % [driver, api]))
	if es_gpu_integrada(RenderingServer.get_video_adapter_vendor(), nombre):
		texto += "\n" + TranslationServer.translate("OPC_GPU_INTEGRADA")
	if RenderingServer.get_current_rendering_method() == Ajustes.METODO_COMPATIBILIDAD:
		texto += "\n" + TranslationServer.translate("OPC_GPU_COMPAT")
	return texto


static func es_gpu_integrada(proveedor: String, nombre: String) -> bool:
	var texto: String = (proveedor + " " + nombre).to_lower()
	return texto.contains("intel") or texto.contains("iris") or texto.contains("uhd graphics")


## Fila "etiqueta + selector" de Gráficos.
func _fila_selector(caja: VBoxContainer, clave_tr: String) -> SelectorCiclo:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	caja.add_child(fila)
	var etiqueta: Label = Label.new()
	etiqueta.text = tr(clave_tr)
	etiqueta.custom_minimum_size = Vector2(220.0, 0.0)
	fila.add_child(etiqueta)
	var selector: SelectorCiclo = SelectorCiclo.new()
	selector.lateral = true
	selector.custom_minimum_size = Vector2(420.0, 40.0)
	TemaUI.conectar_sonido_boton(selector)
	fila.add_child(selector)
	return selector


func _construir_controles(padre: Control) -> VBoxContainer:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.add_theme_constant_override("separation", 10)
	padre.add_child(caja)

	var fila_s: HBoxContainer = HBoxContainer.new()
	fila_s.add_theme_constant_override("separation", 14)
	caja.add_child(fila_s)
	var lbl_s: Label = Label.new()
	lbl_s.text = tr("OPC_SENSIBILIDAD")
	lbl_s.custom_minimum_size = Vector2(200.0, 0.0)
	fila_s.add_child(lbl_s)
	_slider_sens = HSlider.new()
	_slider_sens.min_value = 0.2
	_slider_sens.max_value = 3.0
	_slider_sens.step = 0.1
	_slider_sens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TemaUI.conectar_foco(_slider_sens)
	_slider_sens.value_changed.connect(func(v: float) -> void:
		Ajustes.cambiar("sensibilidad", v)
		_val_sens.text = "%.1fx" % v
	)
	fila_s.add_child(_slider_sens)
	_val_sens = Label.new()
	_val_sens.custom_minimum_size = Vector2(64.0, 0.0)
	fila_s.add_child(_val_sens)

	var zona: Array[Control] = _fila_control(caja, "OPC_ZONA_MUERTA", "zona_muerta_mando",
		Ajustes.ZONA_MINIMA, Ajustes.ZONA_MAXIMA, 0.01)
	_slider_zona = zona[0] as HSlider
	_val_zona = zona[1] as Label

	_chk_vibracion = CheckBox.new()
	_chk_vibracion.text = tr("OPC_VIBRACION")
	_chk_vibracion.toggled.connect(func(activo: bool) -> void:
		Ajustes.cambiar("vibracion_mando", activo)
		_slider_vibracion.editable = activo
	)
	caja.add_child(_chk_vibracion)
	TemaUI.conectar_foco(_chk_vibracion)
	var vibracion: Array[Control] = _fila_control(caja, "OPC_FUERZA_VIBRACION", "fuerza_vibracion_mando", 0.0, 1.0, 0.05)
	_slider_vibracion = vibracion[0] as HSlider
	_val_vibracion = vibracion[1] as Label

	var fila_inv: HBoxContainer = HBoxContainer.new()
	fila_inv.add_theme_constant_override("separation", 16)
	caja.add_child(fila_inv)

	_chk_invertir = CheckBox.new()
	_chk_invertir.text = tr("OPC_INVERTIR_Y")
	_chk_invertir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chk_invertir.toggled.connect(func(activo: bool) -> void:
		Sonido.efecto(&"ui_aceptar")
		Ajustes.cambiar("invertir_y", activo)
	)
	fila_inv.add_child(_chk_invertir)
	TemaUI.conectar_foco(_chk_invertir)

	_chk_invertir_x = CheckBox.new()
	_chk_invertir_x.text = tr("OPC_INVERTIR_X")
	_chk_invertir_x.toggled.connect(func(activo: bool) -> void:
		Sonido.efecto(&"ui_aceptar")
		Ajustes.cambiar("invertir_x", activo)
	)
	fila_inv.add_child(_chk_invertir_x)
	TemaUI.conectar_foco(_chk_invertir_x)

	_btn_restaurar = Button.new()
	_btn_restaurar.text = tr("OPC_RESTAURAR")
	_btn_restaurar.custom_minimum_size = Vector2(210.0, 36.0)
	TemaUI.conectar_sonido_boton(_btn_restaurar, &"ui_volver")
	_btn_restaurar.pressed.connect(func() -> void:
		Ajustes.restaurar_controles()
		_estado_remap.text = tr("OPC_RESTAURADO")
		_refrescar_valores()
	)
	fila_inv.add_child(_btn_restaurar)

	_estado_remap = Label.new()
	_estado_remap.add_theme_font_size_override("font_size", 14)
	_estado_remap.add_theme_color_override("font_color", TemaUI.AMARILLO)
	caja.add_child(_estado_remap)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja.add_child(scroll)

	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	scroll.add_child(lista)

	_remap_btns.clear()
	for accion: StringName in Ajustes.ACCIONES_REMAP:
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		lista.add_child(fila)

		var lbl_acc: Label = Label.new()
		lbl_acc.text = tr("ACC_" + String(accion).to_upper())
		lbl_acc.custom_minimum_size = Vector2(240.0, 0.0)
		lbl_acc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(lbl_acc)

		var btn_tec: Button = Button.new()
		btn_tec.custom_minimum_size = Vector2(200.0, 34.0)
		TemaUI.conectar_sonido_boton(btn_tec)
		btn_tec.pressed.connect(_iniciar_captura.bind(accion, false))
		fila.add_child(btn_tec)

		var btn_pad: Button = Button.new()
		btn_pad.custom_minimum_size = Vector2(200.0, 34.0)
		TemaUI.conectar_sonido_boton(btn_pad)
		btn_pad.pressed.connect(_iniciar_captura.bind(accion, true))
		fila.add_child(btn_pad)

		_remap_btns[accion] = [btn_tec, btn_pad]
	return caja


func _construir_accesibilidad(padre: Control) -> Control:
	var scroll: ScrollContainer = _crear_scroll(padre)
	var caja: VBoxContainer = _caja_scroll(scroll, 14)

	_sel_texto = _fila_selector(caja, "OPC_ACC_TEXTO")
	for factor: float in DatosAccesibilidad.TEXTO_ESCALAS:
		_sel_texto.add_item("%d %%" % roundi(factor * 100.0))
		_sel_texto.set_item_metadata(_sel_texto.item_count - 1, roundi(factor * 100.0))
	_sel_texto.item_selected.connect(func(_i: int) -> void:
		Ajustes.cambiar("tamano_texto", int(_sel_texto.meta_actual()))
	)

	_chk_subt_activos = _casilla(caja, "OPC_ACC_SUBT_ACTIVOS", "subtitulos")
	_sel_subtitulos = _fila_selector(caja, "OPC_ACC_SUBTITULOS")
	for factor: float in DatosAccesibilidad.SUBTITULOS_ESCALAS:
		_sel_subtitulos.add_item("%d %%" % roundi(factor * 100.0))
		_sel_subtitulos.set_item_metadata(_sel_subtitulos.item_count - 1, roundi(factor * 100.0))
	_sel_subtitulos.item_selected.connect(func(_i: int) -> void:
		Ajustes.cambiar("subtitulos_tamano", int(_sel_subtitulos.meta_actual()))
	)
	_chk_subt_fondo = _casilla(caja, "OPC_ACC_SUBT_FONDO", "subtitulos_fondo")

	_sel_dalt = _fila_selector(caja, "OPC_ACC_DALTONISMO")
	for modo: StringName in DatosAccesibilidad.DALTONISMO_MODOS:
		_sel_dalt.add_item(tr("OPC_DALT_" + String(modo).to_upper()))
		_sel_dalt.set_item_metadata(_sel_dalt.item_count - 1, String(modo))
	_sel_dalt.item_selected.connect(func(_i: int) -> void:
		Ajustes.cambiar("daltonismo", String(_sel_dalt.meta_actual()))
		_refrescar_muestras()
	)
	# Muestras de los cuatro colores de bando con el modo elegido (radar y marcadores usan Ajustes.color_bando).
	_fila_muestras = HBoxContainer.new()
	_fila_muestras.add_theme_constant_override("separation", 28)
	caja.add_child(_fila_muestras)
	for bando: StringName in DatosAccesibilidad.BANDOS:
		var muestra: Label = Label.new()
		muestra.name = String(bando)
		muestra.text = "■  " + tr("OPC_BANDO_" + String(bando).to_upper())
		_fila_muestras.add_child(muestra)

	_chk_destellos = _casilla(caja, "OPC_ACC_DESTELLOS", "reducir_destellos")
	var sacudida: Array[Control] = _fila_control(caja, "OPC_ACC_SACUDIDA", "sacudida_camara", 0.0, 100.0, 5.0, 1.0)
	_slider_sacudida = sacudida[0] as HSlider
	_val_sacudida = sacudida[1] as Label
	# v1.2: foco (cámara lenta al fijar misiles): 0 % = apagado.
	var foco: Array[Control] = _fila_control(caja, "OPC_ACC_FOCO", "foco_intensidad", 0.0, 100.0, 5.0, 1.0)
	_slider_foco = foco[0] as HSlider
	_val_foco = foco[1] as Label
	var lbl_foco: Label = Label.new()
	lbl_foco.text = tr("OPC_ACC_FOCO_NOTA") % roundi((1.0 - DatosFoco.ESCALA_MIN) * 100.0)
	lbl_foco.add_theme_font_size_override("font_size", TemaUI.T_NOTA)
	lbl_foco.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	lbl_foco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(lbl_foco)
	_chk_asistido = _casilla(caja, "OPC_ACC_ASISTIDO", "modo_asistido")
	var lbl_asistido: Label = Label.new()
	lbl_asistido.text = tr("OPC_ACC_ASISTIDO_NOTA") % roundi((1.0 - DatosAccesibilidad.ASISTIDO_FACTOR_DANO) * 100.0)
	lbl_asistido.add_theme_font_size_override("font_size", TemaUI.T_NOTA)
	lbl_asistido.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	lbl_asistido.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(lbl_asistido)
	_chk_pausa_auto = _casilla(caja, "OPC_ACC_PAUSA_AUTO", "pausa_automatica")
	return scroll


func _refrescar_muestras() -> void:
	if _fila_muestras == null:
		return
	for bando: StringName in DatosAccesibilidad.BANDOS:
		var muestra: Label = _fila_muestras.get_node_or_null(NodePath(String(bando))) as Label
		if muestra != null:
			muestra.add_theme_color_override("font_color", Ajustes.color_bando(bando))


func _fila_control(caja: VBoxContainer, clave_tr: String, ajuste: String, minimo: float, maximo: float, paso: float,
		factor: float = 100.0) -> Array[Control]:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	caja.add_child(fila)
	var etiqueta: Label = Label.new()
	etiqueta.text = tr(clave_tr)
	etiqueta.custom_minimum_size.x = 200.0
	fila.add_child(etiqueta)
	var slider: HSlider = HSlider.new()
	slider.min_value = minimo
	slider.max_value = maximo
	slider.step = paso
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TemaUI.conectar_foco(slider)
	fila.add_child(slider)
	var lectura: Label = Label.new()
	lectura.custom_minimum_size.x = 64.0
	fila.add_child(lectura)
	slider.value_changed.connect(func(valor: float) -> void:
		Ajustes.cambiar(ajuste, valor)
		lectura.text = "%d%%" % roundi(valor * factor)
	)
	return [slider, lectura]


func _enlazar_foco_controles() -> void:
	var tab: Button = _tab_btns[&"controles"] as Button
	var columna: Array[Control] = [tab, _slider_sens, _slider_zona, _chk_vibracion, _slider_vibracion, _chk_invertir]
	var anterior_mando: Control = _btn_restaurar
	TemaUI.encadenar_foco_horizontal([_chk_invertir, _chk_invertir_x, _btn_restaurar])
	_btn_restaurar.focus_neighbor_top = _btn_restaurar.get_path_to(_slider_vibracion)
	_chk_invertir_x.focus_neighbor_top = _chk_invertir_x.get_path_to(_slider_vibracion)
	for accion: StringName in Ajustes.ACCIONES_REMAP:
		var par: Array = _remap_btns[accion]
		var teclado: Button = par[0] as Button
		var mando: Button = par[1] as Button
		TemaUI.encadenar_foco_horizontal([teclado, mando])
		anterior_mando.focus_neighbor_bottom = anterior_mando.get_path_to(mando)
		mando.focus_neighbor_top = mando.get_path_to(anterior_mando)
		anterior_mando = mando
		columna.append(teclado)
	anterior_mando.focus_neighbor_bottom = anterior_mando.get_path_to(_btn_volver)
	_chk_invertir_x.focus_neighbor_bottom = _chk_invertir_x.get_path_to((_remap_btns[Ajustes.ACCIONES_REMAP[0]] as Array)[0] as Control)
	columna.append(_btn_volver)
	TemaUI.encadenar_foco_vertical(columna, false)


## Enlaces de foco de Audio, Gráficos e Idioma (Controles tiene los suyos): de cada pestaña se baja a su primer control,
## se recorre en vertical y se llega a Volver; nada queda aislado ni depende de la búsqueda geométrica de Godot.
func _enlazar_foco_tabs() -> void:
	var col_audio: Array[Control] = [_tab_btns[&"audio"] as Control]
	for bus: StringName in Ajustes.BUSES:
		col_audio.append(_sliders_audio["vol_" + String(bus).to_lower()] as Control)
	col_audio.append(_sliders_audio["vol_interfaz"] as Control)
	col_audio.append(_sliders_audio["vol_copiloto"] as Control)
	col_audio.append(_sel_copiloto)
	TemaUI.encadenar_foco_vertical(col_audio, false)
	col_audio[col_audio.size() - 1].focus_neighbor_bottom = col_audio[col_audio.size() - 1].get_path_to(_btn_volver)
	_ultimo_por_tab[&"audio"] = col_audio[col_audio.size() - 1]
	TemaUI.encadenar_foco_vertical([_sel_modo, _sel_res, _sel_fps, _slider_escala, _slider_brillo, _slider_contraste, _chk_vsync,
		_chk_blur, _chk_fps], false)
	_chk_fps.focus_neighbor_bottom = _chk_fps.get_path_to(_btn_volver)
	_ultimo_por_tab[&"graficos"] = _chk_fps
	_enlazar_foco_graficos()
	var col_acc: Array[Control] = [_tab_btns[&"accesibilidad"] as Control, _sel_texto, _chk_subt_activos, _sel_subtitulos, _chk_subt_fondo, _sel_dalt,
		_chk_destellos, _slider_sacudida, _slider_foco, _chk_asistido, _chk_pausa_auto]
	TemaUI.encadenar_foco_vertical(col_acc, false)
	_chk_pausa_auto.focus_neighbor_bottom = _chk_pausa_auto.get_path_to(_btn_volver)
	_ultimo_por_tab[&"accesibilidad"] = _chk_pausa_auto
	var ultimo_remap: Array = _remap_btns[Ajustes.ACCIONES_REMAP.back()]
	_ultimo_por_tab[&"controles"] = ultimo_remap[0] as Control
	_enlazar_foco_idioma()


## Presets: de la pestaña se baja al preset activo; de cualquier preset se sube a la pestaña y se baja al modo de ventana.
func _enlazar_foco_graficos() -> void:
	if _sel_modo == null or _preset_btns.is_empty():
		return
	var tab: Button = _tab_btns[&"graficos"] as Button
	var activo: Button = _preset_btns.get(Ajustes.preset_grafico(), _preset_btns[&"medio"]) as Button
	tab.focus_neighbor_bottom = tab.get_path_to(activo)
	_sel_modo.focus_neighbor_top = _sel_modo.get_path_to(activo)
	for p_id: StringName in PRESETS:
		var b: Button = _preset_btns[p_id] as Button
		b.focus_neighbor_top = b.get_path_to(tab)
		b.focus_neighbor_bottom = b.get_path_to(_sel_modo)
	_btn_detectar.focus_neighbor_top = _btn_detectar.get_path_to(tab)
	_btn_detectar.focus_neighbor_bottom = _btn_detectar.get_path_to(_sel_modo)


func _enlazar_foco_idioma() -> void:
	if _idioma_btns.is_empty():
		return
	var tab: Button = _tab_btns[&"idioma"] as Button
	var activo: Button = _idioma_btns.get(Ajustes.idioma(), _idioma_btns["es"]) as Button
	tab.focus_neighbor_bottom = tab.get_path_to(activo)
	_ultimo_por_tab[&"idioma"] = activo
	for lang: String in _idioma_btns:
		var b: Button = _idioma_btns[lang] as Button
		b.focus_neighbor_top = b.get_path_to(tab)
		b.focus_neighbor_bottom = b.get_path_to(_btn_volver)


func _construir_idioma(padre: Control) -> VBoxContainer:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.add_theme_constant_override("separation", 16)
	padre.add_child(caja)

	var lbl: Label = Label.new()
	lbl.text = tr("OPC_IDIOMA_DESC")
	lbl.add_theme_font_size_override("font_size", 18)
	caja.add_child(lbl)

	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	caja.add_child(fila)

	_idioma_btns.clear()
	var ctrls: Array[Control] = []
	for lang: String in ["es", "en"]:
		var b: Button = Button.new()
		b.text = tr("OPC_IDIOMA_" + lang.to_upper())
		b.custom_minimum_size = Vector2(200.0, 48.0)
		TemaUI.conectar_sonido_boton(b)
		b.pressed.connect(_cambiar_idioma.bind(lang))
		fila.add_child(b)
		_idioma_btns[lang] = b
		ctrls.append(b)
	TemaUI.encadenar_foco_horizontal(ctrls)
	return caja


## El foco (mando o teclado) llegó a una pestaña: su panel se muestra al instante, sin confirmar.
func _enfocar_tab(tab: StringName) -> void:
	if tab != _tab_actual and not _capturando:
		_mostrar_tab(tab)


func _mostrar_tab(tab: StringName) -> void:
	_tab_actual = tab
	_btn_volver.focus_neighbor_top = NodePath()
	var ultimo: Control = _ultimo_por_tab.get(tab) as Control
	if ultimo != null and is_instance_valid(ultimo):
		_btn_volver.focus_neighbor_top = _btn_volver.get_path_to(ultimo)
	for t: StringName in TABS:
		(_paneles[t] as Control).visible = t == tab
		var b: Button = _tab_btns[t] as Button
		if t == tab:
			TemaUI.boton_acento(b, TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(b)
	if _tab_btns.has(tab):
		(_tab_btns[tab] as Button).grab_focus()


func _refrescar_valores() -> void:
	for bus: StringName in Ajustes.BUSES:
		var clave_cfg: String = "vol_" + String(bus).to_lower()
		var v: float = Ajustes.volumen(bus)
		var slider: HSlider = _sliders_audio[clave_cfg] as HSlider
		slider.set_value_no_signal(v)
		(_val_audio[clave_cfg] as Label).text = "%d%%" % roundi(v * 100.0)
	var v_interfaz: float = Ajustes.volumen_interfaz()
	(_sliders_audio["vol_interfaz"] as HSlider).set_value_no_signal(v_interfaz)
	(_val_audio["vol_interfaz"] as Label).text = "%d%%" % roundi(v_interfaz * 100.0)
	var v_copiloto: float = Ajustes.volumen_copiloto()
	(_sliders_audio["vol_copiloto"] as HSlider).set_value_no_signal(v_copiloto)
	(_val_audio["vol_copiloto"] as Label).text = "%d%%" % roundi(v_copiloto * 100.0)
	_sel_copiloto.elegir_meta(Ajustes.copiloto_nivel())

	var preset_act: StringName = Ajustes.preset_grafico()
	for p_id: StringName in PRESETS:
		var bp: Button = _preset_btns[p_id] as Button
		if p_id == preset_act:
			TemaUI.boton_acento(bp, TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(bp)
	_sel_modo.elegir_meta(String(Ajustes.modo_ventana()))
	if not _sel_res.elegir_meta(Ajustes.resolucion()):
		_sel_res.elegir_meta(Ajustes.RESOLUCION_NATIVA)
	_enlazar_foco_graficos()
	_chk_vsync.set_pressed_no_signal(Ajustes.vsync())
	_chk_blur.set_pressed_no_signal(Ajustes.motion_blur())
	_chk_fps.set_pressed_no_signal(Ajustes.mostrar_fps())
	_lbl_deteccion.text = texto_deteccion(Ajustes.deteccion_actual())
	_sel_fps.elegir_meta(Ajustes.limite_fps())
	_slider_escala.set_value_no_signal(float(Ajustes.escala_3d_porcentaje()))
	_val_escala.text = "%d%%" % Ajustes.escala_3d_porcentaje()
	_slider_brillo.set_value_no_signal(Ajustes.brillo())
	_val_brillo.text = "%d%%" % roundi(Ajustes.brillo() * 100.0)
	_slider_contraste.set_value_no_signal(Ajustes.contraste())
	_val_contraste.text = "%d%%" % roundi(Ajustes.contraste() * 100.0)

	var sens: float = Ajustes.sensibilidad()
	_slider_sens.set_value_no_signal(sens)
	_val_sens.text = "%.1fx" % sens
	_chk_invertir.set_pressed_no_signal(Ajustes.invertir_y())
	_chk_invertir_x.set_pressed_no_signal(Ajustes.invertir_x())
	_slider_zona.set_value_no_signal(Ajustes.zona_muerta_mando())
	_val_zona.text = "%d%%" % roundi(_slider_zona.value * 100.0)
	_chk_vibracion.set_pressed_no_signal(Ajustes.vibracion_mando())
	_slider_vibracion.editable = _chk_vibracion.button_pressed
	_slider_vibracion.set_value_no_signal(Ajustes.fuerza_vibracion_mando())
	_val_vibracion.text = "%d%%" % roundi(_slider_vibracion.value * 100.0)
	_refrescar_remapeo()

	_sel_texto.elegir_meta(roundi(Ajustes.escala_texto() * 100.0))
	_sel_subtitulos.elegir_meta(roundi(Ajustes.subtitulos_escala() * 100.0))
	_chk_subt_fondo.set_pressed_no_signal(Ajustes.subtitulos_fondo_opaco())
	_chk_subt_activos.set_pressed_no_signal(Ajustes.subtitulos_activos())
	_sel_dalt.elegir_meta(String(Ajustes.daltonismo()))
	_refrescar_muestras()
	_chk_destellos.set_pressed_no_signal(Ajustes.reducir_destellos())
	_slider_sacudida.set_value_no_signal(Ajustes.sacudida_camara() * 100.0)
	_val_sacudida.text = "%d%%" % roundi(Ajustes.sacudida_camara() * 100.0)
	_slider_foco.set_value_no_signal(Ajustes.foco_intensidad() * 100.0)
	_val_foco.text = "%d%%" % roundi(Ajustes.foco_intensidad() * 100.0)
	_chk_asistido.set_pressed_no_signal(Ajustes.modo_asistido())
	_chk_pausa_auto.set_pressed_no_signal(Ajustes.pausa_automatica())

	var lang_act: String = Ajustes.idioma()
	for lang: String in ["es", "en"]:
		var bi: Button = _idioma_btns[lang] as Button
		if lang == lang_act:
			TemaUI.boton_acento(bi, TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(bi)
	_enlazar_foco_idioma()
	if _tab_actual == &"idioma" and _ultimo_por_tab.has(&"idioma"):
		_btn_volver.focus_neighbor_top = _btn_volver.get_path_to(_ultimo_por_tab[&"idioma"] as Control)


func _refrescar_remapeo() -> void:
	for accion: StringName in Ajustes.ACCIONES_REMAP:
		var par: Array = _remap_btns[accion]
		for indice: int in range(2):
			var mando: bool = indice == 1
			var boton: Button = par[indice] as Button
			var capturando: bool = _capturando and _cap_accion == accion and _cap_mando == mando
			var evento: InputEvent = Ajustes.evento_actual(accion, mando)
			var familia: StringName = Dispositivos.familia_mando if mando else Dispositivos.TECLADO
			var glifo: Texture2D = IconosEntrada.textura_evento(evento, familia)
			var nombre: String = IconosEntrada.texto_evento(evento, familia)
			boton.icon = null if capturando else glifo
			boton.add_theme_constant_override("icon_max_width", 26)
			boton.tooltip_text = nombre
			boton.text = nombre if glifo == null else ""
			if capturando:
				boton.text = tr("OPC_PULSA_MANDO" if mando else "OPC_PULSA_TECLA")


func _iniciar_captura(accion: StringName, mando: bool) -> void:
	_capturando = true
	Ajustes.atajos_pantalla = false
	_cap_accion = accion
	_cap_mando = mando
	_escape_desde = 0
	_start_desde = 0
	_cap_tiempo = 0.0
	_ejes_ocupados.clear()
	if mando:
		for dispositivo: int in Input.get_connected_joypads():
			for eje: int in range(JOY_AXIS_MAX):
				if absf(Input.get_joy_axis(dispositivo, eje as JoyAxis)) >= 0.45:
					_ejes_ocupados[Vector2i(dispositivo, eje)] = true
	_estado_remap.text = tr("OPC_CAPTURA_MANDO" if mando else "OPC_CAPTURA_TECLADO")
	_refrescar_remapeo()


func _process(delta: float) -> void:
	if _capturando and _cap_mando:
		_cap_tiempo += delta
		if _cap_tiempo >= CAPTURA_TIMEOUT:
			_cancelar_captura()


func _cambiar_idioma(lang: String) -> void:
	Ajustes.cambiar("idioma", lang)
	var tab_previa: StringName = _tab_actual
	for hijo: Node in get_children():
		hijo.queue_free()
	_ultimo_por_tab.clear()
	_construir()
	_refrescar_valores()
	_mostrar_tab(tab_previa)


func _input(evento: InputEvent) -> void:
	if not _capturando:
		return
	if evento is InputEventMouseMotion:
		return
	Dispositivos.registrar_evento(evento)
	get_viewport().set_input_as_handled()
	if evento is InputEventKey:
		var k: InputEventKey = evento as InputEventKey
		if k.echo:
			return
		if k.physical_keycode == KEY_ESCAPE or k.keycode == KEY_ESCAPE:
			if k.pressed and _cap_mando:
				_cancelar_captura()
			elif k.pressed:
				_escape_desde = Time.get_ticks_msec()
			elif _escape_desde > 0:
				if Time.get_ticks_msec() - _escape_desde >= 450:
					_cancelar_captura()
				else:
					_aplicar_captura(k)
			return
		if not k.pressed or _cap_mando:
			return
		_aplicar_captura(k)
		return
	if evento is InputEventMouseButton:
		var mb: InputEventMouseButton = evento as InputEventMouseButton
		if not mb.pressed or _cap_mando:
			return
		_aplicar_captura(mb)
		return
	if evento is InputEventJoypadButton:
		var jb: InputEventJoypadButton = evento as InputEventJoypadButton
		if not _cap_mando and jb.is_action_pressed(&"ui_cancel"):
			_cancelar_captura()
			return
		if not _cap_mando:
			return
		if jb.button_index == JOY_BUTTON_START:
			if jb.pressed:
				_start_desde = Time.get_ticks_msec()
			elif _start_desde > 0:
				var duracion_ms: int = Time.get_ticks_msec() - _start_desde
				_start_desde = 0
				if duracion_ms >= 450:
					_cancelar_captura()
				else:
					_aplicar_captura(jb)
			return
		if not jb.pressed:
			return
		_aplicar_captura(jb)
		return
	if evento is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = evento as InputEventJoypadMotion
		var clave_eje: Vector2i = Vector2i(jm.device, int(jm.axis))
		if absf(jm.axis_value) < 0.45:
			_ejes_ocupados.erase(clave_eje)
		if absf(jm.axis_value) < 0.65 or not _cap_mando or _ejes_ocupados.has(clave_eje):
			return
		_aplicar_captura(jm)


func _cancelar_captura() -> void:
	_capturando = false
	Ajustes.atajos_pantalla = true
	_estado_remap.text = tr("UI_CANCELAR")
	Sonido.efecto(&"ui_volver")
	_refrescar_remapeo()


func _aplicar_captura(evento: InputEvent) -> void:
	var estaba_enlazado: bool = Ajustes.evento_actual(_cap_accion, _cap_mando) != null
	var conflicto: StringName = Ajustes.remapear(_cap_accion, evento, _cap_mando)
	_capturando = false
	Ajustes.atajos_pantalla = true
	if conflicto != &"":
		var clave_tr: String = "OPC_CONFLICTO_INTERCAMBIO" if estaba_enlazado else "OPC_CONFLICTO_LIBERADO"
		_estado_remap.text = tr(clave_tr) % tr("ACC_" + String(conflicto).to_upper())
	else:
		_estado_remap.text = tr("OPC_REMAP_OK") % tr("ACC_" + String(_cap_accion).to_upper())
	Sonido.efecto(&"ui_aceptar")
	_refrescar_valores()


func _unhandled_input(evento: InputEvent) -> void:
	if _capturando:
		return
	var paso: int = NavMenu.paso_pestana(evento)
	if paso != 0:
		Sonido.efecto(&"ui_mover")
		_mostrar_tab(NavMenu.ciclar(TABS, _tab_actual, paso))
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()


## Si la pantalla se cierra a mitad de una captura de tecla, los atajos de pantalla completa vuelven a valer.
func _exit_tree() -> void:
	if _capturando:
		Ajustes.atajos_pantalla = true
