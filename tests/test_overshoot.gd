extends RefCounted
## v1.2 · OVERSHOOT (frenar para que te pasen): ventana (a tiempo sí; pronto, tarde, freno ya pisado o toque corto no),
## la pasada deja al enemigo en la mira, bono una sola vez por enemigo, respuesta por nivel de pilotaje, tutorial solo la
## primera vez (persistente), cámara lenta breve con la escala del FOCO sin gastar su medidor, raíl y vuelo libre, cola en
## el raíl y el bot.
## Montan la arena de prueba (jefe_j1) sin avanzar frames: se llama a los métodos a mano.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const DT: float = 1.0 / 60.0


## Nave en el origen mirando a -Z (libre) y un caza `detras` m detrás que la sigue a 60 m/s.
static func _escena(arbol: SceneTree, detras: float, tipo: StringName = &"caza") -> Array:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	mision.overshoot.sin_tutorial = true
	var caza: Enemigo = mision.crear_enemigo(tipo, Transform3D(Basis.IDENTITY, Vector3(1.5, 1.0, detras)), 0)
	caza.velocidad_mundo = Vector3(0.0, 0.0, -60.0)
	return [mision, nave, caza]


## Pisa el freno (flanco) y lo mantiene `segundos`.
static func _frenar(mision: Mision, segundos: float) -> void:
	mision.nave.vuelo.freno_activo = false
	mision.overshoot.avanzar(DT)
	mision.nave.vuelo.freno_activo = true
	for _i: int in range(roundi(segundos / DT)):
		mision.overshoot.avanzar(DT)


static func _soltar(mision: Mision) -> void:
	mision.nave.vuelo.freno_activo = false
	mision.overshoot.avanzar(DT)


func test_datos_razonables(_arbol: SceneTree) -> String:
	var v: GDScript = DatosOvershoot
	if not (DatosOvershoot.VENTANA_MIN < DatosOvershoot.PERFECTO_MIN and DatosOvershoot.PERFECTO_MIN < DatosOvershoot.PERFECTO_MAX
			and DatosOvershoot.PERFECTO_MAX < DatosOvershoot.VENTANA_MAX):
		return "la franja perfecta debe caber dentro de la ventana (%s)" % v
	var novato: Dictionary = DatosOvershoot.ficha(&"novato")
	var medio: Dictionary = DatosOvershoot.ficha(&"medio")
	var as_: Dictionary = DatosOvershoot.ficha(&"as")
	if not (float(novato["prob_pasa"]) > float(medio["prob_pasa"]) and float(medio["prob_pasa"]) > float(as_["prob_pasa"])):
		return "los niveles deben ordenarse: el novato se pasa más que el medio y este más que el as"
	for f: Dictionary in [novato, medio, as_]:
		if float(f["prob_pasa_perfecto"]) < float(f["prob_pasa"]):
			return "el frenazo perfecto no puede ser peor que el normal"
	if float(as_["prob_pasa_perfecto"]) > 0.25 or float(novato["prob_pasa"]) < 0.75:
		return "novato casi siempre, as casi nunca"
	if DatosPuntaje.OVERSHOOT <= 0 or DatosOvershoot.FRENO_SOSTENIDO > 0.3 or DatosOvershoot.LENTA_ESCALA < 0.3:
		return "bono, freno sostenido o cámara lenta fuera de margen"
	return ""


func test_frenar_a_tiempo_lo_pone_delante_y_da_bono(arbol: SceneTree) -> String:
	var piezas: Array = _escena(arbol, 35.0)
	var mision: Mision = piezas[0]
	var nave: Nave = piezas[1]
	var caza: Enemigo = piezas[2]
	mision.overshoot.prob_forzada = 1.0
	var error: String = ""
	var antes: int = mision.marcador.puntos
	mision.overshoot.buscar(nave)
	if mision.overshoot.perseguidor != caza or not mision.overshoot.ventana_abierta() or not mision.overshoot.perfecta():
		error = "el caza a 35 m detrás debe abrir la ventana perfecta (perseguidor %s, %.1f m)" % [mision.overshoot.perseguidor, mision.overshoot.distancia]
	if error.is_empty():
		_frenar(mision, DatosOvershoot.FRENO_SOSTENIDO + 0.05)
		if caza.sobrepaso == null or not caza.sobrepaso.pasa or mision.overshoot.overshoots != 1:
			error = "frenar a tiempo no hizo pasarse al perseguidor"
		elif mision.marcador.puntos - antes != DatosPuntaje.OVERSHOOT + DatosPuntaje.OVERSHOOT_PERFECTO:
			error = "el bono del overshoot perfecto no se sumó (%d)" % (mision.marcador.puntos - antes)
		elif int((mision.pilotaje.get("novato", {}) as Dictionary).get("overshoots", 0)) != 1:
			error = "el registro por nivel no contó el overshoot (%s)" % mision.pilotaje
	if error.is_empty():
		var en_mira: bool = false
		for _i: int in range(roundi((DatosOvershoot.PASADA_T + DatosOvershoot.EXPUESTO_T * 0.5) / DT)):
			caza._physics_process(DT)
		var rel: Vector3 = caza.global_position - nave.global_position
		en_mira = rel.dot(nave.frente()) > 20.0 and nave.frente().angle_to(rel) < 0.2
		if not en_mira or not caza.sobrepaso.expuesto():
			error = "tras la pasada el enemigo debe quedar delante, en la mira (rel %s)" % rel
		for _i: int in range(roundi(DatosOvershoot.EXPUESTO_T / DT)):
			caza._physics_process(DT)
		if error.is_empty() and caza.sobrepaso != null:
			error = "al terminar la pasada el enemigo debe volver a su IA"
	Base.cerrar(arbol, mision)
	return error


