extends RefCounted
## Pruebas de los 6 jefes (GDD §7) en su arena de prueba: partes, núcleo protegido, fases por vida y por partes,
## derrota y puntaje de jefe; cada ataque de los datos avisa (>= 0,4 s) y se puede ejecutar. Y lo de la revisión de la
## fase 2: el puntaje de jefe no se infla al reintentar, el jefe rematado con la nave derribada no cierra el tramo, sin
## vidas en arcade la misión termina fallida, y el rescate libera la jaula al caer las escoltas.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const JEFES: Array[StringName] = [&"j1", &"j2", &"j3", &"j4", &"j5", &"j6"]


func _arena(arbol: SceneTree, jefe: StringName, vidas: int = -1) -> Mision:
	return Base.crear_mision(arbol, StringName("jefe_" + String(jefe)), vidas)


func _romper(parte: ParteJefe) -> void:
	parte.salud.iframes = 0.0
	parte.salud.recibir(Base.golpe(100000.0))


func test_partes_fases_y_derrota(arbol: SceneTree) -> String:
	for id: StringName in JEFES:
		var mision: Mision = _arena(arbol, id)
		var jefe: Jefe = mision.jefe
		var datos: Dictionary = DatosJefes.jefe(id)
		var error: String = ""
		var fases: Array[int] = []
		var oyente: Callable = func(f: int) -> void: fases.append(f)
		Eventos.jefe_fase.connect(oyente)
		if jefe == null or jefe.partes.size() != (datos["partes"] as Array).size():
			error = "%s: partes mal creadas" % id
		var nucleo: ParteJefe = jefe.nucleo() if jefe != null else null
		if error.is_empty() and (nucleo == null or not nucleo in mision.enemigos):
			error = "%s: sin núcleo registrado" % id
		var protegido_al_inicio: bool = int(datos["nucleo_desde_fase"]) > 1
		if error.is_empty() and nucleo.atacable() == protegido_al_inicio:
			error = "%s: protección del núcleo en F1 incorrecta" % id
		if error.is_empty() and protegido_al_inicio and nucleo.salud.recibir(Base.golpe(50.0)) != 0.0:
			error = "%s: el núcleo protegido recibe daño" % id
		var fase: int = 1
		for parte: ParteJefe in jefe.partes.duplicate():
			if error.is_empty() and not parte.es_nucleo:
				parte.salud.recibir(Base.golpe(100000.0))
				jefe._revisar_fase()
				if jefe.fase < fase:
					error = "%s: la fase retrocede" % id
				fase = jefe.fase
		if error.is_empty() and (jefe.fase < 2 or not nucleo.atacable()):
			error = "%s: sin partes no pasa de fase o el núcleo no queda expuesto (fase %d)" % [id, jefe.fase]
		var otras: int = jefe.partes.size() - 1
		if error.is_empty() and mision.puntaje_jefe != otras * DatosPuntaje.PARTE_JEFE:
			error = "%s: puntaje por partes %d" % [id, mision.puntaje_jefe]
		nucleo.salud.recibir(Base.golpe(100000.0))
		if error.is_empty() and (not jefe.vencido or mision.puntaje_jefe != (otras + 1) * DatosPuntaje.PARTE_JEFE + DatosPuntaje.JEFE):
			error = "%s: no se vence o puntaje final mal: %d" % [id, mision.puntaje_jefe]
		if error.is_empty() and (not mision.finalizada or not mision.completada):
			error = "%s: derrotar al jefe no cierra la arena" % id
		if error.is_empty() and (fases.is_empty() or fases[fases.size() - 1] != jefe.fase):
			error = "%s: no se avisa el cambio de fase" % id
		Eventos.jefe_fase.disconnect(oyente)
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			return error
	return ""


