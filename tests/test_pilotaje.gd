extends RefCounted
## v1.1 · Perseguidores contra el terreno: sitio estrecho del jugador (Estrechez), reacción por nivel de pilotaje
## (novato duda o se estrella, medio rodea, as sigue la estela), nadie atraviesa paredes, el choque cuenta como derribo
## con el bono MANIOBRA y su aviso del HUD, y cada mundo tiene sus pasajes estrechos opcionales con el hueco libre.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const Mundos: GDScript = preload("res://tests/test_mundos.gd")
const PASO: float = 1.0 / 60.0


## Pared (caja de 240 × 240 × 12 m) con su cara a `distancia` m por delante de `desde` en la dirección `dir`.
func _pared(arbol: SceneTree, mision: Mision, desde: Vector3, dir: Vector3, distancia: float) -> StaticBody3D:
	var cuerpo: StaticBody3D = StaticBody3D.new()
	cuerpo.collision_layer = Capas.MUNDO
	cuerpo.collision_mask = 0
	var forma: CollisionShape3D = CollisionShape3D.new()
	var caja: BoxShape3D = BoxShape3D.new()
	caja.size = Vector3(240.0, 240.0, 12.0)
	forma.shape = caja
	cuerpo.add_child(forma)
	mision.add_child(cuerpo)
	cuerpo.global_transform = Transform3D(Util3D.mirando(dir), desde + dir.normalized() * (distancia + 6.0))
	await arbol.physics_frame
	await arbol.physics_frame
	# Se vuelve al paso normal (fuera del tick de física): las pruebas que siguen leen "recién pulsado" como siempre.
	await arbol.process_frame
	return cuerpo


## Enemigo persiguiendo en línea recta hacia `dir` (sin decidir: solo se mueve).
func _perseguidor(mision: Mision, tipo: StringName, donde: Vector3, dir: Vector3) -> EnemigoCaza:
	var caza: EnemigoCaza = mision.crear_enemigo(tipo, Transform3D(Util3D.mirando(dir), donde), 0) as EnemigoCaza
	caza.direccion = dir.normalized()
	caza._deseada = dir.normalized()
	caza.cambiar_estado(&"perseguir")
	return caza


func test_estrechez_lecturas(_arbol: SceneTree) -> String:
	var inf: float = INF
	var lectura: Dictionary = Estrechez.evaluar(PackedFloat32Array([20.0, 25.0, inf, inf]), 72.0)
	if not bool(lectura["estrecho"]) or not is_equal_approx(float(lectura["holgura"]), 45.0) or int(lectura["libre"]) != 2:
		return "un cañón (pared a los dos lados) no se lee como estrecho con salida por arriba"
	if bool(Estrechez.evaluar(PackedFloat32Array([inf, 30.0, inf, inf]), 72.0)["estrecho"]):
		return "una sola pared no es un sitio estrecho"
	if bool(Estrechez.evaluar(PackedFloat32Array([40.0, 40.0, inf, inf]), 72.0)["estrecho"]):
		return "un hueco de 80 m no es estrecho"
	lectura = Estrechez.evaluar(PackedFloat32Array([inf, inf, 10.0, 12.0]), 72.0)
	if not bool(lectura["estrecho"]) or int(lectura["libre"]) != 0:
		return "bajo una estructura (techo y suelo) no se lee como estrecho con salida por un lado"
	if int(Estrechez.evaluar(PackedFloat32Array([10.0, 10.0, 10.0, 10.0]), 72.0)["libre"]) != -1:
		return "un túnel debe quedar sin lado libre"
	var paso: Estrechez = Estrechez.new()
	var lados: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
	var dentro: Dictionary = {"estrecho": true, "holgura": 30.0, "libre": 2}
	var fuera: Dictionary = {"estrecho": false, "holgura": INF, "libre": 2}
	if paso.reciente():
		return "sin haber entrado nunca no hay paso reciente"
	paso.aplicar(dentro, lados)
	paso.aplicar(dentro, lados)
	if paso.evento != 1 or not paso.estrecho or paso.libre != Vector3.UP:
		return "entrar en un sitio estrecho cuenta un solo evento (y guarda por dónde rodear)"
	paso.aplicar(fuera, lados)
	if paso.estrecho or not paso.reciente() or paso.reciente(0.0):
		return "al salir sigue siendo reciente durante la memoria, no para siempre"
	paso.aplicar(dentro, lados)
	if paso.evento != 2:
		return "volver a entrar cuenta un evento nuevo"
	paso.rastro = PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, -10), Vector3(0, 0, -20), Vector3(0, 0, -30), Vector3(0, 0, -40)])
	if paso.punto_rastro(Vector3(3, 0, -11), 2) != Vector3(0, 0, -30) or paso.punto_rastro(Vector3(0, 0, -39), 4) != Vector3(0, 0, -40):
		return "el punto de la estela no es el más cercano más el adelanto"
	return ""


