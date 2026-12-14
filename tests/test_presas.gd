extends RefCounted
## v1.2 · TÚ PERSIGUES: presas que huyen y el jugador las caza. IA de huida por nivel de pilotaje (novato / medio / as),
## escape si no la derribas, recompensa si la derribas (bono de puntaje y créditos, primera vez completa), refuerzos, pasajes
## estrechos, nadie atraviesa paredes, choque del novato = derribo con MANIOBRA; objetivo OPCIONAL de la campaña (el bot no
## lo lanza); desafío "Cacería de Presas" de vuelo libre con récord; guardados viejos sin la sección no fallan.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const PASO: float = 1.0 / 60.0


func _guardado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "datos": Guardado.datos}
	Guardado.persistir = false
	Guardado.datos = (estado["datos"] as Dictionary).duplicate(true)
	return estado


func _restaurar(estado: Dictionary) -> void:
	Guardado.datos = estado["datos"]
	Guardado.persistir = bool(estado["persistir"])


func _zona(mision: Mision) -> TramoArena:
	return mision.tramo_actual as TramoArena


func _libre(arbol: SceneTree, id: StringName = &"m1") -> Mision:
	Juego.modo = &"vuelo_libre"
	var mision: Mision = Mision.new()
	mision.id_mision = id
	mision.modo_juego = &"vuelo_libre"
	mision.control = ControlFuente.new()
	mision.con_hud = false
	mision.semilla = 3
	arbol.root.add_child(mision)
	return mision


func _cerrar_libre(arbol: SceneTree, mision: Mision) -> void:
	Base.cerrar(arbol, mision)
	Juego.modo = &"campana"


## Avanza la presa `segundos` s de juego a mano (física y decisiones) hasta que la cacería deje de estar activa.
func _correr(caceria: Caceria, segundos: float) -> void:
	var ticks: int = roundi(segundos / PASO)
	for _i: int in range(ticks):
		if caceria.estado != Caceria.ACTIVA or not is_instance_valid(caceria.presa):
			return
		caceria.presa._physics_process(PASO)
		caceria.avanzar(PASO)


func test_datos_coherentes_por_nivel(_arbol: SceneTree) -> String:
	var n: Dictionary = DatosPresas.ficha(&"novato")
	var m: Dictionary = DatosPresas.ficha(&"medio")
	var a: Dictionary = DatosPresas.ficha(&"as")
	for clave: String in n:
		if not m.has(clave) or not a.has(clave):
			return "falta %s en la ficha de algún nivel" % clave
	if not (float(n["reaccion"]) > float(m["reaccion"]) and float(m["reaccion"]) > float(a["reaccion"])):
		return "el tiempo de reacción no baja con el nivel"
	if not (float(n["vaiven"]) > float(m["vaiven"]) and float(m["vaiven"]) > float(a["vaiven"])):
		return "el error de rumbo no baja con el nivel"
	if not (float(n["pasaje"]) < float(m["pasaje"]) and float(m["pasaje"]) < float(a["pasaje"])):
		return "el uso de pasajes no sube con el nivel"
	if not (float(n["bengalas"]) < float(m["bengalas"]) and float(m["bengalas"]) < float(a["bengalas"])):
		return "las bengalas no suben con el nivel"
	if not (int(n["refuerzos"]) < int(m["refuerzos"]) and int(m["refuerzos"]) < int(a["refuerzos"])):
		return "los refuerzos no suben con el nivel"
	if int(n["tijera"]) != 0 or int(m["tijera"]) != 0 or int(a["tijera"]) < 1 or not bool(a["bengalas_fijado"]) or bool(m["bengalas_fijado"]):
		return "la tijera y las bengalas al fijarlo son del as"
	if float(n["vuelta_cd"]) > 0.0 or float(a["vuelta_cd"]) <= 0.0:
		return "la vuelta es de medio y as"
	if not (float(a["quiebre_cd"]) < float(m["quiebre_cd"]) and float(m["quiebre_cd"]) < float(n["quiebre_cd"])):
		return "los quiebres no son más frecuentes con el nivel"
	for nivel: StringName in DatosPresas.NIVELES:
		var tipo: StringName = DatosPresas.tipo_de(nivel)
		if DatosPilotaje.nivel_de(tipo) != nivel:
			return "el tipo %s de la presa %s no tiene ese nivel de pilotaje" % [tipo, nivel]
		if DatosPresas.REFUERZOS.has(nivel) != (int(DatosPresas.ficha(nivel)["refuerzos"]) > 0):
			return "los refuerzos de %s no coinciden con su ficha" % nivel
	if not (int(DatosPresas.recompensa(&"novato")["puntos"]) < int(DatosPresas.recompensa(&"medio")["puntos"])
			and int(DatosPresas.recompensa(&"medio")["puntos"]) < int(DatosPresas.recompensa(&"as")["puntos"])):
		return "la recompensa no sube con el nivel"
	if &"caceria" not in DatosDesafios.IDS:
		return "el desafío de cacería no está en DatosDesafios.IDS"
	return ""


