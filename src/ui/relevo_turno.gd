class_name PantallaTurnoRelevo
extends CanvasLayer
## Pantalla corta entre turnos del modo Relevo (2-3 s, saltable con un botón):
## resume el turno recién terminado, anuncia al jugador siguiente con su control,
## muestra el objetivo corto, el nivel de dificultad y el marcador en vivo.

signal listo

var _raiz: Control
var _panel: PanelContainer
var _resumen_lbl: Label
var _turno_lbl: Label
var _control_lbl: Label
var _reto_lbl: Label
var _meta_lbl: Label
var _marcador_lbl: Label
var _barra: ProgressBar
var _btn_listo: Button

var _restante: float = DatosRelevo.ESPERA_TURNO
var _gracia: float = DatosRelevo.GRACIA_SALTO_TURNO
var _cerrada: bool = false
var _mando_esperado: int = -1
var _modo_entrada: StringName = DatosRelevo.ENTRADA_COMPARTIDO


func _ready() -> void:
	RepetidorStick.instalar()
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()


func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = TemaUI.obtener()
	add_child(_raiz)

	var fondo: ColorRect = TemaUI.fondo_pantalla(0.95)
	_raiz.add_child(fondo)

	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(centro)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(780.0, 0.0)
	_panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.CIAN, 2, 14, 34, 28))
	centro.add_child(_panel)

	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	_panel.add_child(caja)

	_resumen_lbl = Label.new()
	_resumen_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resumen_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resumen_lbl.add_theme_font_size_override("font_size", 17)
	caja.add_child(_resumen_lbl)

	_turno_lbl = TemaUI.titulo(Label.new(), 44, TemaUI.CIAN)
	_turno_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_turno_lbl)

	_control_lbl = Label.new()
	_control_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_control_lbl.add_theme_font_size_override("font_size", 18)
	_control_lbl.add_theme_color_override("font_color", TemaUI.TITANIO)
	caja.add_child(_control_lbl)

	caja.add_child(TemaUI.subrayado(TemaUI.CIAN, 420.0))

	_reto_lbl = TemaUI.titulo(Label.new(), 24, TemaUI.AMARILLO)
	_reto_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_reto_lbl)

	_meta_lbl = Label.new()
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.add_theme_font_size_override("font_size", 18)
	_meta_lbl.add_theme_color_override("font_color", TemaUI.TEXTO)
	caja.add_child(_meta_lbl)

	_marcador_lbl = Label.new()
	_marcador_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marcador_lbl.add_theme_font_size_override("font_size", 17)
	_marcador_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	caja.add_child(_marcador_lbl)

	_barra = ProgressBar.new()
	_barra.min_value = 0.0
	_barra.max_value = DatosRelevo.ESPERA_TURNO
	_barra.value = DatosRelevo.ESPERA_TURNO
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(0.0, 10.0)
	caja.add_child(_barra)

	var fila_btn: HBoxContainer = HBoxContainer.new()
	fila_btn.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_btn.add_theme_constant_override("separation", 16)
	caja.add_child(fila_btn)

	_btn_listo = Button.new()
	_btn_listo.text = tr("RELEVO_SALTAR")
	_btn_listo.custom_minimum_size = Vector2(240.0, 48.0)
	TemaUI.boton_principal(_btn_listo, TemaUI.CIAN)
	TemaUI.conectar_sonido_boton(_btn_listo)
	_btn_listo.pressed.connect(saltar)
	fila_btn.add_child(_btn_listo)
	fila_btn.add_child(IconosEntrada.aviso(&"ui_accept", "RELEVO_SALTAR"))


