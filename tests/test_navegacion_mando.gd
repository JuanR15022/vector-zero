extends RefCounted
## v1.1 · Navegación de TODOS los menús con eventos de mando simulados (cruceta, L1/R1, Círculo/B), sin teclado ni ratón:
## - Recorrido: desde el foco inicial de cada pantalla se pulsa arriba/abajo/izquierda/derecha desde cada control al que se
##   llega (búsqueda en anchura con los eventos reales del motor). El foco nunca se pierde, todos los controles visibles y
##   activos son alcanzables y desde cualquiera se puede volver al inicio (no hay trampas).
## - Pestañas y categorías: cambian con solo mover el foco (sin confirmar) y con L1/R1 (Q/E en teclado); el ratón al pasar
##   por encima no las cambia.
## - "Atrás" con Círculo/B en todas las pantallas.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const DIRECCIONES: Array[int] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const MAX_ESTADOS: int = 400

## Cierto: las direcciones del recorrido se mandan como empujones del stick izquierdo (InputEventJoypadMotion).
var _con_stick: bool = false


func _mover_stick(boton: int) -> void:
	var eje: JoyAxis = JOY_AXIS_LEFT_Y if boton == JOY_BUTTON_DPAD_UP or boton == JOY_BUTTON_DPAD_DOWN else JOY_AXIS_LEFT_X
	var signo: float = -1.0 if boton == JOY_BUTTON_DPAD_UP or boton == JOY_BUTTON_DPAD_LEFT else 1.0
	for valor: float in [signo * 0.9, 0.0]:
		var evento: InputEventJoypadMotion = InputEventJoypadMotion.new()
		evento.device = 0
		evento.axis = eje
		evento.axis_value = valor
		Input.parse_input_event(evento)
		Input.flush_buffered_events()
	# v1.5: la prueba empuja más rápido que una mano; sin esto, la ventana de rebote (B-063) se comería el siguiente
	# empujón en sentido contrario.
	RepetidorStick.olvidar_rebote()


func _pulsar(boton: int) -> void:
	if _con_stick and boton in DIRECCIONES:
		_mover_stick(boton)
		return
	for pulsado: bool in [true, false]:
		var evento: InputEventJoypadButton = InputEventJoypadButton.new()
		evento.device = 0
		evento.button_index = boton as JoyButton
		evento.pressed = pulsado
		Input.parse_input_event(evento)
		Input.flush_buffered_events()


func _tecla(codigo: Key, alt: bool = false) -> void:
	for pulsada: bool in [true, false]:
		var evento: InputEventKey = InputEventKey.new()
		evento.physical_keycode = codigo
		evento.keycode = codigo
		evento.alt_pressed = alt
		evento.pressed = pulsada
		Input.parse_input_event(evento)
		Input.flush_buffered_events()


func _clave(control: Control) -> String:
	return String(control.get_path())


## Controles que el jugador debe poder alcanzar: visibles, con foco, activos (botones, deslizadores, campos de texto).
func _candidatos(raiz: Node) -> Array[Control]:
	var lista: Array[Control] = []
	for nodo: Node in raiz.find_children("*", "Control", true, false):
		var control: Control = nodo as Control
		if control.focus_mode != Control.FOCUS_ALL or not control.is_visible_in_tree():
			continue
		if not (control is BaseButton or control is Slider or control is LineEdit):
			continue
		if control is BaseButton and (control as BaseButton).disabled:
			continue
		lista.append(control)
	return lista


## Estado de navegación: el control con el foco más lo que hay visible (la pestaña activa cambia lo que se ve y, con
## ello, a dónde llevan los controles compartidos, como el pie de la pantalla).
func _estado(raiz: Node, foco: Control) -> String:
	var visibles: PackedStringArray = PackedStringArray()
	for candidato: Control in _candidatos(raiz):
		visibles.append(_clave(candidato))
	visibles.sort()
	return "%s#%d" % [_clave(foco), hash(visibles)]


