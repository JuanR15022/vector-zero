extends RefCounted
## Pruebas del modo Relevo (v1.7, 2 jugadores por turnos):
## datos y escalado de dificultad, turnos/rachas/ganador/revancha, aislamiento de entrada (1 mando, 2 mandos y teclado),
## los 4 tipos de misión corta en escena, flujo completo sin tocar el guardado de campaña, navegación con mando y textos i18n.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const NavTest: GDScript = preload("res://tests/test_navegacion_mando.gd")


func test_datos_y_escalado_dificultad(_arbol: SceneTree) -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var tipos_vistos: Dictionary = {}
	for i: int in range(4):
		var m: Dictionary = DatosRelevo.generar_mision(i + 1, i, rng)
		var t: StringName = StringName(m["tipo"])
		tipos_vistos[t] = true
		var lim: float = float(m["tiempo_limite"])
		if lim < 30.0 or lim > 90.0:
			return "misión %s fuera del rango 30-90 s (%.1f)" % [t, lim]
		if not DatosCampana.tiene_nivel(DatosRelevo.MODO):
			return "DatosCampana no registra el nivel relevo"
	if tipos_vistos.size() != 4:
		return "no rotaron los 4 tipos de misión (%d)" % tipos_vistos.size()

	var e1: Dictionary = DatosRelevo.escalado(1)
	var e4: Dictionary = DatosRelevo.escalado(4)
	if float(e4["vida_enemigo"]) <= float(e1["vida_enemigo"]) \
			or float(e4["dano_enemigo"]) <= float(e1["dano_enemigo"]) \
			or float(e4["velocidad_enemigo"]) <= float(e1["velocidad_enemigo"]) \
			or float(e4["cadencia_enemigo"]) <= float(e1["cadencia_enemigo"]) \
			or float(e4["cantidad_factor"]) <= float(e1["cantidad_factor"]):
		return "el escalado enemigo no sube con el nivel"
	if float(e4["vida_jugador"]) >= float(e1["vida_jugador"]) \
			or float(e4["escudo_jugador"]) >= float(e1["escudo_jugador"]):
		return "el casco y el escudo del jugador no bajan con el nivel"

	var g1: Array[Dictionary] = DatosRelevo.grupos_oleada(1, &"sobrevivir", rng)
	var g5: Array[Dictionary] = DatosRelevo.grupos_oleada(5, &"sobrevivir", rng)
	if _cuenta_grupos(g5) <= _cuenta_grupos(g1):
		return "las oleadas no crecen en el nivel 5 (%d -> %d)" % [_cuenta_grupos(g1), _cuenta_grupos(g5)]
	return ""


static func _cuenta_grupos(grupos: Array[Dictionary]) -> int:
	var n: int = 0
	for g: Dictionary in grupos:
		n += int(g["cantidad"])
	return n


