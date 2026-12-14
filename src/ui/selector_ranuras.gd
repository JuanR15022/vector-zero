class_name SelectorRanuras
extends Control
## Selección de campaña (v1.4): 4 ranuras de campaña + la ranura PRUEBA. Se abre al pulsar Jugar o Continuar.
## Cada tarjeta enseña el progreso con un mini mapa estelar (MapaRanura), dificultad, tiempo jugado, créditos y fecha;
## el panel de la derecha amplía la ranura con el foco (nave en 3D, piloto, habilidad, medallas y jefes vencidos).
## Operaciones: cargar / nueva campaña (pulsar la tarjeta), copiar a otra ranura y borrar (con confirmación; lo borrado
## va a la papelera del guardado, nunca se destruye). Todo con foco: teclado, ratón y mando.
## No carga nada por sí misma: emite `cargar(id)` o `nueva(id)` y el flujo decide.

signal cargar(id: String)
signal nueva(id: String)
signal volver

## &"continuar" (foco en la última campaña usada) o &"jugar" (foco en la primera ranura libre).
var modo: StringName = &"continuar"

var _ids: Array[String] = []
var _tarjetas: Dictionary = {}
var _seleccion: String = ""
## Ranura de origen mientras se elige el destino de una copia ("" = no se está copiando).
var _copiando: String = ""
var _aviso: Label = null
var _btn_principal: Button = null
var _btn_copiar: Button = null
var _btn_borrar: Button = null
var _btn_volver: Button = null
var _detalle_titulo: Label = null
var _detalle_nota: Label = null
var _detalle_piloto: HBoxContainer = null
var _detalle_valores: Dictionary = {}
var _detalle_mapa: MapaRanura = null
var _visor_raiz: Node3D = null
var _modelo: Node3D = null
var _nave_visor: String = ""
var _confirmacion: PanelContainer = null
var _conf_titulo: Label = null
var _conf_texto: Label = null
var _btn_conf_si: Button = null
var _btn_conf_no: Button = null
var _al_confirmar: Callable = Callable()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.obtener()
	_ids.assign(Guardado.RANURAS)
	_ids.append(Guardado.RANURA_PRUEBA)
	_construir()
	_refrescar()
	_enfocar(_ranura_inicial())


func _ranura_inicial() -> String:
	if modo == &"jugar":
		var libre: String = Guardado.ranura_libre()
		if not libre.is_empty():
			return libre
	if Guardado.puede_continuar_ranura(Guardado.ranura_campana):
		return Guardado.ranura_campana
	for id: String in Guardado.RANURAS:
		if Guardado.puede_continuar_ranura(id):
			return id
	return Guardado.RANURAS[0]


# --- Construcción ---------------------------------------------------------------------------------------------------

