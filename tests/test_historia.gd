extends RefCounted
## Pruebas de la historia ampliada: final con gancho, escena poscréditos (normal y con los 30 Núcleos), cadena
## final → créditos → poscréditos, fragmentos de archivo (30, es/en, radio y Galería), variantes de segunda partida y
## guardados viejos sin las claves nuevas.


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


func _claves_de(datos: Dictionary) -> Array[String]:
	var salida: Array[String] = []
	for plano: Dictionary in (datos.get("planos", []) as Array):
		for sub: Dictionary in (plano.get("subtitulos", []) as Array):
			salida.append(String(sub.get("clave", "")))
	return salida


## Progreso con todos los Núcleos de las 6 misiones (o solo `cuantos` misiones completas de 5).
func _progreso_con_nucleos(misiones: int) -> Dictionary:
	var p: Dictionary = Progreso.nuevo()
	for i: int in range(misiones):
		Progreso.registrar(p, {"mision": "m%d" % (i + 1), "modo": "vuelo_libre", "nucleos": [1, 2, 3, 4, 5]})
	return p


# --- Fragmentos de archivo ------------------------------------------------------------------------------------

func test_treinta_fragmentos_en_es_y_en(_arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	var ids: Array[StringName] = DatosArchivo.ids()
	if ids.size() != 30 or DatosArchivo.TOTAL != 30 or DatosCampana.NUCLEOS_POR_MISION * DatosCampana.ORDEN.size() != 30:
		return "debe haber 30 fragmentos (5 por misión), hay %d" % ids.size()
	var vistos: Dictionary = {}
	for id: StringName in ids:
		if not DatosArchivo.existe(id):
			return "%s no se reconoce como fragmento" % String(id)
		var clave: String = DatosArchivo.clave_texto(id)
		if not csv.has(clave):
			return "falta el fragmento %s en textos.csv" % clave
		var fila: Dictionary = csv[clave] as Dictionary
		var es: String = String(fila["es"])
		var en: String = String(fila["en"])
		if es.is_empty() or en.is_empty() or es == en:
			return "fragmento %s sin traducción distinta es/en" % clave
		if es.length() > 150 or en.length() > 150:
			return "fragmento %s demasiado largo (%d / %d caracteres)" % [clave, es.length(), en.length()]
		if vistos.has(es):
			return "fragmento repetido: %s" % clave
		vistos[es] = true
		var d: float = DatosArchivo.duracion_radio(es)
		if d < DatosArchivo.RADIO_BASE or d > DatosArchivo.RADIO_MAX:
			return "duración de radio fuera de rango en %s: %f" % [clave, d]
	if DatosArchivo.existe(&"m7_1") or DatosArchivo.existe(&"m1_6") or DatosArchivo.existe(&"m1_0") or DatosArchivo.existe(&"vector0"):
		return "existe() acepta ids que no son fragmentos"
	return ""


func test_claves_de_historia_en_csv(_arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	var claves: Array[String] = ["RADIO_NOMBRE_REGISTRO", "GAL_CAT_ARCHIVO", "ARCH_NOMBRE", "ARCH_NUEVO", "ARCH_SIN_RECUPERAR",
		"ARCH_BLOQUEADO_TXT", "ARCH_ORIGEN", "ARCH_FINAL_NOMBRE", "ARCH_FINAL_TXT", "ARCH_FINAL_BLOQ", "ARCH_FINAL_PROGRESO",
		"CINE_POS_AMPLIADA_OK", "CINE_POS_AMPLIADA_BLOQ"]
	for mision: StringName in DatosArchivo.MISIONES:
		for linea: Dictionary in DatosRadioGuion.lineas_mision(mision):
			claves.append(String(linea["clave"]))
	for linea_id: Variant in DatosRadioGuion.VARIANTES_TRAS_FINAL:
		claves.append(String(DatosRadioGuion.variante_tras_final(StringName(linea_id))["clave"]))
	for clave: String in claves:
		if not csv.has(clave):
			return "falta clave en textos.csv: %s" % clave
		var fila: Dictionary = csv[clave] as Dictionary
		if String(fila["es"]).is_empty() or String(fila["en"]).is_empty():
			return "traducción vacía: %s" % clave
	for linea_id: Variant in DatosRadioGuion.VARIANTES_TRAS_FINAL:
		if DatosRadioGuion.buscar_por_id(StringName(linea_id)).is_empty():
			return "la variante apunta a una línea que no existe: %s" % String(linea_id)
	return ""


# --- Persistencia y guardados viejos ---------------------------------------------------------------------------

func test_guardado_viejo_sin_claves_nuevas(_arbol: SceneTree) -> String:
	# Un guardado anterior a la historia ampliada: ni fragmentos_leidos, ni final_verdadero_visto, ni cinemáticas.
	var viejo: Variant = JSON.parse_string('{"creditos": 250, "misiones": {"m1": {"completada": ["normal"], "nucleos": [true, false, true, false, false]}}}')
	if not viejo is Dictionary:
		return "no se pudo armar el guardado viejo"
	var p: Dictionary = Progreso.normalizar(viejo as Dictionary)
	if not p.get("fragmentos_leidos") is Array or not (p["fragmentos_leidos"] as Array).is_empty():
		return "normalizar no deja fragmentos_leidos vacío"
	if not p.get("final_verdadero_visto") is bool or bool(p["final_verdadero_visto"]):
		return "normalizar no deja final_verdadero_visto en false"
	if Progreso.tras_final(p) or Progreso.final_verdadero_disponible(p) or Progreso.final_verdadero_visto(p):
		return "un guardado viejo no debe contar como final visto ni con 30 Núcleos"
	if not Progreso.fragmento_disponible(p, &"m1_1") or Progreso.fragmento_disponible(p, &"m1_2") or Progreso.fragmento_disponible(p, &"m2_1"):
		return "los fragmentos disponibles deben seguir a los Núcleos recogidos (m1: 1 y 3)"
	if not Progreso.fragmento_disponible(p, &"m1_3") or Progreso.nucleos_campana(p) != 2:
		return "nucleos_campana debe contar 2 Núcleos"
	if Progreso.fragmentos_sin_leer(p) != 2:
		return "debe haber 2 fragmentos sin leer"
	# Tipos rotos: no deben fallar.
	var roto: Dictionary = {"fragmentos_leidos": "x", "final_verdadero_visto": 3, "misiones": {"m1": {"nucleos": "no"}}}
	Progreso.normalizar(roto)
	if not roto["fragmentos_leidos"] is Array or not roto["final_verdadero_visto"] is bool:
		return "normalizar no corrige tipos rotos de las claves nuevas"
	# Diccionarios mínimos sin normalizar tampoco deben fallar.
	var vacio: Dictionary = {}
	if Progreso.tras_final(vacio) or Progreso.nucleos_campana(vacio) != 0 or Progreso.fragmento_disponible(vacio, &"m1_1") \
			or Progreso.fragmento_leido(vacio, &"m1_1") or Progreso.final_verdadero_visto(vacio):
		return "un progreso vacío debe tratarse como sin historia vista"
	if not Progreso.marcar_fragmento_leido(vacio, &"m1_1") or Progreso.marcar_fragmento_leido(vacio, &"m1_1"):
		return "marcar_fragmento_leido debe devolver true solo la primera vez"
	if Progreso.marcar_fragmento_leido(vacio, &"vector0") or Progreso.marcar_fragmento_leido(vacio, &"m9_9"):
		return "no se pueden marcar ids que no son fragmentos"
	return ""


func test_final_verdadero_con_30_nucleos(_arbol: SceneTree) -> String:
	var p29: Dictionary = _progreso_con_nucleos(5)
	Progreso.marcar_nucleo(p29, &"m6", 1)
	Progreso.marcar_nucleo(p29, &"m6", 2)
	Progreso.marcar_nucleo(p29, &"m6", 3)
	Progreso.marcar_nucleo(p29, &"m6", 4)
	if Progreso.nucleos_campana(p29) != 29 or Progreso.final_verdadero_disponible(p29):
		return "con 29 Núcleos no se debe abrir el final verdadero (%d)" % Progreso.nucleos_campana(p29)
	Progreso.marcar_nucleo(p29, &"m6", 5)
	if not Progreso.final_verdadero_disponible(p29):
		return "con los 30 Núcleos debe abrirse el final verdadero"
	# Un Núcleo de una misión de prueba no cuenta para los 30.
	var pf: Dictionary = _progreso_con_nucleos(5)
	Progreso.marcar_nucleo(pf, &"prueba", 1)
	if Progreso.final_verdadero_disponible(pf):
		return "los Núcleos de otras misiones no deben contar"
	if Progreso.final_verdadero_visto(p29) or not Progreso.marcar_final_verdadero_visto(p29) or Progreso.marcar_final_verdadero_visto(p29):
		return "marcar_final_verdadero_visto debe ser idempotente"
	# Sobrevive a un guardado completo (JSON de ida y vuelta).
	var vuelta: Variant = JSON.parse_string(JSON.stringify(p29))
	var p: Dictionary = Progreso.normalizar(vuelta as Dictionary)
	if not Progreso.final_verdadero_visto(p) or not Progreso.final_verdadero_disponible(p):
		return "el final verdadero no sobrevive al JSON del guardado"
	return ""


# --- Cadena final -> créditos -> poscréditos -------------------------------------------------------------------

func _cadena(arbol: SceneTree, progreso: Dictionary, esperada_completa: bool) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	var modo_antes: StringName = Juego.modo
	Guardado.persistir = false
	Guardado.datos["progreso"] = progreso
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	var error: String = ""
	Juego.modo = &"campana"
	flujo._cine_tras_resultados = &"final"
	flujo._continuar()
	await arbol.process_frame
	await arbol.process_frame
	if not Progreso.cinematica_vista(progreso, &"final"):
		error = "el final no quedó marcado como visto"
	elif flujo._creditos == null:
		error = "tras el final no se abrieron los créditos"
	else:
		# Cerrar los créditos lleva a la escena poscréditos (no directo al menú).
		flujo._creditos.volver.emit()
		var cine: Cinematica = flujo._cinematica
		if cine == null or cine.id_cinematica != &"poscreditos":
			error = "tras los créditos no arrancó la escena poscréditos"
		elif cine.completa != esperada_completa:
			error = "versión de poscréditos incorrecta (completa=%s, esperaba %s)" % [cine.completa, esperada_completa]
		else:
			await arbol.process_frame
			await arbol.process_frame
			if not Progreso.cinematica_vista(progreso, &"poscreditos"):
				error = "poscréditos no quedó marcada como vista"
			elif Progreso.final_verdadero_visto(progreso) != esperada_completa:
				error = "final_verdadero_visto incorrecto tras poscréditos"
			elif flujo._menu == null:
				error = "tras poscréditos debe volver el menú principal"
	flujo.queue_free()
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Juego.modo = modo_antes
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func test_cadena_final_creditos_poscreditos(arbol: SceneTree) -> String:
	return await _cadena(arbol, _progreso_con_nucleos(3), false)


func test_cadena_con_30_nucleos_version_ampliada(arbol: SceneTree) -> String:
	return await _cadena(arbol, _progreso_con_nucleos(6), true)


func test_creditos_desde_el_menu_vuelven_al_menu(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	flujo._abrir_creditos()
	var error: String = ""
	if flujo._creditos == null:
		error = "no abrió los créditos"
	else:
		flujo._creditos.volver.emit()
		if flujo._cinematica != null or flujo._menu == null:
			error = "los créditos del menú no deben llevar a poscréditos"
	flujo.queue_free()
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


# --- Selector de cinemáticas y Galería -------------------------------------------------------------------------

func test_selector_poscreditos_rejugable_y_pista(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var p: Dictionary = _progreso_con_nucleos(2)
	Guardado.datos["progreso"] = p
	var sel: SelectorCinematicas = SelectorCinematicas.new()
	arbol.root.add_child(sel)
	var error: String = ""
	var boton: Button = sel._botones_por_id.get(&"poscreditos") as Button
	if boton == null:
		error = "el selector no lista la escena poscréditos"
	elif not boton.disabled:
		error = "poscréditos sin ver debe estar bloqueada"
	sel.queue_free()
	await arbol.process_frame
	if error.is_empty():
		Progreso.marcar_cinematica_vista(p, &"poscreditos")
		var sel2: SelectorCinematicas = SelectorCinematicas.new()
		arbol.root.add_child(sel2)
		var boton2: Button = sel2._botones_por_id[&"poscreditos"] as Button
		if boton2.disabled:
			error = "poscréditos vista debe poder rejugarse desde el selector"
		else:
			sel2._mostrar_info(&"poscreditos")
			if not sel2._extra_lbl.visible or not "???" in sel2._extra_lbl.text or not "10/30" in sel2._extra_lbl.text:
				error = "con 10 Núcleos el selector debe insinuar la versión ampliada con ??? y 10/30 (%s)" % sel2._extra_lbl.text
		sel2.queue_free()
		await arbol.process_frame
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func test_galeria_archivo(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var p: Dictionary = Progreso.nuevo()
	Progreso.marcar_nucleo(p, &"m1", 2)
	Progreso.marcar_nucleo(p, &"m3", 5)
	Guardado.datos["progreso"] = p
	var gal: Galeria = Galeria.new()
	arbol.root.add_child(gal)
	var error: String = ""
	gal._cambiar_categoria(&"archivo")
	if gal._lista_btns.size() != 31:
		error = "el Archivo debe listar 30 fragmentos + la entrada final, hay %d" % gal._lista_btns.size()
	elif not "🔒" in gal._lista_btns[0].text or "🔒" in gal._lista_btns[1].text:
		error = "solo los fragmentos con Núcleo recogido deben estar abiertos"
	elif gal._lista_btns[30].text != "🔒 ???":
		error = "la entrada final debe insinuarse como ??? (%s)" % gal._lista_btns[30].text
	else:
		gal._mostrar_ficha(&"vector0")
		if gal._lore_lbl.text != gal.tr("ARCH_FINAL_BLOQ") or gal._nombre_lbl.text != "🔒 ???":
			error = "la entrada final bloqueada debe mostrar ??? y cómo abrirla (%s)" % gal._lore_lbl.text
		gal._mostrar_ficha(&"m1_2")
		if error.is_empty() and (gal._lore_lbl.text.is_empty() or gal._lore_lbl.text == "ARCH_M1_2"):
			error = "el fragmento recogido no muestra su texto"
		elif not Progreso.fragmento_leido(p, &"m1_2"):
			error = "leer un fragmento en la Galería debe marcarlo como leído"
		elif "NUEVO" in gal._lista_btns[1].text or "NEW" in gal._lista_btns[1].text:
			error = "tras leerlo, el fragmento no debe seguir marcado como nuevo"
		else:
			gal._mostrar_ficha(&"m1_1")
			if not "🔒" in gal._nombre_lbl.text:
				error = "un fragmento sin recoger debe verse bloqueado"
	gal.queue_free()
	await arbol.process_frame
	if error.is_empty():
		# Con los 30 Núcleos la entrada final se abre sin destripar nada.
		Guardado.datos["progreso"] = _progreso_con_nucleos(6)
		var gal2: Galeria = Galeria.new()
		arbol.root.add_child(gal2)
		gal2._cambiar_categoria(&"archivo")
		if "🔒" in gal2._lista_btns[30].text or "🔒" in gal2._lista_btns[0].text:
			error = "con 30 Núcleos todo el Archivo debe estar abierto"
		gal2.queue_free()
		await arbol.process_frame
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


# --- Radio: fragmentos, presagios y segunda partida --------------------------------------------------------------

func _emitidas_de(_arbol: SceneTree, progreso: Dictionary, accion: Callable) -> Array[String]:
	var emitidas: Array[String] = []
	var receptor: Callable = func(_p: StringName, clave: String, _d: float) -> void:
		emitidas.append(clave)
	Radio.linea.connect(receptor)
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	var modo_antes: StringName = Juego.modo
	var mision_antes: StringName = Juego.mision_actual
	Guardado.persistir = false
	Guardado.datos["progreso"] = progreso
	Juego.modo = &"campana"
	Juego.mision_actual = &"m1"
	Radio.reiniciar_mision()
	accion.call()
	Radio.linea.disconnect(receptor)
	Radio.reiniciar_mision()
	Juego.modo = modo_antes
	Juego.mision_actual = mision_antes
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return emitidas


func test_radio_variantes_tras_final(arbol: SceneTree) -> String:
	var abrir: Callable = func() -> void:
		Eventos.tramo_iniciado.emit(0)
		Radio._process(0.02)
		Radio._process(40.0)
	var sin_final: Array[String] = _emitidas_de(arbol, Progreso.nuevo(), abrir)
	if not "RADIO_M1_001" in sin_final or "RADIO_M1_001_V" in sin_final:
		return "sin el final visto debe sonar la línea original de M1: %s" % str(sin_final)
	if "RADIO_M1_033" in sin_final:
		return "la línea extra tras_final no debe sonar sin haber visto el final"
	var visto: Dictionary = Progreso.nuevo()
	Progreso.marcar_cinematica_vista(visto, &"final")
	var con_final: Array[String] = _emitidas_de(arbol, visto, abrir)
	if not "RADIO_M1_001_V" in con_final or "RADIO_M1_001" in con_final:
		return "tras el final debe sonar la variante de M1_001: %s" % str(con_final)
	# La línea extra solo salta con el final visto (tiempo suficiente en el tramo 0).
	var largo: Callable = func() -> void:
		Eventos.tramo_iniciado.emit(0)
		for _i: int in range(12):
			Radio._process(5.0)
	var extra: Array[String] = _emitidas_de(arbol, visto, largo)
	if not "RADIO_M1_033" in extra:
		return "tras el final debe sonar la línea extra M1_033: %s" % str(extra)
	var sin_extra: Array[String] = _emitidas_de(arbol, Progreso.nuevo(), largo)
	if "RADIO_M1_033" in sin_extra or "RADIO_M1_001_V" in sin_extra:
		return "sin el final visto no debe sonar nada de la segunda partida: %s" % str(sin_extra)
	return ""


func test_radio_lee_fragmento_al_recoger(arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var recoger: Callable = func() -> void:
		Eventos.coleccionable.emit(&"nucleo_3")
		Radio._process(0.02)
		Radio._process(9.0)
	var primera: Array[String] = _emitidas_de(arbol, p, recoger)
	if not "ARCH_M1_3" in primera:
		return "al recoger el Núcleo 3 de M1 debe sonar su fragmento: %s" % str(primera)
	if not Progreso.fragmento_leido(p, &"m1_3"):
		return "el fragmento que sonó debe quedar marcado como leído"
	var segunda: Array[String] = _emitidas_de(arbol, p, recoger)
	if "ARCH_M1_3" in segunda:
		return "un fragmento ya leído no debe repetirse por radio"
	var otra_mision: Callable = func() -> void:
		Juego.mision_actual = &"m5"
		Eventos.coleccionable.emit(&"nucleo_5")
		Radio._process(0.02)
	var q: Dictionary = Progreso.nuevo()
	var en_m5: Array[String] = _emitidas_de(arbol, q, otra_mision)
	if not "ARCH_M5_5" in en_m5:
		return "el fragmento debe seguir a la misión actual: %s" % str(en_m5)
	return ""