func test_turnos_marcador_rachas_ganador_y_revancha(_arbol: SceneTree) -> String:
	var p: PartidaRelevo = PartidaRelevo.new()
	p.configurar(["  Ana  ", "   "], [&"cernicalo", &"bastion"], 3, DatosRelevo.ENTRADA_DOS_MANDOS, [0, 1], 101)
	if p.nombres[0] != "Ana" or p.nombres[1].is_empty() or p.rondas_total != 3:
		return "nombres o rondas mal configurados"
	if p.mando_de_jugador(0) != 0 or p.mando_de_jugador(1) != 1:
		return "mandos por jugador incorrectos en modo 2 mandos"

	var reto_inicial: int = int(p.mision_actual["indice_reto"])
	# Turno 1 (J1): falla -> J2 intenta el MISMO reto al mismo nivel.
	var r1: Dictionary = p.registrar_turno({"completada": false, "puntaje_combate": 400, "derribos": 2, "relevo_restante": 0.0})
	if not bool(r1["repite_reto"]) or p.jugador_actual != 1 or p.nivel_dificultad != 1 \
			or int(p.mision_actual["indice_reto"]) != reto_inicial:
		return "al fallar J1 no pasó al mismo reto para J2"
	# Turno 2 (J2): supera -> sube nivel, racha 1, puntos > combate, rota reto y vuelve a J1 en ronda 2.
	var r2: Dictionary = p.registrar_turno({"completada": true, "puntaje_combate": 600, "derribos": 5, "relevo_restante": 12.0})
	if not bool(r2["subio_nivel"]) or p.nivel_dificultad != 2 or p.ronda_actual != 2 or p.jugador_actual != 0 \
			or int(p.mision_actual["indice_reto"]) == reto_inicial:
		return "superar no subió nivel ni avanzó a ronda 2"
	if int(p.jugadores[1]["superadas"]) != 1 or int(p.jugadores[1]["mejor_racha"]) != 1:
		return "no registró superada o racha de J2"

	# J1 falla (turno 3) y J2 falla el mismo reto (turno 4) -> tras 2 fallos rota reto sin subir nivel.
	p.registrar_turno({"completada": false, "puntaje_combate": 100, "derribos": 1})
	var reto_antes_doble_fallo: int = int(p.mision_actual["indice_reto"])
	var r4: Dictionary = p.registrar_turno({"completada": false, "puntaje_combate": 100, "derribos": 1})
	if bool(r4["repite_reto"]) or int(p.mision_actual["indice_reto"]) == reto_antes_doble_fallo or p.nivel_dificultad != 2:
		return "tras 2 fallos seguidos no rotó el reto al mismo nivel"

	# Turnos 5 y 6: J1 falla, J2 gana de nuevo -> J2 gana la partida.
	p.registrar_turno({"completada": false, "puntaje_combate": 0, "derribos": 0})
	p.registrar_turno({"completada": true, "puntaje_combate": 900, "derribos": 6, "relevo_restante": 10.0})
	if not p.terminada:
		return "tras 3 rondas (6 turnos) la partida no terminó"
	var gan: Dictionary = p.ganador()
	if int(gan["indice"]) != 1 or bool(gan["empate"]):
		return "ganador incorrecto (%s)" % str(gan)

	# Revancha conserva configuración y reinicia marcadores.
	p.revancha(202)
	if p.terminada or p.ronda_actual != 1 or p.jugador_actual != 0 or p.nivel_dificultad != 1 \
			or int(p.jugadores[0]["puntos"]) != 0 or int(p.jugadores[1]["puntos"]) != 0 \
			or p.nombres[0] != "Ana" or p.naves[1] != &"bastion":
		return "revancha no reinició manteniendo configuración"

	# Desempate por superadas y empate exacto.
	p.jugadores[0]["puntos"] = 1000
	p.jugadores[1]["puntos"] = 1000
	p.jugadores[0]["superadas"] = 2
	p.jugadores[1]["superadas"] = 1
	if int(p.ganador()["indice"]) != 0:
		return "desempate por superadas falló"
	p.jugadores[1]["superadas"] = 2
	if not bool(p.ganador()["empate"]):
		return "empate exacto no detectado"
	return ""


