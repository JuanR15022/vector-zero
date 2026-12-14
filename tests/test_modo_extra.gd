extends RefCounted
## Pruebas del modo extra (fase 9C): datos de Infinito y Asalto, rondas que crecen y se endurecen, jefe cada 3 rondas,
## comerciante entre rondas con cartera de la partida, una vida en Infinito, etapa que se repite al caer en Asalto,
## victoria del Asalto, puntaje y créditos, tablas de récords propias (top 10 con iniciales) y el flujo de pantallas.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_datos(_arbol: SceneTree) -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var r1: int = _cuenta(DatosModoExtra.oleada_infinito(1, rng))
	var r8: int = _cuenta(DatosModoExtra.oleada_infinito(8, rng))
	if r8 <= r1:
		return "las rondas no crecen (%d -> %d)" % [r1, r8]
	if DatosModoExtra.es_jefe_infinito(2) or not DatosModoExtra.es_jefe_infinito(3) or not DatosModoExtra.es_jefe_infinito(6):
		return "el jefe no sale cada 3 rondas"
	if DatosModoExtra.jefe_infinito(3) == DatosModoExtra.jefe_infinito(6):
		return "repite el mismo jefe seguido"
	if DatosModoExtra.factor_ronda(10, "vida") <= DatosModoExtra.factor_ronda(1, "vida") or DatosModoExtra.factor_ronda(999, "dano") > float(DatosModoExtra.INFINITO["factor_max"]):
		return "el factor por ronda no sube o no tiene tope"
	if DatosModoExtra.ASALTO_ETAPAS.size() != int(DatosModoExtra.ASALTO["total_etapas"]) or not DatosModoExtra.etapa_asalto(5).has("jefe"):
		return "el Asalto no tiene 5 etapas con jefe final"
	for modo: StringName in DatosModoExtra.MODOS:
		var def: Dictionary = DatosCampana.definicion(modo)
		if not DatosCampana.tiene_nivel(modo) or (def["tramos"] as Array).size() != 1:
			return "%s no es un nivel de una arena" % modo
	return ""


static func _cuenta(grupos: Array[Dictionary]) -> int:
	var n: int = 0
	for g: Dictionary in grupos:
		n += int(g["cantidad"])
	return n


static func _matar_todo(mision: Mision) -> void:
	for enemigo: Enemigo in mision.enemigos.duplicate():
		if is_instance_valid(enemigo) and enemigo.vivo():
			enemigo.salud.recibir(Base.golpe(99999.0, enemigo.global_position))


func test_infinito_rondas_tienda_y_fin(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"infinito")
	var modo: ModoExtra = mision.modo_extra
	var error: String = ""
	if modo == null or mision.modo_juego != &"infinito" or mision.vidas != 1:
		error = "la misión no monta el Infinito con una vida"
	elif int(mision.cartera["creditos"]) != int(DatosModoExtra.ECONOMIA["cartera_inicial"]):
		error = "la cartera de la partida no empieza con su saldo"
	if error.is_empty():
		modo._physics_process(float(DatosModoExtra.INFINITO["respiro"]) + 0.1)
		if modo.ronda != 1 or modo.estado != ModoExtra.COMBATE or mision.enemigos.is_empty():
			error = "no empieza la ronda 1"
	if error.is_empty():
		var creditos: int = int(mision.cartera["creditos"])
		_matar_todo(mision)
		modo._physics_process(0.1)
		if modo.rondas_superadas != 1 or int(mision.cartera["creditos"]) <= creditos:
			error = "superar la ronda no paga a la cartera"
		elif modo.estado != ModoExtra.TIENDA or mision.comerciantes.size() != 1:
			error = "el comerciante no llega entre rondas"
		elif mision.comerciantes[0].con_pinturas:
			error = "el comerciante del modo extra ofrece pinturas"
	if error.is_empty():
		modo._physics_process(float(DatosTienda.COMERCIANTE_EXTRA["espera"]) + 0.1)
		modo._physics_process(float(DatosModoExtra.INFINITO["respiro"]) + 0.1)
		if modo.ronda != 2 or not mision.comerciantes.is_empty():
			error = "tras la tienda no sigue la ronda 2"
	if error.is_empty():
		var base_vida: float = float(DatosEnemigos.tipo(&"caza")["vida"]) * Juego.factor(&"vida")
		_matar_todo(mision)
		modo.empezar_ronda(9)
		var algun_caza: Enemigo = null
		for e: Enemigo in mision.enemigos:
			if e.tipo == &"caza":
				algun_caza = e
		if algun_caza == null or algun_caza.salud.vida_max <= base_vida:
			error = "los enemigos de la ronda 9 no tienen más vida"
		var g: Golpe = Golpe.new(10.0, Golpe.LASER, null, Vector3.ZERO)
		g.bando = Capas.BANDO_ENEMIGO
		if error.is_empty() and modo._filtro_dano(g, 10.0) <= 10.0:
			error = "el daño enemigo no sube con la ronda"
	if error.is_empty():
		_matar_todo(mision)
		modo.empezar_ronda(3)
		if modo.jefe_actual == null or mision.jefe != modo.jefe_actual:
			error = "la ronda 3 no trae jefe"
	if error.is_empty():
		mision.nave.salud.recibir(Base.golpe(99999.0))
		mision._revivir = 0.0
		mision._physics_process(0.1)
		if not mision.finalizada or mision.completada:
			error = "en Infinito caer termina la partida"
		elif not mision.resultado.has("rondas_superadas") or int(mision.resultado["puntaje"]) < int(DatosModoExtra.INFINITO["bono_ronda"]):
			error = "el resultado no trae rondas ni el bono"
		elif String(mision.resultado["medalla"]) != "":
			error = "el modo extra no da medallas"
	Base.cerrar(arbol, mision)
	return error


