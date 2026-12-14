extends RefCounted
## Pruebas de "morir pesa" (v1.4, DatosVidas): naves contadas por dificultad en campaña, puntos de control solo en
## momentos clave (declarados en la misión), reaparición en el último alcanzado, penalización de puntaje/medalla y de la
## paga, derrota con sus tres salidas, el bot sigue desde el punto de control, y arcade sin cambios.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


static func _guardar() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "modo": Juego.modo, "dificultad": Juego.dificultad}
	Guardado.persistir = false
	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	return estado


static func _restaurar(estado: Dictionary) -> void:
	Guardado.persistir = bool(estado["persistir"])
	Juego.modo = estado["modo"]
	Juego.dificultad = estado["dificultad"]
	Sonido.parar_musica(0.0)


static func _mision(arbol: SceneTree, id: StringName, modo: StringName = &"campana") -> Mision:
	var mision: Mision = Mision.new()
	mision.id_mision = id
	mision.modo_juego = modo
	mision.semilla = 1
	mision.con_hud = false
	arbol.root.add_child(mision)
	return mision


## Derriba la nave (sin i-frames) y deja pasar la reaparición. Devuelve false si la nave no cayó.
static func _derribar(mision: Mision) -> bool:
	mision.nave.salud.iframes = 0.0
	mision.nave.salud.recibir(Base.golpe(99999.0))
	if mision.nave.activa:
		return false
	mision._revivir_nave()
	return true


func test_numeros_por_dificultad(_arbol: SceneTree) -> String:
	var antes: int = 99
	for dificultad: StringName in DatosDificultad.ORDEN:
		if not DatosVidas.POR_DIFICULTAD.has(dificultad):
			return "falta %s en DatosVidas" % dificultad
		var n: Dictionary = DatosVidas.nivel(dificultad)
		if int(n["vidas"]) < 2 or int(n["vidas"]) >= antes:
			return "las naves deben bajar con la dificultad y nunca menos de 2 (%s: %d)" % [dificultad, int(n["vidas"])]
		antes = int(n["vidas"])
		if float(n["creditos_muerte"]) <= 0.0 or float(n["puntaje_muerte"]) <= 0.0 or float(n["creditos_derrota"]) <= float(n["creditos_muerte"]):
			return "%s: morir o seguir tras una derrota no cuesta" % dificultad
	if DatosVidas.vidas(&"facil") <= DatosVidas.vidas(&"normal") or DatosVidas.nivel(&"facil")["creditos_muerte"] >= DatosVidas.nivel(&"normal")["creditos_muerte"]:
		return "Fácil no perdona más que Normal"
	if DatosVidas.penalizacion_puntaje(&"normal", 0) != 0.0 or DatosVidas.penalizacion_creditos(&"normal", 0, 0) != 0.0:
		return "sin naves perdidas no debe haber penalización"
	if not is_equal_approx(DatosVidas.penalizacion_puntaje(&"normal", 2), 0.10) or not is_equal_approx(DatosVidas.penalizacion_creditos(&"normal", 2, 1), 0.45):
		return "penalización de Normal mal calculada"
	if DatosVidas.penalizacion_puntaje(&"pesadilla", 50) > DatosVidas.TOPE_PUNTAJE or DatosVidas.penalizacion_creditos(&"pesadilla", 50, 9) > DatosVidas.TOPE_CREDITOS:
		return "las penalizaciones pasan de su tope"
	if DatosVidas.medalla_tope(0) != &"" or DatosVidas.medalla_tope(1) != &"plata" or DatosVidas.medalla_tope(7) != &"bronce":
		return "tope de medalla tras una derrota mal"
	if not DatosVidas.aplica(&"m3", &"campana") or DatosVidas.aplica(&"m3", &"arcade") or DatosVidas.aplica(&"m3", &"vuelo_libre") \
			or DatosVidas.aplica(&"prueba", &"campana") or DatosVidas.aplica(&"infinito", &"infinito"):
		return "las naves contadas solo valen para las misiones de campaña en modo campaña"
	return ""


