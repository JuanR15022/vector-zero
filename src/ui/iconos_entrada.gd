class_name IconosEntrada
extends HBoxContainer
## Aviso con el enlace vigente de una acción y el glifo del último dispositivo.

const GLIFOS_PS: Array[String] = ["ps_cruz", "ps_circulo", "ps_cuadrado", "ps_triangulo"]
const GLIFOS_PAD: Array[String] = ["pad_a", "pad_b", "pad_x", "pad_y"]
const SIMBOLOS_PS: Array[String] = ["×", "○", "□", "△"]
const SIMBOLOS_PAD: Array[String] = ["A", "B", "X", "Y"]
static var _texturas: Dictionary = {}

var accion: StringName
var descripcion: String
var _icono: TextureRect
var _tecla: Label
var _etiqueta: Label


static func aviso(accion_aviso: StringName, clave_tr: String) -> IconosEntrada:
	var glifo: IconosEntrada = IconosEntrada.new()
	glifo.accion = accion_aviso
	glifo.descripcion = clave_tr
	return glifo


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	_icono = TextureRect.new()
	_icono.custom_minimum_size = Vector2(26.0, 26.0)
	_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icono)
	_tecla = Label.new()
	_tecla.add_theme_stylebox_override("normal", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.CIAN, 1, 4, 6, 2))
	_tecla.add_theme_color_override("font_color", TemaUI.CIAN)
	_tecla.add_theme_font_size_override("font_size", 14)
	add_child(_tecla)
	_etiqueta = Label.new()
	_etiqueta.add_theme_color_override("font_color", TemaUI.TEXTO)
	_etiqueta.add_theme_font_size_override("font_size", 14)
	add_child(_etiqueta)
	Dispositivos.dispositivo_cambiado.connect(_al_cambiar)
	Ajustes.cambiado.connect(_al_cambiar)
	_refrescar()


func _al_cambiar(_clave: StringName) -> void:
	_refrescar()


func _refrescar() -> void:
	var familia: StringName = Dispositivos.tipo_actual
	var evento: InputEvent = evento_para(accion, familia)
	_icono.texture = textura_evento(evento, familia)
	_icono.visible = _icono.texture != null
	_tecla.visible = not _icono.visible and evento != null
	_tecla.text = texto_evento(evento, familia)
	_etiqueta.text = tr(descripcion)
	visible = evento != null


static func evento_para(accion_buscada: StringName, familia: StringName) -> InputEvent:
	# ui_accept admite también Espacio y Enter numérico. El aviso muestra Enter.
	return Ajustes.evento_actual(accion_buscada, familia != Dispositivos.TECLADO)


static func textura_evento(evento: InputEvent, familia: StringName) -> Texture2D:
	if not evento is InputEventJoypadButton:
		return null
	var indice: int = int((evento as InputEventJoypadButton).button_index)
	if indice < JOY_BUTTON_A or indice > JOY_BUTTON_Y:
		return null
	var glifo: String = GLIFOS_PS[indice] if familia == Dispositivos.PLAYSTATION else GLIFOS_PAD[indice]
	if not _texturas.has(glifo):
		var ruta: String = "res://assets/ui/iconos/%s.svg" % glifo
		if ResourceLoader.exists(ruta):
			_texturas[glifo] = load(ruta) as Texture2D
	return _texturas.get(glifo) as Texture2D


static func texto_evento(evento: InputEvent, familia: StringName) -> String:
	var ps: bool = familia == Dispositivos.PLAYSTATION
	if evento is InputEventJoypadButton:
		var indice: int = int((evento as InputEventJoypadButton).button_index)
		match indice:
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y:
				return SIMBOLOS_PS[indice] if ps else SIMBOLOS_PAD[indice]
			JOY_BUTTON_LEFT_SHOULDER:
				return "L1" if ps else "LB"
			JOY_BUTTON_RIGHT_SHOULDER:
				return "R1" if ps else "RB"
			JOY_BUTTON_LEFT_STICK:
				return "L3" if ps else "LS"
			JOY_BUTTON_RIGHT_STICK:
				return "R3" if ps else "RS"
			JOY_BUTTON_BACK:
				return TranslationServer.translate("CTRL_CREAR" if ps else "CTRL_VISTA")
			JOY_BUTTON_START:
				return TranslationServer.translate("CTRL_OPCIONES" if ps else "CTRL_MENU")
			JOY_BUTTON_GUIDE:
				return "PS" if ps else TranslationServer.translate("CTRL_INICIO")
			JOY_BUTTON_TOUCHPAD:
				return TranslationServer.translate("CTRL_PANEL_TACTIL")
			JOY_BUTTON_MISC1:
				return TranslationServer.translate("CTRL_MICROFONO" if ps else "CTRL_COMPARTIR")
			JOY_BUTTON_DPAD_UP:
				return "↑"
			JOY_BUTTON_DPAD_DOWN:
				return "↓"
			JOY_BUTTON_DPAD_LEFT:
				return "←"
			JOY_BUTTON_DPAD_RIGHT:
				return "→"
			_:
				return TranslationServer.translate("CTRL_BOTON_NUM") % (indice + 1)
	if evento is InputEventJoypadMotion:
		var eje: InputEventJoypadMotion = evento as InputEventJoypadMotion
		match eje.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return "L2" if ps else "LT"
			JOY_AXIS_TRIGGER_RIGHT:
				return "R2" if ps else "RT"
			JOY_AXIS_LEFT_X:
				return "L →" if eje.axis_value > 0.0 else "L ←"
			JOY_AXIS_LEFT_Y:
				return "L ↓" if eje.axis_value > 0.0 else "L ↑"
			JOY_AXIS_RIGHT_X:
				return "R →" if eje.axis_value > 0.0 else "R ←"
			JOY_AXIS_RIGHT_Y:
				return "R ↓" if eje.axis_value > 0.0 else "R ↑"
			_:
				return TranslationServer.translate("CTRL_EJE_NUM") % [int(eje.axis) + 1, "+" if eje.axis_value > 0.0 else "−"]
	return Ajustes.nombre_evento(evento)
