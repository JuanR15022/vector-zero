class_name Creditos
extends Control
## Pantalla de créditos (CREDITS.md resumido con claves tr()): desplazamiento vertical lento y botón Volver.

signal volver

const VELOCIDAD_SCROLL: float = 38.0

var _contenedor: Control
var _contenido: VBoxContainer
var _desplazamiento: float = 0.0
var _btn_volver: Button


func _ready() -> void:
	# Ya está en el árbol: anclas Y márgenes a pantalla completa (solo las anclas dejaban la pantalla en 0×0).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	Sonido.musica(&"creditos")
	_construir()


func _construir() -> void:
	var fondo: ColorRect = TemaUI.fondo_pantalla()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 96)
	margen.add_theme_constant_override("margin_right", 96)
	margen.add_theme_constant_override("margin_top", 36)
	margen.add_theme_constant_override("margin_bottom", 28)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 16)
	margen.add_child(raiz)

	_contenedor = Control.new()
	_contenedor.clip_contents = true
	_contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(_contenedor)

	_contenido = VBoxContainer.new()
	_contenido.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_contenido.add_theme_constant_override("separation", 20)
	_contenedor.add_child(_contenido)

	var logo: Texture2D = TemaUI.cargar_textura("res://assets/ui/logo.png")
	if logo != null:
		var logo_r: TextureRect = TextureRect.new()
		logo_r.texture = logo
		logo_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_r.custom_minimum_size = Vector2(0.0, 150.0)
		_contenido.add_child(logo_r)
	else:
		var tit: Label = TemaUI.titulo(Label.new(), 54)
		tit.text = "VECTOR ZERO"
		tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_contenido.add_child(tit)
	# Fundidos arriba y abajo: el texto aparece y desaparece suave al desplazarse (sin corte duro).
	for arriba: bool in [true, false]:
		var fundido: TextureRect = TextureRect.new()
		var grad: Gradient = Gradient.new()
		grad.colors = PackedColorArray([Color(TemaUI.FONDO, 1.0), Color(TemaUI.FONDO, 0.0)] if arriba else [Color(TemaUI.FONDO, 0.0), Color(TemaUI.FONDO, 1.0)])
		var tex: GradientTexture2D = GradientTexture2D.new()
		tex.gradient = grad
		tex.fill_from = Vector2(0.0, 0.0)
		tex.fill_to = Vector2(0.0, 1.0)
		tex.width = 4
		tex.height = 64
		fundido.texture = tex
		fundido.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fundido.stretch_mode = TextureRect.STRETCH_SCALE
		fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fundido.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if arriba else Control.PRESET_BOTTOM_WIDE)
		if arriba:
			fundido.offset_bottom = 90.0
		else:
			fundido.offset_top = -90.0
		fundido.z_index = 1
		_contenedor.add_child(fundido)

	var sub: Label = Label.new()
	var version_app: String = String(ProjectSettings.get_setting("application/config/version", "1.6.0"))
	var sub_plantilla: String = tr("CRED_SUB")
	sub.text = sub_plantilla % version_app if "%s" in sub_plantilla else sub_plantilla
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	_contenido.add_child(sub)

	var bloques: Array[Array] = [
		["CRED_DIR_TIT", "CRED_DIR_TXT"],
		["CRED_IA_TIT", "CRED_IA_TXT"],
		["CRED_ARTE_TIT", "CRED_ARTE_TXT"],
		["CRED_AUDIO_TIT", "CRED_AUDIO_TXT"],
		["CRED_MOTOR_TIT", "CRED_MOTOR_TXT"],
	]
	for b: Array in bloques:
		var h: Label = Label.new()
		h.text = tr(String(b[0]))
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		TemaUI.titulo(h, 22, TemaUI.AMARILLO)
		_contenido.add_child(h)

		var cuerpo: Label = Label.new()
		cuerpo.text = tr(String(b[1]))
		cuerpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cuerpo.add_theme_font_size_override("font_size", 17)
		cuerpo.add_theme_color_override("font_color", TemaUI.TITANIO)
		_contenido.add_child(cuerpo)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(pie)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(170.0, 44.0)
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(func() -> void: volver.emit())
	pie.add_child(_btn_volver)
	_btn_volver.grab_focus()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var alto_cont: float = _contenedor.size.y
	var alto_txt: float = _contenido.size.y
	if alto_cont <= 0.0 or alto_txt <= 0.0:
		return
	var eje_stick: float = Input.get_axis(&"cabeceo_arriba", &"cabeceo_abajo")
	var eje_cruceta: float = Input.get_axis(&"ui_up", &"ui_down")
	var extra_manual: float = clampf(eje_stick + eje_cruceta, -1.0, 1.0) * 160.0
	_desplazamiento += (VELOCIDAD_SCROLL + extra_manual) * delta
	if _desplazamiento > alto_txt + 60.0:
		_desplazamiento = -alto_cont * 0.85
	_contenido.position.y = alto_cont * 0.7 - _desplazamiento


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		volver.emit()
		get_viewport().set_input_as_handled()