func test_pronto_tarde_pisado_o_toque_no(arbol: SceneTree) -> String:
	var error: String = ""
	for caso: Array in [[150.0, "pronto"], [6.0, "tarde"]]:
		var piezas: Array = _escena(arbol, float(caso[0]))
		var mision: Mision = piezas[0]
		mision.overshoot.prob_forzada = 1.0
		_frenar(mision, 0.5)
		if mision.overshoot.intentos != 0 or (piezas[2] as Enemigo).sobrepaso != null:
			error = "frenar %s (%.0f m) no debe contar" % [caso[1], caso[0]]
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			return error
	# Freno ya pisado cuando el perseguidor entra en la ventana: no hay flanco, no cuenta.
	var p2: Array = _escena(arbol, 150.0)
	var m2: Mision = p2[0]
	m2.overshoot.prob_forzada = 1.0
	_frenar(m2, 0.3)
	(p2[2] as Enemigo).global_position = Vector3(0.0, 0.0, 35.0)
	for _i: int in range(30):
		m2.overshoot.avanzar(DT)
	if m2.overshoot.intentos != 0:
		error = "mantener el freno pisado de antes no debe valer"
	# Toque corto (menos de FRENO_SOSTENIDO): no cuenta.
	if error.is_empty():
		_soltar(m2)
		_frenar(m2, DatosOvershoot.FRENO_SOSTENIDO * 0.4)
		_soltar(m2)
		for _i: int in range(20):
			m2.overshoot.avanzar(DT)
		if m2.overshoot.intentos != 0:
			error = "un toque de freno más corto que FRENO_SOSTENIDO no debe contar"
	# Y ahora sí, frenando de nuevo con él dentro.
	if error.is_empty():
		_frenar(m2, DatosOvershoot.FRENO_SOSTENIDO + 0.05)
		if m2.overshoot.intentos != 1:
			error = "frenar de nuevo con el perseguidor en la ventana sí debe contar"
	Base.cerrar(arbol, m2)
	return error


func test_respuesta_por_nivel(_arbol: SceneTree) -> String:
	Juego.sembrar(77)
	var n: int = 400
	var tasas: Dictionary = {}
	for nivel: StringName in DatosPilotaje.NIVELES:
		var pasan: int = 0
		for _i: int in range(n):
			if Overshoot.se_pasa(nivel, false):
				pasan += 1
		tasas[nivel] = float(pasan) / float(n)
	if float(tasas[&"novato"]) < 0.75:
		return "el novato debe pasarse casi siempre (%.2f)" % tasas[&"novato"]
	if float(tasas[&"medio"]) < 0.2 or float(tasas[&"medio"]) > 0.7:
		return "el medio debe pasarse a veces (%.2f)" % tasas[&"medio"]
	if float(tasas[&"as"]) > 0.15:
		return "el as casi nunca debe pasarse (%.2f)" % tasas[&"as"]
	# El nivel sale del enemigo, no de una lista cerrada: por pilotaje, por "puede_perseguir" o por su propio dato.
	var caza: EnemigoCaza = EnemigoCaza.new()
	caza.tipo = &"espectro"
	caza.datos = DatosEnemigos.tipo(&"espectro")
	var nuevo: Enemigo = Enemigo.new()
	nuevo.tipo = &"tipo_nuevo"
	nuevo.datos = {"puede_perseguir": true}
	var torreta: Enemigo = Enemigo.new()
	torreta.tipo = &"torreta"
	torreta.datos = DatosEnemigos.tipo(&"torreta")
	var propio: Enemigo = Enemigo.new()
	propio.tipo = &"vesper"
	propio.datos = {"overshoot_nivel": &"as"}
	var error: String = ""
	if Overshoot.nivel_de(caza) != &"as" or Overshoot.nivel_de(nuevo) != DatosOvershoot.NIVEL_DEFECTO \
			or Overshoot.nivel_de(torreta) != &"" or Overshoot.nivel_de(propio) != &"as":
		error = "el nivel de reacción no sale del enemigo (%s %s %s %s)" % [Overshoot.nivel_de(caza), Overshoot.nivel_de(nuevo),
			Overshoot.nivel_de(torreta), Overshoot.nivel_de(propio)]
	for e: Enemigo in [caza, nuevo, torreta, propio]:
		e.free()
	return error