func _construir() -> void:
	var base: ColorRect = ColorRect.new()
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.color = TemaUI.FONDO
	add_child(base)
	add_child(TemaUI.fondo_pantalla())

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["margin_left", "margin_right"]:
		margen.add_theme_constant_override(lado, 64)
	margen.add_theme_constant_override("margin_top", 34)
	margen.add_theme_constant_override("margin_bottom", 30)
	add_child(margen)

	var raiz: VBoxContainer = VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 12)
	margen.add_child(raiz)

	var titulo: Label = TemaUI.titulo(Label.new(), 32, TemaUI.CIAN)
	titulo.text = tr("RAN_TITULO")
	raiz.add_child(titulo)
	_aviso = TemaUI.seccion(Label.new(), 15, TemaUI.TEXTO_TENUE)
	raiz.add_child(_aviso)

	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 28)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(cuerpo)

	var lista: VBoxContainer = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 8)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(lista)
	var controles: Array[Control] = []
	for id: String in _ids:
		var boton: Button = _crear_tarjeta(id)
		lista.add_child(boton)
		controles.append(boton)
	TemaUI.encadenar_foco_vertical(controles, false)

	cuerpo.add_child(_crear_detalle())

	var acciones: HBoxContainer = HBoxContainer.new()
	acciones.add_theme_constant_override("separation", 12)
	raiz.add_child(acciones)
	_btn_principal = _boton_accion(acciones, 250.0)
	TemaUI.boton_principal(_btn_principal, TemaUI.CIAN)
	_btn_principal.pressed.connect(func() -> void: _al_pulsar(_seleccion))
	_btn_copiar = _boton_accion(acciones, 170.0)
	_btn_copiar.text = tr("RAN_COPIAR")
	_btn_copiar.pressed.connect(_empezar_copia)
	_btn_borrar = _boton_accion(acciones, 170.0)
	_btn_borrar.text = tr("RAN_BORRAR")
	_btn_borrar.pressed.connect(_pedir_borrado)
	_btn_volver = _boton_accion(acciones, 150.0, &"ui_volver")
	_btn_volver.text = tr("UI_VOLVER")
	_btn_volver.pressed.connect(_atras)
	var hueco: Control = Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acciones.add_child(hueco)
	acciones.add_child(IconosEntrada.aviso(&"ui_accept", "MENU_GLIFO_ELEGIR"))
	acciones.add_child(IconosEntrada.aviso(&"ui_cancel", "UI_VOLVER"))
	var fila: Array[Control] = [_btn_principal, _btn_copiar, _btn_borrar, _btn_volver]
	TemaUI.encadenar_foco_horizontal(fila)
	var ultima: Button = (_tarjetas[_ids[_ids.size() - 1]] as Dictionary)["boton"]
	ultima.focus_neighbor_bottom = ultima.get_path_to(_btn_principal)
	for id: String in _ids:
		var tarjeta: Button = (_tarjetas[id] as Dictionary)["boton"]
		tarjeta.focus_neighbor_right = tarjeta.get_path_to(_btn_principal)
		tarjeta.focus_neighbor_left = tarjeta.get_path_to(tarjeta)
	_crear_confirmacion()


func _boton_accion(padre: HBoxContainer, ancho: float, sonido: StringName = &"ui_aceptar") -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(ancho, 42.0)
	TemaUI.conectar_sonido_boton(b, sonido)
	padre.add_child(b)
	return b


func _crear_tarjeta(id: String) -> Button:
	var boton: Button = Button.new()
	boton.name = "Ranura_%s" % id
	boton.custom_minimum_size = Vector2(700.0, 112.0)
	boton.clip_contents = true
	TemaUI.conectar_sonido_boton(boton)
	boton.pressed.connect(_al_pulsar.bind(id))
	boton.focus_entered.connect(_al_enfocar.bind(id))
	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_theme_constant_override("margin_left", 20)
	margen.add_theme_constant_override("margin_right", 16)
	margen.add_theme_constant_override("margin_top", 10)
	margen.add_theme_constant_override("margin_bottom", 10)
	boton.add_child(margen)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 18)
	margen.add_child(fila)
	var textos: VBoxContainer = VBoxContainer.new()
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", 3)
	fila.add_child(textos)
	var nombre: Label = TemaUI.titulo(Label.new(), 21, TemaUI.NARANJA if id == Guardado.RANURA_PRUEBA else TemaUI.CIAN)
	var linea_a: Label = Label.new()
	linea_a.add_theme_font_size_override("font_size", 16)
	var linea_b: Label = Label.new()
	linea_b.add_theme_font_size_override("font_size", 14)
	linea_b.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	for etiqueta: Label in [nombre, linea_a, linea_b]:
		etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		etiqueta.clip_text = true
		textos.add_child(etiqueta)
	var mapa: MapaRanura = MapaRanura.new()
	mapa.custom_minimum_size = Vector2(250.0, 84.0)
	mapa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(mapa)
	_tarjetas[id] = {"boton": boton, "nombre": nombre, "a": linea_a, "b": linea_b, "mapa": mapa}
	return boton


