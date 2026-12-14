class_name CodigoPrueba
extends PanelContainer
## Apartado "Código" de la pausa: se escribe el código de prueba con el teclado (campo de texto) o con el mando (teclado de
## letras de 7 columnas: cruceta/stick mueve el foco, Aceptar escribe la letra; ⌫ borra y ✓ confirma; Círculo/B cierra).
## Con el modo prueba activo muestra el estado, un interruptor para desactivarlo y dos botones para cambiar de arma en vuelo.
## Emite `aceptado` cuando el código es correcto (la pausa decide si activa o desactiva y lanza la animación) y `cerrado`.

signal aceptado
signal desactivar_pedido
signal cerrado

var mision: Mision = null

var _texto: LineEdit
var _aviso: Label
var _teclas: Array[Button] = []
var _btn_borrar: Button
var _btn_ok: Button
var _btn_volver: Button
var _btn_desactivar: Button
var _btn_arma1: Button
var _btn_arma2: Button
var _estado_lbl: Label
var _bloque_teclado: VBoxContainer
var _bloque_activo: VBoxContainer


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(560.0, 0.0)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var estilo: CajaHolo = TemaUI.caja(Color(0.02, 0.05, 0.09, 0.96), DatosCodigoPrueba.COLOR_ACTIVAR, 2, 12, 28, 22)
	estilo.esquinas = CajaHolo.SI | CajaHolo.ID
	add_theme_stylebox_override("panel", estilo)
	_construir()


func _construir() -> void:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	add_child(caja)

	var tit: Label = TemaUI.titulo(Label.new(), 26, DatosCodigoPrueba.COLOR_ACTIVAR)
	tit.text = tr("PRUEBA_TITULO")
	caja.add_child(tit)
	caja.add_child(TemaUI.subrayado(DatosCodigoPrueba.COLOR_ACTIVAR, 300.0))

	_estado_lbl = Label.new()
	_estado_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_estado_lbl.add_theme_font_size_override("font_size", 16)
	_estado_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	caja.add_child(_estado_lbl)

	# --- Bloque con el modo activo ---
	_bloque_activo = VBoxContainer.new()
	_bloque_activo.add_theme_constant_override("separation", 10)
	caja.add_child(_bloque_activo)
	_btn_arma1 = _boton_ancho(tr("PRUEBA_ARMA_1"))
	_btn_arma1.pressed.connect(func() -> void: _ciclar(&"primaria"))
	_bloque_activo.add_child(_btn_arma1)
	_btn_arma2 = _boton_ancho(tr("PRUEBA_ARMA_2"))
	_btn_arma2.pressed.connect(func() -> void: _ciclar(&"secundaria"))
	_bloque_activo.add_child(_btn_arma2)
	_btn_desactivar = _boton_ancho(tr("PRUEBA_DESACTIVAR"))
	TemaUI.boton_acento(_btn_desactivar, DatosCodigoPrueba.COLOR_REVERSA)
	_btn_desactivar.pressed.connect(func() -> void: desactivar_pedido.emit())
	_bloque_activo.add_child(_btn_desactivar)

	# --- Bloque de entrada del código (campo + teclado de letras) ---
	_bloque_teclado = VBoxContainer.new()
	_bloque_teclado.add_theme_constant_override("separation", 10)
	caja.add_child(_bloque_teclado)

	_texto = LineEdit.new()
	_texto.max_length = DatosCodigoPrueba.LARGO_MAXIMO
	_texto.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.placeholder_text = tr("PRUEBA_PLACEHOLDER")
	_texto.custom_minimum_size = Vector2(0.0, 48.0)
	_texto.add_theme_font_size_override("font_size", 26)
	_texto.text_submitted.connect(func(_t: String) -> void: confirmar())
	_texto.text_changed.connect(func(_t: String) -> void: _aviso.text = "")
	_bloque_teclado.add_child(_texto)

	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = DatosCodigoPrueba.COLUMNAS_TECLADO
	rejilla.add_theme_constant_override("h_separation", 6)
	rejilla.add_theme_constant_override("v_separation", 6)
	rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bloque_teclado.add_child(rejilla)
	_teclas.clear()
	for letra: String in DatosCodigoPrueba.ALFABETO:
		var b: Button = _tecla(letra)
		b.pressed.connect(escribir.bind(letra))
		rejilla.add_child(b)
		_teclas.append(b)
	_btn_borrar = _tecla("⌫")
	_btn_borrar.tooltip_text = tr("PRUEBA_BORRAR")
	_btn_borrar.pressed.connect(borrar)
	rejilla.add_child(_btn_borrar)
	_btn_ok = _tecla("✓")
	_btn_ok.tooltip_text = tr("PRUEBA_CONFIRMAR")
	TemaUI.boton_acento(_btn_ok, DatosCodigoPrueba.COLOR_ACTIVAR)
	_btn_ok.pressed.connect(confirmar)
	rejilla.add_child(_btn_ok)

	_aviso = Label.new()
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 16)
	_aviso.add_theme_color_override("font_color", TemaUI.ROJO)
	_bloque_teclado.add_child(_aviso)

	_btn_volver = Button.new()
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.custom_minimum_size = Vector2(180.0, 44.0)
	_btn_volver.size_flags_horizontal = Control.SIZE_SHRINK_END
	TemaUI.conectar_sonido_boton(_btn_volver, &"ui_volver")
	_btn_volver.pressed.connect(cerrar)
	caja.add_child(_btn_volver)
	caja.add_child(IconosEntrada.aviso(&"ui_cancel", "UI_VOLVER"))
	_enlazar_foco()
	refrescar()


