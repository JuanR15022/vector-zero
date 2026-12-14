extends RefCounted
## v1.4 · TRAMOS: el tramo de raíl pasa a CORREDOR (vuelo libre en un tubo amplio alrededor del eje). Pruebas de la nave
## en libre y alejándose del eje, el límite suave (aviso y empuje, sin empuje dentro), el progreso como offset monótono
## (y las oleadas por progreso), la bifurcación por cercanía, los biomas (activo y enemigos), la cueva con hover → sigilo
## y la reaparición en el punto de control sobre el eje.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const DT: float = 1.0 / 60.0


func _mision(arbol: SceneTree, id: StringName = &"m1") -> Mision:
	var mision: Mision = Base.crear_mision(arbol, id)
	mision.set_physics_process(false)
	mision.nave.set_physics_process(false)
	for e: Enemigo in mision.enemigos.duplicate():
		e.set_physics_process(false)
	return mision


func _cerrar(arbol: SceneTree, mision: Mision) -> void:
	Base.cerrar(arbol, mision)


## La nave vuela en LIBRE y puede apartarse del eje más que el antiguo medio ancho del carril (22 m) sin que la
## reubiquen.
func test_nave_libre_y_se_aleja_del_eje(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var error: String = ""
	var rail: TramoRail = mision.tramos[0] as TramoRail
	if rail == null or not rail.es_corredor():
		error = "el primer tramo de m1 no es un corredor"
	elif mision.nave.vuelo.modo != Vuelo.LIBRE or mision.nave.carril != null:
		error = "la nave no vuela en libre en el corredor (modo %d, carril %s)" % [mision.nave.vuelo.modo, str(mision.nave.carril)]
	if error.is_empty():
		var marco: Transform3D = rail.marco(300.0)
		mision.nave.global_position = marco.origin + marco.basis.x * 35.0
		mision.nave._vigilar()
		var desvio: float = mision.nave.global_position.distance_to(marco.origin)
		if desvio < 30.0:
			error = "la nave fue devuelta al eje pese a estar en libre (%.0f m)" % desvio
		elif mision.limites != rail.limites:
			error = "el corredor no es el límite de la misión"
	_cerrar(arbol, mision)
	return error


## Dentro del radio útil no hay empuje; fuera hay aviso (fracción ≥ 1) y empuje hacia el eje, cada vez más fuerte.
func test_limite_suave_avisa_y_empuja(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var rail: TramoRail = mision.tramos[0] as TramoRail
	var error: String = ""
	if rail == null or rail.limites == null or rail.limites.curva == null:
		_cerrar(arbol, mision)
		return "el corredor no tiene límites de tubo"
	var marco: Transform3D = rail.marco(600.0)
	var dentro: Vector3 = marco.origin + marco.basis.x * 50.0
	if rail.limites.en_aviso(dentro) or rail.limites.empuje_corredor(dentro) != Vector3.ZERO:
		error = "dentro del radio útil no debe haber aviso ni empuje"
	var fuera: Vector3 = marco.origin + marco.basis.x * (DatosCorredor.RADIO + 25.0)
	if not rail.limites.en_aviso(fuera) or rail.limites.fraccion(fuera) < 1.0:
		error = "fuera del radio útil debe avisar (fracción %.2f)" % rail.limites.fraccion(fuera)
	if error.is_empty():
		var empuje: Vector3 = rail.limites.empuje_corredor(fuera)
		if empuje.length() <= 0.0:
			error = "fuera del radio útil no empuja"
		elif empuje.normalized().dot((marco.origin - fuera).normalized()) < 0.9:
			error = "el empuje no va hacia el eje (%s)" % str(empuje)
		var lejos: Vector3 = marco.origin + marco.basis.x * (DatosCorredor.RADIO * 1.5)
		if rail.limites.empuje_corredor(lejos).length() <= empuje.length():
			error = "más allá del límite duro el empuje no domina"
	_cerrar(arbol, mision)
	return error


## El progreso del corredor es el offset del eje, no baja al volver atrás y las oleadas salen por ese progreso.
func test_progreso_offset_monotono_y_oleadas(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var rail: TramoRail = mision.tramos[0] as TramoRail
	var error: String = ""
	var datos: Dictionary = rail.datos.duplicate(true)
	datos["oleadas"] = [{"d": 350.0, "grupos": [{"tipo": &"caza", "cantidad": 1}]}]
	rail.datos = datos
	rail.iniciar(false)
	var nave: Nave = mision.nave
	nave.global_position = rail.marco(300.0).origin
	rail.avanzar(0.0)
	if absf(rail.distancia - 300.0) > 20.0:
		error = "el progreso no sigue el offset del eje (%.0f m, esperado ~300)" % rail.distancia
	elif rail.vivos_de_oleada() != 0:
		error = "ya salió una oleada antes de su distancia"
	if error.is_empty():
		nave.global_position = rail.marco(200.0).origin
		rail.avanzar(0.0)
		if rail.distancia < 290.0:
			error = "el progreso retrocede al volver atrás (%.0f m)" % rail.distancia
	if error.is_empty():
		nave.global_position = rail.marco(360.0).origin
		rail.avanzar(0.0)
		if rail.vivos_de_oleada() < 1:
			error = "la oleada por distancia no salió al pasar su progreso"
	_cerrar(arbol, mision)
	return error


## La bifurcación se elige por cercanía del eje de cada rama a la nave (no por el portal que se cruzó).
func test_bifurcacion_por_cercania(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var rail: TramoRail = mision.tramos[1] as TramoRail
	var error: String = ""
	if rail == null or rail.ramas.size() < 2:
		_cerrar(arbol, mision)
		return "el tramo 2 de m1 no tiene bifurcación"
	var c: Curve3D = rail.alternativas[1]
	var punto: Vector3 = c.sample_baked(minf(rail.d_separacion + 300.0, c.get_baked_length() - 50.0), true)
	# Mientras las ramas van juntas no se decide nada y el tubo cubre las dos ramas.
	rail.elegida = false
	rail._usar(0)
	rail.distancia = rail.d_separacion
	rail._quizas_elegir_corredor(rail.alternativas[0].sample_baked(rail.d_separacion, true))
	if rail.elegida:
		error = "decidió la rama antes de que las ramas se separen"
	elif rail.limites.curvas_extra.is_empty() or rail.limites.punto_eje(punto).distance_to(punto) > 5.0:
		error = "sin decidir, el tubo no cubre la otra rama (empujaría hacia la rama no elegida)"
	if error.is_empty():
		rail._quizas_elegir_corredor(punto)
		if not rail.elegida or rail.eleccion != 1:
			error = "eligió la rama %d, no la más cercana (1)" % rail.eleccion
		elif not rail.limites.curvas_extra.is_empty():
			error = "decidida la rama, el tubo sigue cubriendo la otra"
	_cerrar(arbol, mision)
	return error


## Los conductos cerrados (foso de M3, escape de M6) siguen guiados; el resto de raíles de la campaña son corredores.
func test_conductos_cerrados_guiados(arbol: SceneTree) -> String:
	var error: String = ""
	for id: StringName in [&"m3", &"m6"]:
		var mision: Mision = _mision(arbol, id)
		var corredores: int = 0
		for t: Tramo in mision.tramos:
			var rail: TramoRail = t as TramoRail
			if rail == null:
				continue
			var cerrado: bool = StringName(rail.datos.get("estilo", &"")) == &"cerrado"
			if rail.es_corredor() == cerrado:
				error = "%s tramo %d: cerrado=%s y corredor=%s" % [id, rail.indice, cerrado, rail.es_corredor()]
			if rail.es_corredor():
				corredores += 1
		if error.is_empty() and corredores == 0:
			error = "%s no tiene ningún corredor libre" % id
		_cerrar(arbol, mision)
		if not error.is_empty():
			break
	return error


## Con vuelo libre la nave puede dar la vuelta: un enemigo detrás del progreso pero cerca de la nave no se retira.
func test_no_retira_a_los_que_siguen_cerca(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var rail: TramoRail = mision.tramos[0] as TramoRail
	var atras: float = float(rail.datos["retirar_atras"])
	rail.distancia = minf(rail.largo - 50.0, 600.0 + atras * 4.0)
	var junto: Vector3 = rail.marco(300.0).origin
	mision.nave.global_position = junto
	var cerca: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, junto + Vector3(0.0, 30.0, 0.0)), rail.indice)
	var lejos: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, rail.marco(300.0 + atras * 2.0 + 200.0).origin
		+ Vector3(0.0, 30.0, 0.0)), rail.indice)
	rail._retirar_atras()
	var error: String = ""
	if not mision.enemigos.has(cerca) or cerca.is_queued_for_deletion():
		error = "retiró a un enemigo que sigue junto a la nave"
	elif mision.enemigos.has(lejos) and not lejos.is_queued_for_deletion():
		error = "no retiró a un enemigo lejos de la nave y por detrás del progreso"
	_cerrar(arbol, mision)
	return error


## El bioma activo cambia con el progreso y DatosCorredor cambia los enemigos según el bioma.
func test_biomas_cambian_con_el_progreso(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var rail: TramoRail = mision.tramos[0] as TramoRail
	var lista: Array = rail.datos.get("biomas", [])
	if lista.size() < 2:
		_cerrar(arbol, mision)
		return "el tramo 1 de m1 no declara al menos 2 biomas"
	var primero: StringName = DatosCorredor.bioma_defecto(lista, 100.0)
	var segundo: StringName = DatosCorredor.bioma_defecto(lista, 2500.0)
	var error: String = ""
	if primero == segundo:
		error = "el bioma no cambia con el progreso (%s)" % primero
	rail.distancia = 2500.0
	rail._actualizar_bioma(0.0, true)
	if error.is_empty() and rail.bioma != segundo:
		error = "el tramo no toma el bioma del progreso (%s, esperado %s)" % [rail.bioma, segundo]
	if error.is_empty():
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 7
		var canon: StringName = DatosCorredor.tipo_enemigo(&"canon_garganta", &"caza", rng)
		var asteroides: StringName = DatosCorredor.tipo_enemigo(&"cinturon", &"caza", rng)
		if canon == asteroides:
			error = "los biomas eligen los mismos enemigos (%s)" % canon
		if not (canon in (DatosCorredor.ficha(&"canon_garganta")["enemigos"] as Array)):
			error = "el cañón eligió un enemigo que no es suyo (%s)" % canon
		if DatosCorredor.tipo_enemigo(&"canon_garganta", &"portador", rng) != &"portador":
			error = "un enemigo especial no debe convertirse por el bioma"
	_cerrar(arbol, mision)
	return error


## Dentro de una cueva del corredor, en sobrevuelo, un enemigo de fuera no tiene línea de vista y el sigilo llega a
## BUSCADO u OCULTO.
func test_cueva_con_hover_da_sigilo(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var rail: TramoRail = mision.tramos[0] as TramoRail
	var error: String = ""
	if rail == null or rail.cuevas.is_empty():
		_cerrar(arbol, mision)
		return "el corredor no generó ninguna cueva"
	var cueva: Transform3D = rail.cuevas[0]
	var nave: Nave = mision.nave
	nave.global_position = cueva.origin
	nave.vuelo.hover = true
	var enemigo: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, cueva * Vector3(120.0, 0.0, 0.0)), 0)
	enemigo.set_physics_process(false)
	mision.campo.activar_cerca(nave.global_position)
	await arbol.physics_frame
	await arbol.physics_frame
	if nave.sigilo.hay_linea(enemigo.global_position, nave.global_position):
		error = "la roca de la cueva no tapa la línea de vista"
	if error.is_empty():
		for _i: int in range(roundi((DatosSigilo.PERDER_T + 1.0) / DT)):
			nave.sigilo.avanzar(DT)
		if not (nave.sigilo.estado in [DatosSigilo.BUSCADO, DatosSigilo.OCULTO]):
			error = "en la cueva el sigilo no llegó a oculto/buscado (%s)" % nave.sigilo.estado
	_cerrar(arbol, mision)
	return error


## Revivir deja la nave sobre el eje en el punto de control, mirando a lo largo de la curva y en vuelo libre.
func test_revivir_en_el_eje_del_checkpoint(arbol: SceneTree) -> String:
	var mision: Mision = _mision(arbol)
	var rail: TramoRail = mision.tramos[0] as TramoRail
	var error: String = ""
	rail.punto_control = 1200.0
	rail.revivir()
	var esperado: Transform3D = rail.marco(1200.0)
	if absf(rail.distancia - 1200.0) > 1.0:
		error = "revivir no deja el progreso en el punto de control (%.0f)" % rail.distancia
	elif mision.nave.global_position.distance_to(esperado.origin) > 2.0:
		error = "la nave reaparece a %.1f m del eje" % mision.nave.global_position.distance_to(esperado.origin)
	elif mision.nave.vuelo.modo != Vuelo.LIBRE:
		error = "tras revivir la nave no vuela en libre"
	_cerrar(arbol, mision)
	return error
