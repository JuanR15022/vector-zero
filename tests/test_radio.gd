extends RefCounted
## Pruebas del sistema de radio: guion completo en textos.csv, retratos existentes, encolado por Eventos,
## prioridad (jefe > historia > ambiente), anti-repetición, vaciado y panel en headless.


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


func test_guion_completo_y_claves_en_csv(_arbol: SceneTree) -> String:
	# Incluye los presagios y las líneas "tras_final" de la historia (10 más que el guion original de 195) y, desde la v1.3,
	# 5 líneas de VESPER (m3, m4, m5 y dos en m6).
	var esperado: Dictionary = {&"m1": 33, &"m2": 34, &"m3": 34, &"m4": 35, &"m5": 36, &"m6": 38}
	var csv: Dictionary = _cargar_csv()
	if csv.is_empty():
		return "no se pudo leer res://i18n/textos.csv"
	var personajes_validos: Array[StringName] = DatosRadioGuion.nombres_personajes()
	var ids_vistos: Dictionary = {}
	var total: int = 0
	for mision_id: StringName in [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]:
		var lineas: Array[Dictionary] = DatosRadioGuion.lineas_mision(mision_id)
		if lineas.size() != int(esperado[mision_id]):
			return "misión %s tiene %d líneas, esperaba %d" % [mision_id, lineas.size(), int(esperado[mision_id])]
		for entrada: Dictionary in lineas:
			total += 1
			for campo: String in ["id", "personaje", "clave", "evento", "duracion"]:
				if not entrada.has(campo):
					return "falta campo %s en %s" % [campo, str(entrada)]
			var id_linea: StringName = StringName(entrada["id"])
			if ids_vistos.has(id_linea):
				return "id repetido: %s" % id_linea
			ids_vistos[id_linea] = true
			var pers: StringName = StringName(entrada["personaje"])
			if not pers in personajes_validos:
				return "personaje inválido en %s: %s" % [id_linea, pers]
			var clave: String = String(entrada["clave"])
			if not csv.has(clave):
				return "falta clave en textos.csv: %s" % clave
			var textos: Dictionary = csv[clave] as Dictionary
			if String(textos["es"]).is_empty() or String(textos["en"]).is_empty():
				return "traducción vacía en textos.csv para %s" % clave
			var dur: float = float(entrada["duracion"])
			if dur < 3.2 or dur > 4.8:
				return "duración fuera de rango (3.2..4.8) en %s: %f" % [id_linea, dur]
	if total != 210:
		return "total de líneas %d != 210" % total
	for pers: StringName in personajes_validos:
		var clave_nombre: String = String(DatosRadioGuion.personaje(pers)["nombre"])
		if not csv.has(clave_nombre):
			return "falta nombre de personaje en textos.csv: %s" % clave_nombre
	for m_idx: int in range(1, 7):
		var clave_brief: String = "brief_m%d" % m_idx
		if not csv.has(clave_brief):
			return "falta briefing en textos.csv: %s" % clave_brief
		var textos_brief: Dictionary = csv[clave_brief] as Dictionary
		if String(textos_brief["es"]).is_empty() or String(textos_brief["en"]).is_empty():
			return "briefing vacío en textos.csv: %s" % clave_brief
	return ""


func test_retratos_y_personajes(_arbol: SceneTree) -> String:
	var personajes: Array[StringName] = DatosRadioGuion.nombres_personajes()
	if personajes.size() != 8:
		return "esperaba 8 personajes (6 + la voz del registro + VESPER), hay %d" % personajes.size()
	for pers: StringName in personajes:
		var info: Dictionary = DatosRadioGuion.personaje(pers)
		var ruta_n: String = String(info["retrato"])
		var ruta_h: String = String(info["retrato_habla"])
		if not FileAccess.file_exists(ruta_n):
			return "falta retrato normal: %s" % ruta_n
		if not FileAccess.file_exists(ruta_h):
			return "falta retrato hablando: %s" % ruta_h
		if float(info["frecuencia"]) <= 0.0:
			return "frecuencia inválida para %s" % pers
	return ""


