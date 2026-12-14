extends RefCounted
## Pruebas de las voces habladas (v1.2, DatosVoces): archivos de voz sanos o en el informe de faltantes (una línea nueva
## sin voz NO falla), la Radio adapta la duración al audio y sigue sin error si falta, ducking que sube y baja con rampa,
## subtítulos grandes que respetan las opciones, alargado de planos de cinemática y no-op en headless.

const CLAVE_SIN_VOZ: String = "PRUEBA_VOZ_INEXISTENTE"


func _claves_csv() -> Array:
	var claves: Array = []
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return claves
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 2 and not fila[0].is_empty() and fila[0] != "keys":
			claves.append(fila[0])
	archivo.close()
	return claves


func _estado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "ajustes": Guardado.datos["ajustes"], "simuladas": Sonido.voces_simuladas}
	Guardado.persistir = false
	Guardado.datos["ajustes"] = (estado["ajustes"] as Dictionary).duplicate(true)
	Ajustes.recargar_desde_guardado()
	return estado


func _restaurar(estado: Dictionary) -> void:
	Radio.vaciar()
	Sonido.parar_voz()
	Sonido.ducking = 0.0
	Sonido.voces_simuladas = bool(estado["simuladas"])
	Guardado.datos["ajustes"] = estado["ajustes"]
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = bool(estado["persistir"])


## Una clave con voz para las pruebas que la necesitan ("" si todavía no hay ninguna generada).
func _clave_con_voz() -> String:
	if DatosVoces.existe(DatosVoces.MUESTRA_OPCIONES):
		return DatosVoces.MUESTRA_OPCIONES
	for linea: Dictionary in DatosVoces.lineas_habladas():
		if DatosVoces.existe(String(linea["clave"])):
			return String(linea["clave"])
	return ""


func test_archivos_de_voz_sanos_o_en_informe(_arbol: SceneTree) -> String:
	var csv: Array = _claves_csv()
	var lineas: Array[Dictionary] = DatosVoces.lineas_habladas(csv)
	if lineas.size() < 200:
		return "lineas_habladas encontró muy pocas líneas (%d)" % lineas.size()
	var faltan: Array[String] = []
	var con_voz: int = 0
	var segundos: float = 0.0
	for linea: Dictionary in lineas:
		var clave: String = String(linea["clave"])
		if not csv.has(clave):
			return "línea hablada sin texto en textos.csv: %s" % clave
		if not DatosVoces.existe(clave):
			faltan.append(clave)
			continue
		var audio: AudioStreamOggVorbis = DatosVoces.cargar(clave) as AudioStreamOggVorbis
		if audio == null:
			return "voz rota (no es Ogg Vorbis o no carga): %s" % DatosVoces.ruta(clave)
		var dur: float = audio.get_length()
		if dur < 0.3 or dur > 45.0:
			return "voz con duración absurda (%.2f s): %s" % [dur, clave]
		con_voz += 1
		segundos += dur
	# Informe (no falla por líneas nuevas sin voz: se regeneran con tools/voces/generar_voces.py).
	print("Voces: %d líneas con voz (%.0f s en total), %d sin voz%s" % [con_voz, segundos, faltan.size(),
		(": " + ", ".join(faltan.slice(0, 40)) + (" ..." if faltan.size() > 40 else "")) if not faltan.is_empty() else ""])
	return ""


