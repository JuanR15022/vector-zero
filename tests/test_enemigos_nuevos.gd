extends RefCounted
## v1.2 · Pruebas de los enemigos nuevos (paquete P): cada habilidad y su contraataque (blindaje frontal del Ariete,
## división de una sola generación de la Hidra, interferencia del Bloqueador, disparo cargado del Francotirador y la
## retirada de VESPER), el telegrafiado (aviso >= 0,4 s con sonido propio), la galería y el reparto por misiones
## (presentación gradual y tope de enemigos por oleada). Montan la arena de prueba (jefe_j1) sin avanzar frames.

const Base: GDScript = preload("res://tests/test_enemigos.gd")

const CLASES: Dictionary = {
	&"ariete": "EnemigoAriete", &"divisor": "EnemigoDivisor", &"divisor_cria": "EnemigoDivisor",
	&"bloqueador": "EnemigoBloqueador", &"francotirador": "EnemigoFrancotirador", &"vesper": "EnemigoVesper",
}
## Misión en la que se presenta cada tipo nuevo (uno nuevo por misión, más o menos; VESPER desde la 2).
const PRESENTACION: Dictionary = {&"divisor": 1, &"ariete": 2, &"vesper": 2, &"francotirador": 3, &"bloqueador": 4}


static func laser(dano: float, desde: Vector3) -> Golpe:
	var g: Golpe = Golpe.new(dano, Golpe.LASER, null, desde)
	g.bando = Capas.BANDO_JUGADOR
	return g


static func misil(dano: float, desde: Vector3) -> Golpe:
	var g: Golpe = Golpe.new(dano, Golpe.MISIL, null, desde)
	g.bando = Capas.BANDO_JUGADOR
	return g


## Tipos de enemigo de todas las oleadas de una misión (tramos, ramas de la bifurcación y guardias de rescate).
static func oleadas_de(id: StringName) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for tramo: Dictionary in DatosCampana.definicion(id)["tramos"]:
		for o: Dictionary in tramo.get("oleadas", []):
			lista.append(o)
		var bif: Dictionary = tramo.get("bifurcacion", {})
		for rama: Dictionary in bif.get("ramas", []):
			for o: Dictionary in rama.get("oleadas", []):
				lista.append(o)
		var arena_rescate: Dictionary = tramo.get("rescate", {})
		if arena_rescate.has("guardias"):
			lista.append({"grupos": arena_rescate["guardias"]})
	return lista


static func tipos_de(id: StringName) -> Dictionary:
	var tipos: Dictionary = {}
	for o: Dictionary in oleadas_de(id):
		for g: Dictionary in o.get("grupos", []):
			tipos[StringName(g["tipo"])] = int(tipos.get(StringName(g["tipo"]), 0)) + int(g.get("cantidad", 0))
	return tipos


## Enemigos que pueden llegar a estar vivos por un enemigo de este tipo (las Hidras con sus crías, la Fragata con sus
## torretas, el Minador con sus minas).
static func peso(tipo: StringName) -> int:
	var d: Dictionary = DatosEnemigos.tipo(tipo)
	var n: int = 1 + int(d.get("crias", 0)) + int(d.get("minas_max", 0))
	if d.has("torretas"):
		n += (d["torretas"] as Array).size()
	return n