func test_niveles_de_pilotaje_coherentes(_arbol: SceneTree) -> String:
	var novato: Dictionary = DatosPilotaje.ficha(&"novato")
	var medio: Dictionary = DatosPilotaje.ficha(&"medio")
	var experto: Dictionary = DatosPilotaje.ficha(&"as")
	for clave: String in novato:
		if not medio.has(clave) or not experto.has(clave):
			return "falta %s en la ficha de algún nivel" % clave
	if not (float(novato["prob_choque"]) > float(medio["prob_choque"]) and float(medio["prob_choque"]) >= float(experto["prob_choque"])):
		return "la probabilidad de estrellarse no baja con el nivel"
	if float(experto["prob_choque"]) > 0.05 or float(medio["prob_choque"]) > 0.08:
		return "medios y ases deben estrellarse casi nunca"
	if not (float(novato["sonda_tiempo"]) < float(medio["sonda_tiempo"]) and float(medio["sonda_tiempo"]) <= float(experto["sonda_tiempo"])):
		return "el alcance de las sondas no sube con el nivel"
	if not (float(novato["reaccion"]) > float(medio["reaccion"]) and float(medio["reaccion"]) >= float(experto["reaccion"])):
		return "el tiempo de reacción no baja con el nivel"
	if not (float(novato["error"]) > float(medio["error"]) and float(experto["error"]) == 0.0):
		return "el error humano es cosa de novatos"
	if float(novato["prob_dudar"]) <= 0.0 or not bool(medio["rodea"]) or not bool(experto["rastro"]) or bool(novato["rodea"]):
		return "novato duda, medio rodea y as sigue la estela"
	for tipo: StringName in DatosEnemigos.TIPOS:
		if bool((DatosEnemigos.TIPOS[tipo] as Dictionary).get("puede_perseguir", false)) and not DatosPilotaje.nivel_de(tipo) in DatosPilotaje.NIVELES:
			return "%s persigue pero no tiene nivel de pilotaje" % tipo
	if DatosPilotaje.nivel_de(&"caza") != &"novato" or DatosPilotaje.nivel_de(&"interceptor") != &"medio" or DatosPilotaje.nivel_de(&"espectro") != &"as":
		return "niveles por tipo cambiados"
	return ""