func _crear_detalle() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(470.0, 0.0)
	var estilo: CajaHolo = TemaUI.caja(Color(0.02, 0.045, 0.085, 0.82), TemaUI.CIAN, 1, 12, 20, 16)
	estilo.esquinas = CajaHolo.SD | CajaHolo.II
	panel.add_theme_stylebox_override("panel", estilo)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	panel.add_child(caja)
	_detalle_titulo = TemaUI.titulo(Label.new(), 20, TemaUI.CIAN)
	caja.add_child(_detalle_titulo)
	caja.add_child(TemaUI.subrayado(TemaUI.CIAN, 200.0))
	caja.add_child(_crear_visor())
	_detalle_mapa = MapaRanura.new()
	_detalle_mapa.custom_minimum_size = Vector2(0.0, 76.0)
	caja.add_child(_detalle_mapa)
	_detalle_piloto = FichaEquipo.identidad_piloto()
	caja.add_child(_detalle_piloto)
	for clave: String in ["RAN_DATO_NAVE", "RAN_DATO_PILOTO", "RAN_DATO_DIFICULTAD", "RAN_DATO_MISIONES", "RAN_DATO_MEDALLAS",
			"RAN_DATO_JEFES", "RAN_DATO_TIEMPO", "RAN_DATO_CREDITOS", "RAN_DATO_FECHA"]:
		var fila: HBoxContainer = HBoxContainer.new()
		caja.add_child(fila)
		var dato: Label = Label.new()
		dato.text = tr(clave)
		dato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dato.add_theme_font_size_override("font_size", 15)
		dato.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		fila.add_child(dato)
		var valor: Label = TemaUI.cifra(Label.new(), 15, TemaUI.AMARILLO if clave == "RAN_DATO_CREDITOS" else TemaUI.TITANIO)
		fila.add_child(valor)
		_detalle_valores[clave] = valor
	_detalle_nota = Label.new()
	_detalle_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detalle_nota.add_theme_font_size_override("font_size", 14)
	_detalle_nota.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	caja.add_child(_detalle_nota)
	return panel


## Miniatura 3D de la nave de la ranura (mismo montaje que el visor del hangar; en headless no se dibuja).
func _crear_visor() -> Control:
	var marco: PanelContainer = PanelContainer.new()
	marco.custom_minimum_size = Vector2(0.0, 190.0)
	marco.add_theme_stylebox_override("panel", TemaUI.caja(Color(0.025, 0.045, 0.085, 1.0), Color(TemaUI.BORDE, 0.6), 1, 8, 2, 2))
	var cont: SubViewportContainer = SubViewportContainer.new()
	cont.stretch = true
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(cont)
	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if DisplayServer.get_name() == "headless" else SubViewport.UPDATE_ALWAYS
	cont.add_child(vp)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.045, 0.085)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.48, 0.62)
	env.ambient_light_energy = 0.85
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var luz: DirectionalLight3D = DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35.0, 35.0, 0.0)
	luz.light_energy = 1.6
	vp.add_child(luz)
	var contra: DirectionalLight3D = DirectionalLight3D.new()
	contra.rotation_degrees = Vector3(20.0, -145.0, 0.0)
	contra.light_energy = 0.9
	contra.light_color = TemaUI.CIAN
	vp.add_child(contra)
	var cam: Camera3D = Camera3D.new()
	vp.add_child(cam)
	# El visor aún no está en el árbol: se orienta sin depender de la transformación global.
	cam.look_at_from_position(Vector3(0.0, 2.1, 8.6), Vector3.ZERO, Vector3.UP)
	_visor_raiz = Node3D.new()
	_visor_raiz.rotation_degrees = Vector3(6.0, -28.0, 0.0)
	vp.add_child(_visor_raiz)
	return marco


