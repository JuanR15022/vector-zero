extends RefCounted
## Pruebas de persecuciones Top Gun (fase 10):
## - Caza enemigo se coloca detrás, fija progresivamente y dispara misil.
## - Respeto del máximo de perseguidores y misiles enemigos por dificultad (y no en raíl).
## - Caza enemigo suelta bengalas contra misil del jugador y lo desvía.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_caza_persigue_detras_fija_y_dispara(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	# v1.5: la arena de prueba trae a su jefe y ahora su casco es sólido (la nave y el caza lo esquivan o chocan). Esta
	# prueba es de la persecución, no del jefe: se retira.
	if mision.jefe != null:
		mision.jefe.retirar()
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	nave.reset_physics_interpolation()
	var caza: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 85.0)), 0) as EnemigoCaza
	caza._persecucion_cd = 0.0
	caza.cambiar_estado(&"atacar")
	caza.decidir()
	var error: String = ""
	if not caza.persiguiendo():
		error = "el caza detrás del jugador no entró en estado perseguir (%s)" % caza.estado
	var vio_fijacion: bool = false
	var disparo_misil: bool = false
	var dt: float = 1.0 / 30.0
	if error.is_empty():
		for _paso: int in range(150):
			nave._physics_process(dt)
			caza._physics_process(dt)
			if caza.fijacion_progreso() > 0.05:
				vio_fijacion = true
			if mision.misiles_enemigos.vivos() > 0:
				disparo_misil = true
				break
		if not vio_fijacion:
			error = "el caza perseguidor no incrementó el progreso de fijación"
		elif not disparo_misil:
			error = "el caza perseguidor no disparó un misil tras fijar"
	Base.cerrar(arbol, mision)
	return error


func test_maximo_perseguidores_y_misiles_por_dificultad(arbol: SceneTree) -> String:
	var dif_orig: StringName = Juego.dificultad
	Juego.dificultad = &"normal"
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var cazas: Array[EnemigoCaza] = []
	for k: int in range(3):
		var c: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(float(k - 1) * 18.0, 0.0, 75.0 + float(k) * 15.0)), 0) as EnemigoCaza
		c._persecucion_cd = 0.0
		c.cambiar_estado(&"atacar")
		c.decidir()
		cazas.append(c)
	var error: String = ""
	var max_norm: int = int(DatosDificultad.nivel(&"normal")["perseguidores_max"])
	if mision.perseguidores_activos() != max_norm:
		error = "en Normal debe haber %d perseguidor, hay %d" % [max_norm, mision.perseguidores_activos()]
	var datos_m: Dictionary = {"dano": 10.0, "velocidad": 70.0, "giro": 1.1, "vida": 5.0, "proximidad": 4.0}
	var max_mis_norm: int = int(DatosDificultad.nivel(&"normal")["misiles_enemigos_max"])
	for _i: int in range(max_mis_norm):
		mision.misiles_enemigos.lanzar(Vector3(0.0, 0.0, 120.0), Vector3.FORWARD, nave, datos_m, null)
	if error.is_empty() and mision.puede_lanzar_misil_enemigo():
		error = "no respetó el máximo de misiles enemigos en Normal"

	if error.is_empty():
		Juego.dificultad = &"pesadilla"
		mision.misiles_enemigos.apagar_todos()
		for c: EnemigoCaza in cazas:
			c.decidir()
		var max_pes: int = int(DatosDificultad.nivel(&"pesadilla")["perseguidores_max"])
		if mision.perseguidores_activos() != max_pes:
			error = "en Pesadilla deben poder perseguir %d cazas, hay %d" % [max_pes, mision.perseguidores_activos()]
		elif not mision.puede_lanzar_misil_enemigo():
			error = "en Pesadilla debería permitir misiles enemigos"
	Base.cerrar(arbol, mision)

	# En raíl GUIADO (el escape final de m6) no deben iniciar persecución Top Gun. v1.4: los demás raíles son corredores
	# de vuelo libre y ahí la persecución sí existe.
	if error.is_empty():
		var m_rail: Mision = Base.crear_mision(arbol, &"m1")
		var tramo_rail: TramoRail = m_rail.tramos[0] as TramoRail
		tramo_rail.datos = tramo_rail.datos.duplicate(true)
		tramo_rail.datos["guiado"] = true
		m_rail._iniciar_tramo(0, true)
		var c_rail: EnemigoCaza = m_rail.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, m_rail.nave.global_position + m_rail.nave.frente() * -70.0), 0) as EnemigoCaza
		c_rail._persecucion_cd = 0.0
		c_rail.cambiar_estado(&"atacar")
		c_rail.decidir()
		if c_rail.persiguiendo():
			error = "en tramo raíl no debe entrar en persecución"
		Base.cerrar(arbol, m_rail)

	Juego.dificultad = dif_orig
	return error


