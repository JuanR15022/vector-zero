class_name TemaUI
extends RefCounted
## Tema y utilidades visuales de la UI de VECTOR ZERO (GDD §12.1).
## Paleta: fondo casi negro azulado, paneles azul noche translúcidos, acento cian #00E5FF, aviso naranja, peligro rojo.

const FONDO: Color = Color("#050912")
const PANEL: Color = Color(0.051, 0.086, 0.141, 0.88)
const PANEL_OSCURO: Color = Color(0.031, 0.055, 0.094, 0.94)
const CIAN: Color = Color("#00E5FF")
const AZUL: Color = Color("#1F8BFF")
const TITANIO: Color = Color("#EBF2F7")
const TEXTO: Color = Color("#F8FAFC")
const TEXTO_TENUE: Color = Color(0.68, 0.76, 0.85, 1.0)
const NARANJA: Color = Color("#FF8A1E")
const AMARILLO: Color = Color("#FFD43B")
const ROJO: Color = Color("#FF3B4E")
const VERDE: Color = Color("#2EE68B")
const BORDE: Color = Color(0.18, 0.36, 0.52, 0.85)
const DESHABILITADO: Color = Color(0.35, 0.42, 0.50, 0.65)

static var _tema: Theme = null
static var _f_titulo: FontVariation = null
static var _f_dato: FontVariation = null
static var _f_cuerpo: FontVariation = null
static var _shader_fondo: Shader = null
## v1.2 (Accesibilidad): factor del tamaño de texto (1,0 / 1,15 / 1,3). Mueve el tamaño de letra del tema (todo lo que no
## fija su propio tamaño) y el de los encabezados de sección.
static var escala_texto: float = 1.0
const TAM_BASE_TEXTO: int = 18
const TAM_BASE_BOTON: int = 19
## Cierto solo mientras un botón toma el foco porque el ratón pasó por encima (NavMenu.al_enfocar lo ignora).
static var foco_por_raton: bool = false

## Jerarquía tipográfica (fase 13): títulos de pantalla, encabezados de sección, cuerpo y notas. Tamaños en píxeles
## del lienzo base 1080p (la UI se escala con stretch canvas_items).
const T_TITULO: int = 34
const T_SECCION: int = 20
const T_CUERPO: int = 17
const T_NOTA: int = 14