func test_entrada_un_mando_dos_mandos_y_teclado(_arbol: SceneTree) -> String:
	var nave: Nave = Nave.new()
	nave.datos = Juego.datos_nave()
	nave.vuelo = Vuelo.new(nave.datos)
	var ctrl: ControlJugador = ControlJugador.new()
	var error: String = ""

	# 1) Modo dos mandos (mando 0 para J1): mando 1 y teclado deben ser ignorados; mando 0 sí actúa.
	ctrl.configurar_dispositivo(DatosRelevo.ENTRADA_DOS_MANDOS, 0)
	Dispositivos.fijar_mando_relevo(0, DatosRelevo.COLORES_JUGADOR[0])

	var btn_disparo_1: InputEventJoypadButton = InputEventJoypadButton.new()
	btn_disparo_1.device = 1
	btn_disparo_1.button_index = JOY_BUTTON_A
	btn_disparo_1.pressed = true
	ctrl.procesar_evento(btn_disparo_1)
	Dispositivos.registrar_evento(btn_disparo_1)
	var eje_1: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eje_1.device = 1
	eje_1.axis = JOY_AXIS_LEFT_X
	eje_1.axis_value = 0.85
	ctrl.procesar_evento(eje_1)
	var tecla_turbo: InputEventKey = InputEventKey.new()
	tecla_turbo.physical_keycode = KEY_SHIFT
	tecla_turbo.pressed = true
	ctrl.procesar_evento(tecla_turbo)
	ctrl.actualizar(1.0 / 60.0, nave)
	if ctrl.disparo or ctrl.turbo or ctrl.ejes.length() > 0.01:
		error = "en turno J1 (mando 0) se coló entrada de mando 1 o teclado"
	elif Dispositivos.mando_actual != 0:
		error = "Dispositivos cambió al mando 1 ignorado"

	# Mando 0 sí controla.
	var btn_disparo_0: InputEventJoypadButton = InputEventJoypadButton.new()
	btn_disparo_0.device = 0
	btn_disparo_0.button_index = JOY_BUTTON_A
	btn_disparo_0.pressed = true
	ctrl.procesar_evento(btn_disparo_0)
	var eje_0: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eje_0.device = 0
	eje_0.axis = JOY_AXIS_LEFT_X
	eje_0.axis_value = 0.9
	ctrl.procesar_evento(eje_0)
	ctrl.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and (not ctrl.disparo or ctrl.ejes.x <= 0.2):
		error = "en turno J1 el mando 0 no controló la nave"
	eje_0.axis_value = 0.0
	ctrl.procesar_evento(eje_0)
	btn_disparo_0.pressed = false
	ctrl.procesar_evento(btn_disparo_0)

	# 2b) Pausa con botón/eje pulsado en modo filtrado: al reanudar no queda atascado.
	ctrl.configurar_dispositivo(DatosRelevo.ENTRADA_DOS_MANDOS, 0)
	btn_disparo_0.pressed = true
	eje_0.axis_value = 0.9
	ctrl.procesar_evento(btn_disparo_0)
	ctrl.procesar_evento(eje_0)
	ctrl.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and (not ctrl.disparo or ctrl.ejes.x <= 0.2):
		error = "no registró disparo/eje antes de la pausa"
	Juego.secuencia_pausa += 1
	ctrl.set("_ultimo_frame", Engine.get_physics_frames() - 10)
	ctrl.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and (ctrl.disparo or ctrl.ejes.length() > 0.01):
		error = "tras pausar con filtro activo quedó disparo o eje atascado"

	# 2) Cambio a turno J2 (mando 1): mando 0 ahora queda ignorado y mando 1 controla.
	ctrl.configurar_dispositivo(DatosRelevo.ENTRADA_DOS_MANDOS, 1)
	Dispositivos.fijar_mando_relevo(1, DatosRelevo.COLORES_JUGADOR[1])
	btn_disparo_0.pressed = true
	ctrl.procesar_evento(btn_disparo_0)
	ctrl.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and ctrl.disparo:
		error = "en turno J2 el mando 0 no quedó bloqueado"
	ctrl.procesar_evento(btn_disparo_1)
	ctrl.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and not ctrl.disparo:
		error = "en turno J2 el mando 1 no disparó"

	# 3) Modo solo teclado: ignora mandos, acepta teclado.
	ctrl.configurar_dispositivo(DatosRelevo.ENTRADA_TECLADO, -1)
	Dispositivos.liberar_mando_relevo()
	ctrl.procesar_evento(btn_disparo_1)
	ctrl.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and ctrl.disparo:
		error = "en modo solo teclado aceptó botón de mando"
	ctrl.procesar_evento(tecla_turbo)
	ctrl.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and not ctrl.turbo:
		error = "en modo solo teclado no respondió al teclado"

	# 4) Modo compartido: sin filtro (1 mando o teclado).
	ctrl.configurar_dispositivo(DatosRelevo.ENTRADA_COMPARTIDO, -1)
	if error.is_empty() and ctrl.esta_filtrado():
		error = "el modo compartido dejó un filtro activo"

	Dispositivos.liberar_mando_relevo()
	ctrl.free()
	nave.free()
	return error