func test_enemigo_suelta_bengalas_contra_misil_jugador(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var caza: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -140.0)), 0) as EnemigoCaza
	caza.direccion = Vector3.FORWARD
	caza.velocidad_mundo = Vector3(0.0, 0.0, -60.0)
	var misil: Misil = mision.misiles_jugador.lanzar(Vector3(0.0, 0.0, -40.0), Vector3.FORWARD, caza, DatosArmas.MISIL, mision.nave)
	var error: String = ""
	if misil == null:
		error = "no se pudo lanzar misil del jugador"
	elif not caza.soltar_bengalas() or mision.bengalas.activas(Capas.BANDO_ENEMIGO) <= 0:
		error = "el caza enemigo no soltó bengalas"
	else:
		var dt: float = 1.0 / 60.0
		for _t: int in range(50):
			mision.bengalas._physics_process(dt)
			if misil.activo:
				misil._physics_process(dt)
		if not misil.desviado_a_bengala or misil.motivo_fallo != &"bengala":
			error = "las bengalas enemigas no desviaron el misil del jugador (%s)" % misil.motivo_fallo
	Base.cerrar(arbol, mision)
	return error


## Los misiles del pool se reutilizan: el caza debe reaccionar a cada LANZAMIENTO, aunque sea el mismo nodo.
func test_caza_reacciona_a_lanzamientos_que_reutilizan_el_nodo(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var caza: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -140.0)), 0) as EnemigoCaza
	caza.direccion = Vector3.FORWARD
	var error: String = ""
	var primero: Misil = mision.misiles_jugador.lanzar(Vector3(0.0, 0.0, -40.0), Vector3.FORWARD, caza, DatosArmas.MISIL, mision.nave)
	var id_primero: int = primero.id_lanzamiento if primero != null else -1
	caza.reaccionar_misiles()
	var vistos_1: int = caza._misiles_vistos.size()
	if primero == null:
		error = "no se pudo lanzar el primer misil"
	else:
		primero.apagar()
		var segundo: Misil = mision.misiles_jugador.lanzar(Vector3(0.0, 0.0, -40.0), Vector3.FORWARD, caza, DatosArmas.MISIL, mision.nave)
		caza._bengala_cd = 0.0
		caza.reaccionar_misiles()
		if segundo != primero:
			error = "la prueba espera que el pool reutilice el mismo nodo"
		elif segundo.id_lanzamiento == id_primero:
			error = "dos lanzamientos del mismo nodo comparten id_lanzamiento"
		elif vistos_1 != 1 or caza._misiles_vistos.size() != 2:
			error = "el caza ignoró el segundo lanzamiento del mismo nodo (%d -> %d)" % [vistos_1, caza._misiles_vistos.size()]
	Base.cerrar(arbol, mision)
	return error


## En Normal, el misil de persecución alcanza y daña a un jugador que vuela recto a velocidad base sin esquivar,
## y no supera el turbo (sigue siendo esquivable).
func test_misil_persecucion_alcanza_en_normal_si_no_esquivas(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	Juego.dificultad = &"normal"
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	nave.reset_physics_interpolation()
	nave.salud.iframes = 0.0
	# Sin pasos del servidor de física el colisionador de la nave se queda en el origen: que impacte por proximidad
	# (lo que pasa en juego con un blanco en movimiento), no contra la forma vieja.
	nave.collision_layer = 0
	var error: String = ""
	for tipo: StringName in [&"caza", &"interceptor"]:
		var d: Dictionary = DatosEnemigos.TIPOS[tipo]
		var v_max: float = float(d["misil_velocidad_max"]) * Juego.factor(&"misil_vel_factor")
		if v_max <= float(nave.datos["velocidad_base"]) * 1.3 or v_max >= float(nave.datos["velocidad_turbo"]):
			error = "%s: velocidad máxima del misil %.0f fuera de (1,3 × base, turbo)" % [tipo, v_max]
			break
	if error.is_empty():
		var dist_cola: float = float(DatosEnemigos.TIPOS[&"caza"]["persecucion_distancia"]) + 4.0
		var caza: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position - nave.frente() * dist_cola), 0) as EnemigoCaza
		caza.direccion = nave.frente()
		caza._lanzar_misil_persecucion(nave)
		var misil: Misil = null
		for m: Misil in mision.misiles_enemigos.misiles:
			if m.activo:
				misil = m
		if misil == null:
			error = "el caza no lanzó el misil de persecución"
		else:
			var dt: float = 1.0 / 60.0
			var pasos: int = int(ceilf(float(DatosEnemigos.TIPOS[&"caza"]["misil_vida"]) / dt)) + 5
			var t_impacto: float = -1.0
			for k: int in range(pasos):
				nave._physics_process(dt)
				if not misil.activo:
					break
				misil._physics_process(dt)
				if not misil.activo:
					t_impacto = float(k + 1) * dt
					break
			if nave.salud.dano_total <= 0.0:
				error = "el misil de persecución no alcanzó al jugador que vuela recto (perdido=%s, activo=%s, t=%.2f, d=%.1f m, v_nave=%.1f, v_misil=%.1f)" % [
					misil.perdido, misil.activo, t_impacto, misil.global_position.distance_to(nave.global_position),
					nave.velocidad_mundo.length(), misil.rapidez]
			elif t_impacto > float(DatosEnemigos.TIPOS[&"caza"]["misil_vida"]) - 1.0:
				error = "alcanza demasiado justo (%.1f s)" % t_impacto
	Base.cerrar(arbol, mision)
	return error