func test_fases_por_vida_y_por_partes(arbol: SceneTree) -> String:
	var mision: Mision = _arena(arbol, &"j1")
	var jefe: Jefe = mision.jefe
	var error: String = ""
	# Bajar del 66 % de la vida total pasa a F2; v1.5: allí el núcleo del Taladro se abre a ratos (ventana de exposición).
	var objetivo: float = jefe.vida_max * 0.36
	for parte: ParteJefe in jefe.partes:
		if objetivo <= 0.0 or parte.es_nucleo:
			continue
		var golpe: float = minf(objetivo, parte.salud.vida - 1.0)
		parte.salud.recibir(Base.golpe(golpe))
		objetivo -= golpe
	jefe._revisar_fase()
	# Dentro de la ventana abierta (los últimos 4 s de cada ciclo de 9 s).
	jefe._reloj_exposicion = 7.0
	jefe._actualizar_proteccion()
	if jefe.fase != 2 or not jefe.nucleo().atacable():
		error = "al 64 %% no está en F2 con el núcleo expuesto en su ventana: fase %d" % jefe.fase
	jefe._reloj_exposicion = 1.0
	jefe._actualizar_proteccion()
	if error.is_empty() and jefe.nucleo().atacable():
		error = "en F2, fuera de la ventana, el núcleo del Taladro debe ir cerrado"
	Base.cerrar(arbol, mision)
	if not error.is_empty():
		return error
	# Arácnea: al caer 2 patas desciende al puente (F3) aunque le quede vida.
	mision = _arena(arbol, &"j2")
	jefe = mision.jefe
	for parte: ParteJefe in jefe.partes_vivas(&"pata").slice(0, 2):
		_romper(parte)
	if jefe.fase != 3:
		error = "Arácnea no pasa a F3 al perder 2 patas: fase %d" % jefe.fase
	Base.cerrar(arbol, mision)
	if not error.is_empty():
		return error
	# Krane: en F2 se sueltan las Alas de Acero.
	mision = _arena(arbol, &"j5")
	jefe = mision.jefe
	jefe._cambiar_fase(2)
	for ala: ParteJefe in jefe.partes_vivas(&"ala"):
		if not ala.suelta or not ala.top_level:
			error = "las Alas de Acero no se sueltan en F2"
	Base.cerrar(arbol, mision)
	return error


func test_ataques_avisan_y_se_ejecutan(arbol: SceneTree) -> String:
	for id: StringName in JEFES:
		var mision: Mision = _arena(arbol, id)
		var jefe: Jefe = mision.jefe
		var nave: Nave = mision.nave
		var ataques: Dictionary = DatosJefes.jefe(id)["ataques"]
		var error: String = ""
		for fila: Array in DatosJefes.jefe(id)["patrones"]:
			for clave: Variant in fila:
				if error.is_empty() and not ataques.has(clave):
					error = "%s: patrón %s sin ataque" % [id, clave]
		for clave: StringName in ataques:
			var a: Dictionary = ataques[clave]
			if float(a["aviso"]) < 0.4:
				error = "%s.%s avisa menos de 0,4 s" % [id, clave]
				break
			if not jefe._disponible(clave):
				continue
			jefe._iniciar_ataque(clave, nave)
			if jefe.cerebro.estado != &"aviso":
				error = "%s.%s no empieza por el aviso" % [id, clave]
				break
			var avisan: bool = StringName(a["tipo"]) == &"salto"
			for parte: ParteJefe in jefe.partes_vivas():
				avisan = avisan or parte.en_aviso()
			if not avisan:
				error = "%s.%s: nada parpadea durante el aviso" % [id, clave]
				break
			if StringName(a["tipo"]) == &"rayo" and mision.rayos.is_empty():
				error = "%s.%s: el rayo no muestra su línea guía" % [id, clave]
				break
			jefe._disparar(nave)
			for paso: int in range(40):
				if jefe.cerebro.estado == &"mover" or jefe.cerebro.estado == &"aviso" and paso > 0:
					break
				jefe.cerebro.avanzar(0.25)
				match jefe.cerebro.estado:
					&"ataque":
						jefe._continuar_ataque(0.25, nave)
					&"embestida":
						jefe._embestir(0.25, nave)
					&"sobrecalentado":
						if not jefe.nucleo().atacable():
							error = "%s.%s: sobrecalentado sin exponer el núcleo" % [id, clave]
						jefe._fin_ataque()
					&"salto":
						jefe._physics_process(1.0)
			jefe._fin_ataque()
			if not error.is_empty():
				break
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			return error
	return ""


