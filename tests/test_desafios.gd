extends RefCounted
## Pruebas de los desafíos de vuelo libre (GDD §10.2): datos de los 12, circuito de anillos con reloj, cacería de
## balizas, pago de 150 créditos una sola vez y registro en el progreso.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_datos_de_los_doce(_arbol: SceneTree) -> String:
	for id: StringName in DatosCampana.ORDEN:
		if not DatosDesafios.tiene(id):
			return "%s no tiene desafíos" % id
		var d: Dictionary = DatosDesafios.de(id)
		var anillos: Dictionary = d["anillos"]
		var n: int = (anillos["puntos"] as Array).size()
		if n < 12 or n > 16 or float(anillos["tiempo"]) < 75.0 or float(anillos["tiempo"]) > 110.0:
			return "%s: %d anillos en %.0f s (GDD: 12-16 en 75-110 s)" % [id, n, float(anillos["tiempo"])]
		if ((d["balizas"] as Dictionary)["puntos"] as Array).size() != 6:
			return "%s no tiene 6 balizas" % id
	return ""


func _desafios(arbol: SceneTree) -> Array:
	var mision: Mision = Base.crear_mision(arbol)
	var desafios: Desafios = Desafios.new()
	mision.add_child(desafios)
	var desplazamiento: Vector3 = mision.nave.global_position + Vector3(0, 3000, 0)
	desafios.construir(&"m1", mision, Basis.IDENTITY, func(local: Vector3) -> Vector3: return local + desplazamiento)
	return [mision, desafios]


func test_circuito_de_anillos(arbol: SceneTree) -> String:
	var par: Array = _desafios(arbol)
	var mision: Mision = par[0]
	var desafios: Desafios = par[1]
	var hechos: Array[StringName] = []
	desafios.completado.connect(func(id: StringName) -> void: hechos.append(id))
	var error: String = ""
	var lejos: Vector3 = desafios.anillos[0] + Vector3(0, 500, 0)
	desafios.avanzar(0.1, lejos)
	# Saltarse el anillo 1 no arranca nada: el 2 no cuenta.
	desafios.avanzar(0.1, desafios.anillos[1])
	if desafios.corriendo() or desafios.siguiente != 0:
		error = "cuenta un anillo fuera de orden"
	# El recorrido del tick atraviesa el anillo 1 (de un lado al otro): cuenta aunque ningún punto caiga dentro.
	desafios.avanzar(0.1, desafios.anillos[0] + Vector3(0, 0, 30))
	desafios.avanzar(0.1, desafios.anillos[0] - Vector3(0, 0, 30))
	if error.is_empty() and (not desafios.corriendo() or desafios.siguiente != 1):
		error = "cruzar el anillo 1 no arranca el reloj"
	desafios.avanzar(desafios.tiempo_limite + 1.0, lejos)
	if error.is_empty() and (desafios.corriendo() or desafios.siguiente != 0):
		error = "al acabarse el tiempo no vuelve al anillo 1"
	for punto: Vector3 in desafios.anillos:
		desafios.avanzar(0.5, punto)
	if error.is_empty() and hechos != ([&"anillos"] as Array[StringName]):
		error = "el circuito completo no se supera: %s" % str(hechos)
	for punto: Vector3 in desafios.anillos:
		desafios.avanzar(0.5, punto)
	if error.is_empty() and hechos.size() != 1:
		error = "se supera dos veces"
	Base.cerrar(arbol, mision)
	return error


func test_caceria_de_balizas(arbol: SceneTree) -> String:
	var par: Array = _desafios(arbol)
	var mision: Mision = par[0]
	var desafios: Desafios = par[1]
	var hechos: Array[StringName] = []
	desafios.completado.connect(func(id: StringName) -> void: hechos.append(id))
	var error: String = ""
	if desafios.balizas_restantes() != 6:
		error = "no hay 6 balizas"
	var lista: Array = desafios.balizas.values()
	for i: int in range(lista.size()):
		(lista[i] as BlancoFijo).salud.recibir(Base.golpe(1000.0))
		if error.is_empty() and i < lista.size() - 1 and not hechos.is_empty():
			error = "se supera antes de la sexta baliza"
	if error.is_empty() and hechos != ([&"balizas"] as Array[StringName]):
		error = "romper las 6 balizas no supera el desafío"
	Base.cerrar(arbol, mision)
	return error


func test_pago_unico_y_registro(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	if Progreso.cobrar_desafio(p, &"m2", &"anillos") != 150 or int(p["creditos"]) != 150:
		return "el primer desafío no paga 150"
	if Progreso.cobrar_desafio(p, &"m2", &"anillos") != 0 or Progreso.cobrar_desafio(p, &"m2", &"inventado") != 0:
		return "paga dos veces o paga un desafío que no existe"
	# Vuelo libre sin pago en vivo: lo paga el registro al cerrar (y no repite el ya cobrado).
	var r: Dictionary = {"mision": "m2", "modo": "vuelo_libre", "completada": false, "nucleos": [],
		"desafios": ["anillos", "balizas"]}
	var c: Dictionary = Progreso.registrar(p, r)
	if int(c["desafios"]) != 150 or int(c["total"]) != 150 or Progreso.total_desafios(p) != 2:
		return "el registro de vuelo libre no paga solo el desafío nuevo: %s" % str(c)
	return ""


func test_vuelo_libre_crea_los_desafios(arbol: SceneTree) -> String:
	Juego.modo = &"vuelo_libre"
	var mision: Mision = Mision.new()
	mision.id_mision = &"m1"
	mision.modo_juego = &"vuelo_libre"
	mision.control = ControlFuente.new()
	mision.con_hud = false
	mision.semilla = 3
	arbol.root.add_child(mision)
	var arena: TramoArena = mision.tramo_actual as TramoArena
	var error: String = ""
	if arena == null or arena.desafios == null or arena.desafios.anillos.size() < 12:
		error = "el vuelo libre de m1 no tiene desafíos"
	elif arena.ruta_bot(&"desafios").size() != arena.desafios.anillos.size() + 6:
		error = "la ruta del bot de desafíos no cubre anillos y balizas"
	elif arena.blanco_por_id(&"baliza_desafio_1") == null:
		error = "las balizas no se encuentran por id"
	Base.cerrar(arbol, mision)
	Juego.modo = &"campana"
	return error


func test_revivir_no_cruza_anillo_falso(arbol: SceneTree) -> String:
	var par: Array = _desafios(arbol)
	var mision: Mision = par[0]
	var desafios: Desafios = par[1]
	var inicio_pos: Vector3 = desafios.anillos[0] + Vector3(0.0, 0.0, 200.0)
	var muerte_pos: Vector3 = desafios.anillos[0] - Vector3(0.0, 0.0, 200.0)
	desafios.avanzar(0.1, muerte_pos)
	desafios.reiniciar_traza()
	desafios.avanzar(0.1, inicio_pos)
	var error: String = ""
	if desafios.siguiente != 0 or desafios.corriendo():
		error = "reiniciar_traza permitió un cruce falso de anillo al reaparecer"
	Base.cerrar(arbol, mision)
	return error
