extends RefCounted
## v1.3 · Historia que se entiende y campaña en orden (paquete J+L):
## desbloqueo lineal m1 → m6, migración del guardado v4 → v5, rejuego de las superadas, código "juanjose" que las abre todas,
## lanzamiento por argumento sin desbloqueo, diario (se llena y se lee, también desde la pausa), cierres y escenas de hangar
## (se reproducen, se saltan y el flujo las encadena tras los resultados) y longitud máxima de las líneas de combate.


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


func _guardar_estado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "progreso": (Guardado.datos["progreso"] as Dictionary).duplicate(true),
		"modo": Juego.modo}
	Guardado.persistir = false
	return estado


func _restaurar_estado(estado: Dictionary) -> void:
	Guardado.datos["progreso"] = estado["progreso"]
	Guardado.persistir = bool(estado["persistir"])
	Juego.modo = estado["modo"]
	ModoPrueba.olvidar()
	Sonido.parar_musica(0.0)


## Resultado mínimo de una misión de campaña completada.
func _resultado(mision: StringName) -> Dictionary:
	return {"mision": String(mision), "modo": "campana", "completada": true, "dificultad": "normal", "puntaje": 1000,
		"medalla": "bronce", "nucleos": [], "secretos": [], "opcionales": [], "rescates": [], "insignias": []}


func _palabras(texto: String) -> int:
	var n: int = 0
	var letra: RegEx = RegEx.new()
	letra.compile("[\\p{L}\\p{N}]")
	for trozo: String in texto.split(" ", false):
		if letra.search(trozo) != null:
			n += 1
	return n


# --- Campaña lineal -------------------------------------------------------------------------------------------------

