extends RefCounted
## v1.4 · MANEJO: (r) freno libre (siempre frena, también disparando y con la barra de turbo vacía; frenos calientes),
## (u) sobrevuelo (hover) y sigilo (perder el rastro, búsqueda, redescubrir, misiles, coste, bot), (o) daño por zonas que
## se siente (deriva, giro, velocidad, aceleración, cadencia, estática; reparación) y (q) cámara lenta clara (recarga rápida,
## tutorial, medidor). Las pruebas MIDEN el cambio de manejo.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const DT: float = 1.0 / 60.0


func _vuelo() -> Vuelo:
	return Vuelo.new(DatosNaves.nave(&"vector"))


func _pasos(vuelo: Vuelo, segundos: float, ejes: Vector2 = Vector2.ZERO, turbo: bool = false, freno: bool = false) -> void:
	for _i: int in range(roundi(segundos / DT)):
		vuelo.paso(DT, ejes, 0.0, turbo, freno, 0, false)


## Segundos hasta alcanzar `objetivo` m/s sin tocar nada (tope 10 s).
func _tiempo_hasta(vuelo: Vuelo, objetivo: float, turbo: bool = false) -> float:
	var t: float = 0.0
	while vuelo.velocidad < objetivo - 0.01 and t < 10.0:
		vuelo.paso(DT, Vector2.ZERO, 0.0, turbo, false, 0, false)
		t += DT
	return t


func _zonas(golpes: Dictionary) -> DanosZonas:
	var danos: DanosZonas = DanosZonas.new()
	for zona: StringName in golpes:
		danos.dano[zona] = float(golpes[zona])
	return danos


## Pasa a un Vuelo las consecuencias de un estado de daño (lo que hace la Nave cada tick).
func _aplicar(vuelo: Vuelo, danos: DanosZonas) -> void:
	vuelo.sesgo = danos.sesgo()
	vuelo.factor_empuje = danos.factor_empuje()
	vuelo.factor_gasto_turbo = danos.factor_gasto_turbo()
	vuelo.factor_giro_izq = danos.factor_giro(false)
	vuelo.factor_giro_der = danos.factor_giro(true)
	vuelo.factor_aceleracion = danos.factor_aceleracion()
	vuelo.factor_turbo = danos.factor_turbo()
	vuelo.alabeo_sesgo = danos.alabeo_sesgo()


func _pared(arbol: SceneTree, mision: Mision, centro: Vector3, normal: Vector3, lado: float = 240.0) -> StaticBody3D:
	var cuerpo: StaticBody3D = StaticBody3D.new()
	cuerpo.collision_layer = Capas.MUNDO
	cuerpo.collision_mask = 0
	var forma: CollisionShape3D = CollisionShape3D.new()
	var caja: BoxShape3D = BoxShape3D.new()
	caja.size = Vector3(lado, lado, 8.0)
	forma.shape = caja
	cuerpo.add_child(forma)
	mision.add_child(cuerpo)
	cuerpo.global_transform = Transform3D(Util3D.mirando(normal), centro)
	await arbol.physics_frame
	await arbol.physics_frame
	return cuerpo


## Misión de prueba con la nave quieta en un punto despejado y SIN los enemigos propios de la arena (se devuelven aparte
## para restaurarlos al cerrar): [mision, nave, enemigos_originales].
func _escena(arbol: SceneTree) -> Array:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	nave.limites = null
	nave.carril = null
	var donde: Vector3 = Base.lejos(mision, 0)
	nave.global_position = donde
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_basis = Basis.IDENTITY
	var originales: Array[Enemigo] = mision.enemigos.duplicate()
	for e: Enemigo in originales:
		e.set_physics_process(false)
	mision.enemigos.clear()
	return [mision, nave, originales]


func _cerrar(arbol: SceneTree, mision: Mision, originales: Array[Enemigo]) -> void:
	for e: Enemigo in mision.enemigos.duplicate():
		if is_instance_valid(e) and not e in originales:
			e.retirar()
	mision.enemigos.clear()
	mision.enemigos.append_array(originales)
	Base.cerrar(arbol, mision)


func _sigilo(nave: Nave, segundos: float) -> void:
	for _i: int in range(roundi(segundos / DT)):
		nave.sigilo.avanzar(DT)


# --- (r) Freno libre ---------------------------------------------------------------------------------------------