## Vuelve a un estado ya visto: directo si su control está visible y al enfocarlo queda el mismo estado; si no (otra
## pestaña), por el camino de pulsaciones con que se descubrió.
func _ir(arbol: SceneTree, raiz: Node, estado: String, padres: Dictionary) -> Control:
	var nodo: Control = arbol.root.get_node_or_null(NodePath(estado.get_slice("#", 0))) as Control
	if nodo != null and nodo.is_visible_in_tree():
		nodo.grab_focus()
		await arbol.process_frame
		var foco: Control = arbol.root.gui_get_focus_owner()
		if foco != null and _estado(raiz, foco) == estado:
			return foco
	var info: Array = padres[estado]
	if String(info[0]).is_empty():
		return null
	var previo: Control = await _ir(arbol, raiz, String(info[0]), padres)
	if previo == null:
		return null
	_pulsar(int(info[1]))
	await arbol.process_frame
	var llegada: Control = arbol.root.gui_get_focus_owner()
	return llegada if llegada != null and _estado(raiz, llegada) == estado else null


## Recorre la pantalla con la cruceta desde su foco inicial. Devuelve "" o el primer problema.
func _recorrer(arbol: SceneTree, raiz: Node, nombre: String, minimo: int = 2) -> String:
	await arbol.process_frame
	var inicio: Control = arbol.root.gui_get_focus_owner()
	if inicio == null or not raiz.is_ancestor_of(inicio) or not inicio.is_visible_in_tree():
		return "%s: sin foco inicial al abrir (con mando no se podría empezar)" % nombre
	var estado_inicio: String = _estado(raiz, inicio)
	var padres: Dictionary = {estado_inicio: ["", -1]}
	var aristas: Dictionary = {}
	var requeridos: Dictionary = {}
	var alcanzados: Dictionary = {_clave(inicio): true}
	var cola: Array[String] = [estado_inicio]
	while not cola.is_empty():
		var estado: String = cola.pop_front()
		var destinos: Array[String] = []
		for boton: int in DIRECCIONES:
			var origen: Control = await _ir(arbol, raiz, estado, padres)
			if origen == null:
				return "%s: no se pudo volver a %s" % [nombre, estado]
			for candidato: Control in _candidatos(raiz):
				requeridos[_clave(candidato)] = true
			_pulsar(boton)
			await arbol.process_frame
			var foco: Control = arbol.root.gui_get_focus_owner()
			if foco == null or not foco.is_visible_in_tree() or not raiz.is_ancestor_of(foco):
				return "%s: el foco se perdió desde %s con el botón %d" % [nombre, estado, boton]
			var destino: String = _estado(raiz, foco)
			destinos.append(destino)
			alcanzados[_clave(foco)] = true
			if not padres.has(destino):
				padres[destino] = [estado, boton]
				cola.append(destino)
				if padres.size() > MAX_ESTADOS:
					return "%s: demasiados estados de foco (¿controles que cambian de nombre?)" % nombre
		aristas[estado] = destinos
	if alcanzados.size() < minimo:
		return "%s: el mando solo llega a %d control(es)" % [nombre, alcanzados.size()]
	for clave_r: String in requeridos:
		if not alcanzados.has(clave_r):
			return "%s: inalcanzable con el mando: %s" % [nombre, clave_r]
	# Sin trampas: desde todo estado alcanzado se puede volver al inicio.
	var vuelven: Dictionary = {estado_inicio: true}
	var cambio: bool = true
	while cambio:
		cambio = false
		for estado_a: String in aristas:
			if vuelven.has(estado_a):
				continue
			for destino_a: String in aristas[estado_a]:
				if vuelven.has(destino_a):
					vuelven[estado_a] = true
					cambio = true
					break
	for estado_v: String in aristas:
		if not vuelven.has(estado_v):
			return "%s: el foco queda atrapado en %s" % [nombre, estado_v]
	return ""


func _guardar_estado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "progreso": (Guardado.datos["progreso"] as Dictionary).duplicate(true),
		"ajustes": (Guardado.datos["ajustes"] as Dictionary).duplicate(true), "modo": Juego.modo}
	Guardado.persistir = false
	return estado


func _restaurar_estado(estado: Dictionary) -> void:
	Guardado.datos["progreso"] = estado["progreso"]
	Guardado.datos["ajustes"] = estado["ajustes"]
	Ajustes.recargar_desde_guardado()
	Juego.modo = estado["modo"]
	Guardado.persistir = bool(estado["persistir"])
	Sonido.parar_musica(0.0)


