class_name TiendaUI
extends CanvasLayer
## Tienda rápida del comerciante (fase 9C): pausa la acción, lista las ofertas con su marco del color de la rareza y
## se usa con teclado, ratón o mando (cruceta/stick para moverse, Aceptar compra, Volver sale). Solo créditos del juego.
## La abre Flujo con `abrir(mision, comerciante)`; al cerrar llama a `mision.cerrar_tienda()` y emite `cerrada`.

signal cerrada

var mision: Mision = null
var comerciante: Comerciante = null
var _raiz: Control = null
var _panel: PanelContainer = null
var _creditos: Label = null
var _aviso: Label = null
var _lista: VBoxContainer = null
var _botones: Array[Button] = []
## Índice de oferta de cada botón de _botones (las ofertas ya compradas no tienen botón activo).
var _indices: Array[int] = []
## Momento (ms) de la última compra hecha, para DatosTienda.PAUSA_ENTRE_COMPRAS.
var _ultima_compra_ms: int = -100000
var _btn_salir: Button = null
var _creditos_vistos: int = -1
## Rectángulo de la fila en el último destello de compra (las pruebas comprueban que ya estaba maquetada).
var _destello_rect: Rect2 = Rect2()


func _ready() -> void:
	RepetidorStick.instalar()
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS


func abrir(duenia: Mision, c: Comerciante) -> void:
	mision = duenia
	comerciante = c
	if _raiz == null:
		_construir()
	_refrescar()
	visible = true
	get_tree().paused = true
	Juego.pausado = true
	TemaUI.aparecer(_panel, 0.0, Vector2(0.0, 18.0), 0.2)
	_enfocar()


func cerrar() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Juego.pausado = false
	Sonido.efecto(&"ui_volver")
	if mision != null and is_instance_valid(mision):
		mision.cerrar_tienda()
	cerrada.emit()


func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = TemaUI.obtener()
	add_child(_raiz)
	var velo: ColorRect = ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.01, 0.02, 0.05, 0.62)
	_raiz.add_child(velo)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	# Alto según el contenido, centrado (antes 600 fijos: medio panel vacío con pocas ofertas). Arranca en 600 para
	# que los textos con ajuste de línea tengan ancho, y _ajustar_alto() lo encoge al contenido tras maquetar.
	_panel.custom_minimum_size = Vector2(820.0, 0.0)
	_panel.offset_left = -410.0
	_panel.offset_right = 410.0
	_panel.offset_top = -300.0
	_panel.offset_bottom = 300.0
	_panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.AMARILLO, 2, 10, 22, 18))
	_raiz.add_child(_panel)

	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	_panel.add_child(caja)

	var cab: HBoxContainer = HBoxContainer.new()
	caja.add_child(cab)
	var titulo: Label = Label.new()
	titulo.text = tr("TIENDA_TITULO")
	titulo.add_theme_font_size_override("font_size", 27)
	titulo.add_theme_color_override("font_color", TemaUI.AMARILLO)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(titulo)
	_creditos = Label.new()
	_creditos.add_theme_font_size_override("font_size", 20)
	_creditos.add_theme_color_override("font_color", TemaUI.AMARILLO)
	cab.add_child(_creditos)

	var ayuda: Label = Label.new()
	ayuda.text = tr("TIENDA_AYUDA")
	ayuda.add_theme_font_size_override("font_size", 15)
	ayuda.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	caja.add_child(ayuda)

	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 8)
	caja.add_child(_lista)

	var pie: HBoxContainer = HBoxContainer.new()
	pie.add_theme_constant_override("separation", 12)
	caja.add_child(pie)
	_aviso = Label.new()
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.add_theme_font_size_override("font_size", 17)
	pie.add_child(_aviso)
	# Ayuda con el glifo del dispositivo activo (Cruz/A/Enter compra, Círculo/B/Esc sale).
	var glifos: HBoxContainer = HBoxContainer.new()
	glifos.add_theme_constant_override("separation", 18)
	glifos.add_child(IconosEntrada.aviso(&"ui_accept", "TIENDA_GLIFO_COMPRAR"))
	glifos.add_child(IconosEntrada.aviso(&"ui_cancel", "TIENDA_GLIFO_SALIR"))
	pie.add_child(glifos)
	pie.move_child(glifos, 0)
	_btn_salir = Button.new()
	_btn_salir.text = tr("TIENDA_SALIR")
	_btn_salir.custom_minimum_size = Vector2(200.0, 44.0)
	TemaUI.boton_acento(_btn_salir, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_salir, &"ui_volver")
	_btn_salir.pressed.connect(cerrar)
	pie.add_child(_btn_salir)