func _poner_nave(nave_id: String, pintura_id: String) -> void:
	if _visor_raiz == null:
		return
	var clave: String = "%s/%s" % [nave_id, pintura_id]
	if clave == _nave_visor:
		return
	_nave_visor = clave
	if _modelo != null:
		_visor_raiz.remove_child(_modelo)
		_modelo.queue_free()
		_modelo = null
	if nave_id.is_empty():
		return
	_modelo = Modelos.visual_nave(StringName(nave_id))
	TemaUI.aplicar_pintura_visual(_modelo, StringName(pintura_id))
	_visor_raiz.add_child(_modelo)
	var caja: AABB = Hangar._caja_modelo(_modelo)
	if caja.size != Vector3.ZERO:
		_modelo.position = -caja.get_center()


func _process(delta: float) -> void:
	if _visor_raiz != null and _modelo != null:
		_visor_raiz.rotate_y(delta * 0.35)


# --- Textos ---------------------------------------------------------------------------------------------------------

static func nombre_ranura(id: String) -> String:
	if id == Guardado.RANURA_PRUEBA:
		return TranslationServer.translate("RAN_NOMBRE_PRUEBA")
	return String(TranslationServer.translate("RAN_NOMBRE")) % id


## "3 h 05 min", "12 min" o "menos de 1 min".
static func texto_tiempo(segundos: float) -> String:
	var minutos: int = int(segundos / 60.0)
	if minutos < 1:
		return TranslationServer.translate("RAN_TIEMPO_CERO")
	if minutos < 60:
		return String(TranslationServer.translate("RAN_TIEMPO_MIN")) % minutos
	return String(TranslationServer.translate("RAN_TIEMPO_HORAS")) % [minutos / 60, minutos % 60]


## Fecha local "26/11/2026 16:40" de una marca Unix (0 = sin fecha).
static func texto_fecha(unix: int) -> String:
	if unix <= 0:
		return "—"
	var sesgo: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var f: Dictionary = Time.get_datetime_dict_from_unix_time(unix + sesgo)
	return "%02d/%02d/%04d %02d:%02d" % [int(f["day"]), int(f["month"]), int(f["year"]), int(f["hour"]), int(f["minute"])]


static func texto_dificultad(p: Dictionary) -> String:
	return TranslationServer.translate(String(DatosDificultad.nivel(StringName(String(p.get("dificultad", "normal"))))["nombre"]))


## Medallas de la campaña en una línea: "2 oro · 1 plata · 0 bronce".
static func texto_medallas(p: Dictionary) -> String:
	var cuenta: Dictionary = {"oro": 0, "plata": 0, "bronce": 0}
	for e: Dictionary in MapaRanura.estado(p):
		if cuenta.has(String(e["medalla"])):
			cuenta[String(e["medalla"])] = int(cuenta[String(e["medalla"])]) + 1
	return String(TranslationServer.translate("RAN_MEDALLAS")) % [int(cuenta["oro"]), int(cuenta["plata"]), int(cuenta["bronce"])]


# --- Estado ---------------------------------------------------------------------------------------------------------