func test_radio_con_voz_y_sin_voz(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	Sonido.voces_simuladas = true
	Radio.vaciar()
	# Sin archivo: la línea sigue como siempre (su duración del guion) y sin error.
	Radio.decir(&"mateo", CLAVE_SIN_VOZ, 3.0)
	Radio._process(0.016)
	if float(Radio.activa().get("voz", -1.0)) != 0.0 or not is_equal_approx(Radio._restante, 3.0) or Sonido.voz_sonando():
		error = "una línea sin voz debe durar lo del guion y no sonar (voz=%s, restante=%.2f)" % [Radio.activa().get("voz"), Radio._restante]
	var clave: String = _clave_con_voz()
	if error.is_empty() and not clave.is_empty():
		Radio.vaciar()
		Radio.decir(&"clara", clave, 3.0)
		Radio._process(0.016)
		var voz: float = float(Radio.activa().get("voz", 0.0))
		var esperado: float = maxf(voz + DatosVoces.COLA_PANTALLA, DatosVoces.MINIMO_PANTALLA)
		if voz <= 0.0 or not is_equal_approx(Radio._restante, esperado):
			error = "con voz la línea debe durar el audio + cola (voz=%.2f, restante=%.2f)" % [voz, Radio._restante]
		elif Sonido.voz_clave != clave or not Sonido.voz_sonando():
			error = "la Radio no lanzó la voz de la línea"
		Radio.vaciar()
		if error.is_empty() and Sonido.voz_sonando():
			error = "vaciar la radio debe cortar la voz"
	_restaurar(estado)
	return error


func test_ducking_sube_y_baja_con_rampa(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	Sonido.voces_simuladas = true
	Sonido.parar_voz()
	Sonido.ducking = 0.0
	var clave: String = _clave_con_voz()
	if clave.is_empty() or Sonido.reproducir_voz(clave) <= 0.0:
		# Sin archivos generados: se simula una voz de 2 s para probar solo la rampa.
		Sonido._voz_restante = 2.0
	Sonido._actualizar_voz(DatosVoces.DUCKING_ENTRADA * 0.5)
	if not (Sonido.ducking > 0.3 and Sonido.ducking < 0.7):
		error = "a mitad de la rampa de entrada el ducking debe ir por la mitad (%.2f)" % Sonido.ducking
	Sonido._actualizar_voz(DatosVoces.DUCKING_ENTRADA)
	if error.is_empty() and not is_equal_approx(Sonido.ducking, 1.0):
		error = "con voz sonando el ducking debe llegar a 1 (%.2f)" % Sonido.ducking
	Sonido.parar_voz()
	Sonido._actualizar_voz(DatosVoces.DUCKING_SALIDA * 0.5)
	if error.is_empty() and not (Sonido.ducking > 0.3 and Sonido.ducking < 0.7):
		error = "la salida del ducking debe ser una rampa (%.2f a mitad)" % Sonido.ducking
	Sonido._actualizar_voz(DatosVoces.DUCKING_SALIDA)
	if error.is_empty() and Sonido.ducking != 0.0:
		error = "sin voz el ducking debe volver a 0 (%.2f)" % Sonido.ducking
	for bus: Variant in DatosVoces.DUCKING_DB:
		if error.is_empty() and float(DatosVoces.DUCKING_DB[bus]) >= 0.0:
			error = "el ducking de %s debe bajar el volumen" % bus
	_restaurar(estado)
	return error


func test_subtitulos_respetan_opciones(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	var sub: Subtitulos = Subtitulos.new()
	arbol.root.add_child(sub)
	await arbol.process_frame
	Ajustes.cambiar("subtitulos", true)
	Ajustes.cambiar("subtitulos_tamano", 100)
	var base: int = Subtitulos.tamano_fuente(1.0)
	sub.mostrar(&"clara", "RADIO_M1_002", 3.0)
	if not sub.mostrando():
		error = "los subtítulos encendidos deben verse"
	var bb: String = Subtitulos.texto_bbcode(&"clara", "Hola")
	if error.is_empty() and (not bb.contains(DatosVoces.nombre_corto(&"clara")) or not bb.contains("[color=#") or bb.contains(" · ")):
		error = "el subtítulo debe llevar el nombre corto del personaje en su color (%s)" % bb
	if error.is_empty() and base != DatosVoces.SUBT_FUENTE:
		error = "al 100 %% la letra debe medir %d (mide %d)" % [DatosVoces.SUBT_FUENTE, base]
	Ajustes.cambiar("subtitulos_tamano", 150)
	if error.is_empty() and Subtitulos.tamano_fuente(1.0) <= base:
		error = "al 150 %% los subtítulos deben crecer"
	if error.is_empty():
		# Grandes y en la zona de abajo al centro sin salirse de ella hacia abajo.
		sub.mostrar(&"mendez", "RADIO_M1_001", 3.0)
		await arbol.process_frame
		var zona: Rect2 = DisposicionHud.calcular(sub.get_viewport_rect().size)["subtitulos"] as Rect2
		if sub.caja().end.y > zona.end.y + 1.0 or absf(sub.caja().get_center().x - sub.get_viewport_rect().size.x * 0.5) > 2.0:
			error = "los subtítulos deben ir abajo al centro dentro de su zona (%s en %s)" % [sub.caja(), zona]
	if error.is_empty():
		Ajustes.cambiar("subtitulos_fondo", true)
		sub.queue_redraw()
		await arbol.process_frame
		if sub.caja().size.x <= 0.0:
			error = "con fondo los subtítulos deben tener caja"
	if error.is_empty():
		Ajustes.cambiar("subtitulos", false)
		sub.mostrar(&"clara", "RADIO_M1_002", 3.0)
		if sub.visible:
			error = "con los subtítulos apagados no se debe ver nada"
	if error.is_empty():
		Ajustes.cambiar("subtitulos", true)
		sub.mostrar(&"clara", "RADIO_M1_002", 0.5)
		sub._process(0.6)
		sub._process(DatosVoces.SUBT_FUNDIDO + 0.05)
		if sub.visible:
			error = "el subtítulo debe irse al acabar su línea"
	sub.free()
	_restaurar(estado)
	return error


func test_ajustar_planos_alarga_y_reparte(_arbol: SceneTree) -> String:
	var planos: Array = [
		{"duracion": 6.5, "subtitulos": [
			{"t0": 0.5, "t1": 3.0, "personaje": &"mateo", "clave": "A"},
			{"t0": 3.2, "t1": 6.0, "personaje": &"clara", "clave": "B", "clave_tras_final": "B_V"},
		]},
		{"duracion": 6.0, "subtitulos": [{"t0": 0.4, "t1": 6.0, "personaje": &"mendez", "clave": "BRIEF"}]},
		{"duracion": 6.0, "subtitulos": [{"t0": 0.0, "t1": 5.6, "personaje": &"mendez", "clave": "BRIEF"}]},
	]
	var salida: Array = DatosVoces.ajustar_planos(planos, {"A": 4.0, "B": 1.0, "BRIEF": 20.0}, false)
	var p0: Dictionary = salida[0] as Dictionary
	var a: Dictionary = (p0["subtitulos"] as Array)[0] as Dictionary
	var b: Dictionary = (p0["subtitulos"] as Array)[1] as Dictionary
	var corr: float = 0.5 + 4.0 + DatosVoces.COLA_CINE - 3.0
	if not is_equal_approx(float(a["t1"]), 3.0 + corr) or not is_equal_approx(float(b["t0"]), 3.2 + corr):
		return "una voz larga debe alargar su subtítulo y correr los siguientes (A.t1=%.2f, B.t0=%.2f)" % [a["t1"], b["t0"]]
	if not is_equal_approx(float(p0["duracion"]), 6.5 + corr):
		return "el plano debe alargarse lo mismo (%.2f)" % p0["duracion"]
	if float((planos[0] as Dictionary)["duracion"]) != 6.5:
		return "ajustar_planos no debe tocar los datos originales"
	var d1: float = float((salida[1] as Dictionary)["duracion"])
	var d2: float = float((salida[2] as Dictionary)["duracion"])
	if d1 <= 6.0 or d2 <= 6.0:
		return "una voz que sigue en el plano siguiente debe repartirse entre los dos (%.2f, %.2f)" % [d1, d2]
	if d1 + d2 < 0.4 + 20.0 + DatosVoces.COLA_CINE - 0.01:
		return "los dos planos deben alcanzar para toda la voz (%.2f s para 20 s)" % (d1 + d2)
	# Segunda partida: manda la duración de la variante.
	var tras: Array = DatosVoces.ajustar_planos([planos[0]], {"B_V": 9.0}, true)
	var bv: Dictionary = ((tras[0] as Dictionary)["subtitulos"] as Array)[1] as Dictionary
	if float(bv["t1"]) < 3.2 + 9.0:
		return "con la variante tras_final debe usarse la duración de su voz"
	# Sin voces nada cambia.
	var igual: Array = DatosVoces.ajustar_planos(planos, {}, false)
	if float((igual[0] as Dictionary)["duracion"]) != 6.5 or float((igual[2] as Dictionary)["duracion"]) != 6.0:
		return "sin voces los planos no deben cambiar"
	return ""


func test_headless_sin_simular_es_noop(_arbol: SceneTree) -> String:
	if Sonido.activo:
		return ""
	var antes: bool = Sonido.voces_simuladas
	Sonido.voces_simuladas = false
	var error: String = ""
	var clave: String = _clave_con_voz()
	if Sonido.reproducir_voz(clave if not clave.is_empty() else CLAVE_SIN_VOZ) != 0.0 or Sonido.voz_sonando():
		error = "en headless (sin simular) las voces deben ser un no-op"
	elif not Sonido.duraciones_voz([clave]).is_empty():
		error = "en headless no se alargan las cinemáticas"
	elif Sonido.get_child_count() != 0:
		error = "headless creó reproductores de voz"
	Sonido.voces_simuladas = antes
	if error.is_empty():
		Sonido.voces_simuladas = true
		if Sonido.reproducir_voz(CLAVE_SIN_VOZ) != 0.0 or DatosVoces.cargar(CLAVE_SIN_VOZ) != null:
			error = "una voz que falta debe devolver 0 sin error"
		Sonido.voces_simuladas = antes
	return error


func test_cinematica_con_voz(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Sonido.voces_simuladas = true
	var error: String = ""
	var cine: Cinematica = Cinematica.new()
	cine.forzar_reproduccion = true
	cine.configurar(&"brief_m1", false)
	var originales: Array = (DatosCinematicas.obtener(&"brief_m1").get("planos", []) as Array)
	var sub0: Dictionary = (((originales[0] as Dictionary)["subtitulos"]) as Array)[0] as Dictionary
	var clave: String = DatosVoces.clave_subtitulo(sub0, cine._tras_final())
	arbol.root.add_child(cine)
	await arbol.process_frame
	if DatosVoces.existe(clave):
		var total: float = 0.0
		for plano: Variant in cine._planos:
			total += float((plano as Dictionary)["duracion"])
		var voz: float = DatosVoces.cargar(clave).get_length()
		if total < voz:
			error = "el briefing con voz debe durar al menos su voz (%.1f s para %.1f s)" % [total, voz]
		cine.avanzar(float(sub0["t0"]) + 0.2)
		if error.is_empty() and Sonido.voz_clave != clave:
			error = "la cinemática no lanzó la voz de su subtítulo (%s)" % Sonido.voz_clave
		# Al pasar al segundo plano con la misma clave la voz sigue (no vuelve a empezar).
		var restante: float = Sonido._voz_restante
		cine.avanzar(float((cine._planos[0] as Dictionary)["duracion"]) - float(sub0["t0"]))
		if error.is_empty() and (Sonido.voz_clave != clave or Sonido._voz_restante > restante):
			error = "la voz del briefing no debe repetirse al cambiar de plano"
		cine.saltar()
		if error.is_empty() and Sonido.voz_sonando():
			error = "saltar la cinemática debe cortar su voz"
	cine.queue_free()
	await arbol.process_frame
	_restaurar(estado)
	return error


## v1.5 · Muestra de voces (Kokoro): con la muestra activa, las líneas que tienen archivo en muestra_v15 suenan con esa
## versión y las demás siguen con el catálogo; sin la muestra todo sale del catálogo.
func test_muestra_v15_solo_con_argumento(_arbol: SceneTree) -> String:
	var antes: bool = DatosVoces.muestra_activa()
	DatosVoces.usar_muestra(false)
	var normal: String = DatosVoces.ruta("HANGAR_M1_01")
	DatosVoces.usar_muestra(true)
	var con_muestra: String = DatosVoces.ruta("HANGAR_M1_01")
	var sin_archivo: String = DatosVoces.ruta("CIERRE_M1_03")
	var carga: AudioStream = DatosVoces.cargar("HANGAR_M1_01")
	DatosVoces.usar_muestra(antes)
	if not normal.begins_with(DatosVoces.RUTA):
		return "sin muestra la ruta debe ser del catálogo: " + normal
	if con_muestra != DatosVoces.RUTA_MUESTRA + "hangar_m1_01.ogg":
		return "con muestra HANGAR_M1_01 debe salir de muestra_v15: " + con_muestra
	if not sin_archivo.begins_with(DatosVoces.RUTA):
		return "una línea sin archivo de muestra debe seguir con el catálogo: " + sin_archivo
	if carga == null:
		return "la voz de muestra no carga"
	return ""


## v1.6 · La muestra de ElevenLabs sale de muestra_v16 (si tiene el archivo) y nunca de la de Kokoro.
func test_muestra_v16_aparte_de_la_v15(_arbol: SceneTree) -> String:
	var antes: bool = DatosVoces.muestra_activa()
	var antes_v16: bool = DatosVoces._muestra == 2
	DatosVoces.usar_muestra(true, 16)
	var activa: bool = DatosVoces.muestra_activa()
	var ruta: String = DatosVoces.ruta("HANGAR_M1_01")
	DatosVoces.usar_muestra(antes, 16 if antes_v16 else 15)
	if not activa:
		return "usar_muestra(true, 16) debe activar la muestra"
	if ruta.begins_with(DatosVoces.RUTA_MUESTRA):
		return "con la muestra v16 no debe salir audio de muestra_v15: " + ruta
	var esperado_v16: String = DatosVoces.RUTA_MUESTRA_V16 + "hangar_m1_01.ogg"
	if ResourceLoader.exists(esperado_v16):
		if ruta != esperado_v16:
			return "con archivo en muestra_v16 debe salir de ahí: " + ruta
	elif not ruta.begins_with(DatosVoces.RUTA):
		return "sin archivo en muestra_v16 debe seguir con el catálogo: " + ruta
	return ""