func test_reintento_no_infla_el_puntaje_de_jefe(arbol: SceneTree) -> String:
	var mision: Mision = _arena(arbol, &"j1")
	var primero: Jefe = mision.jefe
	_romper(primero.partes[0])
	var error: String = ""
	if mision.puntaje_jefe != DatosPuntaje.PARTE_JEFE:
		error = "la parte no suma"
	# Derribo + reaparición en el checkpoint: el jefe vuelve (nuevo), pero la parte ya rota sigue rota y conserva su
	# puntaje (fase 7, B-024); romper otra suma una sola vez.
	mision.nave.salud.recibir(Base.golpe(100000.0))
	mision._revivir_nave()
	var segundo: Jefe = mision.jefe
	if error.is_empty() and (segundo == primero or segundo.partes_vivas().size() != segundo.partes.size() - 1):
		error = "el jefe no se reinicia en el checkpoint con la parte rota"
	if error.is_empty() and (mision.puntaje_jefe != DatosPuntaje.PARTE_JEFE or mision.reinicios != 1 or not mision.nave.activa):
		error = "tras reaparecer: puntaje_jefe %d reinicios %d" % [mision.puntaje_jefe, mision.reinicios]
	_romper(segundo.partes[1])
	if error.is_empty() and mision.puntaje_jefe != DatosPuntaje.PARTE_JEFE * 2:
		error = "una parte suma dos veces tras el reintento: %d" % mision.puntaje_jefe
	Base.cerrar(arbol, mision)
	return error


func test_jefe_rematado_con_la_nave_derribada(arbol: SceneTree) -> String:
	var mision: Mision = _arena(arbol, &"j1")
	var jefe: Jefe = mision.jefe
	for parte: ParteJefe in jefe.partes:
		if not parte.es_nucleo:
			_romper(parte)
	mision.nave.salud.recibir(Base.golpe(100000.0))
	_romper(jefe.nucleo())
	var error: String = ""
	if not jefe.vencido or mision.finalizada:
		error = "con la nave derribada el jefe vencido cierra la misión"
	# Al reaparecer se repite el combate (no se da por ganado estando muerto).
	mision._revivir_nave()
	if error.is_empty() and (mision.finalizada or mision.jefe == jefe or mision.jefe.vencido):
		error = "tras reaparecer no se repite el jefe"
	Base.cerrar(arbol, mision)
	return error


func test_arcade_sin_vidas_termina_fallida(arbol: SceneTree) -> String:
	var mision: Mision = _arena(arbol, &"j1", 1)
	mision.nave.salud.recibir(Base.golpe(100000.0))
	var error: String = ""
	if mision.vidas != 0:
		error = "no descuenta la vida"
	mision._revivir_nave()
	if error.is_empty() and (not mision.finalizada or mision.completada or bool(mision.resultado["completada"])):
		error = "sin vidas no termina fallida"
	Base.cerrar(arbol, mision)
	return error


func test_rescate_libera_al_caer_escoltas(arbol: SceneTree) -> String:
	var mision: Mision = _arena(arbol, &"j1")
	var rescate: Rescate = Rescate.new()
	mision.add_child(rescate)
	rescate.construir({"id": &"aliado", "guardias": [{"tipo": &"torreta", "cantidad": 2}], "vida_jaula": 50.0}, mision,
		Base.lejos(mision, 0), 0)
	var completados: Array[StringName] = []
	rescate.completado.connect(func(id: StringName) -> void: completados.append(id))
	rescate.activar()
	rescate.avanzar()
	var error: String = ""
	if rescate.escoltas.size() != 2 or rescate.jaula.atacable():
		error = "la jaula no está protegida con escoltas vivas"
	rescate.jaula.salud.recibir(Base.golpe(1000.0))
	if error.is_empty() and not completados.is_empty():
		error = "se libera con escoltas vivas"
	rescate.escoltas[0].salud.recibir(Base.golpe(1000.0))
	rescate.avanzar()
	if error.is_empty() and rescate.jaula.atacable():
		error = "se desprotege quedando una escolta"
	rescate.escoltas[1].salud.recibir(Base.golpe(1000.0))
	rescate.avanzar()
	rescate.jaula.salud.recibir(Base.golpe(1000.0))
	if error.is_empty() and completados != ([&"aliado"] as Array[StringName]):
		error = "no se completa al romper la jaula sin escoltas"
	Base.cerrar(arbol, mision)
	return error