func _tecla(texto: String) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(60.0, 46.0)
	b.add_theme_font_size_override("font_size", 22)
	TemaUI.conectar_sonido_boton(b, &"ui_mover")
	return b


func _boton_ancho(texto: String) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0.0, 48.0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 19)
	TemaUI.conectar_sonido_boton(b)
	return b


## Foco explícito: las 4 filas del teclado dan la vuelta por los lados, arriba se llega al campo y abajo a Volver.
func _enlazar_foco() -> void:
	var teclas: Array[Button] = _teclas.duplicate()
	teclas.append(_btn_borrar)
	teclas.append(_btn_ok)
	var cols: int = DatosCodigoPrueba.COLUMNAS_TECLADO
	var filas: int = int(ceil(float(teclas.size()) / float(cols)))
	for i: int in range(teclas.size()):
		var b: Button = teclas[i]
		b.focus_mode = Control.FOCUS_ALL
		var fila: int = floori(float(i) / float(cols))
		var col: int = i % cols
		var ini: int = fila * cols
		var fin: int = mini(ini + cols, teclas.size()) - 1
		b.focus_neighbor_left = b.get_path_to(teclas[fin if col == 0 else i - 1])
		b.focus_neighbor_right = b.get_path_to(teclas[ini if i == fin else i + 1])
		b.focus_neighbor_top = b.get_path_to(_texto if fila == 0 else teclas[i - cols])
		b.focus_neighbor_bottom = b.get_path_to(_btn_volver if fila == filas - 1 else teclas[mini(i + cols, teclas.size() - 1)])
	_texto.focus_neighbor_bottom = _texto.get_path_to(teclas[0])
	_texto.focus_neighbor_top = _texto.get_path_to(_btn_volver)
	_btn_volver.focus_neighbor_top = _btn_volver.get_path_to(teclas[teclas.size() - 1])
	_btn_volver.focus_neighbor_bottom = _btn_volver.get_path_to(_texto)


# --- Entrada ---------------------------------------------------------------------------------------------------------

func abrir(m: Mision) -> void:
	mision = m
	_texto.text = ""
	_aviso.text = ""
	refrescar()
	visible = true
	TemaUI.aparecer(self, 0.0, Vector2(0.0, 14.0), 0.2)
	if ModoPrueba.activo():
		_btn_desactivar.grab_focus()
	elif Dispositivos.tipo_actual == Dispositivos.TECLADO:
		_texto.grab_focus()
	else:
		_teclas[0].grab_focus()


func cerrar() -> void:
	visible = false
	cerrado.emit()


## Con el modo activo aparece, encima del teclado, el bloque de armas y el interruptor; el teclado sigue ahí (escribir el
## código otra vez también desactiva).
func refrescar() -> void:
	var activo: bool = ModoPrueba.activo()
	_bloque_activo.visible = activo
	_estado_lbl.text = tr("PRUEBA_ESTADO_ACTIVO") if activo else tr("PRUEBA_AYUDA")
	var hay_nave: bool = mision != null and is_instance_valid(mision) and mision.nave != null
	_btn_arma1.visible = hay_nave
	_btn_arma2.visible = hay_nave
	if hay_nave:
		_btn_arma1.text = tr("PRUEBA_ARMA_1") + ": " + tr(String(DatosRareza.arma(mision.nave.armas.arma_id)["nombre"]))
		_btn_arma2.text = tr("PRUEBA_ARMA_2") + ": " + tr(String(DatosRareza.arma(mision.nave.arma_secundaria)["nombre"]))
	# Cadena de foco: [armas, desactivar (solo activo)] → campo → teclado → volver → de nuevo arriba.
	var cadena: Array[Control] = []
	if activo:
		for b: Control in [_btn_arma1, _btn_arma2, _btn_desactivar]:
			if b.visible:
				cadena.append(b)
	cadena.append(_texto)
	TemaUI.encadenar_foco_vertical(cadena, false)
	cadena[0].focus_neighbor_top = cadena[0].get_path_to(_btn_volver)
	_btn_volver.focus_neighbor_bottom = _btn_volver.get_path_to(cadena[0])
	_btn_volver.focus_neighbor_top = _btn_volver.get_path_to(_btn_ok)
	_texto.focus_neighbor_bottom = _texto.get_path_to(_teclas[0])
	for i: int in range(DatosCodigoPrueba.COLUMNAS_TECLADO):
		var arriba: Control = _teclas[i] if i < _teclas.size() else null
		if arriba != null:
			arriba.focus_neighbor_top = arriba.get_path_to(_texto)


func escribir(letra: String) -> void:
	if _texto.text.length() >= DatosCodigoPrueba.LARGO_MAXIMO:
		return
	_texto.text += letra.to_lower()
	_texto.caret_column = _texto.text.length()
	_aviso.text = ""


func borrar() -> void:
	if not _texto.text.is_empty():
		_texto.text = _texto.text.left(_texto.text.length() - 1)
		_texto.caret_column = _texto.text.length()
	_aviso.text = ""


func texto_actual() -> String:
	return _texto.text


## Comprueba el código: correcto → `aceptado`; incorrecto → aviso, sacudida y error.
func confirmar() -> void:
	if DatosCodigoPrueba.coincide(_texto.text):
		_texto.text = ""
		aceptado.emit()
		return
	Sonido.efecto(&"ui_error")
	_aviso.text = tr("PRUEBA_INCORRECTO")
	_texto.text = ""
	TemaUI.sacudir(_texto)


func _ciclar(ranura: StringName) -> void:
	if ModoPrueba.ciclar_arma(mision, ranura) == &"":
		Sonido.efecto(&"ui_error")
		return
	refrescar()


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		cerrar()
		get_viewport().set_input_as_handled()