## Progreso con todo abierto y créditos: así los botones de comprar/equipar y todas las misiones están activos.
func _progreso_amplio() -> void:
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 900000
	# v1.3 campaña lineal: todas las misiones abiertas (selector y hangar con todas sus opciones).
	var abiertas: Array = []
	for id: StringName in DatosCampana.ORDEN:
		abiertas.append(String(id))
	p["misiones_desbloqueadas"] = abiertas
	Guardado.datos["progreso"] = p


func test_recorrido_pantallas_completas(arbol: SceneTree) -> String:
	return await _recorrido_pantallas(arbol, false)


func test_recorrido_pantallas_completas_con_stick(arbol: SceneTree) -> String:
	return await _recorrido_pantallas(arbol, true)


func _recorrido_pantallas(arbol: SceneTree, con_stick: bool) -> String:
	_con_stick = con_stick
	RepetidorStick.instalar()
	await arbol.process_frame
	var estado: Dictionary = _guardar_estado()
	_progreso_amplio()
	var error: String = ""
	var fabricas: Array[Callable] = [
		func() -> Control: return MenuPrincipal.new(),
		func() -> Control:
			var s: SelectorMision = SelectorMision.new()
			s.modo_selector = &"campana"
			return s,
		func() -> Control:
			var s: SelectorMision = SelectorMision.new()
			s.modo_selector = &"vuelo_libre"
			return s,
		func() -> Control: return Hangar.new(),
		func() -> Control: return Galeria.new(),
		func() -> Control: return Records.new(),
		func() -> Control: return Opciones.new(),
		func() -> Control: return SelectorExtra.new(),
		func() -> Control: return SelectorCinematicas.new(),
		func() -> Control: return Creditos.new(),
		func() -> Control: return DiarioMision.new(),
	]
	var nombres: Array[String] = ["menú principal", "selector de misión (campaña)", "selector de misión (vuelo libre)", "hangar",
		"galería", "récords", "opciones", "modo extra", "cinemáticas", "créditos", "diario de misión"]
	for i: int in range(fabricas.size()):
		var pantalla: Control = fabricas[i].call() as Control
		arbol.root.add_child(pantalla)
		await arbol.process_frame
		error = await _recorrer(arbol, pantalla, nombres[i], 1 if pantalla is Creditos else 3)
		arbol.root.remove_child(pantalla)
		pantalla.free()
		if not error.is_empty():
			break
	_restaurar_estado(estado)
	_con_stick = false
	return error


func test_recorrido_pausa_resultados_y_tienda(arbol: SceneTree) -> String:
	return await _recorrido_pausa(arbol, false)


func test_recorrido_pausa_resultados_y_tienda_con_stick(arbol: SceneTree) -> String:
	return await _recorrido_pausa(arbol, true)