func test_facil_existe_y_perdona(_arbol: SceneTree) -> String:
	if DatosDificultad.ORDEN[0] != &"facil" or not &"normal" in DatosDificultad.ORDEN:
		return "Fácil no es la primera dificultad"
	var facil: Dictionary = DatosDificultad.nivel(&"facil")
	var normal: Dictionary = DatosDificultad.nivel(&"normal")
	for clave: Variant in normal:
		if not facil.has(clave):
			return "a Fácil le falta %s" % String(clave)
	if float(facil["dano"]) >= float(normal["dano"]) or float(facil["vida"]) >= float(normal["vida"]) or float(facil["creditos"]) >= float(normal["creditos"]):
		return "Fácil no es más blanda (y menos pagada) que Normal"
	var p: Dictionary = Progreso.nuevo()
	if not Progreso.dificultad_disponible(p, &"facil") or not &"facil" in Progreso.dificultades(p):
		return "Fácil no está disponible desde el inicio"
	Progreso.registrar(p, {"mision": "m1", "modo": "campana", "dificultad": "facil", "completada": true, "puntaje": 9000})
	if not Progreso.completada(p, &"m1") or Progreso.completada(p, &"m1", &"normal") or not Progreso.mision_desbloqueada(p, &"m2"):
		return "completar en Fácil debe abrir la siguiente misión sin contar como Normal"
	if TranslationServer.translate("DIF_FACIL") == "DIF_FACIL":
		return "falta el texto DIF_FACIL"
	return ""


func test_puntos_de_control_solo_en_momentos_clave(_arbol: SceneTree) -> String:
	for id: StringName in DatosCampana.ORDEN:
		var def: Dictionary = DatosCampana.definicion(id)
		if not def.has("puntos_control"):
			return "%s no declara sus puntos de control" % id
		var tramos: Array = def["tramos"]
		var puntos: Array[int] = DatosVidas.puntos_control(def)
		if puntos[0] != 0 or puntos.size() < 3 or puntos.size() >= tramos.size():
			return "%s: %d puntos de control para %d tramos (deben ser pocos: mitad y jefe)" % [id, puntos.size(), tramos.size()]
		var hay_jefe: bool = false
		for i: int in range(tramos.size()):
			var es_jefe: bool = StringName((tramos[i] as Dictionary).get("fin", &"")) == &"jefe"
			if es_jefe:
				hay_jefe = true
				if not i in puntos:
					return "%s: no hay punto de control antes del jefe (tramo %d)" % [id, i]
				# Lo que venga tras el jefe también lo es: nadie repite un jefe ya vencido.
				if i + 1 < tramos.size() and not (i + 1) in puntos:
					return "%s: tras el jefe (tramo %d) no hay punto de control" % [id, i + 1]
		if not hay_jefe:
			return "%s no tiene jefe" % id
		for indice: int in puntos:
			if indice < 0 or indice >= tramos.size():
				return "%s: punto de control fuera de rango (%d)" % [id, indice]
	return ""