## v1.5 (B-060): todo ataque de jefe se anuncia: evento con su tipo y su aviso (lo oyen el HUD y el copiloto), texto de
## alerta traducido, y los que piden una maniobra distinta tienen línea del copiloto con su voz generada.
func test_ataques_de_jefe_se_anuncian(arbol: SceneTree) -> String:
	for id: StringName in DatosJefes.JEFES:
		var ataques: Dictionary = DatosJefes.jefe(id)["ataques"]
		for clave: StringName in ataques:
			var a: Dictionary = ataques[clave]
			var texto: String = String(DatosJefes.TEXTO_AVISO.get(StringName(a["tipo"]), ""))
			if texto.is_empty() or TranslationServer.translate(texto) == texto:
				return "%s/%s: el tipo %s no tiene texto de alerta traducido" % [id, clave, a["tipo"]]
			if float(a["aviso"]) < 0.4:
				return "%s/%s avisa menos de 0,4 s" % [id, clave]
	for tipo: StringName in DatosCopiloto.JEFE_ATAQUES:
		var linea: String = DatosCopiloto.JEFE_ATAQUES[tipo]
		if TranslationServer.translate(linea) == linea:
			return "la línea del copiloto %s no está en textos.csv" % linea
		if not DatosVoces.existe(linea):
			return "la línea del copiloto %s no tiene voz generada" % linea
	if not DatosCopiloto.CATEGORIAS.has(&"jefe"):
		return "el copiloto no tiene categoría para los ataques de jefe"
	var mision: Mision = Base.crear_mision(arbol, &"jefe_j1")
	var jefe: Jefe = mision.jefe
	var oidos: Array = []
	var oyente: Callable = func(tipo: StringName, aviso: float) -> void: oidos.append([tipo, aviso])
	Eventos.jefe_ataque.connect(oyente)
	jefe._iniciar_ataque(&"taladro", mision.nave)
	jefe._iniciar_ataque(&"embestida", mision.nave)
	Eventos.jefe_ataque.disconnect(oyente)
	var error: String = ""
	if oidos.size() != 2 or oidos[0][0] != &"rayo" or not is_equal_approx(float(oidos[0][1]), 1.0) or oidos[1][0] != &"embestida":
		error = "al avisar un ataque el jefe debe emitir su tipo y su tiempo de aviso: %s" % str(oidos)
	Base.cerrar(arbol, mision)
	if error.is_empty():
		# El HUD lo enseña como alerta mientras dura el aviso.
		var hud: Hud = Hud.new()
		arbol.root.add_child(hud)
		hud.ataque_jefe(&"embestida", 1.1)
		if hud.alertas().activa() != &"jefe_ataque" and hud.alertas().en_cola() < 1:
			error = "el HUD no enseña la alerta del ataque del jefe"
		arbol.root.remove_child(hud)
		hud.free()
	return error