func _recorrido_pausa(arbol: SceneTree, con_stick: bool) -> String:
	_con_stick = con_stick
	RepetidorStick.instalar()
	await arbol.process_frame
	var estado: Dictionary = _guardar_estado()
	var error: String = ""
	var pausa: Pausa = Pausa.new()
	arbol.root.add_child(pausa)
	await arbol.process_frame
	pausa.abrir(false)
	error = await _recorrer(arbol, pausa._raiz, "pausa", 4)
	if error.is_empty():
		# Confirmación de "Volver al hangar": se recorre y Círculo/B la cierra sin salir de la pausa.
		pausa._btn_hangar.pressed.emit()
		error = await _recorrer(arbol, pausa._raiz, "pausa (confirmación)", 2)
		_pulsar(JOY_BUTTON_B)
		if error.is_empty() and (pausa._panel_conf.visible or not pausa.visible or not pausa._btn_hangar.has_focus()):
			error = "pausa: Círculo/B no cierra la confirmación dejando el foco en su botón"
	if error.is_empty():
		# Opciones dentro de la pausa: Círculo/B vuelve al menú de pausa, no reanuda la partida.
		pausa._btn_opciones.pressed.emit()
		await arbol.process_frame
		error = await _recorrer(arbol, pausa._opciones, "opciones (desde la pausa)", 3)
		_pulsar(JOY_BUTTON_B)
		await arbol.process_frame
		if error.is_empty() and (pausa._opciones != null or not pausa.visible or not pausa._btn_opciones.has_focus()):
			error = "pausa: Círculo/B en Opciones no vuelve al menú de pausa"
	if error.is_empty():
		# v1.3: Diario de misión dentro de la pausa: se recorre y Círculo/B vuelve al menú de pausa.
		pausa._btn_diario.pressed.emit()
		await arbol.process_frame
		error = await _recorrer(arbol, pausa._diario, "diario (desde la pausa)", 2)
		_pulsar(JOY_BUTTON_B)
		await arbol.process_frame
		if error.is_empty() and (pausa._diario != null or not pausa.visible or not pausa._btn_diario.has_focus()):
			error = "pausa: Círculo/B en el Diario no vuelve al menú de pausa"
	if error.is_empty():
		_pulsar(JOY_BUTTON_B)
		if pausa.visible or arbol.paused:
			error = "pausa: Círculo/B no reanuda"
	pausa.cerrar()
	arbol.root.remove_child(pausa)
	pausa.free()
	arbol.paused = false
	if error.is_empty():
		var res: Resultados = Resultados.new()
		arbol.root.add_child(res)
		res.mostrar({"mision": "m1", "completada": true, "puntaje": 100, "medalla": "bronce", "desglose": {}}, {}, "")
		error = await _recorrer(arbol, res._raiz, "resultados", 3)
		if error.is_empty():
			res._btn_continuar.grab_focus()
			_pulsar(JOY_BUTTON_B)
			if not res._btn_hangar.has_focus():
				error = "resultados: Círculo/B no lleva el foco a Hangar"
		arbol.root.remove_child(res)
		res.free()
	if error.is_empty():
		var mision: Mision = Base.crear_mision(arbol)
		mision.cartera = Progreso.nuevo()
		mision.cartera["creditos"] = 10000
		var tienda: TiendaUI = TiendaUI.new()
		arbol.root.add_child(tienda)
		mision.tienda_abierta.connect(func(c: Comerciante) -> void: tienda.abrir(mision, c))
		var comerciante: Comerciante = mision.agregar_comerciante(mision.nave.global_position, 80.0)
		mision.abrir_tienda(comerciante)
		error = await _recorrer(arbol, tienda._raiz, "tienda", 3)
		_pulsar(JOY_BUTTON_B)
		if error.is_empty() and (tienda.visible or arbol.paused):
			error = "tienda: Círculo/B no la cierra"
		arbol.paused = false
		arbol.root.remove_child(tienda)
		tienda.free()
		Base.cerrar(arbol, mision)
	_restaurar_estado(estado)
	_con_stick = false
	return error