func test_presa_huye_y_escapa_si_no_la_derribas(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var caceria: Caceria = Caceria.new()
	caceria.configurar(mision, _zona(mision), &"novato")
	var escapes: Array[int] = [0]
	caceria.escapada.connect(func(_p: EnemigoCaza) -> void: escapes[0] += 1)
	var presa: EnemigoCaza = caceria.lanzar()
	var error: String = ""
	if presa == null or caceria.estado != Caceria.ACTIVA or not presa in mision.enemigos or presa.presa == null:
		error = "la presa no sale"
	elif presa.global_position.distance_to(mision.nave.global_position) < float(DatosPresas.RUTA["aparicion_min"]) * 0.6:
		error = "la presa sale encima del jugador"
	elif presa.presa.ruta.size() != int(DatosPresas.RUTA["intermedios"]) + 1:
		error = "la ruta de huida no trae sus puntos intermedios y el escape"
	if error.is_empty():
		var inicio: Vector3 = presa.global_position
		var puntos: int = mision.marcador.puntos
		var escape: Vector3 = presa.presa.escape
		_correr(caceria, 20.0)
		if caceria.estado == Caceria.ACTIVA and presa.global_position.distance_to(inicio) < 200.0:
			error = "la presa no se va (recorrió %.0f m en 20 s)" % presa.global_position.distance_to(inicio)
		elif caceria.estado != Caceria.ACTIVA and caceria.estado != Caceria.ESCAPADA:
			error = "la presa no derribada acabó en %s" % caceria.estado
		if error.is_empty():
			# Si no llega antes, se va al acabarse el tiempo: nunca queda para siempre.
			presa.presa.tiempo = presa.presa.tiempo_max
			if caceria.estado == Caceria.ACTIVA:
				_correr(caceria, 1.0)
			if caceria.estado != Caceria.ESCAPADA or escapes[0] != 1:
				error = "la presa no escapa al acabarse su tiempo (%s)" % caceria.estado
			elif mision.marcador.puntos != puntos or mision.marcador.derribos != 0:
				error = "una presa que escapa da puntaje"
			elif not is_instance_valid(presa) or presa.vivo():
				# retirar() la libera: no debe quedar viva en la misión.
				if is_instance_valid(presa) and presa in mision.enemigos:
					error = "la presa escapada sigue en la misión"
		if error.is_empty() and escape == Vector3.ZERO:
			error = "la presa no tenía punto de escape"
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_presa_llega_a_su_escape_y_se_va(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var caceria: Caceria = Caceria.new()
	caceria.configurar(mision, _zona(mision), &"as")
	var presa: EnemigoCaza = caceria.lanzar()
	var error: String = ""
	if presa == null:
		error = "no sale la presa"
	else:
		var ia: Presa = presa.presa
		# Puesta a un paso del escape: al decidir llega y se va.
		presa.global_position = ia.escape + Vector3(10.0, 0.0, 0.0)
		ia.ruta = [ia.escape]
		ia.decidir(presa, mision.nave)
		if not ia.escapo or caceria.estado != Caceria.ESCAPADA:
			error = "al llegar a su punto de escape no se va (%s)" % caceria.estado
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_recompensa_si_la_derribas_antes_de_que_escape(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var antes_creditos: int = int(mision.cartera.get("creditos", 0))
	var caceria: Caceria = Caceria.new()
	caceria.configurar(mision, _zona(mision), &"medio")
	var derribos: Array[int] = [0]
	caceria.derribada.connect(func(_p: EnemigoCaza) -> void: derribos[0] += 1)
	var presa: EnemigoCaza = caceria.lanzar()
	var error: String = ""
	if presa == null:
		error = "no sale la presa"
	else:
		var puntos: int = mision.marcador.puntos
		presa.salud.recibir(Base.golpe(100000.0))
		var bono: int = int(DatosPresas.recompensa(&"medio")["puntos"])
		var credito: int = int(DatosPresas.recompensa(&"medio")["creditos"])
		if caceria.estado != Caceria.DERRIBADA or derribos[0] != 1:
			error = "derribar a la presa no cierra la cacería (%s)" % caceria.estado
		elif mision.marcador.puntos < puntos + bono + int(DatosEnemigos.tipo(&"interceptor")["puntaje"]):
			error = "no suma el bono de puntaje (%d → %d)" % [puntos, mision.marcador.puntos]
		elif int(mision.cartera["creditos"]) != antes_creditos + credito:
			error = "no paga los créditos la primera vez (%d)" % (int(mision.cartera["creditos"]) - antes_creditos)
	if error.is_empty():
		# La segunda vez en la misma misión y nivel paga solo la fracción de repetición.
		var otra: Caceria = Caceria.new()
		otra.configurar(mision, _zona(mision), &"medio")
		var segunda: EnemigoCaza = otra.lanzar()
		var antes: int = int(mision.cartera["creditos"])
		segunda.salud.recibir(Base.golpe(100000.0))
		var esperado: int = roundi(float(DatosPresas.recompensa(&"medio")["creditos"]) * DatosPresas.REPETIDA)
		if int(mision.cartera["creditos"]) - antes != esperado:
			error = "la segunda vez no paga la fracción de repetición (%d, esperaba %d)" % [int(mision.cartera["creditos"]) - antes, esperado]
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_comportamiento_distinto_por_nivel(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var resultados: Dictionary = {}
	var primer_quiebre: Dictionary = {}
	for nivel: StringName in DatosPresas.NIVELES:
		var caceria: Caceria = Caceria.new()
		caceria.configurar(mision, _zona(mision), nivel)
		var presa: EnemigoCaza = caceria.lanzar()
		if presa == null:
			Base.cerrar(arbol, mision)
			_restaurar(estado)
			return "no sale la presa %s" % nivel
		# Delante del jugador, apuntada y a tiro: sin moverla, solo decisiones durante 12 s.
		var nave: Nave = mision.nave
		presa.global_position = nave.global_position + nave.frente() * 100.0
		presa.direccion = nave.frente()
		var ia: Presa = presa.presa
		ia.ruta = [presa.global_position + nave.frente() * 800.0]
		ia.escape = ia.ruta[0]
		ia.tiempo_max = 0.0
		for i: int in range(180):
			presa.global_position = nave.global_position + nave.frente() * 100.0
			ia._sin_avance = 0.0
			ia.decidir(presa, nave)
			if not primer_quiebre.has(nivel) and int(ia.registro["quiebres"]) + int(ia.registro["vueltas"]) > 0:
				primer_quiebre[nivel] = ia.tiempo
		resultados[nivel] = ia.registro.duplicate()
		presa.retirar()
	var error: String = ""
	var rn: Dictionary = resultados[&"novato"]
	var rm: Dictionary = resultados[&"medio"]
	var ra: Dictionary = resultados[&"as"]
	if int(rn["tijeras"]) != 0 or int(rm["tijeras"]) != 0 or int(ra["tijeras"]) < 1:
		error = "las tijeras son solo del as (%s/%s/%s)" % [rn["tijeras"], rm["tijeras"], ra["tijeras"]]
	elif int(rn["vueltas"]) != 0 or int(rm["vueltas"]) < 1 or int(ra["vueltas"]) < 1:
		error = "la vuelta es de medio y as (%s/%s/%s)" % [rn["vueltas"], rm["vueltas"], ra["vueltas"]]
	elif int(rn["turbos"]) != 0 or int(rm["turbos"]) < 1 or int(ra["turbos"]) < 1:
		error = "el turbo de huida es de medio y as"
	elif not (primer_quiebre.has(&"novato") and primer_quiebre.has(&"medio") and primer_quiebre.has(&"as")) \
			or not (float(primer_quiebre[&"as"]) < float(primer_quiebre[&"medio"]) and float(primer_quiebre[&"medio"]) < float(primer_quiebre[&"novato"])):
		error = "la primera maniobra no llega antes con el nivel: %s" % str(primer_quiebre)
	elif int(ra["quiebres"]) + int(ra["vueltas"]) <= int(rm["quiebres"]) + int(rm["vueltas"]) \
			or int(rm["quiebres"]) + int(rm["vueltas"]) <= int(rn["quiebres"]) + int(rn["vueltas"]):
		error = "las maniobras no suben con el nivel (%s/%s/%s)" % [str(rn), str(rm), str(ra)]
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_pide_refuerzos_segun_el_nivel(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	var cantidades: Dictionary = {}
	for nivel: StringName in DatosPresas.NIVELES:
		var caceria: Caceria = Caceria.new()
		caceria.configurar(mision, _zona(mision), nivel)
		var presa: EnemigoCaza = caceria.lanzar()
		var antes: int = mision.enemigos.size()
		var ia: Presa = presa.presa
		ia.ruta = [presa.global_position + Vector3(0.0, 0.0, 900.0)]
		ia.tiempo_max = 0.0
		# Acosada de cerca durante 30 s: la que pide ayuda la pide sola.
		for i: int in range(450):
			presa.global_position = nave.global_position + nave.frente() * 160.0
			ia._sin_avance = 0.0
			ia.decidir(presa, nave)
		cantidades[nivel] = [ia.refuerzos_pedidos, mision.enemigos.size() - antes]
		presa.retirar()
	if cantidades[&"novato"][0] != 0 or cantidades[&"novato"][1] != 0:
		error = "el novato no pide refuerzos (%s)" % str(cantidades)
	elif cantidades[&"medio"][0] != 1 or cantidades[&"medio"][1] != 3:
		error = "el medio pide una sola salva de 3 (%s)" % str(cantidades[&"medio"])
	elif cantidades[&"as"][0] != 2 or cantidades[&"as"][1] != 6:
		error = "el as pide dos salvas (3 + 3) (%s)" % str(cantidades[&"as"])
	if error.is_empty():
		# Los refuerzos son enemigos de verdad, vivos y de ese tramo.
		var vivos: int = 0
		for e: Enemigo in mision.enemigos:
			if e.tipo in [&"enjambre", &"caza", &"interceptor"] and e.vivo():
				vivos += 1
		if vivos < 9:
			error = "los refuerzos no quedan vivos en la misión (%d)" % vivos
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_pasajes_estrechos_del_as(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = _libre(arbol)
	var zona: TramoArena = _zona(mision)
	var error: String = ""
	if zona == null or zona.generador == null or zona.generador.pasajes.is_empty():
		error = "la zona de m1 no tiene pasajes estrechos"
	else:
		var caceria: Caceria = Caceria.new()
		caceria.configurar(mision, zona, &"as")
		var presa: EnemigoCaza = caceria.lanzar()
		var pasaje: Dictionary = zona.generador.pasajes[0]
		var boca: Vector3 = pasaje["a"]
		var otra: Vector3 = pasaje["b"]
		var eje: Vector3 = (otra - boca).normalized()
		# La presa fuera de la boca, el jugador detrás de ella (la entrada queda lejos del jugador).
		presa.global_position = boca - eje * (float(DatosPresas.PASAJE["aproximacion"]) + 150.0)
		mision.nave.global_position = presa.global_position - eje * 200.0
		var ia: Presa = presa.presa
		ia._elegir_pasaje(presa, mision.nave)
		if ia.estado != Presa.ESTADO_PASAJE or int(ia.registro["pasajes"]) != 1 or ia._pasaje.size() != 4:
			error = "el as no escoge el pasaje cercano (%s)" % ia.estado
		elif not ia._pasaje[1].is_equal_approx(boca) or not ia._pasaje[2].is_equal_approx(otra):
			error = "el as no cruza el pasaje de boca a boca"
		else:
			var hacia: Vector3 = ia._seguir_pasaje(presa.global_position)
			if hacia.dot((ia._pasaje[0] - presa.global_position).normalized()) < 0.99:
				error = "el as no va hacia la entrada del pasaje"
		if error.is_empty():
			# El novato nunca escoge pasaje (probabilidad 0).
			var nov: Caceria = Caceria.new()
			nov.configurar(mision, zona, &"novato")
			var n_presa: EnemigoCaza = nov.lanzar()
			n_presa.global_position = presa.global_position
			for i: int in range(600):
				n_presa.presa._sin_avance = 0.0
				n_presa.presa.decidir(n_presa, mision.nave)
				n_presa.global_position = presa.global_position
			if int(n_presa.presa.registro["pasajes"]) != 0:
				error = "el novato usa pasajes estrechos"
			n_presa.retirar()
		presa.retirar()
	_cerrar_libre(arbol, mision)
	_restaurar(estado)
	return error


func _pared(arbol: SceneTree, mision: Mision, desde: Vector3, dir: Vector3, distancia: float) -> StaticBody3D:
	var cuerpo: StaticBody3D = StaticBody3D.new()
	cuerpo.collision_layer = Capas.MUNDO
	cuerpo.collision_mask = 0
	var forma: CollisionShape3D = CollisionShape3D.new()
	var caja: BoxShape3D = BoxShape3D.new()
	caja.size = Vector3(400.0, 400.0, 12.0)
	forma.shape = caja
	cuerpo.add_child(forma)
	mision.add_child(cuerpo)
	cuerpo.global_transform = Transform3D(Util3D.mirando(dir), desde + dir.normalized() * (distancia + 6.0))
	await arbol.physics_frame
	await arbol.physics_frame
	await arbol.process_frame
	return cuerpo


func test_no_atraviesa_paredes(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var caceria: Caceria = Caceria.new()
	caceria.configurar(mision, _zona(mision), &"as")
	var presa: EnemigoCaza = caceria.lanzar()
	var dir: Vector3 = Vector3(1.0, 0.0, 0.0)
	var inicio: Vector3 = Vector3(0.0, 5000.0, 0.0)
	presa.global_position = inicio
	presa.direccion = dir
	var ia: Presa = presa.presa
	ia.ruta = [inicio + dir * 900.0]
	ia.tiempo_max = 0.0
	ia.ficha["prob_dudar"] = 0.0
	presa.pilotaje.ficha["prob_choque_abierto"] = 0.0
	var muro: StaticBody3D = await _pared(arbol, mision, inicio, dir, 200.0)
	mision.nave.global_position = inicio - dir * 400.0
	var cara: float = 200.0
	var error: String = ""
	var previo: float = 0.0
	for i: int in range(60 * 14):
		if not is_instance_valid(presa) or not presa.vivo():
			break
		presa._physics_process(PASO)
		# (La pared mide 400 m de ancho: rodearla por un lado es legítimo; atravesarla no.)
		var rel: Vector3 = presa.global_position - inicio
		if previo <= cara and rel.dot(dir) > cara + 12.0 and absf(rel.z) < 190.0 and absf(rel.y) < 190.0:
			error = "la presa atravesó la pared (%.1f m)" % rel.dot(dir)
			break
		previo = rel.dot(dir)
	muro.queue_free()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_el_novato_que_se_estrella_es_derribo_con_maniobra(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var caceria: Caceria = Caceria.new()
	caceria.configurar(mision, _zona(mision), &"novato")
	var presa: EnemigoCaza = caceria.lanzar()
	var dir: Vector3 = Vector3(1.0, 0.0, 0.0)
	var inicio: Vector3 = Vector3(0.0, 5000.0, 0.0)
	presa.global_position = inicio
	presa.direccion = dir
	var ia: Presa = presa.presa
	ia.ruta = [inicio + dir * 900.0]
	ia.tiempo_max = 0.0
	ia.ficha["vaiven"] = 0.0
	presa.pilotaje.ficha["prob_choque_abierto"] = 1.0
	presa.pilotaje.ficha["sonda_min"] = 1.0
	presa.pilotaje.ficha["sonda_tiempo"] = 0.01
	presa.pilotaje.ficha["reaccion_abierto"] = 99.0
	await _pared(arbol, mision, inicio, dir, 40.0)
	# El jugador pegado a su cola: lo acosa y un choque cuenta como maniobra suya (se coloca tras esperar los frames: la
	# vigilancia de la nave lo devolvería a su sitio).
	mision.nave.global_position = inicio - dir * 100.0
	var puntos: int = mision.marcador.puntos
	for i: int in range(60 * 10):
		if caceria.estado != Caceria.ACTIVA or not is_instance_valid(presa):
			break
		presa.global_position.y = inicio.y
		presa._physics_process(PASO)
		caceria.avanzar(PASO)
	var error: String = ""
	if caceria.estado != Caceria.DERRIBADA:
		error = "el novato acosado que se estrella no cuenta como derribo (%s)" % caceria.estado
	elif mision.maniobras != 1 or mision.marcador.puntos < puntos + DatosPuntaje.MANIOBRA + int(DatosPresas.recompensa(&"novato")["puntos"]):
		error = "el choque no da MANIOBRA y la recompensa (maniobras %d)" % mision.maniobras
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_bengalas_ante_el_misil_por_nivel(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var error: String = ""
	var caceria: Caceria = Caceria.new()
	caceria.configurar(mision, _zona(mision), &"as")
	var presa: EnemigoCaza = caceria.lanzar()
	# El as con un misil del jugador encima: su probabilidad de bengala es la de su nivel (0,95): en 40 misiles suelta casi todas
	# las veces que puede (enfriamiento aparte); el novato, casi nunca.
	var ia: Presa = presa.presa
	if float(ia.ficha["bengalas"]) < 0.9:
		error = "el as debe soltar bengalas casi siempre"
	elif not presa.soltar_bengalas() or presa.bengalas_soltadas != 1:
		error = "la presa no puede soltar bengalas"
	if error.is_empty():
		# Fijado por el jugador, el as las suelta sin esperar al misil.
		presa._bengala_cd = 0.0
		mision.nave.fijacion.blancos.append(presa)
		presa.global_position = mision.nave.global_position + mision.nave.frente() * 150.0
		for i: int in range(30):
			ia.decidir(presa, mision.nave)
			presa.global_position = mision.nave.global_position + mision.nave.frente() * 150.0
		mision.nave.fijacion.blancos.clear()
		if presa.bengalas_soltadas < 2 or int(ia.registro["bengalas"]) < 1:
			error = "el as fijado no suelta bengalas (%d)" % presa.bengalas_soltadas
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_objetivo_opcional_de_campana(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	Juego.modo = &"campana"
	var mision: Mision = Mision.new()
	mision.id_mision = &"m1"
	mision.control = ControlFuente.new()
	mision.con_hud = false
	mision.semilla = 3
	arbol.root.add_child(mision)
	var error: String = ""
	var zona: TramoArena = null
	for t: Tramo in mision.tramos:
		if t is TramoArena and (t as TramoArena).datos.get("zona_abierta", false):
			zona = t as TramoArena
	if zona == null:
		error = "m1 no tiene zona abierta"
	if error.is_empty():
		var objetivo: Dictionary = {}
		for o: Dictionary in zona.objetivos.lista:
			if o["id"] == &"caceria":
				objetivo = o
		if objetivo.is_empty() or not bool(objetivo["opcional"]) or objetivo["caceria"] == null:
			error = "m1 no trae su objetivo opcional de cacería enlazado"
	if error.is_empty():
		# Los objetivos obligatorios no cambian: la cacería es opcional y el principal no depende de ella.
		for o: Dictionary in zona.objetivos.lista:
			if o["id"] != &"caceria" and not bool(o["opcional"]) and (o["blancos"] as Array).has(&"presa"):
				error = "un objetivo obligatorio depende de la presa"
	if error.is_empty():
		# Ir a la zona abierta; a los 55 s sale la presa y el HUD la anuncia con su tiempo.
		mision._iniciar_tramo(mision.tramos.find(zona), false)
		for _i: int in range(54):
			zona.objetivos.avanzar(1.0)
		if zona.objetivos.texto().contains("mensajero") or zona.objetivos.texto().contains("courier"):
			error = "la cacería se anuncia antes de que salga la presa"
		zona.objetivos.avanzar(2.0)
		var caceria: Caceria = null
		for o: Dictionary in zona.objetivos.lista:
			if o["id"] == &"caceria":
				caceria = o["caceria"]
		if caceria == null or caceria.estado != Caceria.ACTIVA or caceria.presa == null:
			error = "la presa no sale a su hora"
		elif not "(" in zona.objetivos.texto() or not " s)" in zona.objetivos.texto():
			error = "el HUD no muestra la presa con su tiempo: %s" % zona.objetivos.texto()
		else:
			var creditos: int = int(mision.cartera.get("creditos", 0))
			var puntos: int = mision.marcador.puntos
			caceria.presa.salud.recibir(Base.golpe(100000.0))
			if not &"caceria" in zona.objetivos.cumplidos(true) or not &"caceria" in mision.opcionales:
				error = "derribar a la presa no cumple el opcional"
			elif int(mision.cartera.get("creditos", 0)) != creditos + int(DatosPresas.recompensa(&"novato")["creditos"]):
				error = "no paga los créditos del novato"
			elif mision.marcador.puntos < puntos + int(DatosPresas.recompensa(&"novato")["puntos"]):
				error = "no da el bono de puntaje"
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_opcional_falla_si_la_presa_escapa_y_el_bot_no_lo_lanza(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = Base.crear_mision(arbol)
	var zona: TramoArena = _zona(mision)
	var objetivos: Objetivos = Objetivos.new()
	objetivos.configurar([{"id": &"caceria", "texto": "OBJ_CACERIA_MEDIO", "blancos": [&"presa"], "opcional": true,
		"presa": {"nivel": &"medio", "aparece": 5.0}}])
	objetivos.enlazar(mision, zona)
	var fallados: Array[StringName] = []
	objetivos.fallado.connect(func(id: StringName) -> void: fallados.append(id))
	var error: String = ""
	if objetivos.texto() != "":
		error = "la cacería se anuncia antes de salir"
	for _i: int in range(6):
		objetivos.avanzar(1.0)
	var caceria: Caceria = objetivos.lista[0]["caceria"]
	if error.is_empty() and (caceria.estado != Caceria.ACTIVA or objetivos.texto() == ""):
		error = "no sale la presa a los 5 s"
	if error.is_empty():
		caceria.presa.presa.escapar(caceria.presa)
		if fallados != ([&"caceria"] as Array[StringName]) or objetivos.cumplidos(true).size() != 0:
			error = "si la presa escapa el opcional debe fallar"
		elif objetivos.texto() != "":
			error = "un opcional fallado sigue en el HUD"
	if error.is_empty():
		# El bot de QA no la lanza: balance y tiempos de la campaña intactos.
		var bot: ControlBot = ControlBot.new()
		var control: ControlFuente = mision.control
		mision.control = bot
		var otra: Caceria = Caceria.new()
		otra.configurar(mision, zona, &"novato")
		if otra.puede_lanzarse() or otra.lanzar() != null:
			error = "el bot lanza la cacería"
		mision.control = control
		bot.free()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_desafio_de_vuelo_libre_con_record(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	var mision: Mision = _libre(arbol, &"m2")
	var zona: TramoArena = _zona(mision)
	var error: String = ""
	if zona == null or zona.desafios == null:
		error = "el vuelo libre no tiene desafíos"
	if error.is_empty():
		var desafios: Desafios = zona.desafios
		var hechos: Array[StringName] = []
		desafios.completado.connect(func(id: StringName) -> void: hechos.append(id))
		var lejos: Vector3 = mision.nave.global_position + Vector3(0.0, 4000.0, 0.0)
		desafios.avanzar(float(DatosPresas.DESAFIO["inicio"]) - 1.0, lejos)
		if desafios.caceria != null or desafios.corriendo():
			error = "la cacería arranca antes de tiempo"
		desafios.avanzar(1.5, lejos)
		if error.is_empty() and (desafios.caceria == null or not desafios.caceria.activa() or not desafios.caceria_en_curso()):
			error = "a su hora no sale la primera presa"
		elif error.is_empty() and not "1/3" in desafios.texto_hud():
			error = "el HUD no muestra la cacería 1/3: %s" % desafios.texto_hud()
		# Una presa escapa: se empieza de nuevo tras la pausa, con un intento menos.
		if error.is_empty():
			desafios.caceria.presa.presa.escapar(desafios.caceria.presa)
			if desafios.caceria != null or desafios.caceria_etapa != 0 or desafios.caceria_intentos != 1:
				error = "tras escapar no se reinicia la cacería"
			desafios.avanzar(float(DatosPresas.DESAFIO["espera_reintento"]) + 0.5, lejos)
			if desafios.caceria_intentos != 2 or desafios.caceria == null or not desafios.caceria.activa():
				error = "tras la pausa no vuelve a salir la primera presa (intento %d)" % desafios.caceria_intentos
		# Las tres presas caen una tras otra: nivel por etapa, récord y completado.
		if error.is_empty():
			var niveles: Array[StringName] = []
			for etapa: int in range(3):
				if desafios.caceria == null or not desafios.caceria.activa():
					desafios.avanzar(float(DatosPresas.DESAFIO["entre_presas"]) + 0.5, lejos)
				niveles.append(desafios.caceria.nivel)
				desafios.avanzar(12.0, lejos)
				desafios.caceria.presa.salud.recibir(Base.golpe(100000.0))
			if niveles != ([&"novato", &"medio", &"as"] as Array[StringName]):
				error = "las presas del desafío no suben de nivel: %s" % str(niveles)
			elif not &"caceria" in hechos or not &"caceria" in desafios.hechos:
				error = "al derribar las tres no se completa el desafío"
			elif not desafios.caceria_record_nuevo or Caceria.record(&"m2") <= 0.0:
				error = "no guarda el récord de la primera cacería"
			elif absf(Caceria.record(&"m2") - desafios.caceria_tiempo) > 0.05:
				error = "el récord guardado no es el tiempo de la cacería"
	_cerrar_libre(arbol, mision)
	_restaurar(estado)
	return error


func test_record_y_guardados_viejos(_arbol: SceneTree) -> String:
	var estado: Dictionary = _guardado()
	Guardado.datos.erase("caceria")
	var error: String = ""
	if Caceria.record(&"m1") != 0.0:
		error = "sin la sección del guardado hay récord"
	elif not Caceria.registrar_record(&"m1", 80.0) or not is_equal_approx(Caceria.record(&"m1"), 80.0):
		error = "no se guarda el primer récord"
	elif Caceria.registrar_record(&"m1", 95.0) or Caceria.record(&"m1") != 80.0:
		error = "un tiempo peor pisa el récord"
	elif not Caceria.registrar_record(&"m1", 71.5) or not is_equal_approx(Caceria.record(&"m1"), 71.5):
		error = "un tiempo mejor no mejora el récord"
	if error.is_empty():
		# Un guardado de la v1 (sin sección ni la clave "caceria") se migra sin fallar y sigue funcionando.
		var viejo: Dictionary = {"version": 3, "progreso": Progreso.nuevo(), "ajustes": {"vol_master": 0.5}}
		var migrado: Dictionary = Guardado.migrar(viejo)
		Guardado.datos = migrado
		if Caceria.record(&"m3") != 0.0 or not Caceria.seccion_guardado()["cobradas"] is Array:
			error = "el guardado viejo migrado falla con las cacerías"
	if error.is_empty():
		# Una sección dañada (tipos equivocados) tampoco rompe nada.
		Guardado.datos["caceria"] = {"cobradas": "x", "records": 5}
		if Caceria.record(&"m1") != 0.0 or not Caceria.seccion_guardado()["records"] is Dictionary:
			error = "una sección dañada rompe las cacerías"
	if error.is_empty():
		var p: Dictionary = Progreso.nuevo()
		if Progreso.cobrar_desafio(p, &"m1", &"caceria") != int(DatosDesafios.GENERAL["pago"]) \
				or Progreso.cobrar_desafio(p, &"m1", &"caceria") != 0:
			error = "el desafío de cacería no paga una sola vez"
		elif Caceria.formato_tiempo(83.4) != "1:23.4":
			error = "formato del tiempo: %s" % Caceria.formato_tiempo(83.4)
	_restaurar(estado)
	return error
