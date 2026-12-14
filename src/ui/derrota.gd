class_name PantallaDerrota
extends CanvasLayer
## v1.4 · Pantalla de DERROTA (campaña, sin naves; DatosVidas). La misión sigue detrás en cámara lenta, con la cámara
## alejándose de los restos; aquí cae un velo oscuro, suena la derrota, el mando habla por radio (según la misión) y se
## dice claro qué se perdió. Tres salidas, con foco para teclado, ratón y mando:
##   · seguir desde el último punto de control (cuesta parte de la paga y limita la medalla),
##   · empezar la misión de cero (limpio) o
##   · volver al hangar.
## Los botones tardan un momento en aparecer: que pese, sin hacer esperar de más.

signal continuar_control
signal reiniciar_mision
signal ir_hangar

var info: Dictionary = {}
var _velo: ColorRect = null
var _caja: VBoxContainer = null
var _radio_lbl: Label = null
var _radio_texto: String = ""
var _botones: Array[Control] = []
var _btn_control: Button = null
var _btn_reiniciar: Button = null
var _btn_hangar: Button = null
var _t: float = 0.0
var _listos: bool = false


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS


## Texto de lo que cuesta seguir desde el punto de control (puro: lo comprueban las pruebas).
static func texto_costo(datos: Dictionary) -> String:
	var lineas: PackedStringArray = PackedStringArray()
	lineas.append(String(TranslationServer.translate("DERROTA_PERDIDO_NAVES")) % int(datos.get("vidas_max", 0)))
	var pct: int = roundi(float(datos.get("perdida_creditos", 0.0)) * 100.0)
	lineas.append(String(TranslationServer.translate("DERROTA_COSTO_CREDITOS")) % pct)
	var tope: String = String(datos.get("medalla_tope", ""))
	if not tope.is_empty():
		lineas.append(String(TranslationServer.translate("DERROTA_COSTO_MEDALLA")) % TranslationServer.translate("MEDALLA_" + tope.to_upper()))
	return "\n".join(lineas)


func mostrar(datos: Dictionary) -> void:
	info = datos
	var raiz: Control = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = TemaUI.obtener()
	add_child(raiz)
	_velo = ColorRect.new()
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.color = Color(0.03, 0.0, 0.01, 0.0)
	raiz.add_child(_velo)

	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	_caja = VBoxContainer.new()
	_caja.custom_minimum_size = Vector2(720.0, 0.0)
	_caja.add_theme_constant_override("separation", 14)
	_caja.modulate.a = 0.0
	centro.add_child(_caja)

	var titulo: Label = TemaUI.titulo(Label.new(), 54, TemaUI.ROJO)
	titulo.text = tr("DERROTA_TITULO")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(titulo)
	var sub: Label = TemaUI.seccion(Label.new(), 17, TemaUI.TEXTO_TENUE)
	sub.text = tr("DERROTA_SUB") % tr(String(DatosCampana.ficha(StringName(String(datos.get("mision", "m1"))))["nombre"]))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(sub)

	# Radio del mando: quién habla y la línea de esta misión (se escribe letra a letra).
	var panel_radio: PanelContainer = PanelContainer.new()
	panel_radio.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.03, 0.05, 0.09, 0.85), Color(TemaUI.NARANJA, 0.8), 1, 8, 18, 12))
	_caja.add_child(panel_radio)
	var radio: VBoxContainer = VBoxContainer.new()
	radio.add_theme_constant_override("separation", 4)
	panel_radio.add_child(radio)
	var quien: Label = TemaUI.seccion(Label.new(), 14, TemaUI.NARANJA)
	quien.text = tr(String(DatosRadioGuion.personaje(DatosVidas.RADIO_PERSONAJE)["nombre"]))
	radio.add_child(quien)
	_radio_lbl = Label.new()
	_radio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio_lbl.custom_minimum_size = Vector2(680.0, 52.0)
	_radio_lbl.add_theme_font_size_override("font_size", 19)
	var clave: String = String(datos.get("radio", ""))
	if clave.is_empty():
		clave = "DERROTA_RADIO_M1"
	_radio_texto = tr(clave)
	_radio_lbl.text = _radio_texto
	_radio_lbl.visible_characters = 0
	radio.add_child(_radio_lbl)

	var costo: Label = Label.new()
	costo.text = texto_costo(datos)
	costo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	costo.add_theme_font_size_override("font_size", 17)
	costo.add_theme_color_override("font_color", TemaUI.AMARILLO)
	_caja.add_child(costo)

	_btn_control = _boton(tr("DERROTA_BTN_CONTROL") % String(datos.get("nombre_control", "")), true)
	_btn_control.pressed.connect(func() -> void: _elegir(continuar_control))
	_btn_reiniciar = _boton(tr("DERROTA_BTN_REINICIAR"), false)
	_btn_reiniciar.pressed.connect(func() -> void: _elegir(reiniciar_mision))
	_btn_hangar = _boton(tr("DERROTA_BTN_HANGAR"), false)
	_btn_hangar.pressed.connect(func() -> void: _elegir(ir_hangar))
	TemaUI.encadenar_foco_vertical(_botones)
	for b: Control in _botones:
		b.modulate.a = 0.0
		(b as Button).disabled = true
	Sonido.musica(&"derrota")
	_voz_radio(clave)


## v1.4: la radio de la derrota se oye (Méndez) cuando empieza a escribirse. No-op en headless o sin el .ogg.
func _voz_radio(clave: String) -> void:
	if DisplayServer.get_name() == "headless" or (AudioServer.get_driver_name() == "Dummy" and not OS.has_feature("movie")) or not DatosVoces.existe(clave):
		return
	var voz: AudioStreamPlayer = AudioStreamPlayer.new()
	voz.stream = DatosVoces.cargar(clave)
	voz.bus = DatosVoces.BUS if AudioServer.get_bus_index(DatosVoces.BUS) >= 0 else &"Master"
	add_child(voz)
	get_tree().create_timer(0.9).timeout.connect(func() -> void:
		if is_instance_valid(voz):
			voz.play())


func _boton(texto: String, principal: bool) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(560.0, 46.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.clip_text = true
	if principal:
		TemaUI.boton_principal(b, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(b)
	_caja.add_child(b)
	_botones.append(b)
	return b


func _elegir(senal: Signal) -> void:
	if not _listos:
		return
	_listos = false
	senal.emit()


## Deja los botones listos ya (pruebas, o quien no quiera esperar la entrada).
func saltar_entrada() -> void:
	_t = maxf(_t, float(DatosVidas.DERROTA["espera_botones"]) + 1.0)
	_actualizar()


func _process(delta: float) -> void:
	# Tiempo real: la misión va en cámara lenta, la pantalla no.
	_t += delta / maxf(Engine.time_scale, 0.05)
	_actualizar()


func _actualizar() -> void:
	if _velo == null:
		return
	var espera: float = float(DatosVidas.DERROTA["espera_botones"])
	_velo.color.a = 0.78 * clampf(_t / 1.4, 0.0, 1.0)
	_caja.modulate.a = clampf((_t - 0.5) / 0.6, 0.0, 1.0)
	_radio_lbl.visible_characters = int(clampf((_t - 0.9) * 38.0, 0.0, float(_radio_texto.length() + 1)))
	var f: float = clampf((_t - espera) / 0.35, 0.0, 1.0)
	for b: Control in _botones:
		b.modulate.a = f
	if not _listos and _t >= espera:
		_listos = true
		for b: Control in _botones:
			(b as Button).disabled = false
		_btn_control.grab_focus()