func test_pestanas_cambian_con_el_foco_y_con_l1_r1(arbol: SceneTree) -> String:
	_con_stick = false
	var estado: Dictionary = _guardar_estado()
	_progreso_amplio()
	var error: String = ""
	# --- Opciones: de Audio a Gráficos con la cruceta, sin confirmar.
	var op: Opciones = Opciones.new()
	arbol.root.add_child(op)
	await arbol.process_frame
	if not (op._tab_btns[&"audio"] as Button).has_focus():
		error = "opciones: el foco no empieza en la primera pestaña"
	_pulsar(JOY_BUTTON_DPAD_RIGHT)
	if error.is_empty() and (op._tab_actual != &"graficos" or not (op._paneles[&"graficos"] as Control).visible
			or (op._paneles[&"audio"] as Control).visible):
		error = "opciones: mover el foco a Gráficos no cambia el panel (pedía confirmar)"
	_pulsar(JOY_BUTTON_DPAD_DOWN)
	_pulsar(JOY_BUTTON_DPAD_DOWN)
	if error.is_empty() and not op._sel_modo.has_focus():
		error = "opciones: de la pestaña Gráficos no se baja a preset y modo de ventana"
	_pulsar(JOY_BUTTON_RIGHT_SHOULDER)
	if error.is_empty() and (op._tab_actual != &"controles" or not (op._paneles[&"controles"] as Control).visible):
		error = "opciones: R1 no pasa a la pestaña siguiente"
	_pulsar(JOY_BUTTON_LEFT_SHOULDER)
	_pulsar(JOY_BUTTON_LEFT_SHOULDER)
	if error.is_empty() and op._tab_actual != &"audio":
		error = "opciones: L1 no pasa a la pestaña anterior"
	_tecla(KEY_E)
	if error.is_empty() and op._tab_actual != &"graficos":
		error = "opciones: E no pasa a la pestaña siguiente"
	_tecla(KEY_Q)
	_tecla(KEY_Q)
	if error.is_empty() and op._tab_actual != &"idioma":
		error = "opciones: Q no da la vuelta a la última pestaña"
	# El ratón al pasar por encima da el foco pero NO cambia de pestaña (se cambia con clic).
	(op._tab_btns[&"audio"] as Button).mouse_entered.emit()
	if error.is_empty() and (op._tab_actual != &"idioma" or not (op._tab_btns[&"audio"] as Button).has_focus()):
		error = "opciones: pasar el ratón por una pestaña la cambia (solo debe darle el foco)"
	var volvio: Array[bool] = [false]
	op.volver.connect(func() -> void: volvio[0] = true)
	_pulsar(JOY_BUTTON_B)
	if error.is_empty() and not volvio[0]:
		error = "opciones: Círculo/B no vuelve"
	arbol.root.remove_child(op)
	op.free()
	# --- Hangar.
	if error.is_empty():
		var hangar: Hangar = Hangar.new()
		arbol.root.add_child(hangar)
		await arbol.process_frame
		var tab_inicial: StringName = hangar._tab_activa
		_pulsar(JOY_BUTTON_DPAD_RIGHT)
		var esperada: StringName = NavMenu.ciclar(Hangar.TABS, tab_inicial, 1)
		if hangar._tab_activa != esperada or not (hangar._contenedores_tab[esperada] as Control).visible \
				or (hangar._contenedores_tab[tab_inicial] as Control).visible:
			error = "hangar: mover el foco a otra pestaña no cambia el contenido"
		_pulsar(JOY_BUTTON_RIGHT_SHOULDER)
		if error.is_empty() and hangar._tab_activa != NavMenu.ciclar(Hangar.TABS, esperada, 1):
			error = "hangar: R1 no pasa a la pestaña siguiente"
		_pulsar(JOY_BUTTON_LEFT_SHOULDER)
		if error.is_empty() and hangar._tab_activa != esperada:
			error = "hangar: L1 no pasa a la pestaña anterior"
		# Selectores del pie (antes desplegables): Aceptar cambia la misión sin abrir ninguna ventana.
		hangar._mision_opt.grab_focus()
		var mision_antes: int = hangar._mision_opt.selected
		_pulsar(JOY_BUTTON_A)
		if error.is_empty() and (hangar._mision_opt.selected == mision_antes or not hangar._mision_opt.has_focus()):
			error = "hangar: Aceptar no cambia la misión del selector"
		var salio: Array[bool] = [false]
		hangar.volver.connect(func() -> void: salio[0] = true)
		_pulsar(JOY_BUTTON_B)
		if error.is_empty() and not salio[0]:
			error = "hangar: Círculo/B no vuelve"
		arbol.root.remove_child(hangar)
		hangar.free()
	# --- Galería: categorías.
	if error.is_empty():
		var galeria: Galeria = Galeria.new()
		arbol.root.add_child(galeria)
		await arbol.process_frame
		_pulsar(JOY_BUTTON_DPAD_RIGHT)
		if galeria._categoria != Galeria.CATEGORIAS[1]:
			error = "galería: mover el foco a otra categoría no filtra la lista"
		_pulsar(JOY_BUTTON_RIGHT_SHOULDER)
		if error.is_empty() and galeria._categoria != Galeria.CATEGORIAS[2]:
			error = "galería: R1 no pasa a la categoría siguiente"
		_pulsar(JOY_BUTTON_DPAD_DOWN)
		var foco_g: Control = arbol.root.gui_get_focus_owner()
		if error.is_empty() and (foco_g == null or not foco_g.has_meta(&"ficha_id")
				or StringName(DatosGaleria.ficha(StringName(foco_g.get_meta(&"ficha_id")))["clase"]) != Galeria.CATEGORIAS[2]):
			error = "galería: bajar desde la categoría no entra a su lista"
		arbol.root.remove_child(galeria)
		galeria.free()
	# --- Récords: tabla y dificultad.
	if error.is_empty():
		var records: Records = Records.new()
		arbol.root.add_child(records)
		await arbol.process_frame
		_pulsar(JOY_BUTTON_DPAD_RIGHT)
		if records._dificultad != DatosDificultad.ORDEN[(DatosDificultad.ORDEN.find(&"normal") + 1) % DatosDificultad.ORDEN.size()]:
			error = "récords: mover el foco a otra dificultad no cambia la tabla"
		_pulsar(JOY_BUTTON_DPAD_DOWN)
		_pulsar(JOY_BUTTON_DPAD_RIGHT)
		if error.is_empty() and records._tabla != Records.TABLAS[1]:
			error = "récords: mover el foco a otra tabla no la muestra"
		_pulsar(JOY_BUTTON_RIGHT_SHOULDER)
		if error.is_empty() and records._tabla != Records.TABLAS[2]:
			error = "récords: R1 no pasa a la tabla siguiente"
		arbol.root.remove_child(records)
		records.free()
	# --- Selector de misión: L1/R1 recorren el mapa.
	if error.is_empty():
		var selector: SelectorMision = SelectorMision.new()
		arbol.root.add_child(selector)
		await arbol.process_frame
		var antes: StringName = selector._mision_sel
		_pulsar(JOY_BUTTON_LEFT_SHOULDER)
		if selector._mision_sel == antes:
			error = "selector de misión: L1 no cambia de misión"
		_pulsar(JOY_BUTTON_RIGHT_SHOULDER)
		if error.is_empty() and selector._mision_sel != antes:
			error = "selector de misión: R1 no vuelve a la misión anterior"
		arbol.root.remove_child(selector)
		selector.free()
	# --- Menú principal: "atrás" lleva a Salir (no sale del juego de un toque).
	if error.is_empty():
		var menu: MenuPrincipal = MenuPrincipal.new()
		arbol.root.add_child(menu)
		await arbol.process_frame
		var salir: Array[bool] = [false]
		menu.salir.connect(func() -> void: salir[0] = true)
		_pulsar(JOY_BUTTON_B)
		if not menu._btn_salir.has_focus() or salir[0]:
			error = "menú principal: Círculo/B no lleva el foco a Salir"
		arbol.root.remove_child(menu)
		menu.free()
	_restaurar_estado(estado)
	return error