func mostrar(partida: PartidaRelevo) -> void:
	_cerrada = false
	_restante = DatosRelevo.ESPERA_TURNO
	_gracia = DatosRelevo.GRACIA_SALTO_TURNO
	_modo_entrada = partida.modo_entrada
	_mando_esperado = partida.mando_activo()

	var idx: int = partida.jugador_actual
	var col: Color = DatosRelevo.COLORES_JUGADOR[idx]
	_panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, col, 2, 14, 34, 28))
	TemaUI.boton_principal(_btn_listo, col)
	TemaUI.titulo(_turno_lbl, 44, col)
	_turno_lbl.text = tr("RELEVO_TURNO_DE") % partida.nombre_actual()

	var ult: Dictionary = partida.ultimo_turno
	if ult.is_empty():
		_resumen_lbl.visible = false
	else:
		_resumen_lbl.visible = true
		var pts: String = PanelesHud._miles(int(ult.get("puntos", 0)))
		if bool(ult.get("completada", false)):
			_resumen_lbl.text = tr("RELEVO_RESUMEN_OK") % [String(ult["nombre"]), pts, int(ult["nivel_nuevo"])]
			_resumen_lbl.add_theme_color_override("font_color", TemaUI.VERDE)
		elif bool(ult.get("repite_reto", false)):
			_resumen_lbl.text = tr("RELEVO_RESUMEN_FALLA_REPITE") % [String(ult["nombre"]), pts]
			_resumen_lbl.add_theme_color_override("font_color", TemaUI.NARANJA)
		else:
			_resumen_lbl.text = tr("RELEVO_RESUMEN_FALLA_CAMBIA") % [String(ult["nombre"]), pts]
			_resumen_lbl.add_theme_color_override("font_color", TemaUI.ROJO)

	match _modo_entrada:
		DatosRelevo.ENTRADA_DOS_MANDOS:
			_control_lbl.text = tr("RELEVO_CTRL_MANDO_N") % (idx + 1)
		DatosRelevo.ENTRADA_TECLADO:
			_control_lbl.text = tr("RELEVO_CTRL_TECLADO")
		_:
			_control_lbl.text = tr("RELEVO_CTRL_PASA")

	var reto: Dictionary = partida.mision_actual
	var tipo: StringName = StringName(reto.get("tipo", &"sobrevivir"))
	_reto_lbl.text = tr(DatosRelevo.clave_tipo_mision(tipo))
	_meta_lbl.text = _texto_meta(reto, partida.ronda_actual, partida.rondas_total)

	var f0: Dictionary = partida.jugadores[0]
	var f1: Dictionary = partida.jugadores[1]
	_marcador_lbl.text = "%s: %s (%d/%d)   |   %s: %s (%d/%d)" % [
		partida.nombres[0], PanelesHud._miles(int(f0["puntos"])), int(f0["superadas"]), int(f0["mejor_racha"]),
		partida.nombres[1], PanelesHud._miles(int(f1["puntos"])), int(f1["superadas"]), int(f1["mejor_racha"])]

	_barra.max_value = DatosRelevo.ESPERA_TURNO
	_barra.value = _restante
	_btn_listo.grab_focus()


func _texto_meta(reto: Dictionary, ronda: int, rondas_total: int) -> String:
	var tipo: StringName = StringName(reto.get("tipo", &"sobrevivir"))
	var nivel: int = int(reto.get("nivel", 1))
	var segs: int = ceili(float(reto.get("tiempo_limite", 45.0)))
	var desc: String = ""
	match tipo:
		&"sobrevivir":
			desc = tr("RELEVO_META_SOBREVIVIR") % segs
		&"destruir":
			desc = tr("RELEVO_META_DESTRUIR") % [int(reto.get("meta", 6)), segs]
		&"punto":
			desc = tr("RELEVO_META_PUNTO") % [roundi(float(reto.get("distancia", 440.0))), segs]
		&"jefe":
			var jefe_id: StringName = StringName(reto.get("jefe_id", &"j1"))
			var nom_j: String = tr(String(DatosJefes.jefe(jefe_id)["nombre"]))
			desc = tr("RELEVO_META_JEFE") % [nom_j, segs]
	return "%s  ·  %s" % [desc, tr("RELEVO_RONDA_NIVEL") % [ronda, rondas_total, nivel]]


func _process(delta: float) -> void:
	if _cerrada:
		return
	var dt: float = delta / maxf(Engine.time_scale, 0.05)
	_gracia = maxf(0.0, _gracia - dt)
	_restante = maxf(0.0, _restante - dt)
	if _barra != null:
		_barra.value = _restante
	if _restante <= 0.0:
		saltar()


func saltar() -> void:
	if _cerrada or _gracia > 0.0:
		return
	_cerrada = true
	Sonido.efecto(&"ui_aceptar")
	listo.emit()


func _input(evento: InputEvent) -> void:
	if _cerrada:
		return
	if evento.is_action_pressed(&"ui_accept"):
		if _gracia > 0.0:
			get_viewport().set_input_as_handled()
			return
		if _modo_entrada == DatosRelevo.ENTRADA_DOS_MANDOS and (evento is InputEventJoypadButton or evento is InputEventJoypadMotion):
			if evento.device != _mando_esperado:
				get_viewport().set_input_as_handled()
				return
		saltar()
		get_viewport().set_input_as_handled()