func _refrescar() -> void:
	for id: String in _ids:
		var ficha: Dictionary = Guardado.resumen(id)
		var t: Dictionary = _tarjetas[id]
		var p: Dictionary = ficha["progreso"]
		var m: Dictionary = ficha["meta"]
		var activa: String = "  ·  " + tr("RAN_ACTIVA") if bool(ficha["activa"]) and not bool(ficha["vacia"]) else ""
		(t["nombre"] as Label).text = nombre_ranura(id) + activa
		(t["mapa"] as MapaRanura).visible = not bool(ficha["vacia"]) and id != Guardado.RANURA_PRUEBA
		(t["mapa"] as MapaRanura).progreso = p
		if id == Guardado.RANURA_PRUEBA:
			(t["a"] as Label).text = tr("RAN_PRUEBA_LINEA")
			(t["b"] as Label).text = tr("RAN_PRUEBA_NOTA") if bool(ficha["vacia"]) else tr("RAN_LINEA_B") % [
				texto_tiempo(float(m["tiempo"])), texto_fecha(int(m["fecha"]))]
		elif bool(ficha["vacia"]):
			(t["a"] as Label).text = tr("RAN_VACIA")
			# v1.5: si el guardado de esta ranura estaba dañado, se dice (y dónde quedó), no se calla.
			(t["b"] as Label).text = tr("RAN_DANADA_NOTA") if id in Guardado.ranuras_danadas else tr("RAN_VACIA_NOTA")
		else:
			(t["a"] as Label).text = tr("RAN_LINEA_A") % [MapaRanura.completadas(p), DatosCampana.ORDEN.size(), texto_dificultad(p),
				PanelesHud._miles(int(p.get("creditos", 0)))]
			(t["b"] as Label).text = tr("RAN_LINEA_B") % [texto_tiempo(float(m["tiempo"])), texto_fecha(int(m["fecha"]))]
			if id in Guardado.ranuras_recuperadas:
				(t["b"] as Label).text += "  ·  " + tr("RAN_RECUPERADA_NOTA")
		(t["a"] as Label).add_theme_color_override("font_color", TemaUI.TEXTO_TENUE if bool(ficha["vacia"]) else TemaUI.TEXTO)
	_actualizar_detalle()


func _al_enfocar(id: String) -> void:
	if id == _seleccion:
		return
	_seleccion = id
	_actualizar_detalle()


func _enfocar(id: String) -> void:
	_seleccion = id
	((_tarjetas[id] as Dictionary)["boton"] as Button).grab_focus()
	_actualizar_detalle()


func _actualizar_detalle() -> void:
	if _seleccion.is_empty() or _btn_principal == null:
		return
	var ficha: Dictionary = Guardado.resumen(_seleccion)
	var vacia: bool = bool(ficha["vacia"])
	var prueba: bool = _seleccion == Guardado.RANURA_PRUEBA
	var p: Dictionary = ficha["progreso"]
	var m: Dictionary = ficha["meta"]
	for id: String in _ids:
		var boton: Button = (_tarjetas[id] as Dictionary)["boton"]
		if id == _seleccion:
			TemaUI.boton_acento(boton, TemaUI.NARANJA if id == Guardado.RANURA_PRUEBA else TemaUI.CIAN)
		else:
			TemaUI.quitar_acento(boton)
	_detalle_titulo.text = nombre_ranura(_seleccion)
	_detalle_mapa.visible = not vacia and not prueba
	_detalle_mapa.progreso = p
	_detalle_piloto.visible = not vacia
	var hay_datos: bool = not vacia and not prueba
	for clave: String in _detalle_valores:
		((_detalle_valores[clave] as Label).get_parent() as Control).visible = hay_datos or (not vacia and clave in ["RAN_DATO_TIEMPO", "RAN_DATO_FECHA"])
	if vacia:
		_poner_nave("vector" if prueba else "", "estandar")
		_detalle_nota.text = tr("RAN_PRUEBA_DETALLE") if prueba else tr("RAN_VACIA_DETALLE")
		if _seleccion in Guardado.ranuras_danadas:
			_detalle_nota.text = tr("RAN_DANADA_DETALLE")
	else:
		_poner_nave(String(p.get("nave", "vector")), String(p.get("pintura", "estandar")))
		var nave_id: StringName = StringName(String(p.get("nave", "vector")))
		(_detalle_valores["RAN_DATO_NAVE"] as Label).text = tr(String((DatosNaves.FICHAS.get(nave_id, DatosNaves.FICHAS[&"vector"]) as Dictionary)["nombre"]))
		(_detalle_valores["RAN_DATO_PILOTO"] as Label).text = tr(String(DatosPilotos.ficha(Progreso.piloto_equipado(p))["nombre"]))
		(_detalle_valores["RAN_DATO_DIFICULTAD"] as Label).text = texto_dificultad(p)
		(_detalle_valores["RAN_DATO_MISIONES"] as Label).text = "%d / %d" % [MapaRanura.completadas(p), DatosCampana.ORDEN.size()]
		(_detalle_valores["RAN_DATO_MEDALLAS"] as Label).text = texto_medallas(p)
		(_detalle_valores["RAN_DATO_JEFES"] as Label).text = "%d / %d" % [MapaRanura.jefes_vencidos(p), DatosCampana.ORDEN.size()]
		(_detalle_valores["RAN_DATO_TIEMPO"] as Label).text = texto_tiempo(float(m["tiempo"]))
		(_detalle_valores["RAN_DATO_CREDITOS"] as Label).text = "%s CR" % PanelesHud._miles(int(p.get("creditos", 0)))
		(_detalle_valores["RAN_DATO_FECHA"] as Label).text = texto_fecha(int(m["fecha"]))
		_detalle_nota.text = tr("RAN_PRUEBA_DETALLE") if prueba else ""
	if not _copiando.is_empty():
		_aviso.text = tr("RAN_AVISO_COPIA") % nombre_ranura(_copiando)
		_btn_principal.text = tr("RAN_COPIAR_AQUI")
	else:
		# v1.5: Jugar con las cuatro ranuras ocupadas no empieza nada encima: se explica cómo hacer sitio.
		_aviso.text = tr("RAN_AVISO_LLENO") if modo == &"jugar" and Guardado.ranura_libre().is_empty() else tr("RAN_AVISO")
		_btn_principal.text = tr("RAN_NUEVA") if vacia and not prueba else (tr("RAN_ABRIR_PRUEBA") if prueba else tr("RAN_CARGAR"))
	_btn_principal.disabled = _copiando.is_empty() and vacia and not prueba and Guardado.existe_ranura(_seleccion)
	_btn_copiar.disabled = vacia or prueba or not _copiando.is_empty()
	_btn_borrar.disabled = vacia or not _copiando.is_empty()
	var tarjeta: Button = (_tarjetas[_seleccion] as Dictionary)["boton"]
	for b: Button in [_btn_principal, _btn_copiar, _btn_borrar, _btn_volver]:
		b.focus_neighbor_top = b.get_path_to(tarjeta)