func test_campana_cuenta_naves_y_se_vuelve_al_punto_de_control(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var mision: Mision = _mision(arbol, &"m1")
	var error: String = _comprobar_control(mision)
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func _comprobar_control(mision: Mision) -> String:
	var total: int = DatosVidas.vidas(&"normal")
	if mision.vidas != total or mision.vidas_max != total:
		return "m1 en Normal no empieza con %d naves (%d)" % [total, mision.vidas]
	if not mision.control_declarado() or mision.es_punto_control(1) or not mision.es_punto_control(2) or not mision.es_punto_control(4):
		return "m1 no usa sus puntos de control declarados"
	# Segundo tramo (no es punto de control): caer devuelve al inicio de la misión.
	mision._iniciar_tramo(1, false)
	if mision.tramo_control != 0:
		return "un tramo cualquiera cuenta como punto de control"
	if not _derribar(mision):
		return "la nave no cae"
	if mision.tramo != 0 or mision.tramo_actual != mision.tramos[0] or not mision.nave.activa or mision.vidas != total - 1:
		return "caer en el tramo 2 no devuelve al inicio (tramo %d, naves %d)" % [mision.tramo + 1, mision.vidas]
	if mision.naves_perdidas != 1 or mision.muertes != 1 or mision.derrotada or mision.finalizada:
		return "la nave perdida no se cuenta bien"
	var rail: TramoRail = mision.tramos[0] as TramoRail
	if absf(rail.distancia) > 0.01 or mision.tramos[1].hecho or mision.tramos[1].activo:
		return "el raíl no vuelve a empezar desde su inicio"
	# Los puntos intermedios de los raíles largos ya no cuentan en campaña.
	rail.distancia = float((rail.datos["checkpoints"] as Array)[0]) + 5.0
	rail.avanzar(0.0)
	if rail.punto_control != 0.0:
		return "el raíl sigue marcando puntos de control intermedios en campaña"
	# Llegar a la zona abierta (mitad de misión) es punto de control y devuelve una nave.
	mision._iniciar_tramo(1, false)
	mision._iniciar_tramo(2, false)
	if mision.tramo_control != 2 or mision.vidas != total:
		return "llegar al punto de control no lo marca o no devuelve una nave (naves %d)" % mision.vidas
	mision._iniciar_tramo(3, false)
	if mision.tramo_control != 2:
		return "el tramo previo al jefe no debe ser punto de control"
	_derribar(mision)
	var arena: TramoArena = mision.tramos[2] as TramoArena
	if mision.tramo != 2 or not mision.en_libre() or mision.nave.global_position.distance_to(arena.ancla.origin) > 5.0:
		return "caer tras la zona abierta no devuelve a su entrada (tramo %d)" % (mision.tramo + 1)
	if mision.limites != arena.limites or mision.tramos[3].activo:
		return "al volver a la zona abierta no quedan sus límites"
	# Antes del jefe: punto de control; caer ahí reaparece ahí mismo.
	mision._iniciar_tramo(3, false)
	mision._iniciar_tramo(4, false)
	if mision.tramo_control != 4:
		return "antes del jefe no hay punto de control"
	_derribar(mision)
	if mision.tramo != 4 or mision.jefe == null:
		return "caer contra el jefe no reaparece ante el jefe"
	# "Reiniciar punto de control" de la pausa también gasta una nave.
	var naves: int = mision.vidas
	mision.reiniciar_punto_control()
	if mision.vidas != naves - 1 or not mision.nave.activa or mision.tramo != 4:
		return "volver al punto de control desde la pausa no gasta una nave"
	# Penalización al terminar: puntaje, medalla y paga.
	mision._terminar(true)
	var r: Dictionary = mision.resultado
	if int(r["naves_perdidas"]) != 4 or not is_equal_approx(float(r["penalizacion_puntaje"]), DatosVidas.penalizacion_puntaje(&"normal", 4)):
		return "el resultado no lleva las naves perdidas y su penalización"
	if int((r["desglose"] as Dictionary)["penalizacion"]) < 0 or String(r["medalla_tope"]) != "" or int(r["derrotas"]) != 0:
		return "resultado sin derrotas mal armado"
	return ""


func test_sin_naves_hay_derrota_y_tres_salidas(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var mision: Mision = _mision(arbol, &"m1")
	var error: String = _comprobar_derrota(mision)
	Base.cerrar(arbol, mision)
	if error.is_empty():
		# Sin nadie que decida (misión suelta), se sigue sola desde el punto de control: nunca queda colgada.
		mision = _mision(arbol, &"m1")
		for _i: int in range(DatosVidas.vidas(&"normal")):
			_derribar(mision)
		if mision.derrotada or mision.finalizada or mision.derrotas != 1 or mision.continuaciones != 1 or mision.vidas != mision.vidas_max:
			error = "sin oyentes, la derrota no sigue sola desde el punto de control"
		Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func _comprobar_derrota(mision: Mision) -> String:
	var avisos: Array[Dictionary] = []
	var cierres: Array[Dictionary] = []
	mision.derrota.connect(func(info: Dictionary) -> void: avisos.append(info))
	mision.terminada.connect(func(r: Dictionary) -> void: cierres.append(r))
	var total: int = mision.vidas_max
	for i: int in range(total):
		if mision.derrotada:
			return "derrota antes de perder todas las naves (%d de %d)" % [i, total]
		if not _derribar(mision):
			return "la nave no cae"
	if not mision.derrotada or mision.finalizada or avisos.size() != 1 or mision.derrotas != 1 or not cierres.is_empty():
		return "sin naves no hay derrota en suspenso (derrotada=%s, finalizada=%s)" % [str(mision.derrotada), str(mision.finalizada)]
	var info: Dictionary = avisos[0]
	if int(info["vidas_max"]) != total or String(info["medalla_tope"]) != "plata" or String(info["radio"]) != "DERROTA_RADIO_M1" \
			or not is_equal_approx(float(info["perdida_creditos"]), DatosVidas.penalizacion_creditos(&"normal", total, 1)):
		return "la derrota no dice lo que cuesta seguir: %s" % str(info)
	# En suspenso: el reloj de la misión no corre y la cámara se aleja de los restos.
	var t0: float = mision.tiempo
	var camara0: Vector3 = mision.camara.global_position
	for _i: int in range(120):
		mision._physics_process(1.0 / 60.0)
	if mision.tiempo != t0 or mision.nave.activa:
		return "durante la derrota la misión sigue corriendo"
	if mision.camara.global_position.distance_to(camara0) < 10.0:
		return "la cámara no se aleja de los restos"
	# Salida 1: seguir desde el punto de control, con todas las naves y su costo.
	mision.continuar_tras_derrota()
	if mision.derrotada or not mision.nave.activa or mision.vidas != total or mision.continuaciones != 1 or mision.tramo != 0:
		return "seguir desde el punto de control no devuelve la nave y las naves"
	if not mision.camara.is_processing():
		return "la cámara no vuelve a seguir a la nave"
	mision.continuar_tras_derrota()
	if mision.continuaciones != 1:
		return "seguir dos veces cuenta doble"
	# Segunda derrota y salida 3: abandonar (al hangar) cierra la misión como fallida sin pantalla de resultados.
	for _i: int in range(total):
		_derribar(mision)
	if not mision.derrotada or avisos.size() != 2 or String(avisos[1]["medalla_tope"]) != "bronce":
		return "la segunda derrota no avisa (o no baja el tope de medalla a bronce)"
	var r: Dictionary = mision.abandonar()
	if not mision.finalizada or bool(r.get("completada", true)) or not cierres.is_empty() or int(r["derrotas"]) != 2 or int(r["continuaciones"]) != 1:
		return "abandonar no cierra la misión como fallida en silencio: %s" % str(cierres.size())
	return ""


func test_penalizacion_en_medalla_y_paga(_arbol: SceneTree) -> String:
	var r: Dictionary = {"mision": "m1", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje_combate": 30000,
		"tiempo": 9999.0, "casco": 0.0, "casco_max": 100.0, "dano_casco": 50.0}
	var limpio: Dictionary = Medallas.calcular(r, &"m1", &"normal")
	if int(limpio["penalizacion"]) != 0 or StringName(limpio["medalla"]) != &"oro":
		return "sin penalización el cálculo cambia (%s)" % str(limpio)
	var con: Dictionary = r.duplicate()
	con["penalizacion_puntaje"] = 0.2
	var penado: Dictionary = Medallas.calcular(con, &"m1", &"normal")
	if int(penado["total"]) != int(limpio["total"]) - roundi(float(int(limpio["total"])) * 0.2) or int(penado["penalizacion"]) <= 0:
		return "las naves perdidas no restan su fracción del puntaje"
	if StringName(penado["medalla"]) == &"oro":
		return "con −20 %% de 30.000 no debería quedar el oro de m1"
	var topado: Dictionary = r.duplicate()
	topado["medalla_tope"] = "plata"
	if StringName(Medallas.calcular(topado, &"m1", &"normal")["medalla"]) != &"plata":
		return "seguir tras una derrota no limita la medalla a plata"
	topado["medalla_tope"] = "bronce"
	if StringName(Medallas.calcular(topado, &"m1", &"normal")["medalla"]) != &"bronce":
		return "el tope de bronce no se aplica"
	# Paga: solo se pierde de base + puntaje; Núcleos y medallas se cobran enteros.
	var base: Dictionary = {"mision": "m1", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": 20000,
		"nucleos": [0, 1], "medalla": "plata", "insignias": []}
	var sin: Dictionary = Progreso.registrar(Progreso.nuevo(), base)
	var penada: Dictionary = base.duplicate(true)
	penada["penalizacion_creditos"] = 0.25
	var p: Dictionary = Progreso.nuevo()
	var cr: Dictionary = Progreso.registrar(p, penada)
	var esperado: int = -roundi(float(int(sin["base"]) + int(sin["puntaje"])) * 0.25)
	if sin.has("perdidos") or int(cr.get("perdidos", 0)) != esperado or esperado >= 0:
		return "la paga no pierde el 25 %% de base + puntaje (%s)" % str(cr)
	if int(cr["total"]) != int(sin["total"]) + esperado or int(cr["nucleos"]) != int(sin["nucleos"]) or int(cr["medallas"]) != int(sin["medallas"]):
		return "la penalización toca Núcleos o medallas, o el total no cuadra"
	if int(p["creditos"]) != int(cr["total"]):
		return "los créditos guardados no son el total penalizado"
	var nota: String = Flujo.nota_naves({"vidas_max": 4, "naves_perdidas": 2, "desglose": {"penalizacion": 800}, "medalla_tope": "plata"}, cr)
	if not nota.contains("800") or not nota.contains(str(-esperado)) or Flujo.nota_naves({"vidas_max": 4, "naves_perdidas": 0}, {}) != "":
		return "la nota de resultados no dice lo perdido: %s" % nota
	return ""


func test_pantalla_de_derrota(arbol: SceneTree) -> String:
	var pantalla: PantallaDerrota = PantallaDerrota.new()
	arbol.root.add_child(pantalla)
	var info: Dictionary = {"mision": "m5", "vidas_max": 4, "perdida_creditos": 0.6, "medalla_tope": "plata", "radio": "DERROTA_RADIO_M5",
		"nombre_control": "ZONA"}
	pantalla.mostrar(info)
	var elegidas: Array[String] = []
	pantalla.continuar_control.connect(func() -> void: elegidas.append("control"))
	pantalla.reiniciar_mision.connect(func() -> void: elegidas.append("reiniciar"))
	pantalla.ir_hangar.connect(func() -> void: elegidas.append("hangar"))
	var error: String = ""
	var costo: String = PantallaDerrota.texto_costo(info)
	if not costo.contains("60") or not costo.contains("4") or not costo.contains(TranslationServer.translate("MEDALLA_PLATA")):
		error = "la derrota no dice claro lo que se pierde: %s" % costo
	elif pantalla._botones.size() != 3 or not pantalla._btn_control.disabled:
		error = "los tres botones deben existir y esperar un momento antes de aceptar"
	elif pantalla._radio_texto == "DERROTA_RADIO_M5" or pantalla._radio_texto.is_empty():
		error = "falta el mensaje de radio del mando para m5"
	if error.is_empty():
		pantalla._btn_control.pressed.emit()
		if not elegidas.is_empty():
			error = "se puede elegir antes de que entren los botones"
	if error.is_empty():
		pantalla.saltar_entrada()
		if not pantalla._btn_control.has_focus() or pantalla._btn_control.disabled:
			error = "al entrar los botones el foco no queda en seguir desde el punto de control"
		elif pantalla._btn_control.get_node(pantalla._btn_control.focus_neighbor_bottom) != pantalla._btn_reiniciar \
				or pantalla._btn_reiniciar.get_node(pantalla._btn_reiniciar.focus_neighbor_bottom) != pantalla._btn_hangar:
			error = "las tres salidas no se recorren con arriba/abajo"
	if error.is_empty():
		pantalla._btn_reiniciar.pressed.emit()
		pantalla._btn_hangar.pressed.emit()
		if elegidas != ["reiniciar"]:
			error = "elegir una salida no la emite una sola vez: %s" % str(elegidas)
	for id: StringName in DatosCampana.ORDEN:
		var clave: String = String(DatosVidas.RADIO.get(id, ""))
		if error.is_empty() and (clave.is_empty() or TranslationServer.translate(clave) == clave):
			error = "falta la línea de radio de derrota de %s" % id
	arbol.root.remove_child(pantalla)
	pantalla.free()
	Sonido.parar_musica(0.0)
	return error


func test_el_bot_sigue_desde_el_punto_de_control(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var mision: Mision = _mision(arbol, &"m1")
	var director: DirectorBot = DirectorBot.new()
	director._mision = mision
	mision.derrota.connect(director._al_ser_derrotado)
	for _i: int in range(mision.vidas_max):
		_derribar(mision)
	var error: String = ""
	if not mision.derrotada:
		error = "no hay derrota que decidir"
	await arbol.process_frame
	if error.is_empty() and (mision.derrotada or mision.continuaciones != 1 or not mision.nave.activa or mision.finalizada):
		error = "el bot no sigue desde el punto de control tras la derrota"
	if error.is_empty():
		mision._terminar(true)
		var registro: Dictionary = mision.resultado.duplicate(true)
		director._partidas.append(registro)
		var resumen: Dictionary = director.armar_informe()["resumen"]
		if int(resumen.get("derrotas", -1)) != 1 or int(resumen["muertes"]) != mision.vidas_max:
			error = "el informe del bot no cuenta las derrotas aparte de las muertes: %s" % str(resumen)
	director.free()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_arcade_y_misiones_sueltas_no_cambian(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var error: String = ""
	# Arcade: sus 3 vidas; con la última, fin de la partida (sin pantalla de derrota).
	Juego.modo = &"arcade"
	var arcade: Mision = _mision(arbol, &"m1", &"arcade")
	arcade.vidas = int(DatosCampana.ARCADE["vidas"])
	var avisos: Array[int] = [0]
	arcade.derrota.connect(func(_info: Dictionary) -> void: avisos[0] += 1)
	if arcade.vidas_max != 0 or arcade.control_declarado():
		error = "arcade usa las naves o los puntos de control de la campaña"
	arcade._iniciar_tramo(1, false)
	_derribar(arcade)
	if error.is_empty() and (arcade.tramo != 1 or arcade.vidas != 2):
		error = "arcade ya no reaparece al inicio del tramo en curso"
	_derribar(arcade)
	_derribar(arcade)
	if error.is_empty() and (not arcade.finalizada or arcade.completada or avisos[0] != 0):
		error = "arcade sin vidas no termina la partida como antes"
	Base.cerrar(arbol, arcade)
	# Escena de prueba (y arenas de jefe): reintentos sin límite, como siempre.
	Juego.modo = &"campana"
	var suelta: Mision = _mision(arbol, &"prueba")
	if error.is_empty() and (suelta.vidas != -1 or suelta.vidas_max != 0 or suelta.control_declarado()):
		error = "la escena de prueba ya no tiene reintentos sin límite"
	for _i: int in range(6):
		_derribar(suelta)
	if error.is_empty() and (suelta.finalizada or suelta.derrotada or suelta.reinicios != 6):
		error = "la escena de prueba ya no deja reintentar sin límite"
	Base.cerrar(arbol, suelta)
	# Vuelo libre: explorar no gasta naves.
	Juego.modo = &"vuelo_libre"
	var libre: Mision = _mision(arbol, &"m1", &"vuelo_libre")
	if error.is_empty() and (libre.vidas != -1 or libre.vidas_max != 0):
		error = "vuelo libre cuenta naves"
	Base.cerrar(arbol, libre)
	_restaurar(estado)
	return error