func test_frena_con_la_barra_de_turbo_vacia(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	vuelo.freno_presion = DatosFreno.BOT_PRESION
	# Reproduce el fallo: 2,5 s de turbo vacían la barra y la bloquean; antes el freno dejaba de responder.
	_pasos(vuelo, 2.5, Vector2.ZERO, true)
	if vuelo.turbo_barra > 0.0 or not vuelo._turbo_bloqueado:
		return "la barra de turbo debía quedar vacía y bloqueada (%.2f)" % vuelo.turbo_barra
	vuelo.paso(DT, Vector2.ZERO, 0.0, false, true, 0, false)
	if not vuelo.freno_activo:
		return "con la barra de turbo vacía el freno no responde"
	_pasos(vuelo, 1.0, Vector2.ZERO, false, true)
	if not is_equal_approx(vuelo.velocidad, float(vuelo.datos["velocidad_freno"])):
		return "con la barra vacía no llega a la velocidad de freno: %.1f" % vuelo.velocidad
	return ""


func test_frena_disparando_en_la_nave(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.limites = null
	nave.set_physics_process(false)
	# El caso de Juan: en pleno combate (turbo gastado y bloqueado) dispara y pisa el freno.
	nave.vuelo.turbo_barra = 0.0
	nave.vuelo._turbo_bloqueado = true
	nave.control.disparo = true
	nave.control.freno = true
	nave.control.freno_presion = 0.8
	var disparos: int = nave.armas.disparos
	var rapidez: float = nave.vuelo.velocidad
	for _i: int in range(60):
		nave._physics_process(DT)
	var error: String = ""
	if not nave.vuelo.freno_activo:
		error = "disparando con el turbo gastado, la nave no frena"
	elif nave.vuelo.velocidad > float(nave.datos["velocidad_freno"]) + 0.5:
		error = "disparando no llega a la velocidad de freno (%.1f, venía a %.1f)" % [nave.vuelo.velocidad, rapidez]
	elif nave.armas.disparos <= disparos:
		error = "frenando no dispara"
	elif nave.aerofrenos.apertura < 0.8:
		error = "frenando no abre los aerofrenos"
	nave.control.disparo = false
	nave.control.freno = false
	Base.cerrar(arbol, mision)
	return error


func test_freno_sin_limite_de_uso_y_manda_sobre_el_turbo(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	vuelo.freno_presion = DatosFreno.BOT_PRESION
	for _i: int in range(60 * 40):
		vuelo.paso(DT, Vector2.ZERO, 0.0, false, true, 0, false)
		if not vuelo.freno_activo:
			return "tras un rato frenando el freno se corta"
	if vuelo.turbo_barra < 1.0:
		return "frenar gasta la barra de turbo (%.2f)" % vuelo.turbo_barra
	if not is_equal_approx(vuelo.velocidad, float(vuelo.datos["velocidad_freno"])):
		return "frenando 40 s no se mantiene a la velocidad de freno (%.1f)" % vuelo.velocidad
	var ambos: Vuelo = _vuelo()
	ambos.freno_presion = DatosFreno.BOT_PRESION
	_pasos(ambos, 0.5, Vector2.ZERO, true, true)
	if not ambos.freno_activo or ambos.turbo_activo or ambos.velocidad >= float(ambos.datos["velocidad_base"]):
		return "con freno y turbo a la vez debe mandar el freno"
	return ""


func test_frenos_calientes_tardan_mas_en_recuperar_pero_no_bloquean(_arbol: SceneTree) -> String:
	var base: float = float(DatosNaves.nave(&"vector")["velocidad_base"])
	var frio: Vuelo = _vuelo()
	frio.freno_presion = DatosFreno.BOT_PRESION
	_pasos(frio, 0.5, Vector2.ZERO, false, true)
	if frio.calor_freno != 0.0:
		return "un frenazo normal no calienta los frenos (%.2f)" % frio.calor_freno
	var t_frio: float = _tiempo_hasta(frio, base)
	var caliente: Vuelo = _vuelo()
	caliente.freno_presion = DatosFreno.BOT_PRESION
	_pasos(caliente, DatosFreno.CALOR_GRACIA + DatosFreno.CALOR_LLENAR + 1.0, Vector2.ZERO, false, true)
	if caliente.calor_freno < 0.99:
		return "frenar mucho rato no calienta los frenos (%.2f)" % caliente.calor_freno
	var t_caliente: float = _tiempo_hasta(caliente, base)
	if t_caliente < t_frio * 1.6:
		return "con los frenos calientes debe tardar bastante más en recuperar velocidad (%.2f s frente a %.2f s)" % [t_caliente, t_frio]
	if t_caliente > 2.0:
		return "los frenos calientes no pueden dejar la nave lenta tanto rato (%.2f s)" % t_caliente
	# Sigue frenando igual de bien con los frenos al rojo (no hay bloqueo) y se enfrían solos.
	caliente.calor_freno = 1.0
	_pasos(caliente, 0.6, Vector2.ZERO, false, true)
	if not caliente.freno_activo or caliente.velocidad > float(caliente.datos["velocidad_freno"]) + 0.1:
		return "con los frenos al rojo debe seguir frenando"
	_pasos(caliente, DatosFreno.CALOR_ENFRIAR + 0.5)
	if caliente.calor_freno > 0.0:
		return "los frenos no se enfrían al soltar (%.2f)" % caliente.calor_freno
	return ""


func test_overshoot_exige_un_frenazo_de_verdad(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	nave.vuelo.velocidad = float(nave.datos["velocidad_base"])
	if not Overshoot.frenazo_valido(nave):
		error = "a velocidad de crucero pisar el freno debe contar como frenazo"
	nave.vuelo.velocidad = float(nave.datos["velocidad_freno"])
	if error.is_empty() and Overshoot.frenazo_valido(nave):
		error = "bombear el freno casi parado no puede contar como frenazo"
	nave.vuelo.velocidad = float(nave.datos["velocidad_base"])
	nave.vuelo.hover = true
	if error.is_empty() and Overshoot.frenazo_valido(nave):
		error = "desde el sobrevuelo no hay frenazo"
	nave.vuelo.hover = false
	Base.cerrar(arbol, mision)
	return error


# --- (u) Sobrevuelo ----------------------------------------------------------------------------------------------

func test_hover_entra_sosteniendo_el_freno_a_fondo(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	_pasos(vuelo, DatosFreno.HOVER_SOSTENER * 0.5, Vector2.ZERO, false, true)
	if vuelo.hover:
		return "un frenazo corto no debe entrar en sobrevuelo"
	if vuelo.hover_carga <= 0.0 or vuelo.hover_carga >= 1.0:
		return "sosteniendo el freno a fondo la carga debe subir (%.2f)" % vuelo.hover_carga
	_pasos(vuelo, DatosFreno.HOVER_SOSTENER + 1.5, Vector2.ZERO, false, true)
	if not vuelo.hover:
		return "sosteniendo el freno a fondo no entra en sobrevuelo"
	if vuelo.velocidad != 0.0 or vuelo.desplazamiento.length() > 0.0001:
		return "en sobrevuelo la nave debe quedar detenida (%.2f m/s)" % vuelo.velocidad
	# Con el gatillo a medias (o las frenadas del bot) no se entra nunca: es el freno de siempre.
	var parcial: Vuelo = _vuelo()
	parcial.freno_presion = DatosFreno.BOT_PRESION
	_pasos(parcial, 6.0, Vector2.ZERO, false, true)
	if parcial.hover or not is_equal_approx(parcial.velocidad, float(parcial.datos["velocidad_freno"])):
		return "con el freno a medias no debe entrar en sobrevuelo"
	# Un viraje cerrado frenando a fondo (stick a tope) tampoco: sigue siendo el freno para girar.
	var viraje: Vuelo = _vuelo()
	_pasos(viraje, 4.0, Vector2(1, 0), false, true)
	if viraje.hover or viraje.hover_carga > 0.0:
		return "girando a tope con el freno a fondo no debe entrar en sobrevuelo"
	# En raíl el freno sigue como siempre.
	var rail: Vuelo = _vuelo()
	rail.reiniciar(Basis.IDENTITY, Vuelo.RAIL)
	_pasos(rail, 6.0, Vector2.ZERO, false, true)
	if rail.hover or not is_equal_approx(rail.velocidad, float(rail.datos["velocidad_freno"])):
		return "en raíl no hay sobrevuelo: el freno sigue como en la v1.3"
	return ""


func test_hover_gira_con_calma_y_se_desplaza_despacio(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	_pasos(vuelo, DatosFreno.HOVER_SOSTENER + 1.5, Vector2.ZERO, false, true)
	_pasos(vuelo, 0.6, Vector2(1, 0), false, true)
	var giro_normal: float = float(vuelo.datos["giro_guinada"])
	if vuelo.vel_angular.x < giro_normal * DatosFreno.HOVER_GIRO * 0.9 or vuelo.vel_angular.x > giro_normal * DatosFreno.HOVER_GIRO * 1.05:
		return "en sobrevuelo debe girar con calma (%.2f rad/s; normal %.2f)" % [vuelo.vel_angular.x, giro_normal]
	# Desplazamiento lateral: 2 s a la derecha.
	var lateral: Vuelo = _vuelo()
	_pasos(lateral, DatosFreno.HOVER_SOSTENER + 1.5, Vector2.ZERO, false, true)
	var recorrido: Vector3 = Vector3.ZERO
	lateral.deriva = Vector2(1, 0)
	for _i: int in range(120):
		lateral.paso(DT, Vector2.ZERO, 0.0, false, true, 0, false)
		recorrido += lateral.desplazamiento
	var esperado: float = DatosFreno.HOVER_DERIVA * 2.0
	if recorrido.x < esperado * 0.75 or recorrido.x > esperado * 1.01 or absf(recorrido.z) > 0.01 or absf(recorrido.y) > 0.01:
		return "2 s de desplazamiento lateral: %s (esperaba ~%.0f m a la derecha y nada más)" % [str(recorrido), esperado]
	lateral.deriva = Vector2(0, 1)
	recorrido = Vector3.ZERO
	for _i: int in range(120):
		lateral.paso(DT, Vector2.ZERO, 0.0, false, true, 0, false)
		recorrido += lateral.desplazamiento
	if recorrido.y < esperado * 0.6:
		return "el desplazamiento vertical no sube (%s)" % str(recorrido)
	# Freno + turbo: avanza a paso lento sin gastar turbo.
	lateral.deriva = Vector2.ZERO
	_pasos(lateral, 1.5, Vector2.ZERO, true, true)
	if not lateral.hover or not is_equal_approx(lateral.velocidad, DatosFreno.HOVER_AVANCE) or lateral.turbo_barra < 1.0:
		return "freno + turbo en sobrevuelo debe avanzar a paso lento (%.1f m/s)" % lateral.velocidad
	return ""


func test_salir_del_hover_arranca_en_frio(_arbol: SceneTree) -> String:
	var base: float = float(DatosNaves.nave(&"vector")["velocidad_base"])
	var normal: Vuelo = _vuelo()
	normal.velocidad = 0.0
	var t_normal: float = _tiempo_hasta(normal, base)
	var vuelo: Vuelo = _vuelo()
	_pasos(vuelo, DatosFreno.HOVER_SOSTENER + 1.5, Vector2.ZERO, false, true)
	vuelo.paso(DT, Vector2.ZERO, 0.0, true, false, 0, false)
	if vuelo.hover:
		return "soltar el freno no saca del sobrevuelo"
	if vuelo.turbo_activo:
		return "al salir del sobrevuelo el turbo no puede entrar al instante"
	_pasos(vuelo, 0.3, Vector2.ZERO, true)
	if vuelo.velocidad > base * 0.4:
		return "al salir debe acelerar desde cero, no de golpe (%.1f m/s a los 0,3 s)" % vuelo.velocidad
	var t_salida: float = 0.3 + _tiempo_hasta(vuelo, base, true)
	if t_salida < t_normal * 2.0 or t_salida > 2.2:
		return "el arranque en frío debe notarse sin ser eterno (%.2f s; normal %.2f s)" % [t_salida, t_normal]
	_pasos(vuelo, DatosFreno.ARRANQUE_T, Vector2.ZERO, true)
	if not vuelo.turbo_activo:
		return "pasado el arranque el turbo debe entrar"
	return ""


func test_senales_de_hover_y_frenos(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.limites = null
	nave.set_physics_process(false)
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	var hovers: Array[bool] = []
	var frenos: Array[bool] = []
	var al_hover: Callable = func(activo: bool) -> void: hovers.append(activo)
	var al_freno: Callable = func(calientes: bool) -> void: frenos.append(calientes)
	Eventos.hover_cambio.connect(al_hover)
	Eventos.frenos_calientes.connect(al_freno)
	nave.control.freno = true
	nave.control.freno_presion = 1.0
	for _i: int in range(roundi((DatosFreno.HOVER_SOSTENER + 1.0) / DT)):
		nave._physics_process(DT)
	nave.control.freno = false
	nave._physics_process(DT)
	# Frenos: a medias (sin sobrevuelo) hasta calentarlos y soltar.
	nave.control.freno = true
	nave.control.freno_presion = 0.8
	for _i: int in range(roundi(DatosFreno.CALOR_LLENAR / DT)):
		nave.vuelo.velocidad = maxf(nave.vuelo.velocidad, 20.0)
		nave._physics_process(DT)
	nave.control.freno = false
	for _i: int in range(roundi(DatosFreno.CALOR_ENFRIAR / DT)):
		nave._physics_process(DT)
	Eventos.hover_cambio.disconnect(al_hover)
	Eventos.frenos_calientes.disconnect(al_freno)
	var error: String = ""
	if hovers != [true, false]:
		error = "Eventos.hover_cambio debe avisar al entrar y al salir: %s" % str(hovers)
	elif frenos != [true, false]:
		error = "Eventos.frenos_calientes debe avisar al calentarse y al enfriarse: %s" % str(frenos)
	Base.cerrar(arbol, mision)
	return error


func test_control_del_jugador_en_sobrevuelo(_arbol: SceneTree) -> String:
	var nave: Nave = Nave.new()
	nave.datos = Juego.datos_nave()
	nave.vuelo = Vuelo.new(nave.datos)
	var control: ControlJugador = ControlJugador.new()
	var tipo: StringName = Dispositivos.tipo_actual
	var error: String = ""
	Input.action_press(&"guinada_der")
	Input.action_press(&"mira_arriba")
	# Fuera del sobrevuelo: el stick / WASD gira y no hay desplazamiento.
	control.actualizar(DT, nave)
	if control.ejes.x < 0.5 or control.deriva != Vector2.ZERO:
		error = "fuera del sobrevuelo el stick gira y no desplaza (%s, %s)" % [str(control.ejes), str(control.deriva)]
	nave.vuelo.hover = true
	# Mando: el stick izquierdo sigue girando y el derecho desplaza.
	Dispositivos.tipo_actual = Dispositivos.PLAYSTATION
	control.actualizar(DT, nave)
	if error.is_empty() and (control.ejes.x < 0.5 or control.deriva.y < 0.5 or absf(control.deriva.x) > 0.01):
		error = "con mando, en sobrevuelo el stick izquierdo gira y el derecho desplaza (%s, %s)" % [str(control.ejes), str(control.deriva)]
	# Teclado y ratón: WASD desplaza y el ratón apunta (sin mover el ratón, no gira).
	Dispositivos.tipo_actual = Dispositivos.TECLADO
	nave.vuelo.hover = false
	control.actualizar(DT, nave)
	nave.vuelo.hover = true
	control.actualizar(DT, nave)
	if error.is_empty() and (control.deriva.x < 0.5 or control.ejes.length() > 0.01):
		error = "con teclado, en sobrevuelo WASD desplaza y solo el ratón gira (%s, %s)" % [str(control.ejes), str(control.deriva)]
	Input.action_release(&"guinada_der")
	Input.action_release(&"mira_arriba")
	# Presión del freno: el gatillo a medias no es "a fondo".
	Input.action_press(&"freno", 0.5)
	control.actualizar(DT, nave)
	if error.is_empty() and (not control.freno or absf(control.freno_presion - 0.5) > 0.05 or control.freno_presion >= DatosFreno.HOVER_PRESION):
		error = "el gatillo a medias debe llegar como presión parcial (%.2f)" % control.freno_presion
	Input.action_press(&"freno", 1.0)
	control.actualizar(DT, nave)
	if error.is_empty() and control.freno_presion < DatosFreno.HOVER_PRESION:
		error = "el gatillo (o la tecla) a fondo debe contar como freno a fondo (%.2f)" % control.freno_presion
	Input.action_release(&"freno")
	control.actualizar(DT, nave)
	Dispositivos.tipo_actual = tipo
	control.free()
	nave.free()
	return error


func test_bot_dosifica_turbo_y_freno_como_la_barra_de_la_v13(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	var bot: ControlBot = ControlBot.new()
	var error: String = ""
	# Frenada táctica sostenida: dura lo que duraba la barra (1 / freno_gasto s) y se corta.
	var t: float = 0.0
	while t < 10.0:
		bot.freno = true
		bot.turbo = false
		bot.freno_presion = DatosFreno.BOT_PRESION
		bot._dosificar_freno(DT, nave)
		if not bot.freno:
			break
		t += DT
	var esperado: float = 1.0 / float(nave.datos["freno_gasto"])
	if absf(t - esperado) > 0.1:
		error = "la frenada táctica del bot debe durar %.2f s seguidos (duró %.2f)" % [esperado, t]
	# Agotada: ni freno ni turbo hasta recuperar el mínimo (espera + recarga).
	var espera: float = 0.0
	while espera < 10.0:
		bot.freno = true
		bot.turbo = false
		bot._dosificar_freno(DT, nave)
		espera += DT
		if bot.freno:
			break
	var minimo: float = float(nave.datos["turbo_espera"]) + float(nave.datos["turbo_minimo"]) / float(nave.datos["turbo_recarga"])
	if error.is_empty() and absf(espera - minimo) > 0.15:
		error = "agotada la reserva debe esperar %.2f s (esperó %.2f)" % [minimo, espera]
	# El turbo gasta la misma reserva; el freno a fondo del sobrevuelo no pasa por ella.
	bot._freno_reserva = 0.0
	bot._freno_agotado = true
	bot.turbo = true
	bot.freno = false
	bot._dosificar_freno(DT, nave)
	if error.is_empty() and bot.turbo:
		error = "sin reserva el bot tampoco pide turbo (barra compartida de la v1.3)"
	bot.freno = true
	bot.turbo = false
	bot.freno_presion = 1.0
	bot._dosificar_freno(DT, nave)
	if error.is_empty() and not bot.freno:
		error = "el freno a fondo del sobrevuelo no depende de la reserva"
	bot.free()
	Base.cerrar(arbol, mision)
	return error


# --- (u) Sigilo --------------------------------------------------------------------------------------------------

func test_enemigo_pierde_el_rastro_busca_y_redescubre(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var origen: Vector3 = nave.global_position
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, origen + Vector3(0, 0, -260)), 0)
	caza.set_physics_process(false)
	var error: String = ""
	var ocultos: Array[bool] = []
	var al_ocultar: Callable = func(oculto: bool) -> void: ocultos.append(oculto)
	Eventos.oculto_cambio.connect(al_ocultar)
	_sigilo(nave, 3.0)
	if caza.rastro_perdido or caza.jugador() == null or nave.sigilo.estado != DatosSigilo.DETECTADO:
		error = "a la vista, el caza no debe perder el rastro (estado %s)" % nave.sigilo.estado
	# Una pared entre los dos: lo tapa.
	var pared: StaticBody3D = await _pared(arbol, mision, origen + Vector3(0, 0, -60), Vector3(0, 0, 1))
	nave.global_position = origen
	if error.is_empty():
		_sigilo(nave, DatosSigilo.PERDER_T * 0.5)
		if caza.rastro_perdido:
			error = "pierde el rastro al instante (debe tardar %.1f s)" % DatosSigilo.PERDER_T
		elif nave.sigilo.estado != DatosSigilo.CUBIERTO or nave.sigilo.progreso <= 0.2:
			error = "tapado y aún con rastro el estado debe ser 'cubierto' con progreso (%s, %.2f)" % [nave.sigilo.estado, nave.sigilo.progreso]
	if error.is_empty():
		_sigilo(nave, DatosSigilo.PERDER_T)
		if not caza.rastro_perdido or caza.busqueda == null or caza.jugador() != null:
			error = "tras %.1f s sin línea de visión el caza debe perder el rastro y dejar de apuntar" % DatosSigilo.PERDER_T
		elif nave.sigilo.estado != DatosSigilo.BUSCADO or not nave.sigilo.oculto or ocultos != [true]:
			error = "con el caza buscando el estado debe ser 'buscado' y avisar por Eventos.oculto_cambio (%s, %s)" % [nave.sigilo.estado, str(ocultos)]
	if error.is_empty():
		# Va al último punto donde la vio: se acerca sin atravesar la pared y luego patrulla alrededor.
		var antes: float = caza.global_position.distance_to(caza.busqueda.centro)
		var cruzo: bool = false
		var lado: float = caza.global_position.z - (origen.z - 60.0)
		for _i: int in range(60 * 6):
			caza._physics_process(DT)
			if signf(caza.global_position.z - (origen.z - 60.0)) != signf(lado) and absf(caza.global_position.x - origen.x) < 118.0 \
					and absf(caza.global_position.y - origen.y) < 118.0:
				cruzo = true
		var despues: float = caza.global_position.distance_to(caza.busqueda.centro)
		if despues > antes - 60.0 and caza.busqueda.indice < 0:
			error = "buscando debe ir hacia el último punto donde la vio (%.0f m -> %.0f m)" % [antes, despues]
		elif cruzo:
			error = "el caza atravesó la pared buscando"
		elif caza.velocidad_mundo.length() < 20.0:
			error = "buscando debe seguir moviéndose (%.1f m/s)" % caza.velocidad_mundo.length()
	if error.is_empty():
		# Disparar delata aunque siga tapada.
		nave.sigilo.revelar()
		if caza.rastro_perdido or caza.jugador() == null:
			error = "disparar cerca debe devolverle el rastro"
		_sigilo(nave, DatosSigilo.PERDER_T + 0.6)
		if error.is_empty() and not caza.rastro_perdido and not nave.sigilo.hay_linea(caza.global_position, nave.global_position):
			error = "tras delatarse, si sigue tapada la vuelve a perder"
	if error.is_empty():
		# Se quita la cobertura: la redescubre por línea de visión.
		pared.queue_free()
		await arbol.physics_frame
		await arbol.physics_frame
		nave.global_position = origen
		_sigilo(nave, 0.5)
		if caza.rastro_perdido or caza.busqueda != null or caza.jugador() == null:
			error = "con línea de visión debe redescubrirla"
		elif nave.sigilo.estado != DatosSigilo.DETECTADO or nave.sigilo.detectado_t <= 0.0 or ocultos.back() != false:
			error = "al redescubrirla el HUD debe avisar 'detectado' (%s)" % nave.sigilo.estado
	Eventos.oculto_cambio.disconnect(al_ocultar)
	_cerrar(arbol, mision, escena[2])
	return error


func test_jefes_vesper_y_centinelas(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var origen: Vector3 = nave.global_position
	var originales: Array[Enemigo] = escena[2]
	var error: String = ""
	for e: Enemigo in originales:
		if e is ParteJefe and not e.rastro_firme():
			error = "las partes de jefe no pueden perder el rastro (rompería sus fases)"
	var vesper: Enemigo = mision.crear_enemigo(&"vesper", Transform3D(Basis.IDENTITY, origen + Vector3(30, 0, -260)), 0)
	var torreta: Enemigo = mision.crear_enemigo(&"torreta", Transform3D(Basis.IDENTITY, origen + Vector3(-30, 0, -260)), 0)
	var orbe: Enemigo = mision.crear_enemigo(&"orbe", Transform3D(Basis.IDENTITY, origen + Vector3(0, 30, -260)), 0)
	for e: Enemigo in [vesper, torreta, orbe]:
		e.set_physics_process(false)
	await _pared(arbol, mision, origen + Vector3(0, 0, -60), Vector3(0, 0, 1))
	nave.global_position = origen
	_sigilo(nave, DatosSigilo.PERDER_T + 1.0)
	if error.is_empty() and (vesper.rastro_perdido or vesper.jugador() == null):
		error = "VESPER no pierde el rastro"
	if error.is_empty() and (orbe.rastro_perdido or orbe.cuenta_sigilo()):
		error = "un proyectil interceptable ni pierde el rastro ni cuenta como vigía"
	if error.is_empty() and (not torreta.rastro_perdido or torreta.jugador() != null or torreta.busqueda == null or torreta.busqueda.busca):
		error = "una torreta tapada deja de apuntar y vigila (no sale a buscar)"
	if error.is_empty():
		var donde: Vector3 = torreta.global_position
		for _i: int in range(120):
			torreta._physics_process(DT)
		if torreta.global_position.distance_to(donde) > 0.01 or torreta.en_aviso():
			error = "la torreta sin rastro no se mueve ni prepara ataques"
	if error.is_empty() and nave.sigilo.estado != DatosSigilo.DETECTADO:
		error = "con VESPER vivo (no pierde el rastro) el estado sigue siendo 'detectado' (%s)" % nave.sigilo.estado
	_cerrar(arbol, mision, originales)
	return error


func test_no_pierde_el_rastro_en_mitad_de_un_ataque(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -200)), 0)
	caza.set_physics_process(false)
	caza.cambiar_estado(&"aviso")
	var error: String = ""
	for _i: int in range(40):
		caza.sigilo_revisar(false, 0.125, nave.global_position)
	if caza.rastro_perdido:
		error = "un enemigo con el ataque ya avisado lo termina: no pierde el rastro a mitad"
	caza.cambiar_estado(&"atacar")
	caza.sigilo_revisar(false, 0.125, nave.global_position)
	if error.is_empty() and not caza.rastro_perdido:
		error = "acabado el ataque, sin línea de visión, debe perder el rastro"
	_cerrar(arbol, mision, escena[2])
	return error


func test_misil_enemigo_pierde_el_blanco_tras_la_cobertura(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var origen: Vector3 = nave.global_position
	var datos_misil: Dictionary = {"dano": 10.0, "velocidad": 60.0, "giro": 1.2, "vida": 6.0, "proximidad": 4.0}
	var error: String = ""
	# Sin cobertura: sigue fijado.
	mision.misiles_enemigos.lanzar(origen + Vector3(0, 0, -300), Vector3(0, 0, 1), nave, datos_misil, null)
	var libre: Misil = null
	for m: Misil in mision.misiles_enemigos.misiles:
		if m.activo:
			libre = m
	if libre == null:
		error = "no se lanzó el misil de prueba"
	else:
		libre.set_physics_process(false)
		for _i: int in range(60):
			libre._physics_process(DT)
		if libre.perdido:
			error = "sin cobertura el misil no debe perder el blanco (%s)" % libre.motivo_fallo
		libre.apagar()
	# Con una pared delgada a un lado de su trayectoria que tapa la línea: lo pierde por cobertura.
	await _pared(arbol, mision, origen + Vector3(0, 0, -40), Vector3(0, 0, 1), 60.0)
	nave.global_position = origen
	if error.is_empty():
		mision.misiles_enemigos.lanzar(origen + Vector3(0, 0, -300), Vector3(0, 0, 1), nave, datos_misil, null)
		var tapado: Misil = null
		for m: Misil in mision.misiles_enemigos.misiles:
			if m.activo:
				tapado = m
		tapado.set_physics_process(false)
		var motivo: StringName = &""
		for _i: int in range(60):
			tapado._physics_process(DT)
			if tapado.perdido:
				motivo = tapado.motivo_fallo
				break
		if motivo != &"cobertura":
			error = "con la cobertura cortando la línea el misil debe perder el blanco (motivo '%s')" % motivo
		if tapado.activo:
			tapado.apagar()
	_cerrar(arbol, mision, escena[2])
	return error


func test_rayos_escalonados_y_patron_de_busqueda(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var n: int = 20
	for i: int in range(n):
		var e: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(float(i) * 12.0 - 120.0, 40, -250)), 0)
		e.set_physics_process(false)
	var antes: int = nave.sigilo.rayos
	_sigilo(nave, 2.0)
	var por_segundo: float = float(nave.sigilo.rayos - antes) / 2.0
	var error: String = ""
	var esperado: float = float(n) * DatosSigilo.HZ
	if por_segundo > esperado * 1.1 or por_segundo < esperado * 0.8:
		error = "con %d enemigos deben salir ~%.0f rayos/s (un rayo por enemigo a %.0f Hz) y salen %.0f" % [n, esperado, DatosSigilo.HZ, por_segundo]
	# El patrón de búsqueda se abre en anillos crecientes con tope.
	var b: Busqueda = Busqueda.new(mision.enemigos[0], Vector3(10, 20, 30), true)
	var r0: float = Vector2(b.punto_patron(0).x - 10.0, b.punto_patron(0).z - 30.0).length()
	var r1: float = Vector2(b.punto_patron(DatosSigilo.BUSCAR_PUNTOS).x - 10.0, b.punto_patron(DatosSigilo.BUSCAR_PUNTOS).z - 30.0).length()
	var r9: float = Vector2(b.punto_patron(DatosSigilo.BUSCAR_PUNTOS * 30).x - 10.0, b.punto_patron(DatosSigilo.BUSCAR_PUNTOS * 30).z - 30.0).length()
	if error.is_empty() and (not is_equal_approx(r0, DatosSigilo.BUSCAR_RADIO) or r1 <= r0 or not is_equal_approx(r9, DatosSigilo.BUSCAR_RADIO_MAX)):
		error = "el patrón de búsqueda debe crecer por anillos hasta el tope (%.0f, %.0f, %.0f)" % [r0, r1, r9]
	if error.is_empty() and b.punto_patron(0).distance_to(b.punto_patron(1)) < 20.0:
		error = "los puntos del patrón deben repartirse alrededor"
	_cerrar(arbol, mision, escena[2])
	return error


func test_sigilo_no_se_aplica_en_rail_y_suelta_a_los_buscadores(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -200)), 0)
	caza.set_physics_process(false)
	caza.ultima_vista = nave.global_position
	caza.perder_rastro()
	var error: String = ""
	if caza.busqueda == null:
		error = "perder_rastro no creó la búsqueda"
	# Nave caída (o tramo de raíl): nadie busca.
	nave.activa = false
	nave.sigilo.avanzar(DT)
	if error.is_empty() and (caza.rastro_perdido or caza.busqueda != null or nave.sigilo.estado != DatosSigilo.LIBRE):
		error = "sin nave activa (o fuera del vuelo libre) los buscadores deben volver a su IA"
	nave.activa = true
	_cerrar(arbol, mision, escena[2])
	return error


func test_indicador_del_hud(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var indicador: IndicadorSigilo = IndicadorSigilo.crear(mision)
	arbol.root.add_child(indicador)
	var error: String = ""
	if indicador.debe_verse():
		error = "sin sobrevuelo ni sigilo el indicador no se ve"
	nave.vuelo.hover_carga = 0.5
	if error.is_empty() and (not indicador.debe_verse() or not is_equal_approx(indicador.hover(), 0.5)):
		error = "cargando el sobrevuelo debe verse la barra"
	nave.vuelo.hover = true
	if error.is_empty() and indicador.hover() != 1.0:
		error = "en sobrevuelo la barra va llena"
	nave.vuelo.hover = false
	nave.vuelo.hover_carga = 0.0
	nave.sigilo.estado = DatosSigilo.BUSCADO
	if error.is_empty() and (indicador.estado_visible() != DatosSigilo.BUSCADO or not indicador.debe_verse()):
		error = "'te buscan' debe verse"
	nave.sigilo.estado = DatosSigilo.DETECTADO
	if error.is_empty() and indicador.debe_verse():
		error = "detectado en campo abierto no debe llenar la pantalla de avisos"
	nave.sigilo.detectado_t = 1.0
	if error.is_empty() and indicador.estado_visible() != DatosSigilo.DETECTADO:
		error = "al ser redescubierto debe avisar 'detectado' un momento"
	nave.sigilo.detectado_t = 0.0
	for estado: StringName in [DatosSigilo.DETECTADO, DatosSigilo.CUBIERTO, DatosSigilo.BUSCADO, DatosSigilo.OCULTO]:
		var clave: String = IndicadorSigilo.texto_estado(estado)
		if error.is_empty() and (clave.is_empty() or indicador.tr(clave) == clave):
			error = "falta el texto del estado %s" % estado
	for _i: int in range(20):
		indicador._process(DT)
	arbol.root.remove_child(indicador)
	indicador.free()
	_cerrar(arbol, mision, escena[2])
	return error


func test_bot_frena_sin_sobrevolar_y_busca_cobertura(arbol: SceneTree) -> String:
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var origen: Vector3 = nave.global_position
	var error: String = ""
	if DatosFreno.BOT_PRESION >= DatosFreno.HOVER_PRESION:
		error = "las frenadas tácticas del bot no pueden contar como freno a fondo"
	var bot: ControlBot = ControlBot.new()
	mision.add_child(bot)
	# Lejos de la arena: sin su zona de límites ni su jefe (contra un jefe el bot no se esconde: no pierde el rastro).
	mision.limites = null
	mision.jefe = null
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, origen + Vector3(0, 0, -300)), 0)
	caza.set_physics_process(false)
	var espacio: PhysicsDirectSpaceState3D = nave.get_world_3d().direct_space_state
	if error.is_empty() and bot.buscar_cobertura(mision, nave, espacio) != Vector3.INF:
		error = "en campo abierto no hay cobertura que encontrar"
	# Una pared grande y cercana entre la nave y el caza: al otro lado de la nave queda sombra.
	await _pared(arbol, mision, origen + Vector3(0, 0, -25), Vector3(0, 0, 1))
	nave.global_position = origen
	var punto: Vector3 = bot.buscar_cobertura(mision, nave, espacio)
	if error.is_empty():
		if punto == Vector3.INF:
			error = "con una pared cerca debe encontrar dónde esconderse"
		elif nave.sigilo.hay_linea(caza.global_position, punto):
			error = "el punto de cobertura está a la vista del enemigo"
		elif punto.distance_to(origen) > DatosSigilo.BOT_RADIO + 1.0:
			error = "la cobertura debe estar cerca (%.0f m)" % punto.distance_to(origen)
	if error.is_empty():
		# Con el escudo a cero y el casco bajo, se esconde; con escudo, no.
		nave.salud.escudo = nave.salud.escudo_max
		if bot._tactica_cobertura(mision, nave, espacio):
			error = "con escudo no se esconde"
		nave.salud.escudo = 0.0
		nave.salud.vida = nave.salud.vida_max * 0.3
		if error.is_empty() and (not bot._tactica_cobertura(mision, nave, espacio) or bot.escondidas != 1):
			error = "con el escudo a cero y el casco bajo debe ir a esconderse"
		nave.salud.escudo = nave.salud.escudo_max
		if error.is_empty() and bot._tactica_cobertura(mision, nave, espacio):
			error = "recuperado el escudo debe salir de la cobertura"
	mision.remove_child(bot)
	bot.free()
	_cerrar(arbol, mision, escena[2])
	return error


# --- (o) El daño por zonas se siente -----------------------------------------------------------------------------

func test_ala_danada_tira_gira_peor_y_alabea(_arbol: SceneTree) -> String:
	var sano: Vuelo = _vuelo()
	var roto: Vuelo = _vuelo()
	_aplicar(roto, _zonas({DatosDanoZonas.ALA_IZQ: 1.0}))
	# Deriva lateral en 3 s sin tocar el stick.
	var pos_sano: Vector3 = Vector3.ZERO
	var pos_roto: Vector3 = Vector3.ZERO
	for _i: int in range(180):
		sano.paso(DT, Vector2.ZERO, 0.0, false, false, 0, false)
		roto.paso(DT, Vector2.ZERO, 0.0, false, false, 0, false)
		pos_sano += sano.desplazamiento
		pos_roto += roto.desplazamiento
	if absf(pos_sano.x) > 0.01:
		return "la nave sana no deriva"
	if pos_roto.x > -25.0:
		return "con el ala izquierda destruida debe derivar claramente a la izquierda en 3 s (%.1f m)" % pos_roto.x
	if roto.alabeo > -0.2:
		return "el alabeo debe colgar hacia el ala rota (%.2f rad)" % roto.alabeo
	# Radio de giro a fondo hacia cada lado (m) = velocidad / giro.
	var radios: Dictionary = {}
	for lado: float in [-1.0, 1.0]:
		var s: Vuelo = _vuelo()
		var r: Vuelo = _vuelo()
		_aplicar(r, _zonas({DatosDanoZonas.ALA_IZQ: 1.0}))
		_pasos(s, 1.0, Vector2(lado, 0))
		_pasos(r, 1.0, Vector2(lado, 0))
		radios[lado] = [s.velocidad / absf(s.vel_angular.x), r.velocidad / absf(r.vel_angular.x)]
	var sano_r: float = (radios[1.0] as Array)[0]
	var hacia_sano: float = (radios[1.0] as Array)[1]
	var hacia_roto: float = (radios[-1.0] as Array)[1]
	if hacia_sano < sano_r * 1.6:
		return "girar hacia el lado sano debe costar bastante más (radio %.0f m; sana %.0f m)" % [hacia_sano, sano_r]
	if hacia_roto >= hacia_sano or hacia_roto < sano_r * 1.05:
		return "el giro debe ser asimétrico: algo peor hacia el ala rota (%.0f m) y mucho peor hacia la sana (%.0f m)" % [hacia_roto, hacia_sano]
	if hacia_sano > sano_r * 3.0:
		return "tiene que seguir siendo manejable (radio %.0f m frente a %.0f m)" % [hacia_sano, sano_r]
	# Manejable: el piloto compensa el tirón con un poco de stick y vuela recto.
	var compensa: Vuelo = _vuelo()
	_aplicar(compensa, _zonas({DatosDanoZonas.ALA_IZQ: 1.0}))
	_pasos(compensa, 1.0, Vector2(-compensa.sesgo, 0))
	if absf(compensa.vel_angular.x) > 0.01:
		return "con el stick se debe poder compensar el tirón (%.3f rad/s)" % compensa.vel_angular.x
	# A medio dañar se nota menos que destruida.
	var medio: DanosZonas = _zonas({DatosDanoZonas.ALA_IZQ: 0.7})
	var total: DanosZonas = _zonas({DatosDanoZonas.ALA_IZQ: 1.0})
	if not (absf(medio.sesgo()) > 0.05 and absf(medio.sesgo()) < absf(total.sesgo()) and medio.factor_giro(true) > total.factor_giro(true)):
		return "los efectos deben crecer con el nivel de daño"
	return ""


func test_motor_danado_pierde_velocidad_aceleracion_y_turbo(_arbol: SceneTree) -> String:
	var sano: Vuelo = _vuelo()
	var roto: Vuelo = _vuelo()
	_aplicar(roto, _zonas({DatosDanoZonas.MOTOR: 1.0}))
	_pasos(sano, 2.0)
	_pasos(roto, 2.0)
	var crucero: float = roto.velocidad / sano.velocidad
	if crucero > 0.8 or crucero < 0.6:
		return "motor destruido: la velocidad máxima de crucero debe bajar de forma notoria pero manejable (%.0f %%)" % (crucero * 100.0)
	var s_turbo: Vuelo = _vuelo()
	var r_turbo: Vuelo = _vuelo()
	_aplicar(r_turbo, _zonas({DatosDanoZonas.MOTOR: 1.0}))
	_pasos(s_turbo, 1.2, Vector2.ZERO, true)
	_pasos(r_turbo, 1.2, Vector2.ZERO, true)
	var turbo: float = r_turbo.velocidad / s_turbo.velocidad
	if turbo >= crucero or turbo < 0.5:
		return "el turbo debe perder aún más que el crucero (%.0f %% frente a %.0f %%)" % [turbo * 100.0, crucero * 100.0]
	if r_turbo.turbo_barra >= s_turbo.turbo_barra - 0.1:
		return "el turbo debe gastarse antes con el motor roto"
	# Aceleración: de la velocidad de freno a 35 m/s.
	var s_ac: Vuelo = _vuelo()
	var r_ac: Vuelo = _vuelo()
	_aplicar(r_ac, _zonas({DatosDanoZonas.MOTOR: 1.0}))
	s_ac.velocidad = 18.0
	r_ac.velocidad = 18.0
	var t_sano: float = _tiempo_hasta(s_ac, 35.0)
	var t_roto: float = _tiempo_hasta(r_ac, 35.0)
	if t_roto < t_sano * 1.7 or t_roto > 1.5:
		return "debe acelerar bastante más despacio, sin quedarse clavada (%.2f s frente a %.2f s)" % [t_roto, t_sano]
	return ""


func test_el_motor_tose_con_sonido(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	var pedidos: Array[int] = [0]
	var al_sonar: Callable = func(id: StringName) -> void:
		if id == &"motor_tos":
			pedidos[0] += 1
	Sonido.efecto_pedido.connect(al_sonar)
	for _i: int in range(60 * 20):
		nave._actualizar_tos(DT)
	var error: String = ""
	if nave.toses != 0 or nave.vuelo.tos != 1.0:
		error = "el motor sano no tose"
	nave.danos.dano[DatosDanoZonas.MOTOR] = 1.0
	var minimo: float = 1.0
	for _i: int in range(60 * 20):
		nave._actualizar_tos(DT)
		minimo = minf(minimo, nave.vuelo.tos)
	if error.is_empty() and (nave.toses < 8 or nave.toses > 30):
		error = "con el motor destruido debe toser cada poco (%d veces en 20 s)" % nave.toses
	if error.is_empty() and pedidos[0] != nave.toses:
		error = "cada tos pide su sonido (%d de %d)" % [pedidos[0], nave.toses]
	if error.is_empty() and not is_equal_approx(minimo, float(DatosDanoZonas.EFECTOS["motor_tos_empuje"])):
		error = "la tos debe cortar el empuje un instante (%.2f)" % minimo
	# Con la tos, el vuelo pierde velocidad un momento y la recupera.
	var vuelo: Vuelo = _vuelo()
	_pasos(vuelo, 1.0)
	var antes: float = vuelo.velocidad
	vuelo.tos = float(DatosDanoZonas.EFECTOS["motor_tos_empuje"])
	_pasos(vuelo, float(DatosDanoZonas.EFECTOS["motor_tos_duracion"]))
	if error.is_empty() and vuelo.velocidad > antes * 0.75:
		error = "durante la tos la nave debe perder empuje (%.1f de %.1f)" % [vuelo.velocidad, antes]
	Sonido.efecto_pedido.disconnect(al_sonar)
	Base.cerrar(arbol, mision)
	return error


func test_armas_danadas_disparan_menos(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	var marco: Transform3D = Transform3D(Basis.IDENTITY, Base.lejos(mision, 3))
	var sin_blancos: Array[Enemigo] = []
	var cuentas: Array[int] = []
	for factor: float in [1.0, DanosZonas.new().factor_cadencia(), _zonas({DatosDanoZonas.ARMAS: 1.0}).factor_cadencia()]:
		nave.armas.factor_cadencia_zona = factor
		var antes: int = nave.armas.disparos
		for _i: int in range(60 * 4):
			nave.armas.actualizar(DT, true, marco, Vector3.ZERO, sin_blancos, mision.pool_jugador, nave)
		cuentas.append(nave.armas.disparos - antes)
		for _i: int in range(30):
			nave.armas.actualizar(DT, false, marco, Vector3.ZERO, sin_blancos, mision.pool_jugador, nave)
	nave.armas.factor_cadencia_zona = 1.0
	var error: String = ""
	if absi(cuentas[0] - cuentas[1]) > 1 or cuentas[0] <= 0:
		error = "con las armas sanas la cadencia no cambia (%d y %d disparos en 4 s)" % [cuentas[0], cuentas[1]]
	else:
		var fraccion: float = float(cuentas[2]) / float(cuentas[0])
		if fraccion > 0.8 or fraccion < 0.55:
			error = "con las armas destruidas debe disparar ~30 %% menos (%.1f/s frente a %.1f/s)" % [float(cuentas[2]) / 4.0, float(cuentas[0]) / 4.0]
	# Encasquillos: solo con la zona de ARMAS (la cabina ya no atasca el cañón).
	var cabina: DanosZonas = _zonas({DatosDanoZonas.CABINA: 1.0})
	var armas: DanosZonas = _zonas({DatosDanoZonas.ARMAS: 1.0})
	if error.is_empty() and (cabina.prob_fallo() != 0.0 or armas.prob_fallo() <= 0.0 or armas.estatica() != 0.0 or cabina.estatica() != 1.0):
		error = "la cabina da estática en el HUD y las armas se encasquillan (no al revés)"
	Base.cerrar(arbol, mision)
	return error


func test_cabina_danada_estatica_del_hud_y_reducir_destellos(_arbol: SceneTree) -> String:
	var sana: EstaticaHud = EstaticaHud.new()
	for _i: int in range(60 * 20):
		sana.avanzar(DT, 0.0, false)
	var error: String = ""
	if sana.rafagas != 0 or sana.alfa_hud != 1.0:
		error = "con la cabina sana el HUD no parpadea"
	var rota: EstaticaHud = EstaticaHud.new()
	var minimo: float = 1.0
	var cambios: int = 0
	var anterior: float = 1.0
	for _i: int in range(60 * 20):
		rota.avanzar(DT, 1.0, false)
		minimo = minf(minimo, rota.alfa_hud)
		if not is_equal_approx(rota.alfa_hud, anterior):
			cambios += 1
		anterior = rota.alfa_hud
	if error.is_empty() and (rota.rafagas < 6 or rota.rafagas > 20):
		error = "con la cabina destruida debe haber ráfagas de estática cada poco (%d en 20 s)" % rota.rafagas
	if error.is_empty() and (minimo > 0.5 or cambios < rota.rafagas * 4):
		error = "en la ráfaga el HUD debe parpadear de verdad (mínimo %.2f, %d cambios)" % [minimo, cambios]
	# La mayor parte del tiempo el HUD se lee bien (manejable).
	var legible: int = 0
	for _i: int in range(60 * 20):
		rota.avanzar(DT, 1.0, false)
		if rota.alfa_hud >= 0.99:
			legible += 1
	if error.is_empty() and legible < 60 * 20 * 0.6:
		error = "el HUD debe leerse bien la mayor parte del tiempo (%d %%)" % (legible * 100 / (60 * 20))
	# Accesibilidad "reducir destellos": sin parpadeo; solo una atenuación fija.
	var reducida: EstaticaHud = EstaticaHud.new()
	var distintos: Dictionary = {}
	for _i: int in range(60 * 20):
		reducida.avanzar(DT, 1.0, true)
		distintos[snappedf(reducida.alfa_hud, 0.001)] = true
	if error.is_empty() and (reducida.rafagas != 0 or distintos.size() != 1 or reducida.alfa_hud >= 1.0 or reducida.alfa_hud < 0.7):
		error = "con 'reducir destellos' no puede parpadear: atenuación fija (%s)" % str(distintos.keys())
	sana.free()
	rota.free()
	reducida.free()
	return error


func test_senales_aviso_y_reparacion_quita_los_efectos(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.limites = null
	nave.set_physics_process(false)
	var avisos: Array = []
	var reparadas: Array[int] = [0]
	var al_danar: Callable = func(zona: StringName, fraccion: float) -> void: avisos.append([zona, fraccion])
	var al_reparar: Callable = func() -> void: reparadas[0] += 1
	Eventos.zona_danada.connect(al_danar)
	Eventos.zonas_reparadas.connect(al_reparar)
	for zona: Vector3 in [Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3), Vector3(0, 1, -0.4)]:
		for _i: int in range(12):
			nave.danos.registrar(zona, 10.0, 100.0)
	nave._physics_process(DT)
	var error: String = ""
	if avisos.size() < 8 or (avisos[0] as Array)[0] != DatosDanoZonas.ALA_IZQ or float((avisos[0] as Array)[1]) < DatosDanoZonas.UMBRAL_HUMO:
		error = "Eventos.zona_danada debe avisar de cada zona y su fracción al subir de estado (%s)" % str(avisos.slice(0, 3))
	elif nave.vuelo.sesgo >= 0.0 or nave.vuelo.factor_giro_der >= 1.0 or nave.vuelo.factor_empuje >= 1.0 or nave.vuelo.factor_aceleracion >= 1.0 \
			or nave.armas.factor_cadencia_zona >= 1.0 or nave.danos.estatica() <= 0.0:
		error = "la nave dañada debe llevar los efectos al vuelo, las armas y el HUD"
	elif SiluetaDano.leer(nave)[DatosDanoZonas.ARMAS]["estado"] != 3:
		error = "la silueta del HUD debe mostrar la zona de armas"
	for zona: StringName in DatosDanoZonas.ZONAS:
		if error.is_empty() and (not DatosDanoZonas.SINTOMAS.has(zona) or not DatosDanoZonas.NOMBRES.has(zona) or not DatosDanoZonas.PUNTOS.has(zona)):
			error = "a la zona %s le falta nombre, síntoma o punto" % zona
	# Reparación (cartel / célula de reparación / punto de control): quita TODOS los efectos.
	nave.danos.reparar_fraccion(1.0)
	nave._physics_process(DT)
	if error.is_empty() and reparadas[0] != 1:
		error = "Eventos.zonas_reparadas debe avisar una vez (%d)" % reparadas[0]
	if error.is_empty() and (nave.vuelo.sesgo != 0.0 or nave.vuelo.factor_giro_der != 1.0 or nave.vuelo.factor_giro_izq != 1.0
			or nave.vuelo.factor_empuje != 1.0 or nave.vuelo.factor_aceleracion != 1.0 or nave.vuelo.factor_turbo != 1.0
			or nave.vuelo.alabeo_sesgo != 0.0 or nave.vuelo.tos != 1.0 or nave.armas.factor_cadencia_zona != 1.0
			or nave.danos.estatica() != 0.0 or nave.danos.prob_fallo() != 0.0):
		error = "tras reparar no puede quedar ningún efecto de manejo"
	Eventos.zona_danada.disconnect(al_danar)
	Eventos.zonas_reparadas.disconnect(al_reparar)
	Base.cerrar(arbol, mision)
	return error


# --- (q) Cámara lenta clara --------------------------------------------------------------------------------------

func _estado_foco() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "ajustes": Guardado.datos["ajustes"],
		"tutoriales": (Guardado.datos.get("tutoriales", {}) as Dictionary).duplicate()}
	Guardado.persistir = false
	Guardado.datos["ajustes"] = (estado["ajustes"] as Dictionary).duplicate(true)
	Ajustes.recargar_desde_guardado()
	Ajustes.cambiar("foco_intensidad", 100.0)
	return estado


func _restaurar_foco(estado: Dictionary) -> void:
	Engine.time_scale = 1.0
	Guardado.datos["ajustes"] = estado["ajustes"]
	Guardado.datos["tutoriales"] = estado["tutoriales"]
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = bool(estado["persistir"])


func test_foco_se_recarga_rapido(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado_foco()
	var foco: Foco = Foco.new()
	foco.aplica_tiempo = false
	var error: String = ""
	if DatosFoco.RETARDO > 0.3 or DatosFoco.RECARGA > 3.5 or DatosFoco.DURACION < 3.5:
		error = "el foco debe sentirse disponible casi siempre: espera mínima y recarga rápida"
	# Vaciarlo y medir cuánto tarda en volver a lleno.
	var tiempos: Array[float] = []
	for factor: float in [1.0, Foco.factor_por_enemigos(6)]:
		foco.medidor = 0.0
		foco.bloqueado = true
		foco.factor_recarga = factor
		var t: float = 0.0
		while foco.medidor < 1.0 and t < 20.0:
			foco.avanzar(DT, false)
			t += DT
		tiempos.append(t)
	if error.is_empty() and tiempos[0] > 3.6:
		error = "de vacío a lleno debe tardar poco (%.1f s)" % tiempos[0]
	if error.is_empty() and (tiempos[1] > tiempos[0] * 0.5 or Foco.factor_por_enemigos(0) != 1.0
			or Foco.factor_por_enemigos(50) != DatosFoco.RECARGA_FACTOR_MAX):
		error = "con muchos enemigos cerca debe recargar bastante más rápido (%.1f s frente a %.1f s)" % [tiempos[1], tiempos[0]]
	# Agotado: vuelve a estar disponible enseguida.
	foco.medidor = 0.0
	foco.bloqueado = true
	foco.factor_recarga = 1.0
	var espera: float = 0.0
	while espera < 10.0:
		foco.avanzar(DT, true)
		espera += DT
		if foco.activo:
			break
	if error.is_empty() and espera > 1.2:
		error = "tras agotarse debe poder volver a entrar en ~1 s (%.2f s)" % espera
	# Cada derribo devuelve medidor.
	foco.medidor = 0.2
	foco._al_derribo(null, true)
	if error.is_empty() and not is_equal_approx(foco.medidor, 0.2 + DatosFoco.RECARGA_DERRIBO):
		error = "un derribo del jugador debe devolver medidor (%.2f)" % foco.medidor
	foco._al_derribo(null, false)
	if error.is_empty() and not is_equal_approx(foco.medidor, 0.2 + DatosFoco.RECARGA_DERRIBO):
		error = "un derribo ajeno no recarga"
	foco.free()
	_restaurar_foco(estado)
	return error


func test_foco_cuenta_enemigos_cerca(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado_foco()
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var foco: Foco = nave.foco
	var error: String = ""
	foco._conteo_t = 0.0
	foco._contar_enemigos(DT)
	if foco.factor_recarga != 1.0:
		error = "sin enemigos la recarga es la base"
	for i: int in range(3):
		var e: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(float(i) * 20.0, 0, -100)), 0)
		e.set_physics_process(false)
	var lejano: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -900)), 0)
	lejano.set_physics_process(false)
	foco._conteo_t = 0.0
	foco._contar_enemigos(DT)
	if error.is_empty() and not is_equal_approx(foco.factor_recarga, Foco.factor_por_enemigos(3)):
		error = "debe contar solo los enemigos cercanos (factor %.2f)" % foco.factor_recarga
	_cerrar(arbol, mision, escena[2])
	_restaurar_foco(estado)
	return error


func test_tutorial_de_camara_lenta(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado_foco()
	Guardado.datos["tutoriales"] = {}
	var escena: Array = _escena(arbol)
	var mision: Mision = escena[0]
	var nave: Nave = escena[1]
	var foco: Foco = nave.foco
	foco.set_process(false)
	var error: String = ""
	foco._tutorial(DT)
	if foco.tutorial_t > 0.0:
		error = "sin enemigos cerca no se enseña el tutorial"
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -150)), 0)
	caza.set_physics_process(false)
	foco._tutorial(DT)
	if error.is_empty() and (foco.tutorial_t <= 0.0 or foco.tutoriales_mostrados != 1):
		error = "con un enemigo cerca, la primera vez debe enseñar cómo se activa"
	if error.is_empty() and Foco.tutorial_visto():
		error = "no se da por visto hasta que el jugador la usa"
	# Medidor del HUD: siempre a la vista, con el botón, y el aviso del tutorial.
	var medidor: MedidorFoco = MedidorFoco.crear(nave)
	arbol.root.add_child(medidor)
	medidor._lleno_t = 99.0
	if error.is_empty() and not medidor.con_tutorial():
		error = "el HUD debe enseñar el aviso del tutorial"
	if error.is_empty() and (medidor._glifo == null or medidor._glifo.accion != &"misil" or medidor._tutorial.accion != &"misil"):
		error = "el medidor debe llevar el ícono del botón de fijar"
	# El jugador la usa medio segundo: visto para siempre.
	foco.activo = true
	for _i: int in range(roundi((DatosFoco.TUTORIAL_USO + 0.1) / DT)):
		foco._tutorial(DT)
	foco.activo = false
	if error.is_empty() and (not Foco.tutorial_visto() or foco.tutorial_t != 0.0):
		error = "al usarla debe quedar vista y quitar el aviso"
	var mostrados: int = foco.tutoriales_mostrados
	for _i: int in range(60 * 40):
		foco._tutorial(DT)
	if error.is_empty() and foco.tutoriales_mostrados != mostrados:
		error = "ya visto no se repite"
	if error.is_empty() and not is_equal_approx(medidor.opacidad_objetivo(), MedidorFoco.TENUE):
		error = "con el medidor lleno y quieto sigue a la vista, tenue (%.2f)" % medidor.opacidad_objetivo()
	foco.medidor = 0.5
	if error.is_empty() and medidor.opacidad_objetivo() != 1.0:
		error = "recargando va a plena opacidad"
	Ajustes.cambiar("foco_intensidad", 0.0)
	if error.is_empty() and medidor.opacidad_objetivo() != 0.0:
		error = "con la opción apagada no se dibuja"
	Ajustes.cambiar("foco_intensidad", 100.0)
	# El bot nunca ve el tutorial.
	Guardado.datos["tutoriales"] = {}
	var bot: ControlBot = ControlBot.new()
	var control: ControlFuente = nave.control
	nave.control = bot
	foco.tutorial_t = 0.0
	foco._tutorial_pausa = 0.0
	foco._tutorial(DT)
	if error.is_empty() and foco.tutorial_t > 0.0:
		error = "el bot no ve tutoriales"
	nave.control = control
	bot.free()
	arbol.root.remove_child(medidor)
	medidor.free()
	_cerrar(arbol, mision, escena[2])
	_restaurar_foco(estado)
	return error