## El tope de misiles enemigos en vuelo por dificultad frena los misiles de persecución (varios cazas a la vez), cuenta los
## que ya hay en vuelo, y NO frena los misiles del Espectro y la torreta de las misiones (fase 10: sin cambiar las misiones).
func test_maximo_misiles_enemigos_en_vuelo(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	Juego.dificultad = &"normal"
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var tope: int = int(DatosDificultad.nivel(&"normal")["misiles_enemigos_max"])
	var cazas: Array[EnemigoCaza] = []
	for k: int in range(3):
		var c: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(float(k - 1) * 30.0, 0.0, 200.0)), 0) as EnemigoCaza
		c.direccion = Vector3.FORWARD
		cazas.append(c)
	var espectro: EnemigoCaza = mision.crear_enemigo(&"espectro", Transform3D(Basis.IDENTITY, Vector3(0.0, 30.0, 220.0)), 0) as EnemigoCaza
	espectro.direccion = Vector3.FORWARD
	var dt: float = 1.0 / 60.0
	var maximo_visto: int = 0
	for _t: int in range(90):
		for c: EnemigoCaza in cazas:
			if not c.persiguiendo():
				c.cambiar_estado(&"perseguir")
			c.fijando_jugador = 1.0
			c.decidir()
		var en_vuelo: int = 0
		for m: Misil in mision.misiles_enemigos.misiles:
			if m.activo:
				m._physics_process(dt)
			if m.activo and not m.perdido:
				en_vuelo += 1
		maximo_visto = maxi(maximo_visto, en_vuelo)
		if en_vuelo > tope:
			break
	var error: String = ""
	if maximo_visto > tope:
		error = "hubo %d misiles de persecución en vuelo (tope Normal %d)" % [maximo_visto, tope]
	elif maximo_visto < tope:
		error = "la prueba no llegó al tope (%d/%d)" % [maximo_visto, tope]
	else:
		# Con el tope lleno, el Espectro dispara igual (como antes de la fase 10) y los cazas siguen sin lanzar.
		var antes: int = mision.misiles_enemigos.vivos()
		espectro.al_terminar_rafaga(nave)
		if mision.misiles_enemigos.vivos() != antes + 1:
			error = "el tope de persecución frenó el misil del Espectro (misión cambiada)"
		else:
			for c: EnemigoCaza in cazas:
				if not c.persiguiendo():
					c.cambiar_estado(&"perseguir")
				c.fijando_jugador = 1.0
				c.decidir()
			if mision.misiles_enemigos.vivos() != antes + 1:
				error = "un caza lanzó su misil de persecución con el tope lleno"
	Base.cerrar(arbol, mision)
	return error


## Al reaparecer no queda nada de la persecución: misiles, bengalas, fijación ni perseguidores; bengalas llenas.
func test_limpieza_al_reaparecer(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var caza: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 85.0)), 0) as EnemigoCaza
	caza.cambiar_estado(&"perseguir")
	caza.fijando_jugador = 0.7
	var datos_m: Dictionary = {"dano": 10.0, "velocidad": 60.0, "giro": 1.1, "vida": 5.0, "proximidad": 4.0}
	mision.misiles_enemigos.lanzar(Vector3(0.0, 0.0, 120.0), Vector3.FORWARD, nave, datos_m, caza)
	nave._soltar_bengalas()
	var error: String = ""
	if mision.misiles_enemigos.vivos() == 0 or mision.bengalas.activas() == 0 or mision.perseguidores_activos() == 0:
		error = "la preparación de la prueba falló"
	else:
		mision._revivir_nave()
		if mision.misiles_enemigos.vivos() != 0 or mision.misiles_jugador.vivos() != 0:
			error = "quedaron misiles en vuelo al reaparecer"
		elif mision.bengalas.activas() != 0:
			error = "quedaron bengalas activas al reaparecer"
		elif mision.amenaza_misil() != INF:
			error = "quedó amenaza de misil al reaparecer"
		elif mision.perseguidores_activos() != 0 or bool(mision.estado_fijacion_enemiga()["activo"]):
			error = "quedó un perseguidor o fijación enemiga al reaparecer"
		elif nave.equipo.bengalas != nave.equipo.bengalas_max:
			error = "las bengalas no se recargaron al reaparecer (%d/%d)" % [nave.equipo.bengalas, nave.equipo.bengalas_max]
	Base.cerrar(arbol, mision)
	return error


## En Normal los factores de misil no cambian los misiles de torreta y Espectro de las misiones existentes.
func test_normal_no_altera_misiles_de_torreta_y_espectro(_arbol: SceneTree) -> String:
	var normal: Dictionary = DatosDificultad.nivel(&"normal")
	for clave: String in ["misil_vel_factor", "misil_giro_factor"]:
		if not is_equal_approx(float(normal.get(clave, 1.0)), 1.0):
			return "%s en Normal debe ser 1,0 (es %.2f)" % [clave, float(normal[clave])]
	return ""
