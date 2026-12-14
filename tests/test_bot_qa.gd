extends RefCounted
## Bot de QA (v1.1): tiempo real máximo por partida (la corrida se corta y queda marcada como fallo: ni cuelgues ni
## corridas congeladas por la suspensión del PC duran horas) y uso de los pasajes estrechos (el bot de campaña no se
## desvía por ellos salvo que se le pida; cuando los usa, solo si lo persigue alguien a quien lo estrecho le cuesta).

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func _director(argumentos: Array[String]) -> DirectorBot:
	var director: DirectorBot = DirectorBot.new()
	director.argumentos = PackedStringArray(argumentos)
	return director


func test_tiempo_real_maximo_corta_y_marca_fallo(_arbol: SceneTree) -> String:
	var director: DirectorBot = _director(["--bot", "--mision=prueba"])
	var error: String = ""
	if not director._configurar() or director._real_max != DatosCampana.BOT_TIEMPO_REAL_MAX or DatosCampana.BOT_TIEMPO_REAL_MAX <= 0.0:
		error = "sin --tiempo-real-max el bot no queda con el límite de DatosCampana"
	elif director.reloj_agotado(1.0e12):
		error = "sin partida en curso no hay reloj que agotar"
	director.free()
	if not error.is_empty():
		return error
	director = _director(["--bot", "--mision=prueba", "--tiempo-real-max=120"])
	if not director._configurar() or not is_equal_approx(director._real_max, 120.0):
		error = "--tiempo-real-max=120 no se lee"
	director._inicio_reloj = 1000.0
	if error.is_empty() and (director.reloj_agotado(1119.0) or director.vigilar_reloj(1119.0)):
		error = "corta antes de tiempo"
	if error.is_empty() and bool(director.armar_informe()["tiempo_real_agotado"]):
		error = "el informe sale marcado sin haberse agotado el reloj"
	# El reloj es el del sistema: tras una suspensión de horas también se pasa.
	if error.is_empty() and not director.vigilar_reloj(1000.0 + 3.0 * 3600.0):
		error = "no corta al pasarse del tiempo real"
	if error.is_empty() and director.vigilar_reloj(1000.0 + 4.0 * 3600.0):
		error = "el corte se anota más de una vez"
	var informe: Dictionary = director.armar_informe()
	var errores: Array = informe["errores"]
	if error.is_empty() and (not bool(informe["tiempo_real_agotado"]) or errores.size() != 1
			or String(errores[0]).find("tiempo real agotado") < 0 or int((informe["resumen"] as Dictionary)["errores"]) != 1):
		error = "la corrida cortada no queda marcada como fallo en el informe"
	if error.is_empty() and DatosCampana.BOT_CODIGO_RELOJ == 0:
		error = "el código de salida del corte por tiempo no puede ser 0"
	director.free()
	if not error.is_empty():
		return error
	director = _director(["--bot", "--tiempo-real-max=0"])
	director._inicio_reloj = 1000.0
	if not director._configurar() or director.reloj_agotado(1.0e12):
		error = "--tiempo-real-max=0 debe quitar el límite"
	director.free()
	for malo: String in ["--tiempo-real-max=", "--tiempo-real-max=abc", "--tiempo-real-max=-5"]:
		director = _director(["--bot", malo])
		if director._configurar():
			error = "acepta %s" % malo
		director.free()
	return error


func test_conviene_pasaje_solo_con_perseguidores_despistables(_arbol: SceneTree) -> String:
	var nadie: Array[StringName] = []
	var ases: Array[StringName] = [&"as", &"as"]
	var mezcla: Array[StringName] = [&"as", &"novato"]
	var medio: Array[StringName] = [&"medio"]
	if ControlBot.conviene_pasaje(nadie) or ControlBot.conviene_pasaje(ases):
		return "sin perseguidores, o solo con ases (que siguen por el mismo hueco), no vale la pena el desvío"
	if not ControlBot.conviene_pasaje(mezcla) or not ControlBot.conviene_pasaje(medio):
		return "con un novato o un medio detrás sí vale la pena"
	for nivel: StringName in DatosPilotaje.DESPISTABLES:
		if not nivel in DatosPilotaje.NIVELES:
			return "nivel despistable desconocido: %s" % nivel
	if &"as" in DatosPilotaje.DESPISTABLES:
		return "a un as no se le despista por un pasaje"
	return ""


