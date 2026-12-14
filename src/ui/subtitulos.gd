class_name Subtitulos
extends Control
## v1.2 · Subtítulos grandes de la radio, abajo al centro del HUD: nombre del hablante en su color y el texto de la
## línea (en el idioma elegido; la voz siempre en español). Tamaño, fondo y encendido/apagado en Opciones ›
## Accesibilidad (Ajustes). Dura lo que dura la línea en la Radio (con voz, lo que dura el audio). Funciona en headless.

var personaje: StringName = &""
var clave: String = ""
var _etiqueta: RichTextLabel
var _restante: float = 0.0
var _alfa: float = 0.0
var _caja: Rect2 = Rect2()
var _tamano_aplicado: int = -1
## v1.4 · Aviso del copiloto: línea corta propia. Va en el sitio de la radio si está libre y justo encima si no.
var clave_copiloto: String = ""
var _etiqueta_cop: RichTextLabel
var _restante_cop: float = 0.0
var _alfa_cop: float = 0.0
var _tamano_cop: int = -1


func _ready() -> void:
	name = "Subtitulos"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_etiqueta = RichTextLabel.new()
	_etiqueta.name = "Texto"
	_etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_etiqueta.bbcode_enabled = true
	_etiqueta.fit_content = true
	_etiqueta.scroll_active = false
	_etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta.add_theme_color_override("default_color", DatosVoces.SUBT_TEXTO)
	_etiqueta.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_etiqueta.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	_etiqueta.add_theme_constant_override("shadow_offset_x", 2)
	_etiqueta.add_theme_constant_override("shadow_offset_y", 3)
	add_child(_etiqueta)
	_etiqueta_cop = _crear_etiqueta_copiloto()
	add_child(_etiqueta_cop)
	Radio.linea.connect(_al_recibir_linea)
	Radio.vaciado.connect(ocultar)
	Copiloto.linea.connect(_al_hablar_copiloto)
	Copiloto.callado.connect(ocultar_copiloto)


func _exit_tree() -> void:
	if Radio.linea.is_connected(_al_recibir_linea):
		Radio.linea.disconnect(_al_recibir_linea)
	if Radio.vaciado.is_connected(ocultar):
		Radio.vaciado.disconnect(ocultar)
	if Copiloto.linea.is_connected(_al_hablar_copiloto):
		Copiloto.linea.disconnect(_al_hablar_copiloto)
	if Copiloto.callado.is_connected(ocultar_copiloto):
		Copiloto.callado.disconnect(ocultar_copiloto)


func _crear_etiqueta_copiloto() -> RichTextLabel:
	var etiqueta: RichTextLabel = RichTextLabel.new()
	etiqueta.name = "TextoCopiloto"
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.bbcode_enabled = true
	etiqueta.fit_content = true
	etiqueta.scroll_active = false
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_OFF
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_color_override("default_color", DatosVoces.SUBT_TEXTO)
	etiqueta.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	etiqueta.visible = false
	return etiqueta


func _al_hablar_copiloto(clave_linea: String, _categoria: StringName, duracion: float) -> void:
	mostrar_copiloto(clave_linea, duracion)


## Muestra un aviso del copiloto (línea corta). Con los subtítulos apagados no se ve nada.
func mostrar_copiloto(clave_linea: String, duracion: float) -> void:
	clave_copiloto = clave_linea
	if not Ajustes.subtitulos_activos():
		ocultar_copiloto()
		return
	_restante_cop = maxf(duracion, 0.4) + DatosVoces.COLA_PANTALLA
	_etiqueta_cop.text = texto_copiloto(tr(clave_linea))
	_etiqueta_cop.visible = true
	_tamano_cop = -1
	visible = true
	_colocar()


func ocultar_copiloto() -> void:
	_restante_cop = 0.0
	_alfa_cop = 0.0
	if _etiqueta_cop != null:
		_etiqueta_cop.visible = false
	if _restante <= 0.0 and _alfa <= 0.0:
		visible = false


func mostrando_copiloto() -> bool:
	return visible and _restante_cop > 0.0 and _etiqueta_cop.visible


## "[color]Copiloto:[/color] texto" en el color del computador de a bordo.
static func texto_copiloto(texto: String) -> String:
	var nombre: String = TranslationServer.translate(DatosCopiloto.NOMBRE)
	return "[color=#%s]%s:[/color] %s" % [DatosCopiloto.COLOR.to_html(false), nombre.replace("[", "[lb]"), texto.replace("[", "[lb]")]


func _al_recibir_linea(quien: StringName, clave_linea: String, duracion: float) -> void:
	mostrar(quien, clave_linea, duracion)


## Muestra una línea (también la usan las pruebas). Con los subtítulos apagados no se ve nada.
func mostrar(quien: StringName, clave_linea: String, duracion: float) -> void:
	personaje = quien
	clave = clave_linea
	_restante = maxf(duracion, 0.5)
	if not Ajustes.subtitulos_activos():
		ocultar()
		return
	_etiqueta.text = texto_bbcode(quien, tr(clave_linea))
	_etiqueta.visible = true
	_tamano_aplicado = -1
	visible = true
	_colocar()


func ocultar() -> void:
	_restante = 0.0
	_alfa = 0.0
	_etiqueta.visible = false
	_caja = Rect2(_caja.position, Vector2.ZERO)
	visible = _restante_cop > 0.0
	queue_redraw()


func mostrando() -> bool:
	return visible and _restante > 0.0