func test_novato_se_estrella_y_da_maniobra(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var hud: Hud = Hud.new()
	hud.mision = mision
	mision.add_child(hud)
	mision.hud = hud
	var origen: Vector3 = Base.lejos(mision, 1)
	var dir: Vector3 = Vector3(0.0, 0.0, -1.0)
	await _pared(arbol, mision, origen, dir, 60.0)
	var caza: EnemigoCaza = _perseguidor(mision, &"caza", origen, dir)
	# En campo abierto el novato solo se estrella a veces: aquí se fuerza para que la prueba no dependa del azar.
	caza.pilotaje.ficha["prob_choque_abierto"] = 1.0
	var puntos_antes: int = mision.marcador.puntos
	var error: String = ""
	for _i: int in range(200):
		caza.mover(PASO)
		if caza.estrellado:
			break
	if not caza.estrellado or caza.vivo():
		error = "el novato no se estrelló contra la pared que tenía delante"
	elif caza.global_position.z < origen.z - 60.5:
		error = "se estrelló después de atravesar la cara de la pared"
	elif caza in mision.enemigos:
		error = "el estrellado sigue en la lista de enemigos"
	elif mision.maniobras != 1 or mision.marcador.derribos != 1:
		error = "el choque no cuenta como derribo del jugador por maniobra"
	elif mision.marcador.puntos - puntos_antes != int(DatosEnemigos.tipo(&"caza")["puntaje"]) + DatosPuntaje.MANIOBRA:
		error = "puntaje: debe sumar el derribo más el bono MANIOBRA (sumó %d)" % (mision.marcador.puntos - puntos_antes)
	elif int((mision.pilotaje.get("novato", {}) as Dictionary).get("choques", 0)) != 1:
		error = "el choque no queda en el registro de pilotaje del novato"
	elif hud.alertas().activa() != &"maniobra" or hud.alertas().ultimo_sonido != &"hud_maniobra" \
			or not String(hud.alertas().actual["texto"]).contains(str(DatosPuntaje.MANIOBRA)):
		error = "el HUD no muestra el aviso MANIOBRA con el bono y su sonido"
	if error.is_empty():
		mision._terminar(true)
		if int(mision.resultado.get("maniobras", 0)) != 1 or not (mision.resultado.get("pilotaje", {}) as Dictionary).has("novato"):
			error = "el resultado de la misión no lleva las maniobras ni el registro de pilotaje"
	Base.cerrar(arbol, mision)
	return error


func test_nadie_atraviesa_paredes(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 2)
	var dir: Vector3 = Vector3(0.0, 0.0, -1.0)
	await _pared(arbol, mision, origen, dir, 50.0)
	var error: String = ""
	var k: int = 0
	for tipo: StringName in [&"caza", &"interceptor", &"espectro"]:
		for persigue: bool in [true, false]:
			k += 1
			var caza: EnemigoCaza = _perseguidor(mision, tipo, origen + Vector3(float(k) * 9.0 - 30.0, 0.0, 0.0), dir)
			# Sin suerte de por medio: aquí nadie se estrella; tiene que rozar y desviarse.
			caza.pilotaje.ficha["prob_choque"] = 0.0
			caza.pilotaje.ficha["prob_choque_abierto"] = 0.0
			if not persigue:
				caza.cambiar_estado(&"atacar")
				caza._enfriamiento = 99.0
			for _i: int in range(240):
				# Insiste en ir contra la pared (como si su blanco estuviera detrás).
				caza._deseada = dir
				caza.mover(PASO)
				if _dentro_de_pared(caza.global_position, origen, 50.0):
					error = "%s (%s) atravesó la pared" % [tipo, "persiguiendo" if persigue else "atacando"]
					break
			if error.is_empty() and (not caza.vivo() or caza.estrellado):
				error = "%s se estrelló con probabilidad 0" % tipo
			if not error.is_empty():
				break
		if not error.is_empty():
			break
	if error.is_empty():
		var roces: int = 0
		for nivel: String in ["novato", "medio", "as"]:
			roces += int((mision.pilotaje.get(nivel, {}) as Dictionary).get("roces", 0))
		if roces < 3:
			error = "los roces persiguiendo no quedan registrados (%d)" % roces
	# Fuera de una persecución nadie se estrella aunque su nivel lo haría siempre (no es mérito del jugador).
	if error.is_empty():
		var suelto: EnemigoCaza = _perseguidor(mision, &"caza", origen + Vector3(40.0, 0.0, 0.0), dir)
		suelto.pilotaje.ficha["prob_choque"] = 1.0
		suelto.pilotaje.ficha["prob_choque_abierto"] = 1.0
		suelto.cambiar_estado(&"atacar")
		suelto._enfriamiento = 99.0
		for _i: int in range(240):
			suelto._deseada = dir
			suelto.mover(PASO)
			if _dentro_de_pared(suelto.global_position, origen, 50.0):
				error = "un caza que no persigue atravesó la pared"
				break
		if error.is_empty() and (suelto.estrellado or not suelto.vivo()):
			error = "un caza que no persigue se estrelló"
	Base.cerrar(arbol, mision)
	return error


## ¿El punto está dentro del volumen de la pared de _pared (cara a `distancia` m de `origen` hacia -Z, 12 m de grosor)?
func _dentro_de_pared(punto: Vector3, origen: Vector3, distancia: float) -> bool:
	var fondo: float = origen.z - distancia - punto.z
	return fondo > 0.3 and fondo < 11.7 and absf(punto.x - origen.x) < 119.0 and absf(punto.y - origen.y) < 119.0


func test_reaccion_al_paso_estrecho_por_nivel(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var lados: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
	var dentro: Dictionary = {"estrecho": true, "holgura": 30.0, "libre": 2}
	var fuera: Dictionary = {"estrecho": false, "holgura": INF, "libre": 2}
	var atras: Vector3 = nave.global_position - nave.frente() * 90.0
	var cola: Vector3 = nave.global_position - nave.frente() * 70.0
	var error: String = ""
	mision.estrechez.aplicar(dentro, lados)
	# Medio: rodea por el lado libre (arriba), frena, no fija; al salir el jugador vuelve con retraso.
	var medio: EnemigoCaza = _perseguidor(mision, &"interceptor", atras + Vector3(12.0, 0.0, 0.0), nave.frente())
	medio.fijando_jugador = 0.6
	var punto: Vector3 = medio.pilotaje.objetivo_persecucion(medio, nave, cola)
	if not medio.pilotaje.rodeando or punto.y < nave.global_position.y + 40.0 or medio.fijando_jugador > 0.0 or medio.pilotaje.puede_fijar() \
			or medio.pilotaje.factor_velocidad() >= 1.0:
		error = "el medio no frena y rodea por encima sin fijar"
	if error.is_empty() and medio.pilotaje.objetivo_persecucion(medio, nave, cola).y < nave.global_position.y + 40.0:
		error = "el medio deja de rodear con el jugador aún dentro"
	# As: sigue la estela del jugador (el punto devuelto es de la estela, no la cola en línea recta).
	mision.estrechez.rastro = PackedVector3Array([atras + Vector3(0, 30, 0), atras + Vector3(0, 30, -20), atras + Vector3(0, 30, -40),
		atras + Vector3(0, 30, -60), atras + Vector3(0, 30, -80), atras + Vector3(0, 30, -100)])
	var experto: EnemigoCaza = _perseguidor(mision, &"espectro", atras + Vector3(0.0, 28.0, 2.0), nave.frente())
	var en_estela: Vector3 = experto.pilotaje.objetivo_persecucion(experto, nave, cola)
	if error.is_empty() and (not en_estela in mision.estrechez.rastro or experto.pilotaje.rodeando or experto.estado != &"perseguir"):
		error = "el as no sigue la estela del jugador por el mismo hueco"
	# Novato que se atreve: sigue con pulso nervioso (apunta cerca de la cola, no exactamente a ella).
	var valiente: EnemigoCaza = _perseguidor(mision, &"caza", atras + Vector3(-12.0, 0.0, 0.0), nave.frente())
	valiente.pilotaje.ficha["prob_dudar"] = 0.0
	var nervioso: Vector3 = valiente.pilotaje.objetivo_persecucion(valiente, nave, cola)
	if error.is_empty() and (valiente.estado != &"perseguir" or nervioso == cola or nervioso.distance_to(cola) > float(valiente.pilotaje.ficha["error"]) * 1.3):
		error = "el novato que entra no apunta con error humano acotado"
	# Novato que duda: rompe, pierde la fijación y tarda más en volver a perseguir.
	var miedoso: EnemigoCaza = _perseguidor(mision, &"caza", atras + Vector3(-24.0, 0.0, 0.0), nave.frente())
	miedoso.pilotaje.ficha["prob_dudar"] = 1.0
	miedoso.fijando_jugador = 0.8
	miedoso.pilotaje.objetivo_persecucion(miedoso, nave, cola)
	if error.is_empty() and (miedoso.estado == &"perseguir" or miedoso.fijando_jugador > 0.0 or miedoso.pilotaje.puede_fijar()
			or miedoso._persecucion_cd <= float(miedoso.datos["persecucion_enfriamiento"])):
		error = "el novato que duda no rompe ni pierde la fijación"
	# Cada perseguidor reacciona una vez por paso: repetir la consulta no vuelve a contar.
	valiente.pilotaje.objetivo_persecucion(valiente, nave, cola)
	var registro: Dictionary = mision.pilotaje
	if error.is_empty() and (int((registro.get("novato", {}) as Dictionary).get("estrechos", 0)) != 2
			or int((registro.get("novato", {}) as Dictionary).get("dudas", 0)) != 1 or int((registro.get("novato", {}) as Dictionary).get("seguidos", 0)) != 1
			or int((registro.get("medio", {}) as Dictionary).get("rodeos", 0)) != 1 or int((registro.get("as", {}) as Dictionary).get("seguidos", 0)) != 1):
		error = "registro de pilotaje incorrecto: %s" % str(registro)
	# El jugador sale del paso: el medio deja de rodear y queda un rato sin poder fijar.
	mision.estrechez.aplicar(fuera, lados)
	mision.estrechez.tiempo_fuera = 10.0
	medio.pilotaje.objetivo_persecucion(medio, nave, cola)
	if error.is_empty() and (medio.pilotaje.rodeando or medio.pilotaje.puede_fijar()):
		error = "el medio no vuelve a buscar con retraso tras el rodeo"
	medio.pilotaje.avanzar(float(medio.pilotaje.ficha["pausa_fijar"]) + 0.1, true)
	if error.is_empty() and not medio.pilotaje.puede_fijar():
		error = "el medio nunca recupera la fijación"
	Base.cerrar(arbol, mision)
	return error


func test_sondas_y_tiempo_de_reaccion(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 3)
	var dir: Vector3 = Vector3(0.0, 0.0, -1.0)
	await _pared(arbol, mision, origen, dir, 30.0)
	var lados: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
	mision.estrechez.aplicar({"estrecho": true, "holgura": 30.0, "libre": 2}, lados)
	var error: String = ""
	var novato: EnemigoCaza = _perseguidor(mision, &"caza", origen, dir)
	# En un sitio estrecho el novato tarda en reaccionar: la primera lectura no cambia su rumbo; pasada su reacción, sí.
	if novato.pilotaje.evitar(novato, dir) != dir:
		error = "el novato reacciona al instante (debe tardar)"
	var corregido: Vector3 = dir
	for _i: int in range(ceili(float(novato.pilotaje.ficha["reaccion"]) * DatosEnemigos.IA_HZ) + 1):
		corregido = novato.pilotaje.evitar(novato, dir)
	if error.is_empty() and corregido.normalized().dot(Vector3(0.0, 0.0, 1.0)) <= 0.0:
		error = "pasado su tiempo de reacción el novato sigue sin apartarse de la pared"
	# El as ve la pared de lejos (sonda larga) y se aparta ya; el novato a esa distancia aún no la ve.
	var lejos_pared: Vector3 = origen + Vector3(0.0, 0.0, 40.0)
	var experto: EnemigoCaza = _perseguidor(mision, &"espectro", lejos_pared, dir)
	var ciego: EnemigoCaza = _perseguidor(mision, &"caza", lejos_pared + Vector3(8.0, 0.0, 0.0), dir)
	if error.is_empty() and experto.pilotaje.evitar(experto, dir) == dir:
		error = "el as no ve una pared a 70 m"
	for _i: int in range(12):
		if ciego.pilotaje.evitar(ciego, dir) != dir:
			error = "el novato ve una pared a 70 m (su sonda debe ser corta)"
			break
	Base.cerrar(arbol, mision)
	return error


func test_kamikaze_contra_la_pared_es_maniobra(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 4)
	var dir: Vector3 = Vector3(0.0, 0.0, -1.0)
	await _pared(arbol, mision, origen, dir, 40.0)
	var kamikaze: EnemigoKamikaze = mision.crear_enemigo(&"kamikaze", Transform3D(Util3D.mirando(dir), origen), 0) as EnemigoKamikaze
	kamikaze.direccion = dir
	kamikaze._deseada = dir
	kamikaze.cambiar_estado(&"carga")
	for _i: int in range(120):
		kamikaze._deseada = dir
		kamikaze.mover(PASO)
		if not kamikaze.vivo():
			break
	var error: String = ""
	if not kamikaze.estrellado or mision.maniobras != 1 or mision.marcador.derribos != 1:
		error = "el kamikaze que embiste contra una pared no cuenta como derribo por maniobra"
	Base.cerrar(arbol, mision)
	return error


## En el raíl GUIADO (el escape final de m6) el jugador no elige por dónde va: el kamikaze que da contra una roca
## explota sin puntaje, como en la v1. v1.4: los demás raíles son corredores de vuelo libre.
func test_kamikaze_en_el_rail_no_da_maniobra(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"prueba")
	var rail: TramoRail = mision.tramos[0] as TramoRail
	rail.datos = rail.datos.duplicate(true)
	rail.datos["guiado"] = true
	mision._iniciar_tramo(0, true)
	if mision.en_libre():
		Base.cerrar(arbol, mision)
		return "la misión de prueba ya no empieza en raíl: esta prueba necesita un tramo de raíl"
	var origen: Vector3 = mision.nave.global_position + Vector3(400.0, 300.0, 0.0)
	var dir: Vector3 = Vector3(0.0, 0.0, -1.0)
	await _pared(arbol, mision, origen, dir, 40.0)
	var kamikaze: EnemigoKamikaze = mision.crear_enemigo(&"kamikaze", Transform3D(Util3D.mirando(dir), origen), 0) as EnemigoKamikaze
	kamikaze.direccion = dir
	kamikaze._deseada = dir
	kamikaze.cambiar_estado(&"carga")
	for _i: int in range(120):
		kamikaze._deseada = dir
		kamikaze.mover(PASO)
		if not kamikaze.vivo():
			break
	var error: String = ""
	if kamikaze.vivo():
		error = "el kamikaze no explotó contra la pared en el raíl"
	elif kamikaze.estrellado or mision.maniobras != 0 or mision.marcador.derribos != 0:
		error = "en el raíl, el kamikaze que da contra una roca cuenta como derribo o da el bono MANIOBRA"
	Base.cerrar(arbol, mision)
	return error


## Cada mundo (m1..m6) tiene pasajes estrechos opcionales en su zona abierta: con paredes, con el hueco y las bocas
## libres de piezas y rocas, dentro de la zona y sin tocar las rutas obligatorias del bot.
func test_pasajes_estrechos_en_cada_mundo(_arbol: SceneTree) -> String:
	for id: StringName in Mundos.MISIONES:
		var mision: Mision = Mundos.construir(id)
		var piezas: Piezas = Mundos.piezas_de(mision)
		var rocas: Array = mision.get_meta(&"rocas")
		var total: int = 0
		var error: String = ""
		for t: Tramo in mision.tramos:
			var arena: TramoArena = t as TramoArena
			if arena == null or arena.generador == null:
				continue
			if bool(arena.datos.get("zona_abierta", false)) and arena.generador.pasajes.size() < 2:
				error = "%s: la zona abierta solo tiene %d pasaje(s) estrecho(s)" % [id, arena.generador.pasajes.size()]
			if StringName(arena.datos.get("fin", &"")) == &"jefe" and not arena.generador.pasajes.is_empty():
				error = "%s: la arena del jefe no lleva pasajes" % id
			for pasaje: Dictionary in arena.generador.pasajes:
				total += 1
				var a: Vector3 = pasaje["a"]
				var b: Vector3 = pasaje["b"]
				var eje: Vector3 = (b - a).normalized()
				var marco: Transform3D = pasaje["t"]
				var forma: Dictionary = DatosPasajes.FORMAS[pasaje["tipo"]]
				var libre: float = minf(float(pasaje["ancho"]), float(pasaje["alto"])) * 0.5 - 2.0
				var d: float = -DatosPasajes.BOCA_LIBRE
				while d <= float(pasaje["largo"]) + DatosPasajes.BOCA_LIBRE and error.is_empty():
					var p: Vector3 = a + eje * d
					if piezas.choca(p, libre):
						error = "%s: pieza dentro del hueco del pasaje %s (%s) a %d m" % [id, pasaje["id"], pasaje["tipo"], roundi(d)]
					for roca: Variant in rocas:
						var r: Vector4 = roca
						if p.distance_to(Vector3(r.x, r.y, r.z)) < r.w + libre:
							error = "%s: roca dentro del hueco del pasaje %s" % [id, pasaje["id"]]
					if arena.limites.fraccion(p) > DatosPasajes.LIMITE_MAX + 0.01:
						error = "%s: el pasaje %s se sale de la zona" % [id, pasaje["id"]]
					d += 10.0
				# Tiene paredes de verdad: justo fuera del hueco hay geometría (a los lados, o arriba en el techo bajo).
				var fuera: Vector3 = Vector3(0.0, (float(pasaje["alto"]) + float(forma["grosor"])) * 0.5, 0.0) if pasaje["tipo"] == &"techo" \
					else Vector3((float(pasaje["ancho"]) + float(forma["grosor"])) * 0.5, 0.0, 0.0)
				var en_pared: Vector3 = marco * (fuera + Vector3(0.0, 0.0, float(pasaje["largo"]) * 0.5 - 8.0))
				if error.is_empty() and not piezas.choca(en_pared, 1.0):
					error = "%s: el pasaje %s (%s) no tiene pared" % [id, pasaje["id"], pasaje["tipo"]]
				# Opcional de verdad: ninguna ruta del bot (normal o explorar) pasa por dentro.
				for nombre: StringName in [&"normal", &"explorar"]:
					for paso: Dictionary in arena.ruta_bot(nombre):
						if error.is_empty() and arena.generador.en_pasaje(paso["p"], 0.0):
							error = "%s: la ruta %s del bot pasa por el pasaje %s" % [id, nombre, pasaje["id"]]
				if not error.is_empty():
					break
			if not error.is_empty():
				break
		mision.free()
		if not error.is_empty():
			return error
		if total < 2:
			return "%s: sin pasajes estrechos" % id
	return ""


func test_pista_de_persecucion_definida(_arbol: SceneTree) -> String:
	if not DatosCampana.tiene_nivel(DatosMisionPersecucion.ID):
		return "la pista de persecución no está registrada"
	var definicion: Dictionary = DatosCampana.definicion(DatosMisionPersecucion.ID)
	var tipos: Dictionary = {}
	for oleada: Dictionary in ((definicion["tramos"] as Array)[0] as Dictionary)["oleadas"]:
		for grupo: Dictionary in oleada["grupos"]:
			tipos[DatosPilotaje.nivel_de(grupo["tipo"])] = true
	for nivel: StringName in DatosPilotaje.NIVELES:
		if not tipos.has(nivel):
			return "la pista no trae perseguidores de nivel %s" % nivel
	var mision: Mision = Mundos.construir(DatosMisionPersecucion.ID)
	var arena: TramoArena = mision.tramos[0] as TramoArena
	var cantidad: int = arena.generador.pasajes.size() if arena != null and arena.generador != null else 0
	mision.free()
	if cantidad < 2:
		return "la pista de persecución tiene %d pasajes" % cantidad
	if DirectorBot.texto_pilotaje({"novato": {"estrechos": 4, "choques": 1}}).find("novato: 0 persecuciones, 4 pasos") < 0:
		return "el resumen de pilotaje del bot no se arma"
	var suma: Dictionary = DirectorBot.sumar_pilotaje([{"pilotaje": {"as": {"choques": 1}}}, {"pilotaje": {"as": {"choques": 2, "roces": 1}}}, {}])
	if int((suma["as"] as Dictionary)["choques"]) != 3 or int((suma["as"] as Dictionary)["roces"]) != 1:
		return "la suma de registros de pilotaje falla"
	return ""
