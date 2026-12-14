extends RefCounted
## Pruebas de los menús y pantallas de la fase 6A en headless: instanciación sin errores, navegación,
## bloqueo de misiones en el selector, guardado/lectura de opciones, cambio de idioma, remapeo en InputMap
## con persistencia, iniciales en récords y claves completas en i18n/textos.csv.


func _cargar_csv() -> Dictionary:
	var mapa: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return mapa
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and not fila[0].is_empty() and fila[0] != "keys":
			mapa[fila[0]] = {"es": fila[1], "en": fila[2]}
	archivo.close()
	return mapa


func test_claves_ui_en_csv(_arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	if csv.is_empty():
		return "no se pudo leer res://i18n/textos.csv"
	var patron: RegEx = RegEx.new()
	if patron.compile(r'(?:tr|TranslationServer\.translate)\(\s*"([A-Za-z0-9_]+)"\s*\)') != OK:
		return "error compilando regex de claves tr"
	for archivo: String in DirAccess.get_files_at("res://src/ui"):
		if not archivo.ends_with(".gd"):
			continue
		var ruta: String = "res://src/ui/" + archivo
		var texto: String = FileAccess.get_file_as_string(ruta)
		for m: RegExMatch in patron.search_all(texto):
			var clave: String = m.get_string(1)
			if not csv.has(clave):
				return "%s usa clave ausente en textos.csv: %s" % [ruta, clave]
			var fila: Dictionary = csv[clave] as Dictionary
			if String(fila["es"]).is_empty() or String(fila["en"]).is_empty():
				return "traducción vacía en textos.csv para %s" % clave
	for clave_ctrl: String in ["CTRL_RATON_IZQ", "CTRL_RATON_DER", "CTRL_RATON_CEN"]:
		if not csv.has(clave_ctrl):
			return "falta clave de control: %s" % clave_ctrl
	return ""


func test_instanciar_todas_las_pantallas(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var pantallas: Array[Node] = [
		MenuPrincipal.new(),
		SelectorMision.new(),
		Hangar.new(),
		Galeria.new(),
		Opciones.new(),
		Pausa.new(),
		Resultados.new(),
		Records.new(),
		Creditos.new(),
		Transicion.new(),
	]
	for p_nodo: Node in pantallas:
		arbol.root.add_child(p_nodo)
	await arbol.process_frame
	for p_nodo: Node in pantallas:
		p_nodo.queue_free()
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return ""


func test_navegacion_flujo(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	var error: String = ""

	if flujo._menu == null:
		error = "no arrancó en MenuPrincipal"
	if error.is_empty():
		flujo._menu._btn_selector.pressed.emit()
		if flujo._selector == null or flujo._selector.modo_selector != &"campana":
			error = "no abrió SelectorMision en campaña"
	if error.is_empty():
		flujo._selector._btn_volver.pressed.emit()
		if flujo._menu == null:
			error = "selector no volvió al menú"
	if error.is_empty():
		flujo._menu._btn_galeria.pressed.emit()
		if flujo._galeria == null:
			error = "no abrió Galeria"
	if error.is_empty():
		flujo._galeria._btn_volver.pressed.emit()
		if flujo._menu == null:
			error = "galeria no volvió al menú"
	if error.is_empty():
		flujo._menu._btn_records.pressed.emit()
		if flujo._records == null:
			error = "no abrió Records"
	if error.is_empty():
		flujo._records._btn_volver.pressed.emit()
		if flujo._menu == null:
			error = "records no volvió al menú"
	if error.is_empty():
		flujo._menu._btn_opciones.pressed.emit()
		if flujo._opciones == null:
			error = "no abrió Opciones"
	if error.is_empty():
		flujo._opciones._btn_volver.pressed.emit()
		if flujo._menu == null:
			error = "opciones no volvió al menú"
	if error.is_empty():
		flujo._menu._btn_creditos.pressed.emit()
		if flujo._creditos == null:
			error = "no abrió Creditos"
	if error.is_empty():
		flujo._creditos._btn_volver.pressed.emit()
		if flujo._menu == null:
			error = "creditos no volvió al menú"

	flujo.queue_free()
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func test_selector_bloquea_misiones(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var p: Dictionary = Progreso.nuevo()
	Guardado.datos["progreso"] = p

	if not SelectorMision.mision_desbloqueada(p, &"m1", &"campana"):
		Guardado.datos["progreso"] = copia
		Guardado.persistir = persistir
		return "m1 debe iniciar desbloqueada en campaña"
	if SelectorMision.mision_desbloqueada(p, &"m2", &"campana"):
		Guardado.datos["progreso"] = copia
		Guardado.persistir = persistir
		return "m2 no debe estar desbloqueada antes de completar m1"
	if SelectorMision.mision_desbloqueada(p, &"m1", &"vuelo_libre"):
		Guardado.datos["progreso"] = copia
		Guardado.persistir = persistir
		return "m1 no debe estar desbloqueada en vuelo libre sin completarla"

	var sel: SelectorMision = SelectorMision.new()
	sel.modo_selector = &"campana"
	arbol.root.add_child(sel)
	sel._elegir_mision(&"m2")
	var error: String = ""
	if not sel._btn_despegar.disabled:
		error = "el botón Despegar no se deshabilitó en m2 bloqueada"
	sel._elegir_mision(&"m1")
	if error.is_empty() and sel._btn_despegar.disabled:
		error = "el botón Despegar se deshabilitó en m1 abierta"
	sel.queue_free()
	await arbol.process_frame
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func test_opciones_y_remapeo_persisten(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia_ajustes: Dictionary = (Guardado.datos["ajustes"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var ruta: String = "user://pruebas/opciones_remapeo.save"
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)

	var opc: Opciones = Opciones.new()
	arbol.root.add_child(opc)
	(opc._sliders_audio["vol_musica"] as HSlider).value = 0.35
	(opc._preset_btns[&"alto"] as Button).pressed.emit()
	opc._chk_invertir.button_pressed = true
	opc._slider_sens.value = 1.8
	opc._cambiar_idioma("en")

	var error: String = ""
	if not is_equal_approx(Ajustes.volumen(&"Musica"), 0.35):
		error = "no guardó vol_musica"
	if error.is_empty() and Ajustes.preset() != &"alto":
		error = "no guardó preset alto"
	if error.is_empty() and (not Ajustes.invertir_y() or not is_equal_approx(Ajustes.sensibilidad(), 1.8)):
		error = "no guardó sensibilidad o invertir_y"
	if error.is_empty() and TranslationServer.get_locale() != "en":
		error = "no cambió el idioma en caliente"

	# Remapear disparo a tecla J y verificar conflicto al asignar J a turbo.
	var tecla_j: InputEventKey = InputEventKey.new()
	tecla_j.physical_keycode = KEY_J
	var conflicto_1: StringName = Ajustes.remapear(&"disparo", tecla_j, false)
	if error.is_empty() and conflicto_1 != &"":
		error = "conflicto inesperado con KEY_J: %s" % conflicto_1
	var ev_disp: InputEvent = Ajustes.evento_actual(&"disparo", false)
	if error.is_empty() and not (ev_disp is InputEventKey and (ev_disp as InputEventKey).physical_keycode == KEY_J):
		error = "disparo no quedó en KEY_J en InputMap"

	var conflicto_2: StringName = Ajustes.remapear(&"turbo", tecla_j, false)
	if error.is_empty() and conflicto_2 != &"disparo":
		error = "no detectó conflicto al repetir KEY_J: %s" % conflicto_2

	# Guardar en disco de prueba, resetear en memoria, recargar y verificar que sobrevive.
	if error.is_empty():
		Guardado.escribir(Guardado.datos, ruta)
		Ajustes.restaurar_controles()
		var leidos: Dictionary = Guardado.leer(ruta)
		Guardado.datos = leidos
		Ajustes.recargar_desde_guardado()
		var ev_turbo: InputEvent = Ajustes.evento_actual(&"turbo", false)
		if not (ev_turbo is InputEventKey and (ev_turbo as InputEventKey).physical_keycode == KEY_J):
			error = "el remapeo no sobrevivió a guardar/cargar"

	opc.queue_free()
	await arbol.process_frame
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)
	Guardado.datos["ajustes"] = copia_ajustes
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = persistir
	return error


func test_records_pedir_iniciales(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var p: Dictionary = Progreso.nuevo()
	Guardado.datos["progreso"] = p
	var puesto: int = Progreso.registrar_record(p, {"iniciales": "VZ0", "puntaje": 12345,
		"nave_id": "vector", "dificultad": "normal", "mision_max": "m2", "fecha_iso": "2026-11-24"})

	var rec: Records = Records.new()
	arbol.root.add_child(rec)
	rec.pedir_iniciales(&"normal", puesto)
	rec._entrada_edit.text = "jjr"
	rec._btn_guardar_ini.pressed.emit()

	var error: String = ""
	var guardado_ini: String = String((Progreso.records(p, &"normal")[puesto] as Dictionary)["iniciales"])
	if guardado_ini != "JJR":
		error = "no guardó las iniciales editadas: %s" % guardado_ini
	rec.queue_free()
	await arbol.process_frame
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


## Pantallas de la fase 9C (modo extra, récords con pestañas y hangar en Armas/Pilotos): se recorren solo con las
## acciones de navegación (cruceta/stick/flechas = ui_*), el foco nunca se pierde ni cae en algo oculto, visita
## varios controles y Volver (B/Círculo/Escape = ui_cancel) emite `volver`.
func test_foco_pantallas_9c(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	var error: String = ""
	var pantallas: Array[Control] = [SelectorExtra.new(), Records.new(), Hangar.new(), Hangar.new()]
	for i: int in range(pantallas.size()):
		var pantalla: Control = pantallas[i]
		arbol.root.add_child(pantalla)
		await arbol.process_frame
		await arbol.process_frame
		if pantalla is Hangar:
			(pantalla as Hangar)._mostrar_tab(&"armas" if i == 2 else &"pilotos")
			await arbol.process_frame
		var vistos: Dictionary = {}
		for accion: StringName in [&"ui_down", &"ui_down", &"ui_down", &"ui_right", &"ui_right", &"ui_down", &"ui_down",
				&"ui_left", &"ui_up", &"ui_up", &"ui_up", &"ui_up", &"ui_up", &"ui_up"]:
			_accion_ui(accion)
			var foco: Control = pantalla.get_viewport().gui_get_focus_owner()
			if foco == null or not foco.is_visible_in_tree() or not pantalla.is_ancestor_of(foco):
				error = "%s: el foco se perdió tras %s" % [pantalla.get_class() if pantalla.get_script() == null else
					String((pantalla.get_script() as Script).get_global_name()), accion]
				break
			vistos[foco] = true
		if error.is_empty() and vistos.size() < 3:
			error = "%s: la navegación solo visitó %d controles" % [(pantalla.get_script() as Script).get_global_name(), vistos.size()]
		var volvio: Array[bool] = [false]
		pantalla.connect(&"volver", func() -> void: volvio[0] = true)
		_accion_ui(&"ui_cancel")
		if error.is_empty() and not volvio[0]:
			error = "%s: Volver (ui_cancel) no emite volver" % (pantalla.get_script() as Script).get_global_name()
		arbol.root.remove_child(pantalla)
		pantalla.free()
		if not error.is_empty():
			break
	Guardado.persistir = persistir
	return error


## Fase 13: resultados muestra la medalla correcta, los valores finales (sin pantalla no anima), las insignias traducidas
## (o legibles si falta la traducción, nunca la clave cruda), el récord y que el panel cabe en pantalla.
func test_resultados_medalla_y_conteo(arbol: SceneTree) -> String:
	var casos: Array = [["oro", true, ["as", "desconocida"], 48250, 1840], ["plata", true, [], 21000, 900], ["", false, [], 5100, 0]]
	for caso: Array in casos:
		var r: Dictionary = {"mision": "m1", "completada": caso[1], "puntaje": caso[3], "medalla": caso[0], "insignias": caso[2],
			"nucleos": [0, 1], "secretos": [], "opcionales": ["a"], "rescates": [],
			"desglose": {"combate": 30000, "jefe": 8000, "tiempo": 2000, "salud": 1500, "exploracion": 1000, "multiplicador": 1.25}}
		var res: Resultados = Resultados.new()
		arbol.root.add_child(res)
		res.mostrar(r, {"total": caso[4]} if int(caso[4]) > 0 else {}, "", String(caso[0]) == "oro")
		await arbol.process_frame
		await arbol.process_frame
		var fallo: String = ""
		var med: String = String(caso[0])
		var esperado: String = TranslationServer.translate("MEDALLA_" + med.to_upper()) if not med.is_empty() else TranslationServer.translate("RES_SIN_MEDALLA")
		if res.medalla_mostrada() != med or res._medalla_lbl.text != esperado:
			fallo = "medalla %s: se muestra '%s' (%s)" % [med, res._medalla_lbl.text, res.medalla_mostrada()]
		elif res._total_lbl.text != PanelesHud._miles(int(caso[3])):
			fallo = "el total debe quedar en %d (es %s)" % [caso[3], res._total_lbl.text]
		elif res.animando():
			fallo = "sin pantalla no debe quedar animando"
		elif int(caso[4]) > 0 and not PanelesHud._miles(int(caso[4])) in res._creditos_lbl.text:
			fallo = "créditos ganados mal: %s" % res._creditos_lbl.text
		elif res._record_badge.visible != (med == "oro"):
			fallo = "la placa de récord debe verse solo con récord"
		for chip: Node in res._insignias.get_children():
			var txt: String = ((chip as PanelContainer).get_child(0) as Label).text
			if txt.contains("INSIGNIA_"):
				fallo = "insignia sin traducir: %s" % txt
		var vista: Rect2 = res._raiz.get_viewport_rect()
		var r_panel: Rect2 = res._panel.get_global_rect()
		if fallo.is_empty() and not vista.grow(1.0).encloses(r_panel):
			fallo = "el panel de resultados se sale de la pantalla: %s en %s" % [r_panel, vista]
		arbol.root.remove_child(res)
		res.free()
		if not fallo.is_empty():
			return fallo
	return ""


## Fase 13: pausa, resultados y opciones se recorren solo con ui_* sin perder el foco; ui_cancel cierra la pausa.
func test_foco_pausa_resultados_opciones(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	var error: String = ""
	var pausa: Pausa = Pausa.new()
	arbol.root.add_child(pausa)
	await arbol.process_frame
	pausa.abrir(false)
	await arbol.process_frame
	var vistos: Dictionary = {}
	for accion: StringName in [&"ui_down", &"ui_down", &"ui_down", &"ui_down", &"ui_down", &"ui_up", &"ui_up", &"ui_left", &"ui_right"]:
		_accion_ui(accion)
		var foco: Control = pausa._raiz.get_viewport().gui_get_focus_owner()
		if foco == null or not foco.is_visible_in_tree() or not pausa._raiz.is_ancestor_of(foco):
			error = "pausa: el foco se perdió tras %s" % accion
			break
		vistos[foco] = true
	if error.is_empty() and vistos.size() < 4:
		error = "pausa: la navegación solo visitó %d botones" % vistos.size()
	if error.is_empty():
		_accion_ui(&"ui_cancel")
		if pausa.visible or arbol.paused:
			error = "pausa: ui_cancel debe reanudar"
	pausa.cerrar()
	arbol.root.remove_child(pausa)
	pausa.free()
	if error.is_empty():
		var res: Resultados = Resultados.new()
		arbol.root.add_child(res)
		res.mostrar({"mision": "m1", "completada": true, "puntaje": 100, "medalla": "bronce", "desglose": {}}, {}, "")
		await arbol.process_frame
		vistos.clear()
		for accion2: StringName in [&"ui_left", &"ui_left", &"ui_left", &"ui_right", &"ui_down", &"ui_up"]:
			_accion_ui(accion2)
			var foco2: Control = res._raiz.get_viewport().gui_get_focus_owner()
			if foco2 == null or not foco2.is_visible_in_tree() or not res._raiz.is_ancestor_of(foco2) or not foco2 is Button:
				error = "resultados: el foco se perdió tras %s" % accion2
				break
			vistos[foco2] = true
		if error.is_empty() and vistos.size() < 3:
			error = "resultados: solo visitó %d botones" % vistos.size()
		arbol.root.remove_child(res)
		res.free()
	if error.is_empty():
		var op: Opciones = Opciones.new()
		arbol.root.add_child(op)
		await arbol.process_frame
		await arbol.process_frame
		vistos.clear()
		for accion3: StringName in [&"ui_down", &"ui_down", &"ui_down", &"ui_right", &"ui_up", &"ui_up", &"ui_left", &"ui_down"]:
			_accion_ui(accion3)
			var foco3: Control = op.get_viewport().gui_get_focus_owner()
			if foco3 == null or not foco3.is_visible_in_tree() or not op.is_ancestor_of(foco3):
				error = "opciones: el foco se perdió tras %s" % accion3
				break
			vistos[foco3] = true
		if error.is_empty() and vistos.size() < 3:
			error = "opciones: solo visitó %d controles" % vistos.size()
		var volvio: Array[bool] = [false]
		op.volver.connect(func() -> void: volvio[0] = true)
		_accion_ui(&"ui_cancel")
		if error.is_empty() and not volvio[0]:
			error = "opciones: ui_cancel no emite volver"
		arbol.root.remove_child(op)
		op.free()
	Guardado.persistir = persistir
	return error


func _accion_ui(accion: StringName) -> void:
	for pulsada: bool in [true, false]:
		var evento: InputEventAction = InputEventAction.new()
		evento.action = accion
		evento.pressed = pulsada
		Input.parse_input_event(evento)
		Input.flush_buffered_events()


## Revisión final (P2 de Opciones, comprobado FALSO): la lambda que Opciones conecta a Dispositivos.dispositivo_cambiado
## se desconecta sola al liberar la pantalla (Godot 4 suelta las conexiones de un objeto liberado). Esta prueba lo deja
## vigilado para todas las pantallas que se conectan a autoloads: abrir y cerrar no acumula conexiones.
func test_pantallas_no_acumulan_conexiones_en_autoloads(arbol: SceneTree) -> String:
	var senales: Array[Signal] = [Dispositivos.dispositivo_cambiado, Ajustes.cambiado, Radio.linea, Radio.vaciado]
	var antes: Array[int] = []
	for s: Signal in senales:
		antes.append(s.get_connections().size())
	for _vez: int in range(3):
		var op: Opciones = Opciones.new()
		arbol.root.add_child(op)
		await arbol.process_frame
		op.queue_free()
		await arbol.process_frame
	for i: int in range(senales.size()):
		if senales[i].get_connections().size() != antes[i]:
			return "%s: %d conexiones tras cerrar Opciones 3 veces (antes %d)" % [senales[i].get_name(),
				senales[i].get_connections().size(), antes[i]]
	# Con la pantalla ya liberada, cambiar de dispositivo no toca nodos muertos.
	Dispositivos.dispositivo_cambiado.emit(&"teclado")
	return ""


## Revisión final (P3): al apagar una pestaña o botón resaltado se quitan TODOS los estilos de boton_acento (antes
## hover/foco/pulsado se quedaban con el color de cuando estaba activo: amarillo en Récords, naranja en el Selector).
func test_quitar_acento_borra_todos_los_estilos(arbol: SceneTree) -> String:
	var rec: Records = Records.new()
	arbol.root.add_child(rec)
	rec.elegir_tabla(&"infinito")
	rec.elegir_tabla(&"arcade")
	var b: Button = rec._tabla_btns[&"infinito"] as Button
	var error: String = ""
	for estilo: String in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		if b.has_theme_stylebox_override(estilo):
			error = "la pestaña apagada conserva el estilo '%s' del acento" % estilo
			break
	if error.is_empty() and (b.has_theme_color_override("font_color") or b.has_theme_color_override("font_hover_color")):
		error = "la pestaña apagada conserva el color de texto del acento"
	if error.is_empty() and not (rec._tabla_btns[&"arcade"] as Button).has_theme_stylebox_override("hover"):
		error = "la pestaña activa no tiene acento"
	rec.queue_free()
	await arbol.process_frame
	return error


## B-037: Juego.modo de la partida anterior no se cuela en el hangar: desde el menú el hangar es de campaña (tras una
## corrida arcade "Despegar" empezaba otra corrida) y desde el modo extra "Despegar" lanza la misión en campaña, no una
## ronda del modo extra con los tramos de otra misión.
func test_hangar_no_hereda_modo(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	var modo_antes: StringName = Juego.modo
	Guardado.persistir = false
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	var error: String = ""
	Juego.modo = &"arcade"
	flujo._menu.abrir_hangar.emit()
	if Juego.modo != &"campana":
		error = "desde el menú el hangar sigue en modo %s" % Juego.modo
	Juego.modo = &"infinito"
	flujo._al_despegar(&"m1")
	if error.is_empty() and Juego.modo != &"campana":
		error = "Despegar desde el hangar tras el modo extra lanza en modo %s" % Juego.modo
	flujo.queue_free()
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Juego.modo = modo_antes
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error