func test_encolado_por_evento(_arbol: SceneTree) -> String:
	var mision_prev: StringName = Juego.mision_actual
	var modo_prev: StringName = Juego.modo
	var emitidas: Array[String] = []
	var receptor: Callable = func(_p: StringName, clave: String, _d: float) -> void:
		emitidas.append(clave)
	Radio.linea.connect(receptor)
	Juego.modo = &"campana"
	Juego.mision_actual = &"m1"
	Radio.reiniciar_mision()

	Eventos.tramo_iniciado.emit(0)
	Radio._process(0.02)
	if not "RADIO_M1_001" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó inicio_mision m1_001"
	Radio._process(5.5)
	if not "RADIO_M1_002" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó tramo_tiempo m1_002"

	# Reintento del mismo tramo: no debe repetir m1_001 ni m1_002.
	var prev_count: int = emitidas.size()
	Eventos.tramo_iniciado.emit(0)
	Radio._process(0.02)
	Radio._process(6.0)
	for i: int in range(prev_count, emitidas.size()):
		if emitidas[i] == "RADIO_M1_001" or emitidas[i] == "RADIO_M1_002":
			Radio.linea.disconnect(receptor)
			Juego.mision_actual = mision_prev
			Juego.modo = modo_prev
			return "repitió línea tras reintentar tramo 0: %s" % emitidas[i]

	Radio.vaciar()
	emitidas.clear()
	Eventos.coleccionable.emit(&"nucleo_1")
	# Primero puede sonar el fragmento de archivo del Núcleo y después el comentario de Clara.
	Radio._process(0.02)
	Radio._process(9.0)
	if not "RADIO_M1_015" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó coleccionable m1_015"

	Radio._process(5.0)
	Eventos.secreto_encontrado.emit(&"cueva_cristal")
	Radio._process(0.02)
	if not "RADIO_M1_011" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó secreto m1_011"

	Radio._process(5.0)
	Eventos.rescate.emit(&"orion_9")
	Radio._process(0.02)
	if not "RADIO_M1_014" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó rescate m1_014"

	Radio._process(5.0)
	Eventos.objetivo_cumplido.emit(&"extractores")
	Radio._process(0.02)
	if not "RADIO_M1_016" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó objetivo_cumplido m1_016"

	Radio._process(5.0)
	Eventos.tramo_iniciado.emit(4)
	Radio._process(0.02)
	if not "RADIO_M1_018" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó jefe_aparece m1_018"

	Radio._process(5.0)
	Eventos.jefe_fase.emit(2)
	Radio._process(0.02)
	if not "RADIO_M1_020" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó jefe_fase 2 m1_020"

	Radio._process(5.0)
	Eventos.jugador_muerto.emit()
	Radio._process(0.02)
	if not "RADIO_M1_027" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no disparó jugador_muerto m1_027"

	Radio.decir(&"mateo", "RADIO_M1_003", 3.0, DatosRadioGuion.PRIO_HISTORIA)
	Eventos.mision_terminada.emit({})
	if Radio.pendientes() != 0 or not Radio.activa().is_empty():
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no vació la cola al terminar la misión"
	Juego.mision_actual = &"m1"
	Radio.reiniciar_mision()
	Eventos.mision_terminada.emit({"completada": true})
	Radio._process(0.02)
	if not "RADIO_M1_023" in emitidas:
		Radio.linea.disconnect(receptor)
		Juego.mision_actual = mision_prev
		Juego.modo = modo_prev
		return "no sonó la línea de cierre m1_023"

	Radio.linea.disconnect(receptor)
	Radio.reiniciar_mision()
	Juego.mision_actual = mision_prev
	Juego.modo = modo_prev
	return ""


func test_prioridad_jefe_sobre_historia_y_ambiente(_arbol: SceneTree) -> String:
	Radio.reiniciar_mision()
	var orden: Array[String] = []
	var receptor: Callable = func(_p: StringName, clave: String, _d: float) -> void:
		orden.append(clave)
	Radio.linea.connect(receptor)

	Radio.decir(&"mateo", "RADIO_M1_003", 4.0, DatosRadioGuion.PRIO_HISTORIA)
	Radio._process(0.02)
	Radio.decir(&"clara", "RADIO_M1_015", 3.5, DatosRadioGuion.PRIO_AMBIENTE)
	Radio.decir(&"mendez", "RADIO_M1_008", 3.5, DatosRadioGuion.PRIO_HISTORIA)
	Radio.decir(&"abaco", "RADIO_M2_018", 3.5, DatosRadioGuion.PRIO_JEFE)

	if Radio.pendientes() != 2:
		Radio.linea.disconnect(receptor)
		Radio.reiniciar_mision()
		return "esperaba 2 pendientes tras purgar ambiente por prioridad jefe, hay %d" % Radio.pendientes()

	Radio._process(4.1)
	Radio._process(3.6)
	Radio._process(3.6)
	Radio.linea.disconnect(receptor)
	Radio.reiniciar_mision()

	if orden.size() != 3:
		return "esperaba 3 líneas emitidas, fueron %d (%s)" % [orden.size(), str(orden)]
	if orden[0] != "RADIO_M1_003" or orden[1] != "RADIO_M2_018" or orden[2] != "RADIO_M1_008":
		return "orden de prioridad incorrecto: %s" % str(orden)
	return ""


func test_panel_radio_headless(arbol: SceneTree) -> String:
	Radio.reiniciar_mision()
	var panel: RadioPanel = RadioPanel.new()
	arbol.root.add_child(panel)
	Radio.decir(&"clara", "RADIO_M1_002", 2.0, DatosRadioGuion.PRIO_HISTORIA)
	Radio._process(0.02)
	panel._process(0.5)
	var estaba_visible: bool = panel.visible
	Radio.vaciar()
	panel._process(0.3)
	arbol.root.remove_child(panel)
	panel.free()
	Radio.reiniciar_mision()
	if not estaba_visible:
		return "el panel no se mostró al emitir una línea de radio"
	return ""


## Revisión final (patrón de temporizadores): salir de una misión a mitad (pausa → hangar, R) vacía la cola y las líneas
## programadas de la Radio (si no, sonaban en el menú o al empezar la siguiente); una misión terminada conserva sus
## líneas de cierre (B-009).
func test_salir_a_mitad_vacia_la_radio(arbol: SceneTree) -> String:
	var Base: GDScript = preload("res://tests/test_enemigos.gd")
	var error: String = ""
	var mision: Mision = Base.crear_mision(arbol)
	Radio.decir(&"alondra", "RADIO_PRUEBA_SALIR", 3.0)
	Radio._programadas.append({"tiempo": 30.0, "entrada": {"personaje": &"alondra", "clave": "RADIO_PRUEBA_TARDE", "duracion": 3.0}})
	Base.cerrar(arbol, mision)
	if Radio.pendientes() != 0 or not Radio._programadas.is_empty():
		error = "tras salir a mitad la Radio conserva %d líneas en cola y %d programadas" % [Radio.pendientes(),
			Radio._programadas.size()]
	mision = Base.crear_mision(arbol)
	Radio.reiniciar_mision()
	Radio.decir(&"alondra", "RADIO_PRUEBA_CIERRE", 3.0)
	mision.finalizada = true
	Base.cerrar(arbol, mision)
	if error.is_empty() and Radio.pendientes() == 0:
		error = "una misión terminada pierde sus líneas de cierre al quitarse"
	Radio.reiniciar_mision()
	return error