## En una zona con pasajes y un perseguidor detrás, el bot de campaña sigue su ruta (como en la v1); solo se mete por
## el pasaje con `usar_pasajes` y un perseguidor despistable, o como señuelo (ruta "pasajes").
func test_bot_de_campana_no_se_desvia_por_pasajes(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, DatosMisionPersecucion.ID)
	var arena: TramoArena = mision.tramo_actual as TramoArena
	var error: String = ""
	if arena == null or arena.generador == null or arena.generador.pasajes.is_empty():
		error = "la pista de persecución no tiene pasajes"
	else:
		var pasaje: Dictionary = arena.generador.pasajes[0]
		var boca: Vector3 = pasaje["a"]
		var otra: Vector3 = pasaje["b"]
		var eje: Vector3 = (otra - boca).normalized()
		# La nave, alineada con el pasaje a 120 m de la boca.
		mision.nave.global_position = boca - eje * (ControlBot.PASAJE_ENTRADA + 40.0)
		mision.nave.vuelo.orientacion = Util3D.mirando(eje)
		var caza: EnemigoCaza = mision.crear_enemigo(&"espectro", Transform3D(Util3D.mirando(eje), mision.nave.global_position - eje * 90.0), 0) as EnemigoCaza
		caza.cambiar_estado(&"perseguir")
		var normal: ControlBot = ControlBot.new()
		if normal.usar_pasajes:
			error = "el bot de campaña no debe usar los pasajes por defecto"
		normal.usar_pasajes = true
		if error.is_empty() and normal._tactica_pasaje(mision, mision.nave):
			error = "con solo un as detrás el bot no debe desviarse por el pasaje"
		var novato: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Util3D.mirando(eje), mision.nave.global_position - eje * 70.0), 0) as EnemigoCaza
		novato.cambiar_estado(&"perseguir")
		var sin_pasajes: ControlBot = ControlBot.new()
		if error.is_empty() and sin_pasajes._tactica_pasaje(mision, mision.nave):
			error = "el bot de campaña (por defecto) se desvía por un pasaje"
		if error.is_empty() and not normal._tactica_pasaje(mision, mision.nave):
			error = "con --con-pasajes y un novato detrás el bot debe meterse por el pasaje"
		var senuelo: ControlBot = ControlBot.new()
		senuelo.ruta = &"pasajes"
		if error.is_empty() and not senuelo._tactica_pasaje(mision, mision.nave):
			error = "el señuelo de la pista de persecución debe cruzar los pasajes siempre"
		normal.free()
		sin_pasajes.free()
		senuelo.free()
	Base.cerrar(arbol, mision)
	return error


func test_bot_rodea_el_escudo_del_portador(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = mision.nave.global_position
	var orientacion: Basis = Util3D.mirando(Vector3.BACK)
	var portador: EnemigoPortador = mision.crear_enemigo(&"portador",
		Transform3D(orientacion, origen + Vector3.FORWARD * 150.0), mision.tramo) as EnemigoPortador
	var flanco: Vector3 = ControlBot._punto_flanqueo_portador(portador, 1.0)
	var otro: Vector3 = ControlBot._punto_flanqueo_portador(portador, -1.0)
	var error: String = ""
	if not portador.cubre(origen, portador) or portador.cubre(flanco, portador) or portador.cubre(otro, portador):
		error = "los dos flancos deben salir del cono que protege el escudo"
	elif (flanco - portador.global_position).dot(portador.global_basis.x) <= 0.0 \
			or (otro - portador.global_position).dot(portador.global_basis.x) >= 0.0:
		error = "el punto de flanqueo debe bordear el casco por el lado elegido"
	Base.cerrar(arbol, mision)
	return error


func test_bot_se_aparta_al_oir_la_sirena_del_kamikaze(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.global_position = Vector3(0.0, 1000.0, 0.0)
	var frente: Vector3 = nave.frente()
	var kamikaze: EnemigoKamikaze = mision.crear_enemigo(&"kamikaze",
		Transform3D(Util3D.mirando(-frente), nave.global_position + frente * 90.0), mision.tramo) as EnemigoKamikaze
	var bot: ControlBot = ControlBot.new()
	mision.add_child(bot)
	bot._esquivar_kamikaze_libre(nave)
	var error: String = ""
	if bot._evasion_t > 0.0:
		error = "un kamikaze que todavía se acerca no debe interrumpir al bot"
	kamikaze.direccion = -frente
	kamikaze.cambiar_estado(&"aviso")
	bot.freno = true
	bot._esquivar_kamikaze_libre(nave)
	if error.is_empty() and (bot._evasion_t <= 0.0 or not bot.turbo or bot.freno or absf(bot._evasion.dot(frente)) >= 0.9):
		error = "al oír la sirena el bot necesita pedir turbo y salir hacia un lado"
	bot.free()
	Base.cerrar(arbol, mision)
	return error