static func obtener() -> Theme:
	if _tema != null:
		return _tema
	var t: Theme = Theme.new()
	t.default_font = fuente_cuerpo()
	t.default_font_size = roundi(float(TAM_BASE_TEXTO) * escala_texto)

	t.set_color("font_color", "Label", TEXTO)
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", Color(0.86, 0.98, 1.0))
	t.set_color("font_pressed_color", "Button", FONDO)
	t.set_color("font_hover_pressed_color", "Button", FONDO)
	t.set_color("font_focus_color", "Button", Color(0.9, 1.0, 1.0))
	t.set_color("font_disabled_color", "Button", DESHABILITADO)
	t.set_font_size("font_size", "Button", roundi(float(TAM_BASE_BOTON) * escala_texto))
	t.set_constant("h_separation", "Button", 10)

	t.set_stylebox("normal", "Button", estilo_boton(&"normal"))
	t.set_stylebox("hover", "Button", estilo_boton(&"hover"))
	t.set_stylebox("pressed", "Button", estilo_boton(&"pressed"))
	t.set_stylebox("hover_pressed", "Button", estilo_boton(&"pressed"))
	t.set_stylebox("focus", "Button", estilo_boton(&"focus"))
	t.set_stylebox("disabled", "Button", estilo_boton(&"disabled"))

	t.set_stylebox("panel", "Panel", caja(PANEL, BORDE, 1, 8, 14, 12))
	t.set_stylebox("panel", "PanelContainer", caja(PANEL, BORDE, 1, 8, 16, 14))

	# Casillas: heredan de Button; sin esto el texto marcado usaba font_pressed_color (oscuro sobre oscuro).
	for tipo: String in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", tipo, TEXTO)
		t.set_color("font_hover_color", tipo, CIAN)
		t.set_color("font_focus_color", tipo, Color(0.9, 1.0, 1.0))
		t.set_color("font_pressed_color", tipo, TEXTO)
		t.set_color("font_hover_pressed_color", tipo, CIAN)
		t.set_color("font_disabled_color", tipo, DESHABILITADO)
		t.set_stylebox("normal", tipo, caja(Color(0.06, 0.10, 0.17, 0.72), Color(BORDE.r, BORDE.g, BORDE.b, 0.5), 1, 4, 10, 6))
		t.set_stylebox("hover", tipo, caja(Color(0.08, 0.16, 0.26, 0.9), CIAN, 1, 4, 10, 6))
		t.set_stylebox("hover_pressed", tipo, caja(Color(0.08, 0.16, 0.26, 0.9), CIAN, 1, 4, 10, 6))
		t.set_stylebox("pressed", tipo, caja(Color(0.06, 0.12, 0.2, 0.8), Color(BORDE.r, BORDE.g, BORDE.b, 0.6), 1, 4, 10, 6))
		var foco_c: CajaHolo = caja(Color(0.05, 0.2, 0.31, 0.95), CIAN, 2, 4, 10, 6)
		foco_c.brillo = 0.8
		foco_c.barra = CIAN
		t.set_stylebox("focus", tipo, foco_c)

	for tipo_o: String in ["OptionButton", "MenuButton"]:
		t.set_stylebox("normal", tipo_o, estilo_boton(&"normal", 12, 8))
		t.set_stylebox("hover", tipo_o, estilo_boton(&"hover", 12, 8))
		t.set_stylebox("focus", tipo_o, estilo_boton(&"focus", 12, 8))
		t.set_stylebox("pressed", tipo_o, estilo_boton(&"hover", 12, 8))
		t.set_stylebox("disabled", tipo_o, estilo_boton(&"disabled", 12, 8))
		t.set_color("font_pressed_color", tipo_o, CIAN)
		t.set_color("font_hover_pressed_color", tipo_o, CIAN)

	t.set_stylebox("normal", "LineEdit", caja(PANEL_OSCURO, BORDE, 1, 4, 10, 8))
	var foco_l: CajaHolo = caja(PANEL_OSCURO, CIAN, 2, 4, 10, 8)
	foco_l.brillo = 0.8
	t.set_stylebox("focus", "LineEdit", foco_l)
	t.set_color("font_color", "LineEdit", TEXTO)
	t.set_color("caret_color", "LineEdit", CIAN)
	t.set_color("selection_color", "LineEdit", Color(CIAN.r, CIAN.g, CIAN.b, 0.35))

	t.set_stylebox("slider", "HSlider", caja(Color(0.10, 0.16, 0.25, 0.95), BORDE, 1, 2, 4, 4))
	t.set_stylebox("grabber_area", "HSlider", caja(CIAN, CIAN, 0, 2, 4, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", caja(TITANIO, CIAN, 0, 2, 4, 4))
	# Foco de los deslizadores (v1.1): marco cian con halo alrededor, igual de visible que el de los botones.
	var foco_d: CajaHolo = caja(Color(0.05, 0.2, 0.31, 0.35), CIAN, 2, 4, 4, 4)
	foco_d.brillo = 0.9
	foco_d.lineas = false
	t.set_stylebox("focus", "HSlider", foco_d)

	t.set_stylebox("background", "ProgressBar", caja(PANEL_OSCURO, BORDE, 1, 3, 2, 2))
	t.set_stylebox("fill", "ProgressBar", caja(CIAN, CIAN, 0, 3, 2, 2))

	# Barras de desplazamiento finas con agarre cian (galería, récords, controles).
	for tipo_s: String in ["VScrollBar", "HScrollBar"]:
		var pista: StyleBoxFlat = StyleBoxFlat.new()
		pista.bg_color = Color(0.05, 0.09, 0.15, 0.6)
		pista.set_content_margin_all(3.0)
		t.set_stylebox("scroll", tipo_s, pista)
		for estado: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			var agarre: StyleBoxFlat = StyleBoxFlat.new()
			agarre.bg_color = Color(CIAN.r, CIAN.g, CIAN.b, 0.45 if estado == "grabber" else 0.85)
			agarre.set_corner_radius_all(3)
			agarre.set_content_margin_all(3.0)
			t.set_stylebox(estado, tipo_s, agarre)

	t.set_stylebox("panel", "PopupMenu", caja(PANEL_OSCURO, CIAN, 2, 6, 8, 8))
	t.set_stylebox("hover", "PopupMenu", caja(Color(0.08, 0.22, 0.34, 0.95), CIAN, 1, 4, 8, 6))
	t.set_color("font_color", "PopupMenu", TEXTO)
	t.set_color("font_hover_color", "PopupMenu", CIAN)

	t.set_color("font_color", "TooltipLabel", TEXTO)
	t.set_stylebox("panel", "TooltipPanel", caja(PANEL_OSCURO, CIAN, 1, 4, 10, 6))

	_tema = t
	return _tema


## Cambia el tamaño de texto de toda la UI en vivo: el tema es uno solo y compartido, así que las pantallas abiertas lo
## recogen al momento (las etiquetas con tamaño propio fijo no cambian, salvo los encabezados de sección).
static func aplicar_escala_texto(factor: float) -> void:
	escala_texto = clampf(factor, 1.0, 1.5)
	if _tema != null:
		_tema.default_font_size = roundi(float(TAM_BASE_TEXTO) * escala_texto)
		_tema.set_font_size("font_size", "Button", roundi(float(TAM_BASE_BOTON) * escala_texto))


## Tamaño de letra con el factor de texto de Accesibilidad aplicado.
static func tam_texto(base: int) -> int:
	return roundi(float(base) * escala_texto)


## Estilos de botón coherentes en toda la UI. Normal: placa oscura translúcida con borde fino. Hover: se ilumina el
## borde. Foco (mando/teclado): relleno cian oscuro, borde brillante con halo y barra de acento a la izquierda, para
## que se lea a distancia con el mando. Pulsado: relleno cian. Deshabilitado: apagado y sin halo.
static func estilo_boton(estado: StringName, margen_h: int = 14, margen_v: int = 9, acento: Color = CIAN) -> CajaHolo:
	var s: CajaHolo = null
	match estado:
		&"hover":
			s = caja(Color(acento.r * 0.1 + 0.05, acento.g * 0.16 + 0.05, acento.b * 0.22 + 0.06, 0.94), _alfa(acento, 0.75), 1, 6, margen_h, margen_v)
			s.brillo = 0.35
		&"focus":
			s = caja(Color(acento.r * 0.12 + 0.02, acento.g * 0.2 + 0.03, acento.b * 0.3 + 0.05, 0.97), acento, 2, 6, margen_h, margen_v)
			s.brillo = 1.0
			s.barra = acento
		&"pressed":
			s = caja(Color(acento.r * 0.85, acento.g * 0.85, acento.b * 0.85, 1.0), TITANIO, 2, 6, margen_h, margen_v)
			s.brillo = 1.0
		&"disabled":
			s = caja(Color(0.04, 0.06, 0.10, 0.55), Color(0.2, 0.26, 0.34, 0.45), 1, 6, margen_h, margen_v)
			s.marcas = false
		_:
			s = caja(Color(0.055, 0.095, 0.16, 0.86), Color(BORDE.r, BORDE.g, BORDE.b, 0.75), 1, 6, margen_h, margen_v)
			s.marcas = false
	s.lineas = false
	return s


static func caja(fondo_c: Color, borde_c: Color, grosor: int = 1, bisel: int = 6,
		margen_h: int = 12, margen_v: int = 8) -> CajaHolo:
	var s: CajaHolo = CajaHolo.new()
	s.bg_color = fondo_c
	s.border_color = borde_c
	s.border_width = grosor
	s.set_corner_radius_all(bisel)
	# Halo solo en los marcos destacados (borde grueso); líneas de escaneo en los paneles grandes.
	s.brillo = 0.0 if grosor <= 1 else (0.55 if grosor == 2 else 0.9)
	s.lineas = bisel >= 8 and fondo_c.a >= 0.8
	s.content_margin_left = float(margen_h)
	s.content_margin_right = float(margen_h)
	s.content_margin_top = float(margen_v)
	s.content_margin_bottom = float(margen_v)
	return s


static func boton_acento(boton: Button, acento: Color = CIAN) -> void:
	# Botón principal: borde del acento y texto claro en reposo; el foco sigue siendo inconfundible (halo + barra).
	var normal: CajaHolo = caja(Color(acento.r * 0.08 + 0.04, acento.g * 0.13 + 0.05, acento.b * 0.2 + 0.07, 0.94), _alfa(acento, 0.85), 1, 6, 16, 10)
	normal.marcas = true
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", estilo_boton(&"hover", 16, 10, acento))
	boton.add_theme_stylebox_override("focus", estilo_boton(&"focus", 16, 10, acento))
	boton.add_theme_stylebox_override("pressed", estilo_boton(&"pressed", 16, 10, acento))
	boton.add_theme_stylebox_override("hover_pressed", estilo_boton(&"pressed", 16, 10, acento))
	boton.add_theme_color_override("font_color", TITANIO)
	boton.add_theme_color_override("font_hover_color", TITANIO)


## Deshace boton_acento: quita TODOS los estilos y colores que pone (antes solo "normal" y font_color, y hover, foco y
## pulsado se quedaban con el color de cuando estaba activo).
static func quitar_acento(boton: Button) -> void:
	for estilo: String in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		boton.remove_theme_stylebox_override(estilo)
	boton.remove_theme_color_override("font_color")
	boton.remove_theme_color_override("font_hover_color")


## Botón de llamada a la acción (Continuar, Despegar...): acento + fuente de títulos (gruesa, con tracking).
## (boton_acento sin fuente se usa también para pestañas que se encienden y apagan.)
static func boton_principal(boton: Button, acento: Color = CIAN) -> void:
	boton_acento(boton, acento)
	boton.add_theme_font_override("font", fuente_titulo())


## Sonido y animación de un botón: al recibir el foco (mando/teclado o ratón encima, que también le da el foco para que
## hover y foco nunca señalen dos botones a la vez), al pulsar (golpe de escala) y error si se intenta pulsar
## deshabilitado.
static func conectar_sonido_boton(boton: BaseButton, sonido_aceptar: StringName = &"ui_aceptar") -> void:
	boton.focus_entered.connect(func() -> void:
		Sonido.efecto(&"ui_mover")
		pulso_foco(boton)
	)
	boton.mouse_entered.connect(func() -> void:
		if boton.is_inside_tree() and boton.is_visible_in_tree() and not boton.disabled and boton.focus_mode != Control.FOCUS_NONE \
				and not boton.has_focus():
			foco_por_raton = true
			boton.grab_focus()
			foco_por_raton = false
	)
	boton.pressed.connect(func() -> void:
		if not boton.disabled:
			Sonido.efecto(sonido_aceptar)
			pulso_pulsado(boton)
	)
	boton.gui_input.connect(func(evento: InputEvent) -> void:
		if boton.disabled and evento.is_action_pressed(&"ui_accept"):
			Sonido.efecto(&"ui_error")
			sacudir(boton)
	)


## Sonido y pulso al recibir el foco para controles que no son botones de acción (deslizadores, casillas).
static func conectar_foco(control: Control) -> void:
	control.focus_mode = Control.FOCUS_ALL
	control.focus_entered.connect(func() -> void:
		Sonido.efecto(&"ui_mover")
		pulso_foco(control)
	)
	control.mouse_entered.connect(func() -> void:
		if control.is_inside_tree() and control.is_visible_in_tree() and not control.has_focus():
			foco_por_raton = true
			control.grab_focus()
			foco_por_raton = false
	)


# --- Tipografía ---------------------------------------------------------------------------------------------------

## Fuente de títulos: la del proyecto (la de reserva de Godot) más gruesa y con tracking amplio, para MAYÚSCULAS.
static func fuente_titulo() -> FontVariation:
	if _f_titulo == null:
		_f_titulo = FontVariation.new()
		_f_titulo.base_font = ThemeDB.fallback_font
		_f_titulo.variation_embolden = 0.55
		_f_titulo.spacing_glyph = 3
	return _f_titulo


## Fuente de cifras (puntajes, contadores): algo gruesa y con poco tracking.
static func fuente_dato() -> FontVariation:
	if _f_dato == null:
		_f_dato = FontVariation.new()
		_f_dato.base_font = ThemeDB.fallback_font
		_f_dato.variation_embolden = 0.4
		_f_dato.spacing_glyph = 1
	return _f_dato


## Fuente de cuerpo: la de siempre con un pelo de aire entre letras (se lee mejor a distancia de sofá).
static func fuente_cuerpo() -> FontVariation:
	if _f_cuerpo == null:
		_f_cuerpo = FontVariation.new()
		_f_cuerpo.base_font = ThemeDB.fallback_font
		_f_cuerpo.spacing_glyph = 0
	return _f_cuerpo


## Título de pantalla o de panel: MAYÚSCULAS con tracking, fuente gruesa y un halo suave del color.
static func titulo(etiqueta: Label, tam: int = T_TITULO, col: Color = CIAN) -> Label:
	etiqueta.uppercase = true
	etiqueta.add_theme_font_override("font", fuente_titulo())
	etiqueta.add_theme_font_size_override("font_size", tam)
	etiqueta.add_theme_color_override("font_color", col)
	etiqueta.add_theme_color_override("font_shadow_color", _alfa(col, 0.32))
	etiqueta.add_theme_constant_override("shadow_offset_x", 0)
	etiqueta.add_theme_constant_override("shadow_offset_y", 0)
	etiqueta.add_theme_constant_override("shadow_outline_size", maxi(4, roundi(float(tam) * 0.28)))
	return etiqueta


## Encabezado de sección: MAYÚSCULAS pequeñas con tracking, color tenue.
static func seccion(etiqueta: Label, tam: int = 14, col: Color = TEXTO_TENUE) -> Label:
	etiqueta.uppercase = true
	etiqueta.add_theme_font_override("font", fuente_titulo())
	etiqueta.add_theme_font_size_override("font_size", tam_texto(tam))
	etiqueta.add_theme_color_override("font_color", col)
	return etiqueta


## Cifra destacada (puntaje, créditos): fuente de datos con contorno oscuro fino.
static func cifra(etiqueta: Label, tam: int, col: Color = TITANIO) -> Label:
	etiqueta.add_theme_font_override("font", fuente_dato())
	etiqueta.add_theme_font_size_override("font_size", tam)
	etiqueta.add_theme_color_override("font_color", col)
	etiqueta.add_theme_color_override("font_outline_color", Color(0.0, 0.02, 0.05, 0.85))
	etiqueta.add_theme_constant_override("outline_size", maxi(2, roundi(float(tam) * 0.12)))
	return etiqueta


## Línea bajo un título: filo del acento que se desvanece a la derecha, con un rombo al inicio (sin texturas).
static func subrayado(acento: Color = CIAN, ancho_min: float = 120.0) -> Control:
	var linea: Control = Control.new()
	linea.custom_minimum_size = Vector2(ancho_min, 10.0)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linea.draw.connect(func() -> void:
		var w: float = linea.size.x
		var y: float = linea.size.y * 0.5
		linea.draw_colored_polygon(PackedVector2Array([Vector2(0.0, y), Vector2(5.0, y - 5.0), Vector2(10.0, y), Vector2(5.0, y + 5.0)]), acento)
		linea.draw_polygon(PackedVector2Array([Vector2(16.0, y - 1.0), Vector2(w, y - 1.0), Vector2(w, y + 1.0), Vector2(16.0, y + 1.0)]),
			PackedColorArray([_alfa(acento, 0.9), _alfa(acento, 0.0), _alfa(acento, 0.0), _alfa(acento, 0.9)]))
		linea.draw_rect(Rect2(16.0, y - 3.0, minf(64.0, w * 0.25), 6.0), _alfa(acento, 0.12))
	)
	return linea


# --- Fondos y capas ---------------------------------------------------------------------------------------------

## Fondo animado de las pantallas de menú (shader ui_fondo: rejilla holográfica, resplandor, escaneo y viñeta).
## Sin pantalla devuelve un ColorRect liso (no-op seguro).
static func fondo_pantalla(opacidad: float = 1.0) -> ColorRect:
	var fondo: ColorRect = ColorRect.new()
	fondo.name = "FondoUI"
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.color = Color(FONDO.r, FONDO.g, FONDO.b, opacidad)
	if DisplayServer.get_name() == "headless":
		return fondo
	if _shader_fondo == null:
		_shader_fondo = load("res://src/arte/shaders/ui_fondo.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _shader_fondo
	mat.set_shader_parameter(&"opacidad", opacidad)
	fondo.material = mat
	fondo.resized.connect(func() -> void: mat.set_shader_parameter(&"tam", fondo.size))
	return fondo


## Velo de pausa/resultados: desenfoca y oscurece la escena de detrás (shader ui_desenfoque). Su parámetro `fuerza`
## (0..1) permite animar la entrada. Sin pantalla devuelve un velo oscuro liso.
static func velo_desenfoque(oscuro: float = 0.55) -> ColorRect:
	var velo: ColorRect = ColorRect.new()
	velo.name = "VeloDesenfoque"
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	velo.color = Color(0.015, 0.025, 0.05, 0.8)
	if DisplayServer.get_name() == "headless":
		return velo
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://src/arte/shaders/ui_desenfoque.gdshader") as Shader
	mat.set_shader_parameter(&"oscuro", oscuro)
	velo.material = mat
	return velo


## Anima la entrada del velo de desenfoque (no-op si no tiene shader).
static func animar_velo(velo: ColorRect, duracion: float = 0.25) -> void:
	if velo == null or not velo.is_inside_tree() or not velo.material is ShaderMaterial:
		return
	var mat: ShaderMaterial = velo.material as ShaderMaterial
	mat.set_shader_parameter(&"fuerza", 0.0)
	var tw: Tween = velo.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter(&"fuerza", v), 0.0, 1.0, duracion) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func _alfa(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))


static func pulso_pulsado(nodo: Control) -> void:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(nodo) or not nodo.is_inside_tree():
		return
	nodo.pivot_offset = nodo.size * 0.5
	var tw: Tween = nodo.create_tween()
	tw.tween_property(nodo, "scale", Vector2(0.96, 0.96), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(nodo, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Sacudida lateral corta (error: botón deshabilitado, acción no disponible).
static func sacudir(nodo: Control) -> void:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(nodo) or not nodo.is_inside_tree():
		return
	var x0: float = nodo.position.x
	var tw: Tween = nodo.create_tween()
	for k: int in range(4):
		tw.tween_property(nodo, "position:x", x0 + (6.0 if k % 2 == 0 else -6.0) * (1.0 - float(k) * 0.22), 0.035)
	tw.tween_property(nodo, "position:x", x0, 0.04)


static func pulso_foco(nodo: Control) -> void:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(nodo) or not nodo.is_inside_tree():
		return
	nodo.pivot_offset = nodo.size * 0.5
	var tw: Tween = nodo.create_tween()
	tw.tween_property(nodo, "scale", Vector2(1.03, 1.03), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(nodo, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


static func aparecer(nodo: Control, retardo: float = 0.0, desplazamiento: Vector2 = Vector2(0.0, 18.0), duracion: float = 0.25) -> void:
	if not is_instance_valid(nodo):
		return
	if DisplayServer.get_name() == "headless" or not nodo.is_inside_tree():
		nodo.modulate.a = 1.0
		return
	nodo.modulate.a = 0.0
	# Hijo de un contenedor: su sitio se conoce tras ordenar (diferido). Sin esperar, el destino era (0, 0) y el
	# nodo acababa encima de sus hermanos (menú sobre el logo, tarjetas del modo extra apiladas).
	if nodo.get_parent() is Container:
		await nodo.get_tree().process_frame
		if not is_instance_valid(nodo) or not nodo.is_inside_tree():
			return
	var destino: Vector2 = nodo.position
	nodo.position = destino + desplazamiento
	var tw: Tween = nodo.create_tween()
	if retardo > 0.0:
		tw.tween_interval(retardo)
	tw.set_parallel(true)
	tw.tween_property(nodo, "position", destino, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(nodo, "modulate:a", 1.0, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Compra / equipar / subida de rareza (hangar y tienda): sonido según la rareza (más vistoso cuanto más rara),
## destello del color de la rareza que barre la fila de izquierda a derecha y golpe de escala. `comprar`: suena la
## caja registradora además del acorde. Sin pantalla solo suena (no-op visual).
const SONIDO_RAREZA: Dictionary = {&"comun": &"fijar", &"rara": &"medalla_bronce", &"epica": &"medalla_plata",
	&"legendaria": &"medalla_oro"}


static func destello_rareza(fila: Control, color: Color, rareza: StringName = &"comun", comprar: bool = false) -> void:
	if comprar:
		Sonido.efecto(&"ui_comprar")
	Sonido.efecto(StringName(SONIDO_RAREZA.get(rareza, &"fijar")))
	if DisplayServer.get_name() == "headless" or not is_instance_valid(fila) or not fila.is_inside_tree():
		return
	var fuerza: float = {&"comun": 0.35, &"rara": 0.5, &"epica": 0.7, &"legendaria": 0.9}.get(rareza, 0.4)
	fila.modulate = Color(1.0 + color.r * fuerza, 1.0 + color.g * fuerza, 1.0 + color.b * fuerza, 1.0)
	fila.pivot_offset = fila.size * 0.5
	fila.scale = Vector2(1.025, 1.06)
	var tw: Tween = fila.create_tween().set_parallel(true)
	tw.tween_property(fila, "modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(fila, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Barrido de luz: una banda del color de la rareza cruza la fila (no participa en el layout).
	var degradado: Gradient = Gradient.new()
	degradado.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	degradado.colors = PackedColorArray([Color(color.r, color.g, color.b, 0.0), Color(color.r, color.g, color.b, 0.6),
		Color(color.r, color.g, color.b, 0.0)])
	var textura: GradientTexture2D = GradientTexture2D.new()
	textura.gradient = degradado
	textura.width = 64
	textura.height = 4
	var barrido: TextureRect = TextureRect.new()
	barrido.texture = textura
	barrido.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	barrido.stretch_mode = TextureRect.STRETCH_SCALE
	barrido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barrido.top_level = true
	var rect: Rect2 = fila.get_global_rect()
	var ancho: float = maxf(60.0, rect.size.x * 0.22)
	barrido.size = Vector2(ancho, rect.size.y)
	barrido.global_position = rect.position - Vector2(ancho * 0.5, 0.0)
	barrido.z_index = 5
	fila.add_child(barrido)
	var tw_b: Tween = barrido.create_tween().set_parallel(true)
	tw_b.tween_property(barrido, "global_position:x", rect.end.x - ancho * 0.5, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_b.tween_property(barrido, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw_b.chain().tween_callback(barrido.queue_free)


static func contar(etiqueta: Label, desde: int, hasta: int, formato: String = "%d", duracion: float = 0.45,
		al_terminar: Callable = Callable()) -> void:
	if not is_instance_valid(etiqueta):
		return
	if DisplayServer.get_name() == "headless" or not etiqueta.is_inside_tree() or desde == hasta or duracion <= 0.0:
		etiqueta.text = formato % hasta
		if al_terminar.is_valid():
			al_terminar.call()
		return
	var tw: Tween = etiqueta.create_tween()
	tw.tween_method(func(valor: float) -> void:
		if is_instance_valid(etiqueta):
			etiqueta.text = formato % roundi(valor)
	, float(desde), float(hasta), duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(etiqueta):
			etiqueta.text = formato % hasta
		if al_terminar.is_valid():
			al_terminar.call()
	)


static func encadenar_foco_vertical(controles: Array[Control], envolver: bool = true) -> void:
	var n: int = controles.size()
	if n == 0:
		return
	for i: int in range(n):
		var actual: Control = controles[i]
		actual.focus_mode = Control.FOCUS_ALL
		if i > 0:
			actual.focus_neighbor_top = actual.get_path_to(controles[i - 1])
		elif envolver:
			actual.focus_neighbor_top = actual.get_path_to(controles[n - 1])
		if i + 1 < n:
			actual.focus_neighbor_bottom = actual.get_path_to(controles[i + 1])
		elif envolver:
			actual.focus_neighbor_bottom = actual.get_path_to(controles[0])


static func encadenar_foco_horizontal(controles: Array[Control], envolver: bool = true) -> void:
	var n: int = controles.size()
	if n == 0:
		return
	for i: int in range(n):
		var actual: Control = controles[i]
		actual.focus_mode = Control.FOCUS_ALL
		if i > 0:
			actual.focus_neighbor_left = actual.get_path_to(controles[i - 1])
		elif envolver:
			actual.focus_neighbor_left = actual.get_path_to(controles[n - 1])
		if i + 1 < n:
			actual.focus_neighbor_right = actual.get_path_to(controles[i + 1])
		elif envolver:
			actual.focus_neighbor_right = actual.get_path_to(controles[0])


static func cargar_textura(ruta: String) -> Texture2D:
	if not ResourceLoader.exists(ruta):
		return null
	return ResourceLoader.load(ruta) as Texture2D


## Aplica los colores de una pintura de DatosNaves.PINTURAS a una instancia de Modelos.visual(&"nave") sin mutar la caché.
static func aplicar_pintura_visual(contenedor: Node3D, pintura_id: StringName) -> void:
	if contenedor == null:
		return
	var datos_p: Dictionary = DatosNaves.pintura(pintura_id)
	for malla_var: Variant in contenedor.get_meta(&"mallas", []):
		if not malla_var is MeshInstance3D:
			continue
		var malla: MeshInstance3D = malla_var as MeshInstance3D
		var original: Material = malla.get_surface_override_material(0)
		if original is ShaderMaterial:
			var copia: ShaderMaterial = (original as ShaderMaterial).duplicate() as ShaderMaterial
			copia.set_shader_parameter(&"pintura", datos_p["casco"])
			copia.set_shader_parameter(&"acento", datos_p["acento"])
			copia.set_shader_parameter(&"gris_oscuro", datos_p["oscuro"])
			malla.set_surface_override_material(0, copia)


static func formatear_condicion(condicion: Dictionary) -> String:
	if condicion.is_empty():
		return ""
	var partes: PackedStringArray = []
	if condicion.has("mision"):
		var f: Dictionary = DatosCampana.ficha(StringName(String(condicion["mision"])))
		partes.append(TranslationServer.translate("COND_MISION") % TranslationServer.translate(String(f["nombre"])))
	if condicion.has("mision_normal"):
		var fn: Dictionary = DatosCampana.ficha(StringName(String(condicion["mision_normal"])))
		partes.append(TranslationServer.translate("COND_MISION_NORMAL") % TranslationServer.translate(String(fn["nombre"])))
	if condicion.has("mision_dificil"):
		var fd: Dictionary = DatosCampana.ficha(StringName(String(condicion["mision_dificil"])))
		partes.append(TranslationServer.translate("COND_MISION_DIFICIL") % TranslationServer.translate(String(fd["nombre"])))
	if condicion.has("mision_pesadilla"):
		var fp: Dictionary = DatosCampana.ficha(StringName(String(condicion["mision_pesadilla"])))
		partes.append(TranslationServer.translate("COND_MISION_PESADILLA") % TranslationServer.translate(String(fp["nombre"])))
	if condicion.has("platas"):
		partes.append(TranslationServer.translate("COND_PLATAS") % int(condicion["platas"]))
	if condicion.has("nucleos"):
		partes.append(TranslationServer.translate("COND_NUCLEOS") % int(condicion["nucleos"]))
	if condicion.has("desafios"):
		partes.append(TranslationServer.translate("COND_DESAFIOS") % int(condicion["desafios"]))
	if condicion.has("ases"):
		partes.append(TranslationServer.translate("COND_ASES") % int(condicion["ases"]))
	if condicion.has("arcade_completo"):
		partes.append(TranslationServer.translate("COND_ARCADE"))
	if condicion.has("derrotado"):
		var did: StringName = StringName(String(condicion["derrotado"]))
		var clave_e: String = String(DatosGaleria.ficha(did).get("nombre", ""))
		if not clave_e.is_empty():
			partes.append(TranslationServer.translate("COND_DERROTAR") % TranslationServer.translate(clave_e))
	if condicion.has("nave"):
		var nid: StringName = StringName(String(condicion["nave"]))
		var clave_n: String = String((DatosNaves.FICHAS.get(nid, {}) as Dictionary).get("nombre", ""))
		if not clave_n.is_empty():
			partes.append(TranslationServer.translate("COND_NAVE") % TranslationServer.translate(clave_n))
	return (" " + TranslationServer.translate("COND_O") + " ").join(partes)