func test_el_as_frena_tambien(arbol: SceneTree) -> String:
	var piezas: Array = _escena(arbol, 35.0, &"espectro")
	var mision: Mision = piezas[0]
	var caza: Enemigo = piezas[2]
	mision.overshoot.prob_forzada = 0.0
	var error: String = ""
	var antes: Vector3 = caza.global_position - mision.nave.global_position
	_frenar(mision, DatosOvershoot.FRENO_SOSTENIDO + 0.05)
	# El que lo lee no se pasa, no da bono y sigue con su propia IA: ningún guion lo clava a la cola (clavarlo 1 s en cada
	# frenada dejaba a los ases pegados sin fin: m6 semilla 1 no terminaba la zona).
	if caza.sobrepaso != null or mision.overshoot.overshoots != 0:
		error = "el que lo lee no se pasa ni queda en manos de un guion"
	elif int((mision.pilotaje.get("as", {}) as Dictionary).get("overshoot_leidos", 0)) != 1:
		error = "no se registró el leído del as (%s)" % mision.pilotaje
	elif mision.marcador.puntos != 0:
		error = "un frenazo leído no debe dar puntos"
	else:
		for _i: int in range(20):
			caza._physics_process(DT)
		var rel: Vector3 = caza.global_position - mision.nave.global_position
		if rel.z < 0.0 and antes.z > 0.0 and rel.length() < 5.0:
			error = "el as que lee el frenazo no debe atravesar la nave (%s -> %s)" % [antes, rel]
	Base.cerrar(arbol, mision)
	return error


func test_sin_bono_repetido(arbol: SceneTree) -> String:
	var piezas: Array = _escena(arbol, 35.0)
	var mision: Mision = piezas[0]
	var caza: Enemigo = piezas[2]
	mision.overshoot.prob_forzada = 1.0
	_frenar(mision, DatosOvershoot.FRENO_SOSTENIDO + 0.05)
	var tras_primero: int = mision.marcador.puntos
	var error: String = ""
	# Mismo enemigo otra vez (pasada terminada y reintento cumplido).
	caza.sobrepaso = null
	caza.global_position = Vector3(1.5, 1.0, 35.0)
	_soltar(mision)
	for _i: int in range(roundi((DatosOvershoot.REINTENTO + 0.2) / DT)):
		mision.overshoot.avanzar(DT)
	mision.nave.vuelo.freno_activo = false
	_frenar(mision, DatosOvershoot.FRENO_SOSTENIDO + 0.05)
	if mision.overshoot.overshoots != 2:
		error = "el mismo enemigo debe poder pasarse otra vez (%d)" % mision.overshoot.overshoots
	elif mision.marcador.puntos != tras_primero:
		error = "el bono no puede repetirse con el mismo enemigo (+%d)" % (mision.marcador.puntos - tras_primero)
	elif not mision.overshoot.bonificado(caza):
		error = "el enemigo debe quedar marcado como bonificado"
	Base.cerrar(arbol, mision)
	return error


