extends RefCounted
## Código de prueba (pedido de Juan): activar/desactivar deja el progreso byte a byte como estaba, cerrar el juego en modo
## prueba restaura al arrancar, sin récords ni logros ni progreso mientras dure, entrada por teclado y por mando, y la
## animación (4-6 s, saltable). No toca el disco del jugador (Guardado.persistir apagado; el archivo de prueba es propio).

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const Nav: GDScript = preload("res://tests/test_navegacion_mando.gd")
const RUTA_PRUEBA: String = "user://vz_test_modo_prueba.save"


func _guardar() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "progreso": Guardado.datos["progreso"], "modo": Juego.modo,
		"nave": Juego.nave_elegida}
	Guardado.persistir = false
	return estado


func _restaurar(estado: Dictionary) -> void:
	ModoPrueba.olvidar()
	Guardado.datos["progreso"] = estado["progreso"]
	Guardado.persistir = bool(estado["persistir"])
	Juego.modo = estado["modo"]
	Juego.nave_elegida = estado["nave"]
	for ruta: String in [RUTA_PRUEBA, RUTA_PRUEBA + ".bak", RUTA_PRUEBA + ".tmp"]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ruta)


static func _json(d: Dictionary) -> String:
	return JSON.stringify(d, "\t", true, true)


## Un progreso con cosas de verdad: créditos, mejoras, una nave comprada, un récord y misiones.
func _progreso_vivido() -> Dictionary:
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 4321
	p["mejoras"] = {"armas": 2, "escudo": 1, "motor": 3}
	Progreso.registrar(p, {"mision": "m1", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": 19000,
		"nucleos": [1, 2], "medalla": "plata", "insignias": [], "derrotados": ["caza"]})
	Progreso.registrar_record(p, {"iniciales": "ABC", "puntaje": 5000, "dificultad": "normal", "completa": false})
	Progreso.desbloquear_arma(p, &"canon_rafaga")
	Progreso.equipar_arma(p, &"canon_rafaga")
	return p