## Rehace las filas (una por oferta) y el contador de créditos.
func _refrescar() -> void:
	for hijo: Node in _lista.get_children():
		_lista.remove_child(hijo)
		hijo.queue_free()
	_botones.clear()
	_indices.clear()
	var creditos: int = int(mision.cartera.get("creditos", 0))
	var clave_cr: String = "TIENDA_CREDITOS_PARTIDA" if mision.modo_extra != null else "TIENDA_CREDITOS"
	if _creditos_vistos < 0 or DisplayServer.get_name() == "headless":
		_creditos.text = tr(clave_cr) % creditos
	else:
		TemaUI.contar(_creditos, _creditos_vistos, creditos, tr(clave_cr), 0.3)
	_creditos_vistos = creditos
	for i: int in range(comerciante.ofertas.size()):
		_lista.add_child(_fila(i, comerciante.ofertas[i], creditos))
	var controles: Array[Control] = []
	for b: Button in _botones:
		controles.append(b)
	controles.append(_btn_salir)
	TemaUI.encadenar_foco_vertical(controles)
	_ajustar_alto()


## Encoge el panel al alto de su contenido (centrado) una vez maquetado.
func _ajustar_alto() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if _panel == null or not is_instance_valid(_panel):
		return
	var alto: float = minf(_panel.get_combined_minimum_size().y, 1000.0)
	_panel.offset_top = -alto * 0.5
	_panel.offset_bottom = alto * 0.5
	_panel.size = Vector2(_panel.size.x, alto)


func _fila(indice: int, oferta: Dictionary, creditos: int) -> PanelContainer:
	var rareza_id: StringName = StringName(oferta.get("rareza", &"comun"))
	var color: Color = oferta.get("color", Color.WHITE) as Color
	var marco: Color = DatosRareza.color_rareza(rareza_id) if StringName(oferta["tipo"]) == &"arma" else color
	var comprada: bool = bool(oferta.get("comprada", false))
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, marco, 2 if not comprada else 1, 6, 12, 8))
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	panel.add_child(fila)
	var franja: ColorRect = ColorRect.new()
	franja.custom_minimum_size = Vector2(8.0, 48.0)
	franja.color = marco
	fila.add_child(franja)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(info)
	var nombre: Label = Label.new()
	var tipo_txt: String = tr("TIENDA_TIPO_" + String(oferta["tipo"]).to_upper())
	if StringName(oferta["tipo"]) == &"arma":
		tipo_txt += " · " + tr(String(DatosRareza.rareza(rareza_id)["nombre"]))
	nombre.text = "%s  ·  %s" % [tr(String(oferta["nombre"])), tipo_txt]
	nombre.add_theme_font_size_override("font_size", 19)
	nombre.add_theme_color_override("font_color", marco if not comprada else TemaUI.DESHABILITADO)
	info.add_child(nombre)
	var desc: Label = Label.new()
	desc.text = tr(String(oferta["desc"]))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	info.add_child(desc)
	if StringName(oferta["tipo"]) == &"arma" and not comprada:
		# Comparación con lo equipado: daño, cadencia, alcance y DPS con flechas ▲▼ (verde mejor, rojo peor, "=" igual).
		var id_arma: StringName = StringName(oferta.get("id", &""))
		var ranura: StringName = StringName(DatosRareza.arma(id_arma).get("ranura", &"primaria"))
		var datos_nave: Dictionary = mision.nave.datos if mision.nave != null and not mision.nave.datos.is_empty() else Juego.datos_nave()
		var equipada: StringName = Progreso.arma_equipada(mision.cartera, ranura)
		var bb: String = FichaEquipo.bbcode_comparacion(id_arma, equipada, datos_nave)
		var cmp_rtl: RichTextLabel = FichaEquipo.etiqueta_comparacion(tr("CMP_FRENTE") + " " + bb, 14)
		cmp_rtl.name = "Comparacion"
		info.add_child(cmp_rtl)
	var boton: Button = Button.new()
	boton.custom_minimum_size = Vector2(170.0, 42.0)
	var precio: int = int(oferta.get("precio", 0))
	boton.text = tr("TIENDA_COMPRADA") if comprada else tr("TIENDA_COMPRAR") % precio
	boton.disabled = comprada
	if not comprada and precio <= creditos:
		TemaUI.boton_acento(boton, marco)
	# Sin sonido propio al pulsar: el de la compra (ui_comprar) o el error (ui_error) los pone Mision.comprar, una vez.
	TemaUI.conectar_sonido_boton(boton, &"")
	boton.pressed.connect(_comprar.bind(indice))
	fila.add_child(boton)
	if not comprada:
		_botones.append(boton)
		_indices.append(indice)
		# La fila con el foco (mando/teclado) se enciende con el color de su marco.
		boton.focus_entered.connect(func() -> void:
			panel.add_theme_stylebox_override("panel", TemaUI.caja(Color(marco.r * 0.12, marco.g * 0.14, marco.b * 0.2, 0.97), marco, 3, 6, 12, 8)))
		boton.focus_exited.connect(func() -> void:
			panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, marco, 2, 6, 12, 8)))
	return panel