func test_cada_tipo_nuevo_se_crea_dana_muere_y_puntua(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var error: String = ""
	var k: int = 0
	for tipo: StringName in CLASES:
		k += 1
		var enemigo: Enemigo = mision.crear_enemigo(tipo, Transform3D(Basis.IDENTITY, Base.lejos(mision, k * 3)), 0)
		if enemigo.get_script().get_global_name() != CLASES[tipo]:
			error = "%s se crea como %s" % [tipo, enemigo.get_script().get_global_name()]
			break
		if not enemigo in mision.enemigos or not enemigo.vivo() or enemigo.modelo == null or not Modelos.VISUALES.has(tipo):
			error = "%s no queda registrado, vivo y con su visual" % tipo
			break
		var antes: float = enemigo.salud.vida + enemigo.salud.escudo
		enemigo.salud.recibir(Base.golpe(5.0))
		if enemigo.salud.vida + enemigo.salud.escudo >= antes:
			error = "%s no recibe daño" % tipo
			break
		var derribos: int = mision.marcador.derribos
		enemigo.salud.recibir(Base.golpe(100000.0))
		if enemigo.vivo() or mision.marcador.derribos < derribos + 1 or int(DatosEnemigos.tipo(tipo)["puntaje"]) <= 0:
			error = "%s no muere o no puntúa" % tipo
			break
	Base.cerrar(arbol, mision)
	return error


func test_telegrafiado_con_sonido_propio(_arbol: SceneTree) -> String:
	for tipo: StringName in CLASES:
		var d: Dictionary = DatosEnemigos.tipo(tipo)
		if float(d.get("aviso", 0.0)) < 0.4:
			return "%s avisa menos de 0,4 s" % tipo
		var sonido: StringName = StringName(d.get("sonido_aviso", &""))
		if not DatosAudio.EFECTOS.has(sonido):
			return "%s sin sonido de aviso en DatosAudio (%s)" % [tipo, sonido]
		var ruta: String = String((DatosAudio.EFECTOS[sonido] as Array)[DatosAudio.CampoEfecto.RUTA])
		if not ResourceLoader.exists(ruta):
			return "falta el sonido %s" % ruta
	for id: StringName in [&"division", &"interferencia", &"francotirador_disparo"]:
		if not DatosAudio.EFECTOS.has(id):
			return "falta el efecto %s" % id
	return ""


func test_ariete_blindaje_frontal_y_embestida(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var punto: Vector3 = Base.lejos(mision, 0)
	var ariete: EnemigoAriete = mision.crear_enemigo(&"ariete", Transform3D(Basis.IDENTITY, punto), 0) as EnemigoAriete
	ariete.direccion = Vector3.FORWARD
	var error: String = ""
	var vida: float = ariete.salud.vida
	ariete.salud.recibir(laser(20.0, punto + Vector3(0, 0, -60)))
	if ariete.salud.vida != vida or ariete.rebotes != 1:
		error = "el láser de frente no rebota en la placa"
	if error.is_empty() and (not ariete.blindado_desde(punto + Vector3(0, 0, -60)) or ariete.blindado_desde(punto + Vector3(0, 0, 60))):
		error = "blindado_desde no distingue frente y cola"
	ariete.salud.recibir(laser(20.0, punto + Vector3(0, 0, 60)))
	if error.is_empty() and ariete.salud.vida != vida - 20.0:
		error = "el láser por detrás no entra"
	ariete.salud.recibir(laser(10.0, punto + Vector3(60, 0, -5)))
	if error.is_empty() and ariete.salud.vida != vida - 30.0:
		error = "el láser por el costado no entra"
	ariete.salud.recibir(misil(10.0, punto + Vector3(0, 0, -60)))
	if error.is_empty() and ariete.salud.vida != vida - 40.0:
		error = "un misil de frente no entra (contraataque)"
	# Telegrafiado: con el jugador a tiro y de frente, brama antes de embestir.
	var nave: Nave = mision.nave
	nave.global_position = punto + Vector3(0, 0, -150)
	ariete.direccion = Vector3.FORWARD
	ariete._enfriamiento = 0.0
	ariete.decidir()
	if error.is_empty() and not ariete.en_aviso():
		error = "no avisa (bramido) antes de embestir"
	ariete.cerebro.tiempo = 5.0
	ariete.decidir()
	if error.is_empty() and not ariete.embistiendo():
		error = "tras el aviso no embiste"
	# La embestida golpea una sola vez al pasar.
	nave.global_position = ariete.global_position + Vector3(0, 0, -4)
	var dano: float = nave.salud.dano_total
	ariete.mover(0.001)
	var tras_uno: float = nave.salud.dano_total
	ariete.mover(0.001)
	if error.is_empty() and (tras_uno <= dano or nave.salud.dano_total != tras_uno):
		error = "la embestida no golpea una sola vez"
	Base.cerrar(arbol, mision)
	return error


func test_divisor_una_sola_generacion_y_derribos(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var hidra: EnemigoDivisor = mision.crear_enemigo(&"divisor", Transform3D(Basis.IDENTITY, Base.lejos(mision, 1)), 0) as EnemigoDivisor
	var derribos: int = mision.marcador.derribos
	var error: String = ""
	hidra.salud.recibir(Base.golpe(100000.0))
	var crias: Array[Enemigo] = hidra.crias
	if crias.size() != int(DatosEnemigos.tipo(&"divisor")["crias"]) or mision.marcador.derribos != derribos + 1:
		error = "no se parte en %d crías o no cuenta su derribo (%d crías)" % [int(DatosEnemigos.tipo(&"divisor")["crias"]), crias.size()]
	for cria: Enemigo in crias:
		if error.is_empty() and (cria.tipo != &"divisor_cria" or not cria in mision.enemigos or cria.aturdido <= 0.0):
			error = "la cría no es una Hidra menor registrada y aturdida al desplegarse"
	var vivos_antes: int = mision.enemigos.size()
	for cria: Enemigo in crias:
		cria.salud.recibir(Base.golpe(1000.0))
		if error.is_empty() and not (cria as EnemigoDivisor).crias.is_empty():
			error = "una cría se divide otra vez"
	if error.is_empty() and (mision.marcador.derribos != derribos + 1 + crias.size() or mision.enemigos.size() != vivos_antes - crias.size()):
		error = "los derribos no cuadran: %d (esperado %d)" % [mision.marcador.derribos - derribos, 1 + crias.size()]
	# Retirada sin puntaje (se quedó atrás): no se divide.
	var otra: EnemigoDivisor = mision.crear_enemigo(&"divisor", Transform3D(Basis.IDENTITY, Base.lejos(mision, 4)), 0) as EnemigoDivisor
	otra.retirar()
	if error.is_empty() and not otra.crias.is_empty():
		error = "se divide al retirarse sin puntaje"
	Base.cerrar(arbol, mision)
	return error


func test_bloqueador_quita_y_devuelve_radar_y_fijacion(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.global_position = Vector3(0, 1500, 0)
	var frente: Vector3 = nave.frente()
	var bloq: EnemigoBloqueador = mision.crear_enemigo(&"bloqueador", Transform3D(Basis.IDENTITY, nave.global_position - frente * 150.0), 0) as EnemigoBloqueador
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position + frente * 120.0), 0)
	var error: String = ""
	bloq.decidir()
	if not bloq.en_aviso() or nave.fijacion.interferida():
		error = "no avisa antes de encender el campo (o interfiere sin avisar)"
	bloq.cerebro.tiempo = 5.0
	bloq.decidir()
	bloq.mover(0.016)
	if error.is_empty() and (not bloq.activo() or not bloq.interfiriendo() or not nave.fijacion.interferida()):
		error = "con el campo encendido no interfiere al jugador"
	if error.is_empty() and bloq.prioridad_bot() >= 1.0:
		error = "el bot no le da prioridad"
	for i: int in range(5):
		bloq.mover(0.016)
		nave.fijacion.actualizar(0.1, true, nave.global_position, frente, mision.enemigos)
	if error.is_empty() and (not nave.fijacion.blancos.is_empty() or nave.fijacion.blanco_cola != null):
		error = "con interferencia se puede fijar"
	# Fuera del campo no interfiere.
	bloq.global_position = nave.global_position - frente * 900.0
	if error.is_empty() and bloq.interfiriendo():
		error = "interfiere fuera de su radio"
	bloq.global_position = nave.global_position - frente * 150.0
	bloq.mover(0.016)
	bloq.salud.recibir(Base.golpe(100000.0))
	nave.fijacion.actualizar(0.3, true, nave.global_position, frente, mision.enemigos)
	if error.is_empty() and (nave.fijacion.interferida() or not caza in nave.fijacion.blancos):
		error = "derribado el Bloqueador no vuelven radar y fijación"
	Base.cerrar(arbol, mision)
	return error


func test_francotirador_avisa_y_falla_si_esquivas(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.global_position = Vector3(0, 1500, 0)
	var punto: Vector3 = nave.global_position + Vector3(0, 0, -350)
	var tirador: EnemigoFrancotirador = mision.crear_enemigo(&"francotirador",
		Transform3D(Util3D.mirando(nave.global_position - punto), punto), 0) as EnemigoFrancotirador
	var datos: Dictionary = tirador.datos
	var error: String = ""
	# 1) Se aparta a tiempo: avisa (guía), se fija, el jugador quiebra a un lado y el disparo falla.
	var rayo: Rayo = tirador.disparar()
	var dano: float = nave.salud.dano_total
	if not tirador.en_aviso() or not rayo.en_guia() or not rayo in mision.rayos:
		error = "no empieza con la línea de puntería (aviso)"
	rayo._physics_process(float(datos["aviso"]) - float(datos["fijar_antes"]) - 0.2)
	if error.is_empty() and (rayo.fijado() or nave.salud.dano_total != dano):
		error = "la guía daña o se fija demasiado pronto"
	rayo._physics_process(0.3)
	if error.is_empty() and not rayo.fijado():
		error = "la línea no se queda fija antes del disparo"
	var fija: Vector3 = rayo.direccion
	nave.global_position += Vector3(30, 0, 0)
	rayo._physics_process(0.1)
	if error.is_empty() and not rayo.direccion.is_equal_approx(fija):
		error = "fija, la línea sigue al jugador"
	rayo._physics_process(0.2)
	rayo._physics_process(0.05)
	if error.is_empty() and nave.salud.dano_total != dano:
		error = "el disparo acierta aunque el jugador se apartó"
	tirador.remove_child(rayo)
	rayo.free()
	# 2) Se queda en la línea: le da.
	nave.global_position -= Vector3(30, 0, 0)
	rayo = tirador.disparar()
	rayo._physics_process(float(datos["aviso"]) - 0.05)
	rayo._physics_process(0.1)
	if error.is_empty() and nave.salud.dano_total <= dano:
		error = "el disparo no daña a quien se queda en la línea"
	tirador.remove_child(rayo)
	rayo.free()
	# 3) Barrel roll: lo esquiva aunque esté en la línea.
	rayo = tirador.disparar()
	dano = nave.salud.dano_total
	rayo._physics_process(float(datos["aviso"]) - 0.05)
	nave.salud.esquiva = 5.0
	rayo._physics_process(0.1)
	if error.is_empty() and nave.salud.dano_total != dano:
		error = "el barrel roll no esquiva el disparo cargado"
	tirador.remove_child(rayo)
	rayo.free()
	# 4) Aturdido por la Bomba EMP durante la línea guía: el aviso se congela y no dispara mientras dure.
	nave.salud.esquiva = 0.0
	rayo = tirador.disparar()
	dano = nave.salud.dano_total
	rayo._physics_process(0.3)
	var t_antes: float = rayo.tiempo
	tirador.aturdir(5.0)
	rayo._physics_process(float(datos["aviso"]) + 0.5)
	if error.is_empty() and (rayo.tiempo != t_antes or rayo.activo() or nave.salud.dano_total != dano):
		error = "aturdido por la EMP, el francotirador sigue cargando o dispara"
	tirador.aturdido = 0.0
	tirador.remove_child(rayo)
	rayo.free()
	Base.cerrar(arbol, mision)
	return error


func test_vesper_se_retira_y_vuelve(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var eventos: Array[String] = []
	var anotar: Callable = func(_e: Node3D, cual: String) -> void: eventos.append(cual)
	var al_aparecer: Callable = anotar.bind("aparece")
	var al_retirarse: Callable = anotar.bind("retirada")
	var al_caer: Callable = anotar.bind("derribado")
	Eventos.vesper_aparece.connect(al_aparecer)
	Eventos.vesper_retirada.connect(al_retirarse)
	Eventos.vesper_derribado.connect(al_caer)
	var error: String = ""
	# m2: lo dejas dañado y se retira (no muere, no puntúa como derribo, bono por forzarlo).
	mision.id_mision = &"m2"
	var nave: Nave = mision.nave
	var vesper: EnemigoVesper = mision.crear_enemigo(&"vesper", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -200)), 0) as EnemigoVesper
	vesper.decidir()
	if not vesper.se_retira or not "aparece" in eventos:
		error = "en m2 no se anuncia o no está en modo retirada"
	var derribos: int = mision.marcador.derribos
	var puntos: int = mision.marcador.puntos
	vesper.salud.recibir(Base.golpe(100000.0))
	var umbral: float = vesper.salud.vida_max * float(vesper.datos["retirada_umbral"])
	if error.is_empty() and (not vesper.vivo() or not vesper.retirandose or not vesper.retirada_forzada or vesper.atacable()):
		error = "en m2 muere en vez de retirarse"
	if error.is_empty() and (absf(vesper.salud.vida - umbral) > 0.5 or not "retirada" in eventos):
		error = "no se queda en el umbral (%.1f / %.1f) o no avisa de la retirada" % [vesper.salud.vida, umbral]
	if error.is_empty() and mision.marcador.puntos < puntos + int(vesper.datos["bono_retirada"]):
		error = "forzar la retirada no da el bono"
	vesper.cerebro.tiempo = float(vesper.datos["retirada_duracion"]) + 0.1
	vesper.mover(0.016)
	if error.is_empty() and (vesper in mision.enemigos or mision.marcador.derribos != derribos or "derribado" in eventos):
		error = "al terminar la retirada no se va sin derribo"
	# m4: si no lo tumbas, se va solo al pasar su tiempo de combate.
	mision.id_mision = &"m4"
	var otra: EnemigoVesper = mision.crear_enemigo(&"vesper", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -300)), 0) as EnemigoVesper
	otra._en_combate = float(otra.datos["retirada_tiempo"]) + 1.0
	otra.mover(0.016)
	if error.is_empty() and (not otra.retirandose or otra.retirada_forzada):
		error = "en m4 no se retira al pasar su tiempo"
	# m5: vuelve y esta vez cae de verdad.
	mision.id_mision = &"m5"
	var ultima: EnemigoVesper = mision.crear_enemigo(&"vesper", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -250)), 0) as EnemigoVesper
	derribos = mision.marcador.derribos
	ultima.salud.recibir(Base.golpe(100000.0))
	if error.is_empty() and (ultima.se_retira or ultima.vivo() or not "derribado" in eventos or mision.marcador.derribos != derribos + 1):
		error = "en m5 no se le derriba de verdad"
	if error.is_empty() and not "vesper" in mision.derrotados:
		error = "derribarlo no desbloquea su ficha"
	# Modos extra: se le derriba de verdad, pero si el duelo se alarga rompe contacto (la etapa no se queda atascada).
	mision.id_mision = &"asalto"
	var extra: EnemigoVesper = mision.crear_enemigo(&"vesper", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -260)), 0) as EnemigoVesper
	extra.mover(0.016)
	if error.is_empty() and (extra.se_retira or extra.retirandose or extra.retirada_tardia <= 0.0):
		error = "en Asalto no debe retirarse por daño, pero sí tener retirada tardía"
	extra._en_combate = extra.retirada_tardia + 1.0
	extra.mover(0.016)
	if error.is_empty() and (not extra.retirandose or extra.retirada_forzada):
		error = "en Asalto no rompe contacto al alargarse el duelo"
	mision.id_mision = &"m5"
	var sin_tardia: EnemigoVesper = mision.crear_enemigo(&"vesper", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -270)), 0) as EnemigoVesper
	if error.is_empty() and sin_tardia.retirada_tardia != 0.0:
		error = "en m5 no debe haber retirada tardía"
	Eventos.vesper_aparece.disconnect(al_aparecer)
	Eventos.vesper_retirada.disconnect(al_retirarse)
	Eventos.vesper_derribado.disconnect(al_caer)
	Base.cerrar(arbol, mision)
	if not error.is_empty():
		return error
	# Datos de la historia: aparece en m2 y m4 (se retira) y cae en m5; no toca al jefe de m6.
	for id: StringName in [&"m2", &"m4", &"m5"]:
		if int(tipos_de(id).get(&"vesper", 0)) != 1:
			return "VESPER no aparece una vez en %s" % id
	var retiradas: Array = DatosEnemigos.tipo(&"vesper")["retirada_en"]
	if not &"m2" in retiradas or not &"m4" in retiradas or &"m5" in retiradas:
		return "las misiones de retirada no son m2 y m4"
	return ""