# --- Acciones -------------------------------------------------------------------------------------------------------

func _al_pulsar(id: String) -> void:
	if id.is_empty() or _confirmacion.visible:
		return
	if not _copiando.is_empty():
		_elegir_destino(id)
		return
	if id == Guardado.RANURA_PRUEBA or Guardado.puede_continuar_ranura(id):
		cargar.emit(id)
	elif not Guardado.existe_ranura(id):
		nueva.emit(id)


func _empezar_copia() -> void:
	if _confirmacion.visible or _seleccion.is_empty() or not _seleccion in Guardado.RANURAS or not Guardado.existe_ranura(_seleccion):
		return
	_copiando = _seleccion
	var destino: String = Guardado.ranura_libre()
	if destino.is_empty():
		destino = Guardado.RANURAS[(Guardado.RANURAS.find(_copiando) + 1) % Guardado.RANURAS.size()]
	_enfocar(destino)


func _elegir_destino(id: String) -> void:
	if not id in Guardado.RANURAS or id == _copiando:
		Sonido.efecto(&"ui_error")
		TemaUI.sacudir((_tarjetas[id] as Dictionary)["boton"] as Control)
		return
	if Guardado.existe_ranura(id):
		_pedir_confirmacion(tr("RAN_CONF_PISAR_TIT"), tr("RAN_CONF_PISAR_TXT") % [nombre_ranura(id), nombre_ranura(_copiando)],
			tr("RAN_COPIAR_AQUI"), _copiar_a.bind(id))
	else:
		_copiar_a(id)


func _copiar_a(destino: String) -> void:
	var origen: String = _copiando
	_copiando = ""
	if Guardado.copiar_ranura(origen, destino) != OK:
		Sonido.efecto(&"ui_error")
	_refrescar()
	_enfocar(destino)