func _comprar(indice: int) -> void:
	var ahora: int = Time.get_ticks_msec()
	if ahora - _ultima_compra_ms < int(DatosTienda.PAUSA_ENTRE_COMPRAS * 1000.0):
		return
	var res: Dictionary = mision.comprar(indice)
	if bool(res["ok"]):
		_ultima_compra_ms = ahora
		_aviso.text = tr("TIENDA_OK")
		_aviso.add_theme_color_override("font_color", TemaUI.VERDE)
		var oferta: Dictionary = comerciante.ofertas[indice]
		var rareza: StringName = StringName(oferta.get("rareza", &"comun"))
		Efectos.destello_pantalla(DatosRareza.color_rareza(rareza), 0.18, 0.22)
		_refrescar()
		_enfocar(indice)
		if indice < _lista.get_child_count():
			var marco: Color = DatosRareza.color_rareza(rareza) if StringName(oferta["tipo"]) == &"arma" else oferta.get("color", Color.WHITE) as Color
			_destello_compra(_lista.get_child(indice) as Control, marco, rareza)
		return
	_aviso.text = tr("TIENDA_SIN_CREDITOS") if StringName(res["motivo"]) == &"sin_creditos" else ""
	_aviso.add_theme_color_override("font_color", TemaUI.ROJO)
	_refrescar()
	_enfocar(indice)


## La fila se acaba de rehacer y aún no está maquetada (sin su sitio en la lista: el barrido salía fuera de ella): el
## destello espera un frame.
func _destello_compra(fila: Control, marco: Color, rareza: StringName) -> void:
	if is_inside_tree():
		await get_tree().process_frame
	if not is_instance_valid(fila):
		return
	_destello_rect = fila.get_global_rect()
	TemaUI.destello_rareza(fila, marco, rareza)


## v1.5 (B-065): tras comprar (o no poder), el foco queda en esa oferta o en la siguiente que siga a la venta, no en la
## primera: con una pulsación de más se compraba otra cosa. Sin índice (al abrir), la primera.
func _enfocar(indice: int = -1) -> void:
	if indice >= 0 and not _botones.is_empty():
		for k: int in range(_indices.size()):
			if _indices[k] >= indice:
				_botones[k].grab_focus()
				return
		_botones.back().grab_focus()
		return
	if not _botones.is_empty():
		_botones[0].grab_focus()
	else:
		_btn_salir.grab_focus()


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed(&"ui_cancel") or evento.is_action_pressed(&"pausa"):
		cerrar()
		get_viewport().set_input_as_handled()
