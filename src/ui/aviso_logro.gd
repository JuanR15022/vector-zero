class_name AvisoLogro
extends RefCounted
## Piezas visuales de un logro: el rombo (insignia) y la tarjeta del aviso "Logro conseguido". Las usan la pantalla
## PantallaLogros y el autoload Logros. Va separado a propósito: no cita al autoload Logros (dos scripts que se citan
## entre sí quedan sin liberar al salir y llenan el log de fugas).


## Rombo del logro: relleno del color de su categoría si está conseguido, solo contorno si no, "?" si es oculto.
static func insignia(acento: Color, conseguido: bool, oculto: bool, lado: float) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(lado, lado)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var m: Vector2 = c.size * 0.5
		var r: float = minf(c.size.x, c.size.y) * 0.5 - 2.0
		var pts: PackedVector2Array = PackedVector2Array([m + Vector2(0.0, -r), m + Vector2(r, 0.0), m + Vector2(0.0, r), m + Vector2(-r, 0.0)])
		var col: Color = acento if not oculto else TemaUI.DESHABILITADO
		if conseguido:
			c.draw_colored_polygon(pts, Color(acento, 0.9))
			var interior: PackedVector2Array = PackedVector2Array([m + Vector2(0.0, -r * 0.55), m + Vector2(r * 0.55, 0.0), m + Vector2(0.0, r * 0.55), m + Vector2(-r * 0.55, 0.0)])
			c.draw_colored_polygon(interior, Color(0.02, 0.05, 0.09, 0.85))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(0.0, -r * 0.28), m + Vector2(r * 0.28, 0.0), m + Vector2(0.0, r * 0.28), m + Vector2(-r * 0.28, 0.0)]), acento)
		else:
			c.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(col, 0.75), 2.0, true)
			if oculto:
				var f: Font = ThemeDB.fallback_font
				c.draw_string(f, m + Vector2(-6.0, 8.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, Color(col, 0.9))
	)
	return c


## Tarjeta del aviso "Logro conseguido" (toast): insignia + etiqueta + nombre. La coloca y anima el autoload Logros.
static func tarjeta(id: StringName, ancho: float) -> PanelContainer:
	var acento: Color = DatosLogros.color(id)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "AvisoLogro"
	panel.custom_minimum_size = Vector2(ancho, 0.0)
	var est: CajaHolo = TemaUI.caja(Color(0.02, 0.045, 0.085, 0.94), acento, 2, 10, 16, 10)
	est.esquinas = CajaHolo.SD | CajaHolo.II
	panel.add_theme_stylebox_override("panel", est)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	panel.add_child(fila)
	fila.add_child(insignia(acento, true, false, 48.0))
	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	fila.add_child(col)
	var eti: Label = TemaUI.seccion(Label.new(), 13, acento)
	eti.text = TranslationServer.translate("LOGROS_AVISO")
	col.add_child(eti)
	var nombre: Label = Label.new()
	nombre.text = TranslationServer.translate(DatosLogros.clave_nombre(id))
	nombre.add_theme_font_size_override("font_size", 22)
	nombre.add_theme_color_override("font_color", TemaUI.TITANIO)
	col.add_child(nombre)
	return panel