## "Atrás" (Círculo/B) emite volver en todas las pantallas de menú, con el foco en cualquier control.
func test_atras_en_todas_las_pantallas(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar_estado()
	_progreso_amplio()
	var error: String = ""
	var pantallas: Array[Control] = [SelectorMision.new(), Hangar.new(), Galeria.new(), Records.new(), Opciones.new(),
		SelectorExtra.new(), SelectorCinematicas.new(), Creditos.new(), DiarioMision.new()]
	for pantalla: Control in pantallas:
		arbol.root.add_child(pantalla)
		await arbol.process_frame
		var nombre: String = String((pantalla.get_script() as Script).get_global_name())
		for control: Control in _candidatos(pantalla):
			# Enfocar una pestaña puede ocultar otros controles: solo se prueba desde los que siguen visibles.
			if not control.is_visible_in_tree():
				continue
			control.grab_focus()
			if not control.has_focus():
				continue
			var volvio: Array[bool] = [false]
			var al_volver: Callable = func() -> void: volvio[0] = true
			pantalla.connect(&"volver", al_volver)
			_pulsar(JOY_BUTTON_B)
			pantalla.disconnect(&"volver", al_volver)
			if not volvio[0]:
				error = "%s: Círculo/B no vuelve con el foco en %s" % [nombre, control.name]
				break
		arbol.root.remove_child(pantalla)
		pantalla.free()
		if not error.is_empty():
			break
	_restaurar_estado(estado)
	return error


## Los textos nuevos de la v1.1 que no pasan por tr("...") literal existen en el CSV en español e inglés.
func test_textos_nuevos_en_csv(_arbol: SceneTree) -> String:
	var claves: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return "no se pudo leer textos.csv"
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and not fila[1].is_empty() and not fila[2].is_empty():
			claves[fila[0]] = true
	archivo.close()
	var necesarias: Array[String] = ["OPC_VENTANA_MODO", "OPC_RESOLUCION", "OPC_RES_NATIVA", "OPC_ATAJO_PANTALLA",
		"UI_CAMBIAR_PESTANA", "UI_CAMBIAR_CATEGORIA", "UI_CAMBIAR_TABLA", "UI_CAMBIAR_MISION"]
	for modo: StringName in Ajustes.MODOS_VENTANA:
		necesarias.append("OPC_MODO_" + String(modo).to_upper())
	for clave: String in necesarias:
		if not claves.has(clave):
			return "falta en textos.csv (es y en): %s" % clave
	return ""