func test_activar_y_desactivar_dejan_el_progreso_byte_a_byte(_arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = _progreso_vivido()
	Guardado.datos["progreso"] = p
	var antes: String = _json(p)
	var error: String = ""
	if ModoPrueba.activo():
		error = "el modo prueba no debería estar activo al empezar"
	elif not ModoPrueba.activar(null):
		error = "activar no devuelve true"
	elif not ModoPrueba.activo() or not ModoPrueba.cartel_visible():
		error = "tras activar debe haber modo prueba y cartel"
	elif ModoPrueba.activar(null):
		error = "activar dos veces no debe hacer nada"
	if error.is_empty():
		var q: Dictionary = Guardado.datos["progreso"]
		if int(q["creditos"]) != DatosCodigoPrueba.CREDITOS:
			error = "no da los créditos del modo prueba"
		elif (q["naves"] as Array).size() != DatosNaves.ORDEN.size() or Progreso.naves_desbloqueadas(q).size() != DatosNaves.ORDEN.size():
			error = "no desbloquea todas las naves"
		elif Progreso.armas_desbloqueadas(q).size() != DatosRareza.ORDEN.size():
			error = "no desbloquea todas las armas"
		elif Progreso.pilotos_desbloqueados(q).size() != DatosPilotos.ORDEN.size():
			error = "no desbloquea todos los pilotos"
		elif Progreso.pinturas_desbloqueadas(q).size() != DatosNaves.PINTURAS_ORDEN.size():
			error = "no desbloquea todas las pinturas"
		for rama: String in DatosMejoras.RAMAS:
			if int((q["mejoras"] as Dictionary)[rama]) != DatosMejoras.NIVEL_MAX:
				error = "las mejoras no quedan al máximo (%s)" % rama
	if error.is_empty():
		# La foto vive en el propio guardado (para recuperarla si se cierra el juego).
		var foto: Variant = ((Guardado.datos["progreso"] as Dictionary)[DatosCodigoPrueba.CLAVE_FOTO] as Dictionary).get("foto")
		if not foto is Dictionary or _json(foto as Dictionary) != antes:
			error = "la foto guardada no es exactamente el estado anterior"
	if error.is_empty():
		if not ModoPrueba.desactivar(null):
			error = "desactivar no devuelve true"
		elif ModoPrueba.activo() or ModoPrueba.cartel_visible():
			error = "tras desactivar no debe quedar modo prueba ni cartel"
		elif _json(Guardado.datos["progreso"] as Dictionary) != antes:
			error = "desactivar no deja el progreso byte a byte como estaba"
		elif ModoPrueba.desactivar(null):
			error = "desactivar sin estar activo no debe hacer nada"
	_restaurar(estado)
	return error


func test_la_nave_en_vuelo_recibe_todo_y_vuelve_exacta(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	Guardado.datos["progreso"] = Progreso.nuevo()
	var mision: Mision = Base.crear_mision(arbol)
	var n: Nave = mision.nave
	n.salud.vida = 40.0
	n.salud.escudo = 10.0
	n.misiles = 2
	n.equipo.emp = 1
	var datos_antes: String = _json(n.datos)
	var vida_max_antes: float = n.salud.vida_max
	var arma_antes: StringName = n.armas.arma_id
	var error: String = ""
	if not ModoPrueba.activar(mision):
		error = "no activa con una misión en curso"
	elif n.salud.vida < n.salud.vida_max or n.salud.escudo < n.salud.escudo_max:
		error = "no llena vida y escudo"
	elif n.salud.vida_max <= vida_max_antes:
		error = "las mejoras al máximo no suben el casco de la nave en vuelo (%.0f)" % n.salud.vida_max
	elif n.misiles != int(n.datos["misiles_cargador"]) or n.equipo.emp != n.equipo.emp_max:
		error = "no recarga misiles ni EMP"
	elif float(n.datos["laser_dano"]) <= float(DatosNaves.nave(&"vector")["laser_dano"]):
		error = "las mejoras de armas no se aplican a la nave en vuelo"
	elif not n.salud.salvaguarda:
		error = "falta la salvaguarda del Escudo Nv. 5"
	if error.is_empty():
		# Armas equipables en vuelo (botones del apartado Código).
		var primaria: StringName = ModoPrueba.ciclar_arma(mision, &"primaria")
		var secundaria: StringName = ModoPrueba.ciclar_arma(mision, &"secundaria")
		if primaria == arma_antes or n.armas.arma_id != primaria or secundaria == &"misil_estandar" or n.arma_secundaria != secundaria:
			error = "ciclar_arma no cambia las armas de la nave en vuelo"
	if error.is_empty():
		ModoPrueba.desactivar(mision)
		if _json(n.datos) != datos_antes:
			error = "los datos de vuelo no vuelven exactos"
		elif not is_equal_approx(n.salud.vida, 40.0) or not is_equal_approx(n.salud.escudo, 10.0) or n.salud.vida_max != vida_max_antes:
			error = "vida y escudo no vuelven a lo de antes (%.1f/%.1f)" % [n.salud.vida, n.salud.escudo]
		elif n.misiles != 2 or n.equipo.emp != 1:
			error = "misiles y EMP no vuelven a lo de antes"
		elif n.armas.arma_id != arma_antes or n.arma_secundaria != &"misil_estandar":
			error = "las armas no vuelven a las de antes"
		elif n.salud.salvaguarda:
			error = "la salvaguarda no se quita al volver"
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_la_cartera_del_modo_extra_vuelve_a_lo_de_antes(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	Guardado.datos["progreso"] = Progreso.nuevo()
	var mision: Mision = Base.crear_mision(arbol)
	mision.cartera = Progreso.nuevo()
	mision.cartera["creditos"] = 400
	var antes: String = _json(mision.cartera)
	var error: String = ""
	ModoPrueba.activar(mision)
	if int(mision.cartera["creditos"]) != DatosCodigoPrueba.CREDITOS:
		error = "la cartera de la partida no recibe créditos"
	ModoPrueba.desactivar(mision)
	if error.is_empty() and _json(mision.cartera) != antes:
		error = "la cartera no vuelve exacta"
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_cierre_en_modo_prueba_restaura_al_arrancar(_arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = _progreso_vivido()
	Guardado.datos["progreso"] = p
	# Lo que el guardado "aprende" del disco: números como float, etc. La referencia es el mismo viaje por JSON.
	var referencia: Dictionary = Progreso.normalizar(JSON.parse_string(_json(p)) as Dictionary)
	ModoPrueba.activar(null)
	var contenido: Dictionary = Guardado.datos.duplicate(true)
	var error: String = ""
	if Guardado.escribir(contenido, RUTA_PRUEBA) != OK:
		error = "no se pudo escribir el guardado de prueba"
	var ultima: StringName = Guardado.ultima_lectura
	if error.is_empty():
		# El archivo de verdad trae el progreso "con todo" + la foto: leerlo (como al arrancar) debe devolver lo anterior.
		var crudo: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_PRUEBA))
		if not crudo is Dictionary or int(((crudo as Dictionary)["progreso"] as Dictionary)["creditos"]) != DatosCodigoPrueba.CREDITOS:
			error = "el archivo guardado en modo prueba debería traer el estado de prueba"
		var leido: Dictionary = Guardado.leer(RUTA_PRUEBA)
		var q: Dictionary = leido["progreso"]
		if error.is_empty() and ModoPrueba.en_progreso(q):
			error = "al arrancar sigue en modo prueba"
		elif error.is_empty() and _json(q) != _json(referencia):
			error = "al arrancar no se restaura el estado anterior exacto (%d cr, naves %s)" % [int(q["creditos"]), str(q["naves"])]
	Guardado.ultima_lectura = ultima
	ModoPrueba.desactivar(null)
	_restaurar(estado)
	return error


func test_sin_records_medallas_progreso_ni_logros_en_modo_prueba(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = Progreso.nuevo()
	Guardado.datos["progreso"] = p
	var resultado: Dictionary = {"mision": "m1", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": 30000,
		"nucleos": [1, 2, 3, 4, 5], "medalla": "oro", "insignias": ["as"], "derrotados": ["caza"], "armas_halladas": ["haz_arco"]}
	ModoPrueba.activar(null)
	var q: Dictionary = Guardado.datos["progreso"]
	var creditos_prueba: int = int(q["creditos"])
	var error: String = ""
	var cr: Dictionary = Progreso.registrar(q, resultado)
	if int(cr["total"]) != 0 or int(q["creditos"]) != creditos_prueba:
		error = "el modo prueba da créditos por la misión"
	elif Progreso.completada(q, &"m1") or Progreso.total_nucleos(q) != 0 or "caza" in (q["derrotados"] as Array):
		error = "el modo prueba registra progreso, Núcleos o derrotados"
	elif Progreso.registrar_record(q, {"iniciales": "ABC", "puntaje": 999999, "dificultad": "normal", "completa": true}) != -1 \
			or not Progreso.records(q, &"normal").is_empty() or bool(q["arcade_completo"]):
		error = "el modo prueba registra récords arcade"
	elif Progreso.registrar_record_modo(q, &"infinito", {"puntaje": 9999, "dificultad": "normal"}) != -1 \
			or Progreso.registrar_record_modo(q, &"asalto", {"puntaje": 9999, "dificultad": "normal", "completa": true}) != -1 \
			or bool(q["asalto_completo"]):
		error = "el modo prueba registra récords de los modos extra"
	elif Progreso.cobrar_nucleo(q, &"m1", 1) != 0 or Progreso.cobrar_desafio(q, &"m1", &"anillos") != 0:
		error = "el modo prueba cobra Núcleos o desafíos en vuelo libre"
	elif int(Progreso.registrar(q, {"mision": "infinito", "modo": "infinito", "puntaje": 90000})["total"]) != 0:
		error = "el modo prueba paga el modo infinito"
	if error.is_empty():
		# Logros: con las condiciones reales de una partida normal (persistir encendido) no se otorgan en modo prueba.
		Guardado.persistir = true
		var permitido_prueba: bool = Logros.permitido()
		Guardado.persistir = false
		ModoPrueba.desactivar(null)
		Guardado.persistir = true
		var permitido_normal: bool = Logros.permitido()
		Guardado.persistir = false
		if permitido_prueba:
			error = "Logros.permitido() debe ser falso en modo prueba"
		elif not permitido_normal and _sin_argumentos_prohibidos():
			error = "Logros.permitido() debe volver a ser cierto al desactivar el modo prueba"
	if error.is_empty():
		# Desactivado, todo vuelve a contar.
		var r2: Dictionary = Progreso.registrar(Guardado.datos["progreso"] as Dictionary, resultado)
		if int(r2["total"]) <= 0 or not Progreso.completada(Guardado.datos["progreso"] as Dictionary, &"m1"):
			error = "tras desactivar el progreso no vuelve a registrarse"
	# La misión en la que se activó queda marcada aunque se desactive antes de terminar.
	if error.is_empty():
		Guardado.datos["progreso"] = Progreso.nuevo()
		var mision: Mision = Base.crear_mision(arbol)
		ModoPrueba.activar(mision)
		ModoPrueba.desactivar(mision)
		var limpio: Dictionary = Guardado.datos["progreso"]
		if not ModoPrueba.partida_marcada():
			error = "la misión jugada en parte en modo prueba debe quedar marcada"
		elif int(Progreso.registrar(limpio, resultado)["total"]) != 0 or Progreso.completada(limpio, &"m1"):
			error = "una misión marcada registra progreso al terminar"
		elif Progreso.registrar_record(limpio, {"iniciales": "ABC", "puntaje": 10, "dificultad": "normal"}) != -1:
			error = "una misión marcada registra récord"
		var corrida: Arcade = Arcade.new()
		corrida.cerrar_mision({"completada": true, "puntaje": 20000, "vidas": 3})
		if error.is_empty() and (not corrida.prueba or not bool(corrida.entrada_record("ABC")["prueba"])):
			error = "la corrida arcade con modo prueba no queda marcada"
		Base.cerrar(arbol, mision)
		if error.is_empty() and ModoPrueba.partida_marcada():
			error = "la marca debe soltarse con la misión"
	_restaurar(estado)
	return error


## Los argumentos del bot (--bot, --perf, --inmortal, --jefe) apagan los logros aunque no haya modo prueba.
func _sin_argumentos_prohibidos() -> bool:
	for a: String in OS.get_cmdline_user_args():
		for prohibido: String in Logros.ARGS_SIN_LOGROS:
			if a == prohibido or a.begins_with(prohibido + "="):
				return false
	return true


func test_codigo_correcto_con_teclado_y_con_mando(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	Guardado.datos["progreso"] = Progreso.nuevo()
	var error: String = ""
	for bueno: String in ["juanjose", "JuanJose", "JUAN JOSE", " juanjose "]:
		if not DatosCodigoPrueba.coincide(bueno):
			error = "'%s' debería valer como código" % bueno
	for malo: String in ["", "juan", "juanjos", "juanjosee", "jose"]:
		if DatosCodigoPrueba.coincide(malo):
			error = "'%s' no debería valer" % malo
	var panel: CodigoPrueba = CodigoPrueba.new()
	panel.theme = TemaUI.obtener()
	arbol.root.add_child(panel)
	await arbol.process_frame
	var aceptado: Array[int] = [0]
	panel.aceptado.connect(func() -> void: aceptado[0] += 1)
	panel.abrir(null)
	await arbol.process_frame
	if error.is_empty() and panel._teclas.size() != 26:
		error = "el teclado del mando debe tener las 26 letras"
	# Mando: foco en la J y Aceptar (A) escribe la letra, como con la cruceta.
	var nav: RefCounted = Nav.new()
	if error.is_empty():
		var tecla_j: Button = null
		for t: Button in panel._teclas:
			if t.text == "J":
				tecla_j = t
		tecla_j.grab_focus()
		nav._pulsar(JOY_BUTTON_A)
		if panel.texto_actual() != "j":
			error = "Aceptar con el mando sobre la letra J no la escribe (%s)" % panel.texto_actual()
		nav._pulsar(JOY_BUTTON_A)
		panel._btn_borrar.pressed.emit()
		panel._btn_borrar.pressed.emit()
		if error.is_empty() and not panel.texto_actual().is_empty():
			error = "⌫ no borra"
	# Código mal escrito: error, campo limpio y sin aceptar.
	if error.is_empty():
		for letra: String in "juanjos":
			panel.escribir(letra)
		panel._btn_ok.pressed.emit()
		if aceptado[0] != 0 or not panel.texto_actual().is_empty() or panel._aviso.text.is_empty():
			error = "un código incorrecto debe avisar, limpiar el campo y no aceptarse"
	# Código bueno letra a letra con las teclas del mando y ✓.
	if error.is_empty():
		for letra: String in DatosCodigoPrueba.CODIGO:
			for t: Button in panel._teclas:
				if t.text == letra.to_upper():
					t.pressed.emit()
		panel._btn_ok.pressed.emit()
		if aceptado[0] != 1:
			error = "el código escrito con el teclado de letras no se acepta"
	# Teclado físico: el campo de texto con Enter.
	if error.is_empty():
		panel._texto.text = "juanjose"
		panel._texto.text_submitted.emit("juanjose")
		if aceptado[0] != 2:
			error = "Enter en el campo de texto no confirma el código"
	arbol.root.remove_child(panel)
	panel.free()
	_restaurar(estado)
	return error


func test_el_apartado_codigo_pasa_el_recorrido_del_mando(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	Guardado.datos["progreso"] = Progreso.nuevo()
	var nav: RefCounted = Nav.new()
	var error: String = ""
	for activo: bool in [false, true]:
		if activo:
			ModoPrueba.activar(null)
		var panel: CodigoPrueba = CodigoPrueba.new()
		panel.theme = TemaUI.obtener()
		arbol.root.add_child(panel)
		await arbol.process_frame
		panel.abrir(null)
		error = await nav._recorrer(arbol, panel, "código (activo=%s)" % activo, 6)
		var cerro: Array[bool] = [false]
		panel.cerrado.connect(func() -> void: cerro[0] = true)
		nav._pulsar(JOY_BUTTON_B)
		if error.is_empty() and not cerro[0]:
			error = "código: Círculo/B no cierra el apartado"
		arbol.root.remove_child(panel)
		panel.free()
		if not error.is_empty():
			break
	ModoPrueba.desactivar(null)
	_restaurar(estado)
	return error


func test_la_pausa_activa_y_desactiva_el_codigo(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = _progreso_vivido()
	Guardado.datos["progreso"] = p
	var antes: String = _json(p)
	var pausa: Pausa = Pausa.new()
	arbol.root.add_child(pausa)
	await arbol.process_frame
	pausa.abrir(false)
	var error: String = ""
	if pausa._btn_codigo == null or not pausa._btn_codigo.visible or pausa._btn_prueba_off.visible or pausa._cartel_prueba.visible:
		error = "la pausa debe traer el botón Código y ocultar el interruptor y el cartel"
	if error.is_empty():
		pausa._btn_codigo.pressed.emit()
		if not pausa._codigo.visible or pausa._panel_menu.visible:
			error = "el botón Código no abre el apartado"
	if error.is_empty():
		pausa._codigo._texto.text = "juanjose"
		pausa._codigo.confirmar()
		await arbol.process_frame
		if not ModoPrueba.activo() or not pausa._cartel_prueba.visible or not pausa._btn_prueba_off.visible:
			error = "el código no activa el modo prueba en la pausa (cartel e interruptor)"
	if error.is_empty():
		# Desactivar con el interruptor de la pausa.
		pausa._btn_prueba_off.pressed.emit()
		await arbol.process_frame
		if ModoPrueba.activo() or pausa._cartel_prueba.visible or _json(Guardado.datos["progreso"] as Dictionary) != antes:
			error = "el interruptor de la pausa no devuelve el estado anterior"
	if error.is_empty():
		# Y escribiendo el código otra vez.
		ModoPrueba.activar(null)
		pausa._actualizar_prueba()
		pausa._codigo_aceptado()
		await arbol.process_frame
		if ModoPrueba.activo() or _json(Guardado.datos["progreso"] as Dictionary) != antes:
			error = "escribir el código otra vez no desactiva el modo prueba"
	pausa.cerrar()
	arbol.root.remove_child(pausa)
	pausa.free()
	arbol.paused = false
	_restaurar(estado)
	return error


func test_animacion_de_4_a_6_segundos_saltable_y_con_el_equipo_real(arbol: SceneTree) -> String:
	var iconos: Array[Dictionary] = EfectoPrueba.lista_iconos()
	var armas: int = 0
	var naves: int = 0
	for it: Dictionary in iconos:
		if it["tipo"] == &"arma":
			armas += 1
		elif it["tipo"] == &"nave":
			naves += 1
	if armas != DatosRareza.ORDEN.size() or naves != DatosNaves.ORDEN.size():
		return "los iconos de la animación no son todas las armas y naves del juego (%d armas, %d naves)" % [armas, naves]
	var d: float = float(DatosCodigoPrueba.ANIM["duracion"])
	if d < 4.0 or d > 6.0 or float(DatosCodigoPrueba.ANIM["impacto"]) >= d - 1.0:
		return "la animación debe durar 4-6 s con tiempo para el título tras el estallido"
	var fx: EfectoPrueba = EfectoPrueba.new()
	fx.configurar(Vector2(960.0, 640.0), Vector2(1920.0, 1080.0), false)
	var cuenta: Array[int] = [0, 0]
	fx.impacto.connect(func() -> void: cuenta[0] += 1)
	fx.terminado.connect(func() -> void: cuenta[1] += 1)
	var t: float = 0.0
	var impacto_en: float = -1.0
	while not fx.finalizado and t < 10.0:
		fx.avanzar(1.0 / 60.0)
		t += 1.0 / 60.0
		if impacto_en < 0.0 and cuenta[0] == 1:
			impacto_en = t
	var llegadas: int = fx.llegadas
	fx.free()
	if cuenta[0] != 1 or cuenta[1] != 1 or t < 4.0 or t > 6.0 or impacto_en < 2.0 or impacto_en > t - 1.0:
		return "animación: impacto %d, fin %d, dura %.2f s, estallido a los %.2f s" % [cuenta[0], cuenta[1], t, impacto_en]
	if llegadas != iconos.size():
		return "no llegan todos los iconos a la nave (%d/%d)" % [llegadas, iconos.size()]
	# Saltarla aplica el estallido (una sola vez) y termina.
	var salto: EfectoPrueba = EfectoPrueba.new()
	salto.configurar(Vector2(960.0, 640.0), Vector2(1920.0, 1080.0), false)
	var cuenta_s: Array[int] = [0, 0]
	salto.impacto.connect(func() -> void: cuenta_s[0] += 1)
	salto.terminado.connect(func() -> void: cuenta_s[1] += 1)
	salto.avanzar(0.5)
	salto.saltar()
	salto.saltar()
	var salto_ok: bool = salto.finalizado
	salto.free()
	if cuenta_s[0] != 1 or cuenta_s[1] != 1 or not salto_ok:
		return "saltar la animación debe estallar y terminar una sola vez (%d, %d)" % [cuenta_s[0], cuenta_s[1]]
	# La reversa es corta y también estalla (ahí vuelve el estado anterior) y termina.
	var rev: EfectoPrueba = EfectoPrueba.new()
	rev.configurar(Vector2(960.0, 640.0), Vector2(1920.0, 1080.0), true)
	var cuenta_r: Array[int] = [0, 0]
	rev.impacto.connect(func() -> void: cuenta_r[0] += 1)
	rev.terminado.connect(func() -> void: cuenta_r[1] += 1)
	var t_r: float = 0.0
	while not rev.finalizado and t_r < 10.0:
		rev.avanzar(1.0 / 60.0)
		t_r += 1.0 / 60.0
	rev.free()
	if cuenta_r[0] != 1 or cuenta_r[1] != 1 or t_r > 2.6 or t_r < 1.0:
		return "la animación inversa debe ser corta (%.2f s) y estallar y terminar una vez" % t_r
	# En un árbol sin pantalla: se dibuja sin error (no-op) y un botón la salta.
	var en_arbol: EfectoPrueba = EfectoPrueba.new()
	en_arbol.configurar(Vector2(960.0, 640.0), Vector2(1920.0, 1080.0), false)
	arbol.root.add_child(en_arbol)
	await arbol.process_frame
	en_arbol.queue_redraw()
	await arbol.process_frame
	en_arbol.saltar()
	arbol.root.remove_child(en_arbol)
	en_arbol.free()
	return ""


## Ejercita TODO el código de dibujo (el renderizador vacío acepta los comandos): una ruta rota daría SCRIPT ERROR en el log.
func test_la_animacion_dibuja_todas_sus_fases_sin_errores(arbol: SceneTree) -> String:
	EfectoPrueba.dibujar_en_headless = true
	for inverso: bool in [false, true]:
		var fx: EfectoPrueba = EfectoPrueba.new()
		fx.configurar(Vector2(960.0, 640.0), Vector2(1920.0, 1080.0), inverso)
		arbol.root.add_child(fx)
		await arbol.process_frame
		var tiempos: Array[float] = [0.05, 0.5, 1.4, 2.6, fx.t_impacto - 0.05, fx.t_impacto + 0.05, fx.t_impacto + 0.4,
			fx.t_impacto + 0.9, fx.duracion - 0.4, fx.duracion - 0.05]
		for t: float in tiempos:
			fx.tiempo = t
			fx.queue_redraw()
			await arbol.process_frame
		if not is_instance_valid(fx) or fx.dibujos < tiempos.size() - 2:
			EfectoPrueba.dibujar_en_headless = false
			return "el efecto no se dibujó en todas sus fases (%d dibujos)" % (fx.dibujos if is_instance_valid(fx) else -1)
		if is_instance_valid(fx) and fx.get_parent() != null:
			arbol.root.remove_child(fx)
		fx.free()
	EfectoPrueba.dibujar_en_headless = false
	return ""


func test_textos_del_modo_prueba_en_es_y_en(_arbol: SceneTree) -> String:
	var claves: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return "no se pudo leer textos.csv"
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and not fila[1].is_empty() and not fila[2].is_empty():
			claves[fila[0]] = true
	archivo.close()
	for clave: String in ["PAUSA_CODIGO", "PRUEBA_CARTEL", "PRUEBA_CARTEL_SUB", "PRUEBA_TITULO", "PRUEBA_PLACEHOLDER", "PRUEBA_BORRAR",
			"PRUEBA_CONFIRMAR", "PRUEBA_ARMA_1", "PRUEBA_ARMA_2", "PRUEBA_DESACTIVAR", "PRUEBA_AYUDA", "PRUEBA_ESTADO_ACTIVO",
			"PRUEBA_INCORRECTO", "PRUEBA_SALIR", "PRUEBA_ANIM_TITULO", "PRUEBA_ANIM_SUB", "PRUEBA_ANIM_LISTA", "PRUEBA_ANIM_SALTAR",
			"PRUEBA_REV_TITULO", "PRUEBA_REV_SUB"]:
		if not claves.has(clave):
			return "falta en textos.csv (es y en): %s" % clave
	return ""