## "[color=#..]Nombre:[/color] texto" (sin nombre si el hablante no tiene ficha).
static func texto_bbcode(quien: StringName, texto: String) -> String:
	var limpio: String = texto.replace("[", "[lb]")
	var nombre: String = DatosVoces.nombre_corto(quien)
	if nombre.is_empty():
		return limpio
	var color: Color = (DatosRadioGuion.personaje(quien)["color"] as Color).lightened(0.2)
	return "[color=#%s]%s:[/color] %s" % [color.to_html(false), nombre.replace("[", "[lb]"), limpio]


## Tamaño de letra a la escala de la pantalla y del ajuste de subtítulos.
static func tamano_fuente(escala_pantalla: float) -> int:
	return maxi(DatosVoces.SUBT_FUENTE_MIN, roundi(float(DatosVoces.SUBT_FUENTE) * escala_pantalla * Ajustes.subtitulos_escala()))


func _process(delta: float) -> void:
	if not visible:
		return
	if not Ajustes.subtitulos_activos():
		ocultar_copiloto()
		ocultar()
		return
	_restante -= delta
	var destino: float = 1.0 if _restante > 0.0 else 0.0
	_alfa = move_toward(_alfa, destino, delta / DatosVoces.SUBT_FUNDIDO)
	_etiqueta.modulate.a = _alfa
	_restante_cop -= delta
	_alfa_cop = move_toward(_alfa_cop, 1.0 if _restante_cop > 0.0 else 0.0, delta / DatosVoces.SUBT_FUNDIDO)
	_etiqueta_cop.modulate.a = _alfa_cop
	var radio_viva: bool = _restante > 0.0 or _alfa > 0.0
	var copiloto_vivo: bool = _restante_cop > 0.0 or _alfa_cop > 0.0
	_etiqueta.visible = radio_viva
	_etiqueta_cop.visible = copiloto_vivo
	if not radio_viva and not copiloto_vivo:
		visible = false
		return
	_colocar()


func _colocar() -> void:
	var tam: Vector2 = get_viewport_rect().size
	var e: float = DisposicionHud.escala(tam)
	var zona: Rect2 = DisposicionHud.calcular(tam)["subtitulos"] as Rect2
	var fuente: int = tamano_fuente(e)
	if fuente != _tamano_aplicado:
		_tamano_aplicado = fuente
		_etiqueta.add_theme_font_size_override("normal_font_size", fuente)
		_etiqueta.add_theme_constant_override("outline_size", maxi(3, roundi(float(DatosVoces.SUBT_CONTORNO) * e)))
	var margen: Vector2 = DatosVoces.SUBT_MARGEN_CAJA * e
	_etiqueta.size = Vector2(zona.size.x - margen.x * 2.0, 0.0)
	_etiqueta.reset_size()
	_etiqueta.size.x = zona.size.x - margen.x * 2.0
	var alto: float = _etiqueta.get_content_height()
	# Crece hacia arriba desde el borde inferior de la zona (nunca baja sobre las ayudas).
	_etiqueta.position = Vector2(zona.position.x + margen.x, zona.end.y - margen.y - alto)
	var ancho_texto: float = minf(zona.size.x, _ancho_contenido() + margen.x * 2.0)
	if _etiqueta.visible:
		_caja = Rect2(Vector2(tam.x * 0.5 - ancho_texto * 0.5, _etiqueta.position.y - margen.y), Vector2(ancho_texto, alto + margen.y * 2.0))
	else:
		_caja = Rect2(Vector2(tam.x * 0.5, zona.end.y), Vector2.ZERO)
	if _etiqueta_cop.visible:
		var fuente_cop: int = maxi(DatosVoces.SUBT_FUENTE_MIN, roundi(float(fuente) * DatosCopiloto.SUBT_FACTOR))
		if fuente_cop != _tamano_cop:
			_tamano_cop = fuente_cop
			_etiqueta_cop.add_theme_font_size_override("normal_font_size", fuente_cop)
			_etiqueta_cop.add_theme_constant_override("outline_size", maxi(3, roundi(float(DatosVoces.SUBT_CONTORNO) * e)))
		_etiqueta_cop.size = Vector2(zona.size.x, 0.0)
		_etiqueta_cop.reset_size()
		_etiqueta_cop.size.x = zona.size.x
		var alto_cop: float = _etiqueta_cop.get_content_height()
		# Encima de la línea de radio si la hay; si no, en su sitio (abajo de la zona).
		var base_y: float = _caja.position.y - margen.y * 0.5 if _etiqueta.visible else zona.end.y - margen.y
		_etiqueta_cop.position = Vector2(zona.position.x, base_y - alto_cop)
	queue_redraw()


func _ancho_contenido() -> float:
	var ancho: float = 0.0
	for i: int in range(_etiqueta.get_line_count()):
		ancho = maxf(ancho, float(_etiqueta.get_line_width(i)))
	return ancho if ancho > 0.0 else _etiqueta.size.x


func caja() -> Rect2:
	return _caja


func _draw() -> void:
	if Ajustes.subtitulos_fondo_opaco() and _caja.size.x > 0.0:
		draw_rect(_caja, Color(DatosVoces.SUBT_FONDO, DatosVoces.SUBT_FONDO.a * _alfa))
	if Ajustes.subtitulos_fondo_opaco() and _etiqueta_cop != null and _etiqueta_cop.visible:
		var ancho: float = float(_etiqueta_cop.get_content_width()) + DatosVoces.SUBT_MARGEN_CAJA.x
		var centro: float = _etiqueta_cop.position.x + _etiqueta_cop.size.x * 0.5
		draw_rect(Rect2(Vector2(centro - ancho * 0.5, _etiqueta_cop.position.y - 2.0), Vector2(ancho, _etiqueta_cop.size.y + 4.0)),
			Color(DatosVoces.SUBT_FONDO, DatosVoces.SUBT_FONDO.a * _alfa_cop))