func test_desbloqueo_lineal(_arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar_estado()
	var p: Dictionary = Progreso.nuevo()
	Guardado.datos["progreso"] = p
	var error: String = ""
	if not Progreso.mision_desbloqueada(p, &"m1"):
		error = "m1 debe empezar abierta"
	for id: StringName in [&"m2", &"m3", &"m4", &"m5", &"m6"]:
		if error.is_empty() and Progreso.mision_desbloqueada(p, id):
			error = "%s no debe estar abierta en una partida nueva" % id
	if error.is_empty() and Progreso.siguiente_mision(p) != &"m1":
		error = "la siguiente misión de una partida nueva debe ser m1"
	# Completar en orden abre solo la siguiente.
	for i: int in range(DatosCampana.ORDEN.size()):
		if not error.is_empty():
			break
		var id_m: StringName = DatosCampana.ORDEN[i]
		Progreso.registrar(p, _resultado(id_m))
		var sig: StringName = DatosCampana.siguiente(id_m)
		if sig != &"" and not Progreso.mision_desbloqueada(p, sig):
			error = "completar %s no abrió %s" % [id_m, sig]
		elif i + 2 < DatosCampana.ORDEN.size() and Progreso.mision_desbloqueada(p, DatosCampana.ORDEN[i + 2]):
			error = "completar %s abrió de más (%s)" % [id_m, DatosCampana.ORDEN[i + 2]]
	# Arcade y modos extra no abren la campaña.
	if error.is_empty():
		var q: Dictionary = Progreso.nuevo()
		var r_arcade: Dictionary = _resultado(&"m1")
		r_arcade["modo"] = "arcade"
		Progreso.registrar(q, r_arcade)
		if Progreso.mision_desbloqueada(q, &"m2"):
			error = "una corrida arcade no debe abrir la campaña"
	# El selector de campaña sigue la misma regla y empieza en la siguiente misión.
	if error.is_empty():
		var q2: Dictionary = Progreso.nuevo()
		Progreso.registrar(q2, _resultado(&"m1"))
		Guardado.datos["progreso"] = q2
		if not SelectorMision.mision_desbloqueada(q2, &"m2", &"campana") or SelectorMision.mision_desbloqueada(q2, &"m3", &"campana"):
			error = "el selector de campaña no sigue el desbloqueo lineal"
	_restaurar_estado(estado)
	return error


func test_migracion_guardado_v4_a_v5(_arbol: SceneTree) -> String:
	# Guardado v4: el jugador podía elegir cualquier misión y completó m1, m2 y m5 (no m3 ni m4).
	var v4: Dictionary = {"version": 4, "ajustes": {}, "progreso": {"creditos": 500, "misiones": {
		"m1": {"completada": ["normal"]}, "m2": {"completada": ["facil"]}, "m5": {"completada": ["normal"]},
		"m4": {"completada": []}}}}
	var migrado: Dictionary = Guardado.migrar(v4)
	var p: Dictionary = migrado["progreso"]
	if int(migrado["version"]) != Guardado.VERSION or Guardado.VERSION < 5:
		return "la migración no subió a la versión actual (>= 5)"
	if not p.get("misiones_desbloqueadas") is Array:
		return "la migración no creó misiones_desbloqueadas"
	# Queda abierto todo hasta la siguiente a la más avanzada (m5 → m6): no se cierra nada que ya podía jugar en orden.
	var esperadas: Dictionary = {&"m1": true, &"m2": true, &"m3": true, &"m4": true, &"m5": true, &"m6": true}
	for id: StringName in esperadas:
		if Progreso.mision_desbloqueada(p, id) != bool(esperadas[id]):
			return "migración: %s debería quedar %s" % [id, "abierta" if bool(esperadas[id]) else "cerrada"]
	if int(p["creditos"]) != 500:
		return "la migración tocó los créditos"
	# Completó solo m3 (sin m1 ni m2) y trae una ficha dañada: abre m1..m4, cierra m5 y m6, y no da error.
	var raro: Dictionary = Guardado.migrar({"version": 4, "ajustes": {}, "progreso": {"misiones": {
		"m3": {"completada": ["normal"]}, "m2": "roto", "m5": {"medalla": "oro"}}}})
	if str(Progreso.misiones_abiertas(raro["progreso"])) != str([&"m1", &"m2", &"m3", &"m4"]):
		return "con solo m3 completada deben quedar abiertas m1..m4 (abiertas: %s)" % str(Progreso.misiones_abiertas(raro["progreso"]))
	# Un guardado v4 sin nada completado: solo m1.
	var vacio: Dictionary = Guardado.migrar({"version": 4, "ajustes": {}, "progreso": {}})
	if str(Progreso.misiones_abiertas(vacio["progreso"])) != str([&"m1"]):
		return "un guardado v4 vacío debe quedar solo con m1"
	# Guardado v4 cerrado en MODO PRUEBA: se restaura la foto (con su propio desbloqueo), nunca "todo abierto".
	var con_prueba: Dictionary = {"version": 4, "ajustes": {}, "progreso": {"creditos": 999999, "misiones": {},
		DatosCodigoPrueba.CLAVE_FOTO: {"version": 1, "foto": {"creditos": 10, "misiones": {"m1": {"completada": ["normal"]}}}}}}
	var p_prueba: Dictionary = Guardado.migrar(con_prueba)["progreso"]
	if p_prueba.has(DatosCodigoPrueba.CLAVE_FOTO) or int(p_prueba["creditos"]) != 10:
		return "la migración no restauró la foto del modo prueba"
	if str(Progreso.misiones_abiertas(p_prueba)) != str([&"m1", &"m2"]):
		return "la foto migrada debe abrir m1 y m2 (abiertas: %s)" % str(Progreso.misiones_abiertas(p_prueba))
	# Releer un guardado ya v5 no cambia nada (idempotente).
	var otra: Dictionary = Guardado.migrar(migrado.duplicate(true))
	if str((otra["progreso"] as Dictionary)["misiones_desbloqueadas"]) != str(p["misiones_desbloqueadas"]):
		return "migrar dos veces cambió el desbloqueo"
	return ""


func test_rejuego_de_superadas(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar_estado()
	var p: Dictionary = Progreso.nuevo()
	Progreso.registrar(p, _resultado(&"m1"))
	Progreso.registrar(p, _resultado(&"m2"))
	Guardado.datos["progreso"] = p
	var error: String = ""
	# Rejugar m1 y perderla no cierra nada.
	var r_perdida: Dictionary = _resultado(&"m1")
	r_perdida["completada"] = false
	Progreso.registrar(p, r_perdida)
	if not Progreso.mision_desbloqueada(p, &"m2") or not Progreso.mision_desbloqueada(p, &"m3"):
		error = "rejugar una misión superada cerró otras"
	if error.is_empty() and Progreso.siguiente_mision(p) != &"m3":
		error = "la siguiente de la historia debe ser m3"
	# Hangar: solo abiertas, empieza en la siguiente y marca las superadas como rejuego.
	if error.is_empty():
		var hangar: Hangar = Hangar.new()
		arbol.root.add_child(hangar)
		await arbol.process_frame
		var ids: Array[StringName] = []
		for i: int in range(hangar._mision_opt.item_count):
			ids.append(StringName(hangar._mision_opt.get_item_metadata(i)))
		if str(ids) != str([&"m1", &"m2", &"m3"]):
			error = "el hangar debe ofrecer m1, m2 y m3 (ofrece %s)" % str(ids)
		elif StringName(hangar._mision_opt.get_item_metadata(hangar._mision_opt.selected)) != &"m3":
			error = "el hangar debe empezar en la siguiente misión (m3)"
		elif not tr("HANGAR_MISION_REJUEGO").get_slice("%s", 1).strip_edges() in hangar._mision_opt.get_item_text(0):
			error = "la misión superada no se marca como rejuego: %s" % hangar._mision_opt.get_item_text(0)
		var emitida: Array[StringName] = [&""]
		hangar.despegar.connect(func(id: StringName) -> void: emitida[0] = id)
		hangar._mision_opt.select(0)
		hangar._despegar()
		if error.is_empty() and emitida[0] != &"m1":
			error = "Despegar en una misión superada no la lanza (rejuego)"
		arbol.root.remove_child(hangar)
		hangar.free()
	# Selector de misiones completadas: la superada se puede despegar, la bloqueada no.
	if error.is_empty():
		var sel: SelectorMision = SelectorMision.new()
		sel.modo_selector = &"campana"
		arbol.root.add_child(sel)
		await arbol.process_frame
		if sel._mision_sel != &"m3":
			error = "el selector debe abrir en la siguiente misión (m3)"
		sel._elegir_mision(&"m1")
		if error.is_empty() and (sel._btn_despegar.disabled or not tr("SEL_REJUEGO_TXT") in sel._briefing_lbl.text):
			error = "el selector no permite rejugar m1 o no lo explica"
		sel._elegir_mision(&"m4")
		if error.is_empty() and not sel._btn_despegar.disabled:
			error = "el selector deja despegar en m4 bloqueada"
		arbol.root.remove_child(sel)
		sel.free()
	_restaurar_estado(estado)
	return error


func test_codigo_juanjose_abre_todas_y_se_revierte(_arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar_estado()
	var p: Dictionary = Progreso.nuevo()
	Guardado.datos["progreso"] = p
	var error: String = ""
	if not DatosCodigoPrueba.coincide("JuanJose"):
		error = "el código juanjose no coincide"
	if error.is_empty() and not ModoPrueba.activar(null):
		error = "no se activó el modo prueba"
	var activo: Dictionary = Guardado.datos["progreso"]
	for id: StringName in DatosCampana.ORDEN:
		if error.is_empty() and not Progreso.mision_desbloqueada(activo, id):
			error = "con el código, %s debe estar abierta" % id
	if error.is_empty() and Progreso.misiones_abiertas(activo).size() != DatosCampana.ORDEN.size():
		error = "con el código el hangar no ofrecería las 6 misiones"
	ModoPrueba.desactivar(null)
	var despues: Dictionary = Guardado.datos["progreso"]
	if error.is_empty() and (Progreso.mision_desbloqueada(despues, &"m2") or str(Progreso.misiones_abiertas(despues)) != str([&"m1"])):
		error = "al desactivar el código no volvió el desbloqueo de antes"
	_restaurar_estado(estado)
	return error


func test_lanzar_por_argumento_sin_desbloqueo(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar_estado()
	Guardado.datos["progreso"] = Progreso.nuevo()
	Juego.modo = &"campana"
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	await arbol.process_frame
	# Lo que hace --mision=m2 (bot y pruebas): sin pasar por el desbloqueo.
	flujo._lanzar(&"m2")
	var error: String = ""
	if flujo._id != &"m2" or flujo._mision == null or flujo._mision.id_mision != &"m2":
		error = "--mision=m2 no lanza m2 con la campaña sin empezar"
	flujo.queue_free()
	await arbol.process_frame
	await arbol.process_frame
	_restaurar_estado(estado)
	return error


# --- Diario ----------------------------------------------------------------------------------------------------------

func test_diario_se_llena_y_se_lee(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar_estado()
	var csv: Dictionary = _cargar_csv()
	var error: String = ""
	for clave: String in DatosDiario.todas_las_claves():
		if not csv.has(clave) or String((csv[clave] as Dictionary)["es"]).is_empty() or String((csv[clave] as Dictionary)["en"]).is_empty():
			error = "falta en textos.csv (es y en) la clave del diario %s" % clave
			break
	var p: Dictionary = Progreso.nuevo()
	Guardado.datos["progreso"] = p
	if error.is_empty() and DatosDiario.disponibles(p) != 3:
		error = "partida nueva: el diario debe tener prólogo, quién es quién y M1 en curso (tiene %d)" % DatosDiario.disponibles(p)
	if error.is_empty() and (DatosDiario.estado(p, &"m1") != DatosDiario.EN_CURSO or DatosDiario.estado(p, &"m2") != DatosDiario.BLOQUEADA):
		error = "partida nueva: M1 debe estar en curso y M2 bloqueada"
	if error.is_empty() and DatosDiario.entrada_inicial(p) != &"m1":
		error = "el diario debe abrir en la misión en curso"
	# Se llena al avanzar.
	Progreso.registrar(p, _resultado(&"m1"))
	Progreso.registrar(p, _resultado(&"m2"))
	if error.is_empty() and (DatosDiario.estado(p, &"m1") != DatosDiario.LEIDA or DatosDiario.estado(p, &"m3") != DatosDiario.EN_CURSO):
		error = "tras M1 y M2 el diario debe resumirlas y dejar M3 en curso"
	var texto_m1: String = DiarioMision.texto_entrada(p, &"m1")
	if error.is_empty() and not tr("DIARIO_M1_TXT") in texto_m1:
		error = "la entrada de M1 no muestra su resumen"
	if error.is_empty() and not tr("DIARIO_PERSONAJES_KRANE") in DiarioMision.texto_entrada(p, &"personajes"):
		error = "tras M2 el quién es quién debe presentar a Krane"
	if error.is_empty() and tr("DIARIO_PERSONAJES_VESPER") in DiarioMision.texto_entrada(p, &"personajes"):
		error = "VESPER no debe aparecer en el diario antes de M3"
	Progreso.marcar_cinematica_vista(p, &"final")
	if error.is_empty() and DatosDiario.estado(p, &"epilogo") != DatosDiario.LEIDA:
		error = "el epílogo se abre al ver el final"
	# Pantalla (menú): botones solo para lo legible, el foco cambia el texto, Círculo/B vuelve.
	if error.is_empty():
		var diario: DiarioMision = DiarioMision.new()
		arbol.root.add_child(diario)
		await arbol.process_frame
		if diario.entrada_actual() != &"m3":
			error = "la pantalla del diario debe abrir en la misión en curso (m3), abrió %s" % diario.entrada_actual()
		var boton_m1: Button = diario._boton_por_id.get(&"m1") as Button
		if error.is_empty() and boton_m1 == null:
			error = "falta el botón de M1 en el diario"
		elif error.is_empty():
			boton_m1.grab_focus()
			if diario.entrada_actual() != &"m1" or not tr("DIARIO_M1_TXT") in diario._texto_lbl.text:
				error = "enfocar M1 no muestra su resumen"
		if error.is_empty() and diario._boton_por_id.has(&"m5"):
			error = "una misión bloqueada no debe tener botón"
		var volvio: Array[bool] = [false]
		diario.volver.connect(func() -> void: volvio[0] = true)
		var cancelar: InputEventAction = InputEventAction.new()
		cancelar.action = &"ui_cancel"
		cancelar.pressed = true
		Input.parse_input_event(cancelar)
		Input.flush_buffered_events()
		if error.is_empty() and not volvio[0]:
			error = "Círculo/B no cierra el diario"
		arbol.root.remove_child(diario)
		diario.free()
	# Desde la pausa: se abre como capa y al volver el foco queda en su botón.
	if error.is_empty():
		var pausa: Pausa = Pausa.new()
		arbol.root.add_child(pausa)
		await arbol.process_frame
		pausa.abrir(false)
		pausa._btn_diario.pressed.emit()
		await arbol.process_frame
		if pausa._diario == null or not pausa._diario.is_visible_in_tree():
			error = "la pausa no abre el diario"
		else:
			pausa._diario.volver.emit()
			await arbol.process_frame
			if pausa._diario != null or not pausa._btn_diario.has_focus() or not pausa.visible:
				error = "volver del diario debe dejar la pausa abierta con el foco en Diario"
		pausa.cerrar()
		arbol.root.remove_child(pausa)
		pausa.free()
		arbol.paused = false
	_restaurar_estado(estado)
	return error


# --- Cierres y escenas de hangar --------------------------------------------------------------------------------------

func test_cierres_y_hangar_se_reproducen_y_saltan(arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	for id: StringName in DatosCinematicas.ORDEN_ESCENAS + DatosCinematicas.ORDEN_BRIEFINGS:
		var lineas: Array[Dictionary] = DatosCineCampana.lineas(id)
		if lineas.size() < 4:
			return "%s debe contar la historia con al menos 4 líneas" % id
		for linea: Dictionary in lineas:
			if not StringName(linea["personaje"]) in DatosRadioGuion.nombres_personajes():
				return "%s: personaje inválido %s" % [id, linea["personaje"]]
			if not csv.has(String(linea["clave"])):
				return "%s: falta %s en textos.csv" % [id, linea["clave"]]
		# Reproducción completa (manual) y salto.
		for saltar: bool in [false, true]:
			var cine: Cinematica = Cinematica.new()
			cine.forzar_reproduccion = true
			cine.modo_manual = true
			if not cine.configurar(id, true):
				return "no configuró %s" % id
			var fin: Dictionary = {"veces": 0, "saltada": false}
			cine.terminada.connect(func(_cid: StringName, saltada: bool) -> void:
				fin["veces"] = int(fin["veces"]) + 1
				fin["saltada"] = saltada
			)
			arbol.root.add_child(cine)
			if saltar:
				cine.avanzar(1.0)
				cine.saltar()
				cine.saltar()
			else:
				for _p: int in range(ceili(DatosCinematicas.duracion_total(id) / 0.5) + 4):
					if int(fin["veces"]) > 0:
						break
					cine.avanzar(0.5)
			cine.queue_free()
			await arbol.process_frame
			if int(fin["veces"]) != 1 or bool(fin["saltada"]) != saltar:
				return "%s: %s falló (%s)" % [id, "saltar" if saltar else "reproducir", str(fin)]
	Sonido.parar_musica(0.0)
	return ""


func test_flujo_encadena_escenas_tras_la_mision(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar_estado()
	var p: Dictionary = Progreso.nuevo()
	Guardado.datos["progreso"] = p
	Juego.modo = &"campana"
	var error: String = ""
	var pendientes: Array[StringName] = DatosHistoria.escenas_tras_mision(p, &"m3")
	if str(pendientes) != str([&"cierre_m3", &"entreactos", &"hangar_m3"]):
		error = "tras M3 deben venir cierre, entreactos y hangar (vienen %s)" % str(pendientes)
	if error.is_empty():
		var flujo: Flujo = Flujo.new()
		arbol.root.add_child(flujo)
		await arbol.process_frame
		flujo._cines_pendientes = DatosHistoria.escenas_tras_mision(p, &"m1")
		flujo._continuar()
		# En headless cada escena se salta sola: la cadena llega al hangar.
		for _f: int in range(30):
			await arbol.process_frame
			if flujo._hangar != null:
				break
		if flujo._hangar == null:
			error = "tras las escenas de M1 el flujo no llegó al hangar"
		elif not Progreso.cinematica_vista(p, &"cierre_m1") or not Progreso.cinematica_vista(p, &"hangar_m1"):
			error = "el cierre y la escena de hangar de M1 no quedaron vistos"
		elif not DatosHistoria.escenas_tras_mision(p, &"m1").is_empty():
			error = "las escenas ya vistas no deben repetirse al rejugar"
		flujo.queue_free()
		await arbol.process_frame
	_restaurar_estado(estado)
	return error


# --- Radio en combate ---------------------------------------------------------------------------------------------------

func test_lineas_de_combate_cortas(_arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	var claves: Array[String] = []
	for entrada: Dictionary in DatosRadioGuion.todas_las_lineas():
		claves.append(String(entrada["clave"]))
	for entrada_v: Dictionary in DatosRadioGuion.VESPER:
		claves.append(String(entrada_v["clave"]))
	claves.append_array(DatosRadioGuion.claves_variantes())
	for nivel: String in ["NOVATO", "MEDIO", "AS", "ESCAPO", "DERRIBADA"]:
		claves.append("RADIO_PRESA_" + nivel)
	for clave: String in claves:
		if not csv.has(clave):
			return "falta en textos.csv: %s" % clave
		for idioma: String in ["es", "en"]:
			var texto: String = String((csv[clave] as Dictionary)[idioma])
			var n: int = _palabras(texto)
			if n < 2 or n > DatosRadioGuion.PALABRAS_MAX_COMBATE:
				return "línea de combate %s (%s) con %d palabras (máx. %d): %s" % [clave, idioma, n,
					DatosRadioGuion.PALABRAS_MAX_COMBATE, texto]
	return ""


func test_vesper_presente_y_cableable(_arbol: SceneTree) -> String:
	var dichas: int = 0
	for entrada: Dictionary in DatosRadioGuion.todas_las_lineas():
		if StringName(entrada["personaje"]) == &"vesper":
			dichas += 1
	if dichas < 4:
		return "VESPER debe hablar en la campaña (tiene %d líneas)" % dichas
	for id: StringName in [&"vesper_aparece", &"vesper_derribado", &"vesper_huye"]:
		if DatosRadioGuion.buscar_por_id(id).is_empty():
			return "falta la línea cableable %s" % id
	# Eventos.radio con el id la encola (así la cablea el enemigo VESPER).
	var modo_prev: StringName = Juego.modo
	Juego.modo = &"campana"
	Radio.reiniciar_mision()
	var emitidas: Array[String] = []
	var receptor: Callable = func(_p: StringName, clave: String, _d: float) -> void: emitidas.append(clave)
	Radio.linea.connect(receptor)
	Eventos.radio.emit(&"vesper_aparece")
	Radio._process(0.02)
	Radio.linea.disconnect(receptor)
	Radio.reiniciar_mision()
	Juego.modo = modo_prev
	if not "RADIO_VESPER_APARECE" in emitidas:
		return "Eventos.radio(vesper_aparece) no dijo la línea de VESPER"
	# Las señales del enemigo VESPER (aparece, se retira, cae) dicen su línea por la Radio.
	var casos: Array = [[Eventos.vesper_retirada, "RADIO_VESPER_HUYE"], [Eventos.vesper_derribado, "RADIO_VESPER_DERRIBADO"],
		[Eventos.vesper_aparece, "RADIO_VESPER_APARECE"]]
	for caso: Array in casos:
		Juego.modo = &"campana"
		Radio.reiniciar_mision()
		emitidas.clear()
		Radio.linea.connect(receptor)
		(caso[0] as Signal).emit(null)
		Radio._process(0.02)
		Radio.linea.disconnect(receptor)
		Radio.reiniciar_mision()
		Juego.modo = modo_prev
		if not String(caso[1]) in emitidas:
			return "la señal del enemigo VESPER no dijo %s" % caso[1]
	return ""


func test_lineas_habladas_completas(_arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	var personajes: Array[StringName] = DatosRadioGuion.nombres_personajes()
	var lista: Array[Dictionary] = DatosHistoria.lineas_habladas()
	if lista.size() < 300:
		return "lineas_habladas() parece incompleta (%d)" % lista.size()
	var vistas: Dictionary = {}
	for linea: Dictionary in lista:
		var clave: String = String(linea["clave"])
		if not csv.has(clave):
			return "línea hablada sin texto en el CSV: %s" % clave
		if not StringName(linea["personaje"]) in personajes:
			return "línea hablada con personaje inválido: %s (%s)" % [clave, linea["personaje"]]
		vistas[clave] = true
	for clave_req: String in ["BRIEF_M1_01", "CIERRE_M5_03", "HANGAR_M3_01", "RADIO_M6_038", "RADIO_VESPER_HUYE", "RADIO_M1_001_V",
			"CINE_FIN_01", "CINE_POS_E1"]:
		if not vistas.has(clave_req):
			return "lineas_habladas() no incluye %s" % clave_req
	return ""