## v1.5 (B-060): el primer jefe ya no es un trámite: cada fase tiene nombre, al menos tres ataques y uno que solo sale en
## ella (rayo de taladro, madriguera, embestida/esquirlas); en la fase 2 el núcleo solo se abre a ratos.
func test_primer_jefe_tiene_firma_por_fase(arbol: SceneTree) -> String:
	var datos: Dictionary = DatosJefes.jefe(&"j1")
	var nombres: Array = datos.get("nombres_fase", [])
	var patrones: Array = datos["patrones"]
	if nombres.size() != 3 or patrones.size() != 3:
		return "Taladro-K7 debe tener 3 fases con nombre"
	var tipos_por_fase: Array = []
	for lista: Array in patrones:
		if lista.size() < 3:
			return "cada fase de Taladro-K7 debe tener al menos 3 ataques"
		var tipos: Array[StringName] = []
		for clave: Variant in lista:
			tipos.append(StringName((datos["ataques"] as Dictionary)[StringName(clave)]["tipo"]))
		tipos_por_fase.append(tipos)
	for firma: Array in [[0, &"rayo"], [1, &"salto"], [2, &"embestida"], [2, &"radial"]]:
		if not firma[1] in tipos_por_fase[int(firma[0])]:
			return "la fase %d de Taladro-K7 debe incluir %s" % [int(firma[0]) + 1, firma[1]]
	for nombre: Variant in nombres:
		if TranslationServer.translate(String(nombre)) == String(nombre):
			return "falta el texto de %s" % nombre
	var vida: float = 0.0
	for parte: Dictionary in datos["partes"]:
		vida += float(parte["vida"])
	if vida < 1300.0:
		return "Taladro-K7 debe aguantar más que antes (vida total %d)" % int(vida)
	# Órbita cada vez más cerrada y rápida.
	var movs: Array = datos["movimiento"]
	if not (float(movs[2]["radio"]) < float(movs[0]["radio"]) and float(movs[2]["velocidad"]) > float(movs[0]["velocidad"])):
		return "la órbita debe cerrarse y acelerar con las fases"
	var mision: Mision = Base.crear_mision(arbol, &"jefe_j1")
	var jefe: Jefe = mision.jefe
	jefe.set_physics_process(false)
	var error: String = ""
	if jefe.nucleo_expuesto():
		error = "en la fase 1 el núcleo va cerrado"
	jefe.fase = 2
	var abierto: int = 0
	var cerrado: int = 0
	for i: int in range(90):
		jefe._reloj_exposicion = float(i) * 0.1
		if jefe.nucleo_expuesto():
			abierto += 1
		else:
			cerrado += 1
	if error.is_empty() and (abierto < 20 or cerrado < 20):
		error = "en la fase 2 el núcleo debe abrirse a ratos (abierto %d, cerrado %d de 90)" % [abierto, cerrado]
	jefe.fase = 3
	if error.is_empty() and not jefe.nucleo_expuesto():
		error = "en la fase 3 el núcleo queda expuesto"
	# Tras enterrarse y reaparecer, sigue su órbita desde el punto de salida.
	jefe.fase = 2
	jefe.ataque_actual = &"madriguera"
	jefe._preparar_salto()
	var destino: Vector3 = jefe._destino
	var origen: Vector3 = jefe.global_position
	jefe._disparar(mision.nave)
	if error.is_empty() and (not jefe.enterrado or jefe.casco.collision_layer != 0):
		error = "la Madriguera debe apagar el casco al hundirse"
	var oculta: bool = false
	jefe.set_physics_process(true)
	for i: int in range(80):
		jefe._physics_process(1.0 / 60.0)
		if not jefe._modelo.visible:
			oculta = true
			if error.is_empty() and (jefe.casco.collision_layer != 0 or jefe.nucleo().collision_layer != 0 or jefe.nucleo().atacable()):
				error = "una parte enterrada no debe poder fijarse ni chocar"
			if error.is_empty() and jefe.global_position.distance_to(origen) > 46.0 and jefe.global_position.distance_to(destino) > 46.0:
				error = "la Madriguera no debe barrer la arena entre los dos puntos"
		if jefe.cerebro.estado != &"salto":
			break
	jefe.set_physics_process(false)
	if error.is_empty() and (not oculta or not jefe._modelo.visible or jefe.enterrado or jefe.casco.collision_layer != Capas.CASCO_JEFE \
			or jefe.nucleo().collision_layer != Capas.PARTES_JEFE or jefe._marcador.visible):
		error = "el jefe debe ocultarse durante el viaje y reaparecer sólido al salir"
	if error.is_empty() and jefe.global_position.distance_to(destino) > 12.0:
		error = "tras la madriguera el jefe no quedó en el punto marcado (a %.0f m)" % jefe.global_position.distance_to(destino)
	if error.is_empty() and jefe._punto_movimiento(null).distance_to(destino) > 45.0:
		error = "tras la madriguera el jefe vuelve cruzando la arena en vez de seguir su órbita desde allí"
	Base.cerrar(arbol, mision)
	return error