func test_asalto_repite_etapa_y_gana(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"asalto")
	var modo: ModoExtra = mision.modo_extra
	var error: String = ""
	if mision.vidas != int(DatosModoExtra.ASALTO["vidas"]):
		error = "el Asalto no tiene sus vidas"
	modo.empezar_ronda(2)
	mision.nave.salud.recibir(Base.golpe(99999.0))
	mision._revivir = 0.0
	mision._physics_process(0.1)
	if error.is_empty() and (mision.finalizada or modo.ronda != 2 or mision.enemigos.is_empty()):
		error = "al caer con vidas no se repite la etapa"
	_matar_todo(mision)
	modo._physics_process(0.1)
	if error.is_empty() and modo.estado != ModoExtra.TIENDA:
		error = "tras la etapa 2 no llega el comerciante"
	modo._seguir()
	_matar_todo(mision)
	modo.empezar_ronda(5)
	if error.is_empty() and modo.jefe_actual == null:
		error = "la etapa 5 no trae al jefe final"
	if error.is_empty():
		modo._jefe_vivo = false
		_matar_todo(mision)
		modo._physics_process(0.1)
		if not mision.finalizada or not mision.completada or not bool(mision.resultado["victoria"]):
			error = "derrotar la etapa 5 no gana el Asalto"
		elif int((mision.resultado["desglose"] as Dictionary)["tiempo"]) < int(DatosModoExtra.ASALTO["bono_victoria"]):
			error = "ganar no da el bono de victoria"
	Base.cerrar(arbol, mision)
	return error


func test_records_y_creditos(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	for i: int in range(12):
		Progreso.registrar_record_modo(p, &"infinito", {"puntaje": i * 100, "ronda": i, "dificultad": "normal", "iniciales": "AAA"})
	var lista: Array = Progreso.records_modo(p, &"infinito", &"normal")
	if lista.size() != 10 or int((lista[0] as Dictionary)["puntaje"]) != 1100:
		return "la tabla de Infinito no es un top 10 ordenado"
	if not Progreso.records(p, &"normal").is_empty():
		return "los récords del modo extra se mezclan con los del arcade"
	var puesto: int = Progreso.registrar_record_modo(p, &"asalto", {"puntaje": 5000, "dificultad": "normal", "completa": true})
	if puesto != 0 or not bool(p["asalto_completo"]):
		return "ganar el Asalto no queda registrado"
	if not &"espectro_real" in Progreso.pinturas_desbloqueadas(p) or not &"mina_gravedad" in Progreso.armas_desbloqueadas(p):
		return "ganar el Asalto no da la pintura Espectro Real y la mina de gravedad"
	if not Progreso.poner_iniciales_modo(p, &"asalto", &"normal", 0, "xyz") or String((Progreso.records_modo(p, &"asalto", &"normal")[0] as Dictionary)["iniciales"]) != "XYZ":
		return "no pone las iniciales en la tabla del modo"
	var cr: Dictionary = Progreso.registrar(p, {"mision": "infinito", "modo": "infinito", "puntaje": 50000, "completada": false})
	var esperado: int = mini(int(DatosModoExtra.ECONOMIA["tope_creditos"]), 50000 / int(DatosModoExtra.ECONOMIA["puntos_por_credito"]))
	if int(cr["total"]) != esperado:
		return "créditos del modo extra: %d (esperado %d)" % [int(cr["total"]), esperado]
	var entrada: Dictionary = ModoExtra.entrada_record({"puntaje": 10, "rondas_superadas": 4, "victoria": false}, "ab")
	if String(entrada["iniciales"]) != String(DatosCampana.ARCADE["iniciales"]) or int(entrada["ronda"]) != 4:
		return "la entrada de récord no limpia iniciales o no guarda la ronda"
	return ""


func test_flujo_modo_extra(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	var modo_antes: StringName = Juego.modo
	Guardado.persistir = false
	Guardado.datos["progreso"] = Progreso.nuevo()
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	var error: String = ""
	if flujo._menu == null or flujo._menu._btn_extra == null:
		error = "el menú no tiene la entrada Modo extra"
	else:
		flujo._abrir_selector_extra()
	if error.is_empty() and flujo._selector_extra == null:
		error = "no abre el selector del modo extra"
	if error.is_empty():
		flujo._selector_extra.jugar.emit(&"infinito")
		await arbol.physics_frame
		if flujo._mision == null or flujo._mision.modo_extra == null:
			error = "jugar no lanza el Infinito"
	if error.is_empty():
		flujo._mision._terminar(false)
		if flujo._resultados == null or flujo._record_puesto != 0:
			error = "al terminar no salen los resultados con su récord"
		elif Progreso.records_modo(Guardado.datos["progreso"], &"infinito", Juego.dificultad).is_empty():
			error = "la marca no entra en la tabla del Infinito"
	flujo.queue_free()
	await arbol.process_frame
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	Juego.modo = modo_antes
	arbol.paused = false
	return error