func test_cuatro_misiones_en_escena(arbol: SceneTree) -> String:
	var modo_prev: StringName = Juego.modo
	var mundo_prev: StringName = Juego.relevo_mundo
	var error: String = ""

	# A) Sobrevivir: vence cuando el contador llega a 0 y escala vida jugador / daño enemigo.
	var caza_base_vel: float = float(DatosEnemigos.tipo(&"caza")["velocidad"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var reto_sob: Dictionary = DatosRelevo.generar_mision(3, 0, rng)
	var m_sob: Mision = _crear_mision_relevo(arbol, reto_sob, 0)
	var mr_sob: ModoRelevo = m_sob.modo_relevo
	var vida_base_nave: float = float(DatosNaves.nave(&"vector")["vida"])
	if mr_sob == null or m_sob.nave.salud.vida_max >= vida_base_nave:
		error = "el modo Relevo no redujo la vida del jugador en nivel 3"
	elif float(DatosEnemigos.tipo(&"caza")["velocidad"]) != caza_base_vel:
		error = "escalar enemigos mutó DatosEnemigos.TIPOS"
	else:
		var g_e: Golpe = Golpe.new(10.0, Golpe.LASER, null, Vector3.ZERO)
		g_e.bando = Capas.BANDO_ENEMIGO
		if mr_sob._filtro_dano(g_e, 10.0) <= 15.0:
			error = "el filtro de daño enemigo no multiplicó el daño en nivel 3"
		mr_sob.restante = 0.05
		mr_sob._physics_process(0.1)
		if not m_sob.finalizada or not m_sob.completada:
			error = "sobrevivir no terminó completada al llegar a 0"
	Base.cerrar(arbol, m_sob)

	# B) Destruir: completa al derribar la meta.
	if error.is_empty():
		var reto_des: Dictionary = DatosRelevo.generar_mision(1, 1, rng)
		var m_des: Mision = _crear_mision_relevo(arbol, reto_des, 1)
		var mr_des: ModoRelevo = m_des.modo_relevo
		mr_des.meta_destruir = 2
		for _k: int in range(2):
			if not m_des.enemigos.is_empty():
				var e: Enemigo = m_des.enemigos[0]
				e.salud.recibir(Base.golpe(99999.0, e.global_position))
		mr_des._physics_process(0.05)
		if not m_des.finalizada or not m_des.completada or mr_des.derribos_turno < 2:
			error = "destruir no completó al alcanzar las bajas pedidas"
		Base.cerrar(arbol, m_des)

	# C) Llegar al punto: baliza + RadarHud.destinos_zona + completar al entrar en radio.
	if error.is_empty():
		var reto_pto: Dictionary = DatosRelevo.generar_mision(1, 2, rng)
		var m_pto: Mision = _crear_mision_relevo(arbol, reto_pto, 0)
		var mr_pto: ModoRelevo = m_pto.modo_relevo
		var destinos: Array[Dictionary] = RadarHud.destinos_zona(m_pto)
		if mr_pto.baliza_nodo == null or destinos.is_empty():
			error = "la misión de punto no creó baliza o destino en el radar"
		else:
			m_pto.nave.global_position = mr_pto.punto_objetivo
			mr_pto._physics_process(0.05)
			if not m_pto.finalizada or not m_pto.completada:
				error = "llegar a la baliza no completó la misión"
		Base.cerrar(arbol, m_pto)

	# D) Jefe corto: vida reducida del jefe y muerte del jugador termina turno (1 vida).
	if error.is_empty():
		var reto_jefe: Dictionary = DatosRelevo.generar_mision(1, 3, rng)
		var m_jef: Mision = _crear_mision_relevo(arbol, reto_jefe, 1)
		var mr_jef: ModoRelevo = m_jef.modo_relevo
		if mr_jef.jefe_actual == null or m_jef.jefe != mr_jef.jefe_actual:
			error = "la misión de jefe no instanció el jefe corto"
		else:
			m_jef.nave.salud.recibir(Base.golpe(99999.0))
			m_jef._revivir = 0.0
			m_jef._physics_process(0.1)
			if not m_jef.finalizada or m_jef.completada:
				error = "morir en modo Relevo no cerró el turno como derrota"
		Base.cerrar(arbol, m_jef)

	Juego.modo = modo_prev
	Juego.relevo_mundo = mundo_prev
	return error


static func _crear_mision_relevo(arbol: SceneTree, reto: Dictionary, jugador_idx: int) -> Mision:
	Juego.modo = DatosRelevo.MODO
	Juego.relevo_mundo = StringName(reto.get("mundo", &"m3"))
	var m: Mision = Mision.new()
	m.id_mision = DatosRelevo.MODO
	m.modo_juego = DatosRelevo.MODO
	m.semilla = int(reto.get("semilla", 1))
	m.con_hud = false
	m.control = ControlFuente.new()
	m.relevo_info = {
		"reto": reto,
		"jugador_indice": jugador_idx,
		"jugador_nombre": "J%d" % (jugador_idx + 1),
		"ronda": 1,
		"rondas_total": 5,
	}
	arbol.root.add_child(m)
	return m


func test_flujo_completo_relevo_y_sin_tocar_guardado(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia_prog: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	var copia_logros: Dictionary = (Guardado.datos.get("logros", {}) as Dictionary).duplicate(true)
	var modo_antes: StringName = Juego.modo
	Guardado.persistir = false
	Guardado.datos["progreso"] = Progreso.nuevo()
	var huella_prog: String = JSON.stringify(Guardado.datos["progreso"])
	var huella_logros: String = JSON.stringify(Guardado.datos.get("logros", {}))

	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	var error: String = ""

	if flujo._menu == null or flujo._menu._btn_relevo == null:
		error = "el menú principal no tiene el botón de Modo Relevo"
	else:
		flujo._menu._btn_relevo.pressed.emit()
		if flujo._config_relevo == null:
			error = "no abrió ConfigRelevo desde el menú"

	if error.is_empty():
		flujo._config_relevo._nombres[0].text = "Juan"
		flujo._config_relevo._nombres[1].text = "Hermano"
		flujo._iniciar_relevo({
			"nombres": ["Juan", "Hermano"],
			"naves": [&"vector", &"cernicalo"],
			"rondas": 1,
			"modo_entrada": DatosRelevo.ENTRADA_COMPARTIDO,
			"mandos": [0, 1],
		})
		if flujo._turno_relevo == null:
			error = "no abrió la pantalla de turno inicial"

	# Turno 1 (J1): saltar espera -> misión -> completar.
	if error.is_empty():
		flujo._turno_relevo._gracia = 0.0
		flujo._turno_relevo.saltar()
		await arbol.process_frame
		if flujo._mision == null or flujo._mision.modo_relevo == null:
			error = "no lanzó la misión del turno 1"
	if error.is_empty():
		flujo._mision._terminar(true)
		if flujo._turno_relevo == null or flujo._relevo.jugador_actual != 1:
			error = "tras el turno 1 no pasó al turno de J2"

	# Turno 2 (J2): saltar espera -> misión -> completar -> ResultadosRelevo.
	if error.is_empty():
		flujo._turno_relevo._gracia = 0.0
		flujo._turno_relevo.saltar()
		await arbol.process_frame
		if flujo._mision == null or flujo._mision.modo_relevo == null:
			error = "no lanzó la misión del turno 2"
	if error.is_empty():
		flujo._mision._terminar(false)
		if flujo._res_relevo == null or not flujo._relevo.terminada:
			error = "tras la última ronda no abrió ResultadosRelevo"

	# Revancha desde ResultadosRelevo.
	if error.is_empty():
		flujo._res_relevo._btn_revancha.pressed.emit()
		if flujo._turno_relevo == null or flujo._relevo.terminada or flujo._relevo.ronda_actual != 1:
			error = "revancha no reinició la partida en turno 1"

	if error.is_empty():
		if JSON.stringify(Guardado.datos["progreso"]) != huella_prog:
			error = "el modo Relevo alteró el guardado de campaña"
		elif JSON.stringify(Guardado.datos.get("logros", {})) != huella_logros:
			error = "el modo Relevo alteró los logros"

	flujo.queue_free()
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Dispositivos.liberar_mando_relevo()
	Guardado.datos["progreso"] = copia_prog
	Guardado.datos["logros"] = copia_logros
	Guardado.persistir = persistir
	Juego.modo = modo_antes
	arbol.paused = false
	return error


func test_navegacion_mando_pantallas_relevo_y_csv(arbol: SceneTree) -> String:
	var nav: RefCounted = NavTest.new()
	RepetidorStick.instalar()
	await arbol.process_frame
	var cfg: ConfigRelevo = ConfigRelevo.new()
	arbol.root.add_child(cfg)
	await arbol.process_frame
	var error: String = await nav._recorrer(arbol, cfg, "ConfigRelevo", 6)
	arbol.root.remove_child(cfg)
	cfg.free()

	if error.is_empty():
		var partida: PartidaRelevo = PartidaRelevo.new()
		partida.configurar(["J1", "J2"], [&"vector", &"bastion"], 3, DatosRelevo.ENTRADA_COMPARTIDO, [0, 1], 11)
		var res: ResultadosRelevo = ResultadosRelevo.new()
		arbol.root.add_child(res)
		res.mostrar(partida)
		await arbol.process_frame
		error = await nav._recorrer(arbol, res._raiz, "ResultadosRelevo", 3)
		arbol.root.remove_child(res)
		res.free()

	if error.is_empty():
		var csv_txt: String = FileAccess.get_file_as_string("res://i18n/textos.csv")
		for clave: String in ["MENU_RELEVO", "RELEVO_TITULO", "RELEVO_EMPEZAR", "RELEVO_TURNO_DE", "RELEVO_GANADOR", "RELEVO_REVANCHA"]:
			if not csv_txt.contains(clave + ","):
				error = "falta clave %s en textos.csv" % clave
				break
	return error