func test_vesper_lee_al_piloto(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var vesper: EnemigoVesper = mision.crear_enemigo(&"vesper", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -200)), 0) as EnemigoVesper
	var derecha: Vector3 = Util3D.mirando(nave.frente()).x
	nave.velocidad_mundo = nave.frente() * 40.0 + derecha * 30.0
	for i: int in range(40):
		vesper._leer_piloto(nave)
	var error: String = ""
	if vesper.habito < 0.5:
		error = "no aprende que el jugador rompe a la derecha (%.2f)" % vesper.habito
	var base: Vector3 = nave.global_position + nave.velocidad_mundo * 0.6
	if error.is_empty() and (vesper.objetivo_ataque(nave) - base).dot(derecha) <= 0.0:
		error = "no apunta hacia el lado al que rompe el jugador"
	if error.is_empty() and DatosPilotaje.nivel_de(&"vesper") != &"as":
		error = "VESPER no pilota como un as"
	Base.cerrar(arbol, mision)
	return error


func test_galeria_fichas_nuevas(_arbol: SceneTree) -> String:
	for id: StringName in DatosEnemigos.NUEVOS:
		var f: Dictionary = DatosGaleria.ficha(id)
		if f.is_empty() or not id in DatosGaleria.ORDEN or f["clase"] != &"enemigo":
			return "%s sin ficha de enemigo en la galería" % id
		if not Modelos.VISUALES.has(f["modelo"]):
			return "%s: su modelo no está en Modelos.VISUALES" % id
		for clave: String in [String(f["nombre"]), String(f["texto"])]:
			if TranslationServer.translate(clave) == clave:
				return "%s: falta el texto %s" % [id, clave]
		if String(DatosGaleria.desbloqueo(id).get("derrotado", "")) != String(id):
			return "%s no se desbloquea al derrotarlo" % id
	for clave: String in ["HUD_INTERFERENCIA", "HUD_INTERFERENCIA_CARTEL", "HUD_BLOQUEADOR_ROTULO", "HUD_VESPER_NOMBRE",
			"HUD_VESPER_APARECE", "HUD_VESPER_RETIRADA", "HUD_VESPER_RETIRADA_BONO"]:
		if TranslationServer.translate(clave) == clave:
			return "falta el texto %s" % clave
	return ""