## Dibujo real de los indicadores nuevos (en headless el lienzo ejecuta _draw igualmente): cualquier error de script en el
## dibujo saldría en el log de check.sh.
func test_dibujo_de_los_indicadores_sin_errores(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado_foco()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	nave.foco.set_process(false)
	var sigilo: IndicadorSigilo = IndicadorSigilo.crear(mision)
	var freno: IndicadorFreno = IndicadorFreno.crear(mision)
	var estatica: EstaticaHud = EstaticaHud.new()
	var medidor: MedidorFoco = MedidorFoco.crear(nave)
	var silueta: SiluetaDano = SiluetaDano.new()
	var todos: Array[Control] = [sigilo, freno, estatica, medidor, silueta]
	for control: Control in todos:
		arbol.root.add_child(control)
	for zona: StringName in DatosDanoZonas.ZONAS:
		nave.danos.dano[zona] = 1.0
	estatica.nave = nave
	silueta.nave = nave
	var error: String = ""
	var casos: Array = [[DatosSigilo.BUSCADO, true, 0.0], [DatosSigilo.CUBIERTO, false, 0.5], [DatosSigilo.OCULTO, false, 0.0], [DatosSigilo.DETECTADO, false, 0.0]]
	for caso: Array in casos:
		nave.sigilo.estado = caso[0]
		nave.sigilo.progreso = 0.6
		nave.sigilo.detectado_t = 1.0 if caso[0] == DatosSigilo.DETECTADO else 0.0
		nave.vuelo.hover = caso[1]
		nave.vuelo.hover_carga = caso[2]
		nave.vuelo.calor_freno = 0.9
		nave.aerofrenos.apertura = 1.0 if caso[1] else 0.0
		nave.foco.medidor = 0.5
		nave.foco.bloqueado = caso[1]
		nave.foco.tutorial_t = 3.0
		sigilo.avanzar(1.0)
		freno.avanzar(1.0)
		estatica.rafaga_t = 0.4
		silueta._lectura = SiluetaDano.leer(nave)
		for control: Control in todos:
			control.visible = true
			control.queue_redraw()
		await arbol.process_frame
		await arbol.process_frame
		if not sigilo.visible or sigilo.opacidad < 0.9:
			error = "el indicador de sigilo no se ve en el estado %s" % caso[0]
		elif not freno.visible:
			error = "el indicador de freno no se ve con los frenos calientes"
		elif not medidor.visible or not medidor._tutorial.visible:
			error = "el medidor de cámara lenta y su tutorial deben verse"
		if not error.is_empty():
			break
	for control: Control in todos:
		arbol.root.remove_child(control)
		control.free()
	Base.cerrar(arbol, mision)
	_restaurar_foco(estado)
	return error


func test_textos_de_manejo_en_es_y_en(_arbol: SceneTree) -> String:
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var filas: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3:
			filas[fila[0]] = fila
	var claves: Array[String] = ["MANEJO_ZONA_ARMAS", "MANEJO_HOVER", "MANEJO_HOVER_CARGA", "MANEJO_HOVER_AYUDA", "MANEJO_SIGILO_DETECTADO",
		"MANEJO_SIGILO_CUBIERTO", "MANEJO_SIGILO_BUSCADO", "MANEJO_SIGILO_OCULTO", "MANEJO_FRENOS_CALIENTES", "MANEJO_FOCO_HUD",
		"MANEJO_FOCO_TUTORIAL"]
	for zona: StringName in DatosDanoZonas.ZONAS:
		claves.append(String(DatosDanoZonas.SINTOMAS[zona]))
	for clave: String in claves:
		if not filas.has(clave):
			return "falta la fila %s en textos.csv" % clave
		var fila: PackedStringArray = filas[clave]
		if fila[1].strip_edges().is_empty() or fila[2].strip_edges().is_empty():
			return "la fila %s necesita español e inglés" % clave
	return ""