func _pedir_borrado() -> void:
	if _confirmacion.visible or _seleccion.is_empty() or not Guardado.existe_ranura(_seleccion):
		return
	_pedir_confirmacion(tr("RAN_CONF_BORRAR_TIT") % nombre_ranura(_seleccion), tr("RAN_CONF_BORRAR_TXT"), tr("RAN_BORRAR"),
		_borrar.bind(_seleccion))


func _borrar(id: String) -> void:
	if Guardado.borrar_ranura(id) != OK:
		Sonido.efecto(&"ui_error")
	_refrescar()
	_enfocar(id)


func _atras() -> void:
	if _confirmacion.visible:
		_cerrar_confirmacion()
	elif not _copiando.is_empty():
		var origen: String = _copiando
		_copiando = ""
		_enfocar(origen)
	else:
		volver.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		Sonido.efecto(&"ui_volver")
		_atras()
		get_viewport().set_input_as_handled()


# --- Confirmación ---------------------------------------------------------------------------------------------------

func _crear_confirmacion() -> void:
	_confirmacion = PanelContainer.new()
	_confirmacion.visible = false
	_confirmacion.set_anchors_preset(Control.PRESET_CENTER)
	_confirmacion.custom_minimum_size = Vector2(520.0, 200.0)
	_confirmacion.offset_left = -260.0
	_confirmacion.offset_right = 260.0
	_confirmacion.offset_top = -100.0
	_confirmacion.offset_bottom = 100.0
	_confirmacion.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.NARANJA, 2, 8, 22, 18))
	add_child(_confirmacion)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 16)
	_confirmacion.add_child(caja)
	_conf_titulo = Label.new()
	_conf_titulo.add_theme_font_size_override("font_size", 22)
	_conf_titulo.add_theme_color_override("font_color", TemaUI.NARANJA)
	caja.add_child(_conf_titulo)
	_conf_texto = Label.new()
	_conf_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conf_texto.add_theme_font_size_override("font_size", 16)
	caja.add_child(_conf_texto)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_END
	fila.add_theme_constant_override("separation", 14)
	caja.add_child(fila)
	_btn_conf_no = Button.new()
	_btn_conf_no.text = tr("UI_CANCELAR")
	_btn_conf_no.custom_minimum_size = Vector2(150.0, 40.0)
	TemaUI.conectar_sonido_boton(_btn_conf_no, &"ui_volver")
	_btn_conf_no.pressed.connect(_cerrar_confirmacion)
	fila.add_child(_btn_conf_no)
	_btn_conf_si = Button.new()
	_btn_conf_si.custom_minimum_size = Vector2(190.0, 40.0)
	TemaUI.boton_principal(_btn_conf_si, TemaUI.ROJO)
	TemaUI.conectar_sonido_boton(_btn_conf_si)
	_btn_conf_si.pressed.connect(_aceptar_confirmacion)
	fila.add_child(_btn_conf_si)
	var botones: Array[Control] = [_btn_conf_no, _btn_conf_si]
	TemaUI.encadenar_foco_horizontal(botones)
	for b: Control in botones:
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)


func _pedir_confirmacion(titulo: String, texto: String, texto_si: String, accion: Callable) -> void:
	_conf_titulo.text = titulo
	_conf_texto.text = texto
	_btn_conf_si.text = texto_si
	_al_confirmar = accion
	_confirmacion.visible = true
	TemaUI.aparecer(_confirmacion, 0.0, Vector2(0.0, 12.0), 0.16)
	# El foco empieza en Cancelar: borrar o pisar nunca es el gesto por defecto.
	_btn_conf_no.grab_focus()


func _cerrar_confirmacion() -> void:
	_confirmacion.visible = false
	_al_confirmar = Callable()
	if not _seleccion.is_empty():
		((_tarjetas[_seleccion] as Dictionary)["boton"] as Button).grab_focus()


func _aceptar_confirmacion() -> void:
	var accion: Callable = _al_confirmar
	_confirmacion.visible = false
	_al_confirmar = Callable()
	if accion.is_valid():
		accion.call()