func test_tutorial_solo_la_primera_vez(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = Guardado.datos.duplicate(true)
	Guardado.persistir = false
	Guardado.datos.erase("tutoriales")
	var error: String = ""
	var piezas: Array = _escena(arbol, 60.0)
	var mision: Mision = piezas[0]
	mision.overshoot.sin_tutorial = false
	mision.overshoot.buscar(mision.nave)
	if mision.overshoot.tutoriales_mostrados != 1 or not Overshoot.tutorial_visto():
		error = "la primera ventana debe enseñar el tutorial y guardarlo (%d)" % mision.overshoot.tutoriales_mostrados
	Base.cerrar(arbol, mision)
	if error.is_empty():
		# Otra misión (otra partida): ya visto, no vuelve a salir.
		var p2: Array = _escena(arbol, 60.0)
		var m2: Mision = p2[0]
		m2.overshoot.sin_tutorial = false
		m2.overshoot.buscar(m2.nave)
		if m2.overshoot.tutoriales_mostrados != 0:
			error = "el tutorial no debe repetirse una vez visto"
		Base.cerrar(arbol, m2)
	if error.is_empty():
		# El bot nunca lo ve (ni lo marca).
		Guardado.datos.erase("tutoriales")
		var p3: Array = _escena(arbol, 60.0)
		var m3: Mision = p3[0]
		m3.overshoot.sin_tutorial = false
		m3.nave.control = ControlBot.new()
		m3.overshoot.buscar(m3.nave)
		if m3.overshoot.tutoriales_mostrados != 0 or Overshoot.tutorial_visto():
			error = "con el bot no debe salir el tutorial"
		m3.nave.control.free()
		m3.nave.control = m3.control
		Base.cerrar(arbol, m3)
	Guardado.datos = copia
	Guardado.persistir = persistir
	return error


func test_camara_lenta_sin_gastar_medidor(_arbol: SceneTree) -> String:
	var intensidad: float = Ajustes.foco_intensidad()
	Ajustes.cambiar("foco_intensidad", 100.0)
	var foco: Foco = Foco.new()
	foco.aplica_tiempo = false
	var error: String = ""
	foco.pulso(DatosOvershoot.LENTA_ESCALA, DatosOvershoot.LENTA_T)
	foco.avanzar(0.05, false)
	if foco.escala > DatosOvershoot.LENTA_ESCALA + 0.02 or foco.medidor != 1.0:
		error = "el pulso debe bajar la escala sin gastar medidor (escala %.2f, medidor %.2f)" % [foco.escala, foco.medidor]
	for _i: int in range(roundi(DatosOvershoot.LENTA_T / 0.05) + 2):
		foco.avanzar(0.05, false)
	if error.is_empty() and (foco.escala != 1.0 or foco.medidor != 1.0 or foco.pulso_t != 0.0):
		error = "el pulso debe terminar solo y volver a escala 1 (%.3f)" % foco.escala
	if error.is_empty():
		# Con el foco apagado en Accesibilidad no hay cámara lenta.
		Ajustes.cambiar("foco_intensidad", 0.0)
		foco.pulso(DatosOvershoot.LENTA_ESCALA, DatosOvershoot.LENTA_T)
		foco.avanzar(0.05, false)
		if foco.escala != 1.0:
			error = "con el foco apagado no debe haber cámara lenta"
	Ajustes.cambiar("foco_intensidad", intensidad)
	foco.free()
	return error


func test_funciona_en_rail(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	mision.overshoot.sin_tutorial = true
	mision.overshoot.prob_forzada = 1.0
	mision.carril.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0))
	nave.entrar_rail(mision.carril)
	nave.vuelo.pos_rail = Vector2(6.0, -2.0)
	nave.global_position = mision.carril.global_transform * Vector3(6.0, -2.0, 0.0)
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0.0, 2.0, 40.0)), 0)
	caza.velocidad_mundo = Vector3(0.0, 0.0, -58.0)
	var error: String = ""
	_frenar(mision, DatosOvershoot.FRENO_SOSTENIDO + 0.05)
	if caza.sobrepaso == null or not caza.sobrepaso.pasa:
		error = "en raíl frenar a tiempo también debe hacerlo pasarse"
	else:
		# El carril avanza; el jugador se mueve dentro del corredor: el enemigo queda por delante en el corredor.
		for _i: int in range(roundi((DatosOvershoot.PASADA_T + 0.3) / DT)):
			mision.carril.global_position += Vector3(0.0, 0.0, -48.0 * DT)
			nave.global_position = mision.carril.global_transform * Vector3(-4.0, 3.0, 0.0)
			caza._physics_process(DT)
		var rel: Vector3 = mision.carril.global_basis.inverse() * (caza.global_position - mision.carril.global_position)
		if rel.z > -20.0 or absf(rel.x - 6.0) > 6.0:
			error = "en raíl el enemigo debe quedar por delante en el corredor, donde estaba la nave al frenar (%s)" % rel
	Base.cerrar(arbol, mision)
	return error


