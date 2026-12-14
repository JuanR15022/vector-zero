extends RefCounted
## Pruebas de la fase 6B (cinemáticas y briefings en headless): carga de guiones, movimiento de cámara,
## claves en textos.csv, reproducción manual completa con emisión de terminada, saltar idempotente y auto-salto,
## progreso de vistas + SelectorCinematicas y ausencia de nodos huérfanos.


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


func test_datos_y_claves_csv(_arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	if csv.is_empty():
		return "no se pudo leer res://i18n/textos.csv"
	# v1.4: la intro es la cinemática inicial ampliada (prólogo + despegue); su estructura se mide en test_intro_*.
	var dur_intro: float = DatosCinematicas.duracion_total(&"intro")
	if dur_intro < 75.0 or dur_intro > 100.0:
		return "la intro debe durar entre 75 y 100 s (dura %.1f)" % dur_intro
	if not is_equal_approx(DatosCinematicas.duracion_total(&"entreactos"), 45.0):
		return "entreactos debe durar 45 s"
	if not is_equal_approx(DatosCinematicas.duracion_total(&"final"), 55.0):
		return "final debe durar 55 s"

	for id: StringName in DatosCinematicas.ORDEN_TODAS:
		var datos: Dictionary = DatosCinematicas.obtener(id)
		if datos.is_empty():
			return "cinemática vacía: %s" % String(id)
		var planos: Array = datos.get("planos", []) as Array
		if planos.is_empty():
			return "cinemática sin planos: %s" % String(id)
		for i: int in range(planos.size()):
			var cam: Dictionary = (planos[i] as Dictionary).get("camara", {}) as Dictionary
			var puntos: Array = cam.get("pos", []) as Array
			if puntos.size() < 2 or (puntos[0] as Vector3).distance_to(puntos[puntos.size() - 1] as Vector3) < 0.5:
				return "cámara estática en %s plano %d" % [String(id), i]
		for clave: String in DatosCinematicas.claves_texto(id):
			if not csv.has(clave):
				return "falta clave en textos.csv (%s): %s" % [String(id), clave]
			var fila: Dictionary = csv[clave] as Dictionary
			if String(fila["es"]).is_empty() or String(fila["en"]).is_empty():
				return "traducción vacía en textos.csv: %s" % clave

	var patron: RegEx = RegEx.new()
	if patron.compile(r'(?:tr|TranslationServer\.translate)\(\s*"([A-Za-z0-9_]+)"\s*\)') != OK:
		return "error compilando regex de tr"
	for archivo: String in DirAccess.get_files_at("res://src/cine"):
		if not archivo.ends_with(".gd"):
			continue
		var ruta: String = "res://src/cine/" + archivo
		var texto: String = FileAccess.get_file_as_string(ruta)
		for m: RegExMatch in patron.search_all(texto):
			var clave_ui: String = m.get_string(1)
			if not csv.has(clave_ui):
				return "%s usa clave ausente en textos.csv: %s" % [ruta, clave_ui]
	return ""


func test_reproducir_todas_en_headless(arbol: SceneTree) -> String:
	for id: StringName in DatosCinematicas.ORDEN_TODAS:
		var cine: Cinematica = Cinematica.new()
		cine.forzar_reproduccion = true
		cine.modo_manual = true
		if not cine.configurar(id, false):
			return "no configuró %s" % String(id)
		var estado: Dictionary = {"emitida": false, "saltada": true, "id": &""}
		cine.terminada.connect(func(cid: StringName, saltada: bool) -> void:
			estado["emitida"] = true
			estado["saltada"] = saltada
			estado["id"] = cid
		)
		arbol.root.add_child(cine)
		var pos_ini: Vector3 = cine._camara.global_position
		var dur: float = DatosCinematicas.duracion_total(id)
		var pasos: int = ceili(dur / 0.5) + 4
		for _p: int in range(pasos):
			if bool(estado["emitida"]):
				break
			cine.avanzar(0.5)
		var pos_fin: Vector3 = cine._camara.global_position
		cine.queue_free()
		await arbol.process_frame
		if not bool(estado["emitida"]):
			return "%s no emitió terminada al avanzar hasta el final" % String(id)
		if bool(estado["saltada"]):
			return "%s marcó saltada=true al reproducirse completa" % String(id)
		if StringName(estado["id"]) != id:
			return "id incorrecto en terminada: %s" % String(estado["id"])
		if pos_ini.distance_to(pos_fin) < 0.1 and not DatosCinematicas.es_briefing(id):
			return "la cámara no se movió en %s" % String(id)
		if Efectos.mundo != null:
			return "Efectos.mundo no quedó limpio tras liberar %s" % String(id)
	Sonido.parar_musica(0.0)
	return ""


func test_saltar_y_auto_salto_headless(arbol: SceneTree) -> String:
	# 1) Auto-salto en headless sin forzar_reproduccion (duración 0).
	var auto_cine: Cinematica = Cinematica.new()
	auto_cine.configurar(&"intro", false)
	var cont_auto: Dictionary = {"veces": 0, "saltada": false}
	auto_cine.terminada.connect(func(_cid: StringName, saltada: bool) -> void:
		cont_auto["veces"] = int(cont_auto["veces"]) + 1
		cont_auto["saltada"] = saltada
	)
	arbol.root.add_child(auto_cine)
	await arbol.process_frame
	auto_cine.queue_free()
	await arbol.process_frame
	if int(cont_auto["veces"]) != 1 or not bool(cont_auto["saltada"]):
		return "auto-salto en headless falló: %s" % str(cont_auto)

	# 2) Saltar manual idempotente.
	var manual_cine: Cinematica = Cinematica.new()
	manual_cine.forzar_reproduccion = true
	manual_cine.modo_manual = true
	manual_cine.configurar(&"entreactos", true)
	var cont_man: Dictionary = {"veces": 0, "saltada": false}
	manual_cine.terminada.connect(func(_cid: StringName, saltada: bool) -> void:
		cont_man["veces"] = int(cont_man["veces"]) + 1
		cont_man["saltada"] = saltada
	)
	arbol.root.add_child(manual_cine)
	manual_cine.avanzar(1.0)
	manual_cine.saltar()
	manual_cine.saltar()
	manual_cine.queue_free()
	await arbol.process_frame
	if int(cont_man["veces"]) != 1 or not bool(cont_man["saltada"]):
		return "saltar() no fue idempotente o no marcó saltada: %s" % str(cont_man)
	Sonido.parar_musica(0.0)
	return ""


func test_progreso_vistas_y_selector(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false

	var p: Dictionary = Progreso.nuevo()
	if Progreso.cinematica_vista(p, &"intro"):
		Guardado.datos["progreso"] = copia
		Guardado.persistir = persistir
		return "intro no debe empezar vista"
	if not Progreso.marcar_cinematica_vista(p, &"intro"):
		Guardado.datos["progreso"] = copia
		Guardado.persistir = persistir
		return "marcar_cinematica_vista debe devolver true la primera vez"
	if Progreso.marcar_cinematica_vista(p, &"intro"):
		Guardado.datos["progreso"] = copia
		Guardado.persistir = persistir
		return "marcar_cinematica_vista no debe repetirse"

	var sin_clave: Dictionary = {"creditos": 100}
	Progreso.normalizar(sin_clave)
	if not sin_clave.get("cinematicas_vistas") is Array:
		Guardado.datos["progreso"] = copia
		Guardado.persistir = persistir
		return "normalizar no completó cinematicas_vistas"

	Guardado.datos["progreso"] = p
	var sel: SelectorCinematicas = SelectorCinematicas.new()
	arbol.root.add_child(sel)
	var btn_intro: Button = sel._botones_por_id[&"intro"] as Button
	var btn_final: Button = sel._botones_por_id[&"final"] as Button
	var err: String = ""
	if btn_intro.disabled:
		err = "intro vista quedó deshabilitada en SelectorCinematicas"
	elif not btn_final.disabled:
		err = "final no vista quedó habilitada en SelectorCinematicas"
	sel.queue_free()
	await arbol.process_frame
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return err


func test_sin_nodos_huerfanos(arbol: SceneTree) -> String:
	await arbol.process_frame
	var antes: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var cine: Cinematica = Cinematica.new()
	cine.forzar_reproduccion = true
	cine.modo_manual = true
	cine.configurar(&"final", false)
	arbol.root.add_child(cine)
	cine.ir_a_tiempo(15.0)
	cine.ir_a_tiempo(35.0)
	cine.saltar()
	cine.queue_free()

	var sel: SelectorCinematicas = SelectorCinematicas.new()
	arbol.root.add_child(sel)
	sel.queue_free()

	await arbol.process_frame
	await arbol.process_frame
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	var despues: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if despues > antes:
		return "quedaron nodos huérfanos (%d -> %d)" % [antes, despues]
	return ""


# --- v1.4 · Cinemática inicial (prólogo + despegue) ---------------------------------------------------------------

func _planos_intro() -> Array:
	return DatosCinematicas.obtener(&"intro").get("planos", []) as Array


## Presenta quién eres, el mundo y la amenaza con planos de cámara que se mueven, y no adelanta ningún giro.
func test_intro_presenta_sin_revelar(_arbol: SceneTree) -> String:
	var csv: Dictionary = _cargar_csv()
	var planos: Array = _planos_intro()
	if planos.size() != 9:
		return "la intro debe tener 9 planos (4 de prólogo + 5 de despegue); tiene %d" % planos.size()
	if DatosCinematicas.ORDEN_HISTORIA[0] != &"intro" or DatosCinematicas.ORDEN_TODAS[0] != &"intro":
		return "la intro debe ser la primera cinemática de la historia y del selector"
	if String((planos[0] as Dictionary).get("rotulo", "")) != "CINE_INTRO_TIT":
		return "el primer plano lleva el título"
	var entornos: Dictionary = {}
	var escenarios: Dictionary = {}
	var texto_es: String = ""
	var texto_en: String = ""
	var hablantes: Dictionary = {}
	for i: int in range(planos.size()):
		var plano: Dictionary = planos[i] as Dictionary
		entornos[plano["entorno"]] = true
		escenarios[plano["escenario"]] = true
		var cam: Dictionary = plano["camara"] as Dictionary
		var pos: Array = cam["pos"] as Array
		var fov: Array = cam["fov"] as Array
		if pos.size() < 3 or (pos[0] as Vector3).distance_to(pos[pos.size() - 1] as Vector3) < 8.0:
			return "el plano %d necesita un movimiento de cámara de verdad (3 puntos, más de 8 m)" % (i + 1)
		if (cam["mirar"] as Array).size() < 2 or is_equal_approx(float(fov[0]), float(fov[fov.size() - 1])):
			return "el plano %d debe mover la mirada y el zoom" % (i + 1)
		if (plano["actores"] as Array).is_empty():
			return "el plano %d no tiene nada que mirar" % (i + 1)
		if float(plano["duracion"]) < 6.0 or float(plano["duracion"]) > 14.0:
			return "el plano %d dura %.1f s (ritmo: entre 6 y 14)" % [i + 1, float(plano["duracion"])]
		for sub_v: Variant in (plano["subtitulos"] as Array):
			var sub: Dictionary = sub_v as Dictionary
			hablantes[sub["personaje"]] = true
			for campo: String in ["clave", "clave_tras_final"]:
				if not sub.has(campo):
					continue
				var clave: String = String(sub[campo])
				if not csv.has(clave):
					return "falta %s en textos.csv" % clave
				texto_es += " " + String((csv[clave] as Dictionary)["es"])
				texto_en += " " + String((csv[clave] as Dictionary)["en"])
	if entornos.size() < 3 or escenarios.size() < 5:
		return "la intro debe pasar por varios lugares (%d entornos, %d escenarios)" % [entornos.size(), escenarios.size()]
	for quien: StringName in [&"mateo", &"clara", &"mendez"]:
		if not hablantes.has(quien):
			return "en la intro debe hablar %s" % quien
	# Quién eres, dónde estás, qué vuelas y a qué te enfrentas.
	for dato: String in ["Helión", "Mateo Vega", "piloto de pruebas", "Faro", "Albatros", "Forja Silente", "Vesta-4"]:
		if not texto_es.contains(dato):
			return "la intro no presenta \"%s\"" % dato
	for dato_en: String in ["Mateo Vega", "test pilot", "Albatros", "Silent Forge"]:
		if not texto_en.contains(dato_en):
			return "la intro en inglés no presenta \"%s\"" % dato_en
	# Nada de giros: ni la IA, ni la Operación Alba, ni el límite, ni Krane, ni VESPER.
	for giro: String in ["ÁBACO", "ABACO", "Operación", "Operation", "límite", "limit", "Krane", "VESPER", "Vesper", "Fundadores", "Founders", "Consejo", "Council"]:
		if texto_es.contains(giro) or texto_en.contains(giro):
			return "la intro no debe adelantar \"%s\"" % giro
	# Deja preguntas abiertas (lo dice el propio guion).
	if not texto_es.contains("Nadie sabe") or not texto_es.contains("no lo entiende"):
		return "la intro debe dejar abiertas sus dos preguntas (quién manda a la Forja y qué es ese motor)"
	return ""


## Cada línea tiene voz y cabe entera en su subtítulo: con audio de verdad la intro dura lo mismo que en los datos.
func test_intro_voces_y_ritmo(_arbol: SceneTree) -> String:
	var planos: Array = _planos_intro()
	var duraciones: Dictionary = {}
	var lineas: int = 0
	for i: int in range(planos.size()):
		var plano: Dictionary = planos[i] as Dictionary
		var fin_previo: float = 0.0
		for sub_v: Variant in (plano["subtitulos"] as Array):
			var sub: Dictionary = sub_v as Dictionary
			lineas += 1
			var t0: float = float(sub["t0"])
			var t1: float = float(sub["t1"])
			if t0 < fin_previo or t1 > float(plano["duracion"]):
				return "plano %d: los subtítulos se pisan o se salen del plano" % (i + 1)
			fin_previo = t1
			for campo: String in ["clave", "clave_tras_final"]:
				if not sub.has(campo):
					continue
				var clave: String = String(sub[campo])
				var audio: AudioStream = DatosVoces.cargar(clave)
				if audio == null:
					return "falta la voz de %s (py -3.13 tools/voces/generar_voces.py)" % clave
				duraciones[clave] = audio.get_length()
				if t1 - t0 < audio.get_length() + DatosVoces.COLA_CINE - 0.01:
					return "%s: su voz dura %.2f s y el subtítulo solo %.2f (ajusta \"dur\")" % [clave, audio.get_length(), t1 - t0]
				if t1 - t0 > audio.get_length() + 1.2:
					return "%s: el subtítulo se queda %.1f s de más tras la voz" % [clave, t1 - t0 - audio.get_length()]
	if lineas != 16:
		return "la intro debe tener 16 líneas habladas (tiene %d)" % lineas
	var total: float = DatosCinematicas.duracion_total(&"intro")
	for tras_final: bool in [false, true]:
		var ajustado: float = 0.0
		for plano_v: Variant in DatosVoces.ajustar_planos(planos, duraciones, tras_final):
			ajustado += float((plano_v as Dictionary)["duracion"])
		if absf(ajustado - total) > 0.05:
			return "con voces la intro no debe alargarse (%.2f s frente a %.2f)" % [ajustado, total]
	# El despegue (desde la alarma) cabe en su pista de música.
	var despegue: float = 0.0
	for i: int in range(DatosCinematicas.INTRO_PLANO_ALARMA, planos.size()):
		despegue += float((planos[i] as Dictionary)["duracion"])
	if despegue > DatosCinematicas.INTRO_PISTA_ALARMA + 1.5:
		return "el despegue dura %.1f s y su música %.0f" % [despegue, DatosCinematicas.INTRO_PISTA_ALARMA]
	return ""


## Se reproduce entera con su música (tema del menú en el prólogo, pista de alarma en el despegue), lanza sus voces,
## pasa por los 9 planos y se puede saltar en cualquier momento.
func test_intro_musica_planos_y_salto(arbol: SceneTree) -> String:
	var simuladas: bool = Sonido.voces_simuladas
	Sonido.voces_simuladas = true
	Sonido.parar_musica(0.0)
	var error: String = ""
	var cine: Cinematica = Cinematica.new()
	cine.forzar_reproduccion = true
	cine.configurar(&"intro", false)
	var vistos: Array[int] = []
	var fin: Dictionary = {"veces": 0, "saltada": false}
	cine.plano_cambiado.connect(func(indice: int) -> void: vistos.append(indice))
	cine.terminada.connect(func(_id: StringName, saltada: bool) -> void:
		fin["veces"] = int(fin["veces"]) + 1
		fin["saltada"] = saltada
	)
	arbol.root.add_child(cine)
	await arbol.process_frame
	if Sonido.pista_actual != &"menu":
		error = "el prólogo debe sonar con el tema del menú (suena %s)" % Sonido.pista_actual
	var planos: Array = cine._planos
	var voces: Dictionary = {}
	var t: float = 0.0
	var alarma: float = 0.0
	for i: int in range(DatosCinematicas.INTRO_PLANO_ALARMA):
		alarma += float((planos[i] as Dictionary)["duracion"])
	var total: float = DatosCinematicas.duracion_total(&"intro")
	while t < total - 6.0 and int(fin["veces"]) == 0:
		cine.avanzar(0.25)
		t += 0.25
		if not Sonido.voz_clave.is_empty():
			voces[Sonido.voz_clave] = true
		if error.is_empty() and t < alarma - 0.5 and Sonido.pista_actual != &"menu":
			error = "la música no debe cambiar antes de la alarma (%.1f s: %s)" % [t, Sonido.pista_actual]
		if error.is_empty() and t > alarma + 0.5 and Sonido.pista_actual != &"cine_intro":
			error = "con la alarma debe entrar la pista cine_intro (%.1f s: %s)" % [t, Sonido.pista_actual]
	if error.is_empty() and voces.size() < 15:
		error = "la intro debe lanzar la voz de sus líneas (lanzó %d)" % voces.size()
	if error.is_empty() and int(fin["veces"]) != 0:
		error = "la intro terminó antes de tiempo"
	# Saltar a 6 s del final: termina una sola vez, marcada como saltada, y corta su voz.
	cine.saltar()
	cine.saltar()
	if error.is_empty() and (int(fin["veces"]) != 1 or not bool(fin["saltada"])):
		error = "saltar la intro debe terminarla una sola vez como saltada (%s)" % str(fin)
	if error.is_empty() and Sonido.voz_sonando():
		error = "saltar la intro debe cortar su voz"
	cine.queue_free()
	await arbol.process_frame
	if error.is_empty():
		var esperados: Array[int] = []
		for i: int in range(1, 9):
			esperados.append(i)
		for indice: int in esperados:
			if not indice in vistos:
				error = "no pasó por el plano %d (vio %s)" % [indice + 1, str(vistos)]
				break
	Sonido.parar_musica(0.0)
	Sonido.parar_voz()
	Sonido.voces_simuladas = simuladas
	return error