func test_reparto_gradual_y_tope_de_enemigos(_arbol: SceneTree) -> String:
	var ids: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
	for tipo: StringName in PRESENTACION:
		var primera: int = 0
		for i: int in range(ids.size()):
			if tipos_de(ids[i]).has(tipo):
				primera = i + 1
				break
		if primera != int(PRESENTACION[tipo]):
			return "%s se presenta en m%d (esperado m%d)" % [tipo, primera, int(PRESENTACION[tipo])]
	for id: StringName in ids:
		for o: Dictionary in oleadas_de(id):
			var n: int = 0
			for g: Dictionary in o.get("grupos", []):
				n += int(g.get("cantidad", 0)) * peso(StringName(g["tipo"]))
			if n > DatosEnemigos.TOPE_OLEADA:
				return "%s: una oleada suma %d enemigos (tope %d)" % [id, n, DatosEnemigos.TOPE_OLEADA]
	return ""


func test_modos_extra_y_arena_de_prueba_usan_los_nuevos(_arbol: SceneTree) -> String:
	var vistos: Dictionary = {}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for semilla: int in range(40):
		rng.seed = semilla
		for ronda: int in range(1, 12):
			for g: Dictionary in DatosModoExtra.oleada_infinito(ronda, rng):
				vistos[StringName(g["tipo"])] = true
	for etapa: Dictionary in DatosModoExtra.ASALTO_ETAPAS:
		for g: Dictionary in etapa.get("grupos", []):
			vistos[StringName(g["tipo"])] = true
	for tipo: StringName in DatosEnemigos.NUEVOS:
		if not vistos.has(tipo):
			return "%s no sale en los modos extra" % tipo
	var en_prueba: Dictionary = tipos_de(&"prueba")
	for tipo: StringName in [&"divisor", &"bloqueador"]:
		if not en_prueba.has(tipo):
			return "%s no sale en la arena de prueba" % tipo
	return ""