func test_cola_en_rail(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var tramo: Tramo = mision.tramo_actual
	mision.tramo_actual = null
	mision.carril.global_transform = Transform3D.IDENTITY
	nave.entrar_rail(mision.carril)
	var caza: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 90.0)), 0) as EnemigoCaza
	var error: String = ""
	for _i: int in range(200):
		caza._persecucion_cd = 0.0
		caza.cambiar_estado(&"atacar")
		caza.decidir()
		if caza.estado == &"cola":
			break
	if caza.estado != &"cola":
		error = "un caza detrás del jugador en el raíl debe pegarse a su cola"
	else:
		var objetivo: Vector3 = caza._objetivo_cola_rail(nave)
		if absf(objetivo.z - float(DatosOvershoot.COLA_RAIL["distancia"])) > 0.5:
			error = "la cola debe quedar a %.0f m detrás (%s)" % [float(DatosOvershoot.COLA_RAIL["distancia"]), objetivo]
		elif caza._factor_cola_rail() * float(caza.datos["velocidad"]) < 5.0:
			error = "lejos de la cola debe cerrar hacia ella"
		elif caza.persiguiendo():
			error = "la cola en raíl no es la persecución Top Gun (que sigue siendo solo en libre)"
	# El tope de la dificultad cuenta también las colas.
	if error.is_empty():
		var otro: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Vector3(8.0, 0.0, 95.0)), 0) as EnemigoCaza
		var max_pers: int = int(DatosDificultad.nivel(Juego.dificultad).get("perseguidores_max", 1))
		if max_pers <= 1:
			for _i: int in range(60):
				otro._persecucion_cd = 0.0
				otro.cambiar_estado(&"atacar")
				otro.decidir()
			if otro.estado == &"cola":
				error = "con el tope de perseguidores lleno no debe entrar otra cola"
	mision.tramo_actual = tramo
	Base.cerrar(arbol, mision)
	return error


func test_bot_frena_cuando_lo_persiguen(arbol: SceneTree) -> String:
	var piezas: Array = _escena(arbol, 35.0)
	var mision: Mision = piezas[0]
	var nave: Nave = piezas[1]
	var bot: ControlBot = ControlBot.new()
	bot.ruta = &"overshoot"
	mision.overshoot.buscar(nave)
	bot._decidir_overshoot(DT, nave)
	var error: String = ""
	if not bot.freno or bot.overshoot_frenazos != 1:
		error = "con un perseguidor en la franja perfecta el bot debe frenar"
	else:
		for _i: int in range(roundi(DatosOvershoot.BOT_FRENO_T / DT) - 2):
			bot.freno = false
			bot._decidir_overshoot(DT, nave)
		if not bot.freno:
			error = "el bot debe mantener el freno BOT_FRENO_T s"
	if error.is_empty():
		# Ruta normal: "a veces" (una de cada BOT_CADA ventanas).
		var normal: ControlBot = ControlBot.new()
		var frenazos: int = 0
		for k: int in range(DatosOvershoot.BOT_CADA * 2):
			normal._overshoot_ultimo = 0
			normal._overshoot_espera = 0.0
			normal._freno_overshoot = 0.0
			normal.freno = false
			normal._overshoot_ultimo = k + 1
			normal._decidir_overshoot(DT, nave)
			if normal.freno:
				frenazos += 1
		if frenazos != 2:
			error = "en campaña el bot debe frenar una de cada %d ventanas (frenó %d de %d)" % [DatosOvershoot.BOT_CADA, frenazos,
				DatosOvershoot.BOT_CADA * 2]
		normal.free()
	bot.free()
	Base.cerrar(arbol, mision)
	return error


func test_veredicto_qa(_arbol: SceneTree) -> String:
	var bien: Dictionary = {"novato": {"overshoot_intentos": 10, "overshoots": 9}, "medio": {"overshoot_intentos": 10, "overshoots": 5},
		"as": {"overshoot_intentos": 10, "overshoots": 1}}
	var detalle: PackedStringArray = PackedStringArray()
	if not DirectorBot.veredicto_overshoot(bien, detalle).is_empty():
		return "un reparto razonable no debe fallar: %s" % detalle
	var mal: Dictionary = bien.duplicate(true)
	(mal["as"] as Dictionary)["overshoots"] = 8
	if DirectorBot.veredicto_overshoot(mal, PackedStringArray()).is_empty():
		return "si los ases se pasan casi siempre la comprobación debe fallar"
	var pocos: Dictionary = bien.duplicate(true)
	(pocos["medio"] as Dictionary)["overshoot_intentos"] = 1
	if DirectorBot.veredicto_overshoot(pocos, PackedStringArray()).is_empty():
		return "con pocos intentos la comprobación debe fallar"
	if not DirectorBot.texto_overshoot(bien).contains("novato"):
		return "el informe del bot debe listar los overshoots por nivel"
	return ""
