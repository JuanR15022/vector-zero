extends RefCounted
## v1.3 · Colisiones con lógica: roce rasante vs golpe frontal (daño, desvío, aturdimiento), nunca atraviesa ni queda
## encajada (se libera sola), un golpe no mata en Normal (sí en Pesadilla), números por dificultad y detalles de realismo
## (derrape visual, restos persistentes, estrés de cámara). Las pruebas con paredes usan la física real (como test_pilotaje).

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const PASO: float = 1.0 / 60.0


## Pared (240 x 240 x 12 m) con su cara a `distancia` m de `desde` hacia `dir`.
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
	await arbol.process_frame
	return cuerpo


## Nave lista para probar a mano: sin zona de límites, sin su propio tick de física.
func _preparar(mision: Mision, donde: Vector3, orientacion: Basis, rapidez: float) -> Nave:
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	nave.limites = null
	nave.carril = null
	nave.global_position = donde
	nave.vuelo.reiniciar(orientacion, Vuelo.LIBRE)
	nave.vuelo.velocidad = rapidez
	nave.global_basis = orientacion
	nave.ultimo_seguro = donde
	return nave


func _ficha() -> Dictionary:
	return DatosNaves.nave(&"vector")


func test_clasifica_roce_medio_y_frontal(_arbol: SceneTree) -> String:
	var ficha: Dictionary = _ficha()
	var normal_nivel: Dictionary = DatosDificultad.nivel(&"normal")
	var frontal: Dictionary = Vuelo.evaluar_choque(Vector3(0, 0, -52.0), Vector3(0, 0, 1), ficha, normal_nivel)
	if frontal["clase"] != &"frontal":
		return "de frente a velocidad de crucero debe ser frontal: %s" % frontal["clase"]
	if float(frontal["dano"]) < 15.0 or float(frontal["dano"]) > 45.0:
		return "daño frontal fuera de lo razonable: %f" % float(frontal["dano"])
	if float(frontal["aturdir"]) <= 0.0 or float(frontal["velocidad"]) > 0.3:
		return "el golpe frontal debe aturdir y casi detener"
	var roce: Dictionary = Vuelo.evaluar_choque(Vector3(0, 0, -52.0), Vector3(0.95, 0, 0.31).normalized(), ficha, normal_nivel)
	if roce["clase"] != &"roce":
		return "rasante debe ser roce: %s (cos %f)" % [roce["clase"], float(roce["cos"])]
	if absf(float(roce["dano"]) - float(ficha["dano_raspado"])) > 0.01 or float(roce["aturdir"]) != 0.0:
		return "el roce hace el daño de raspado y no aturde"
	if float(roce["velocidad"]) < 0.85:
		return "el roce no debe frenar casi nada"
	var medio: Dictionary = Vuelo.evaluar_choque(Vector3(0, 0, -52.0), Vector3(0.8, 0, 0.6), ficha, normal_nivel)
	if medio["clase"] != &"medio" or float(medio["dano"]) <= float(roce["dano"]) or float(medio["dano"]) >= float(frontal["dano"]):
		return "el golpe medio debe estar entre el roce y el frontal"
	# Lento y de frente: no es un golpe fuerte.
	var lento: Dictionary = Vuelo.evaluar_choque(Vector3(0, 0, -18.0), Vector3(0, 0, 1), ficha, normal_nivel)
	if lento["clase"] == &"frontal":
		return "de frente pero a 18 m/s no es un golpe fuerte"
	# Más velocidad, más daño; separándose de la pared no hay golpe frontal.
	var turbo: Dictionary = Vuelo.evaluar_choque(Vector3(0, 0, -95.0), Vector3(0, 0, 1), ficha, normal_nivel)
	if float(turbo["dano"]) <= float(frontal["dano"]):
		return "a más velocidad el golpe debe doler más"
	var alejandose: Dictionary = Vuelo.evaluar_choque(Vector3(0, 0, 52.0), Vector3(0, 0, 1), ficha, normal_nivel)
	if alejandose["clase"] != &"roce":
		return "alejándose de la pared no es un golpe de frente"
	return ""


func test_dano_frontal_con_tope_y_dificultad(_arbol: SceneTree) -> String:
	var ficha: Dictionary = _ficha()
	var total: float = float(ficha["vida"]) + float(ficha["escudo"])
	var extremo: Dictionary = Vuelo.evaluar_choque(Vector3(0, 0, -900.0), Vector3(0, 0, 1), ficha, DatosDificultad.nivel(&"normal"))
	if float(extremo["dano"]) > total * float(DatosDificultad.nivel(&"normal")["choque_tope"]) + 0.001:
		return "el tope por golpe no se respeta: %f" % float(extremo["dano"])
	var normal_d: float = float(Vuelo.evaluar_choque(Vector3(0, 0, -52.0), Vector3(0, 0, 1), ficha, DatosDificultad.nivel(&"normal"))["dano"])
	var dificil_d: float = float(Vuelo.evaluar_choque(Vector3(0, 0, -52.0), Vector3(0, 0, 1), ficha, DatosDificultad.nivel(&"dificil"))["dano"])
	var pesadilla_d: float = float(Vuelo.evaluar_choque(Vector3(0, 0, -52.0), Vector3(0, 0, 1), ficha, DatosDificultad.nivel(&"pesadilla"))["dano"])
	if not (normal_d < dificil_d and dificil_d < pesadilla_d):
		return "el daño de choque debe subir con la dificultad: %f %f %f" % [normal_d, dificil_d, pesadilla_d]
	if bool(DatosDificultad.nivel(&"normal")["choque_letal"]) or bool(DatosDificultad.nivel(&"dificil")["choque_letal"]):
		return "solo Pesadilla permite que un choque mate de un golpe"
	if not bool(DatosDificultad.nivel(&"pesadilla")["choque_letal"]):
		return "Pesadilla debe permitir el caso extremo"
	for id: StringName in DatosDificultad.ORDEN:
		for clave: String in ["choque_dano", "choque_tope", "choque_letal", "choque_aturdimiento", "dano_zonas", "reparacion_tramo"]:
			if not DatosDificultad.nivel(id).has(clave):
				return "%s sin %s" % [id, clave]
	return ""


func test_golpe_frontal_en_el_mundo_no_atraviesa(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 3)
	await _pared(arbol, mision, origen, Vector3(0, 0, -1), 25.0)
	var nave: Nave = _preparar(mision, origen, Basis.IDENTITY, 52.0)
	var antes: float = nave.salud.vida + nave.salud.escudo
	var error: String = ""
	var visto: bool = false
	var aturdido_visto: float = 0.0
	var primero: Dictionary = {}
	var minimo_z: float = origen.z
	for _i: int in range(300):
		nave._physics_process(PASO)
		minimo_z = minf(minimo_z, nave.global_position.z)
		if not visto and nave.choques > 0:
			visto = true
			aturdido_visto = nave.aturdido
			# v1.3 M: tras el golpe la nave ya no da media vuelta en el acto, así que puede rozar la pared después: se
			# comprueba el PRIMER golpe (antes se leía el último).
			primero = nave.ultimo_choque.duplicate()
		if nave.global_position.z < origen.z - 25.0 + 0.4:
			error = "atravesó la pared (z %f)" % nave.global_position.z
			break
	if error.is_empty() and not visto:
		error = "no llegó a chocar"
	if error.is_empty() and primero.get("clase", &"") != &"frontal":
		error = "el primer golpe debía ser frontal: %s" % str(primero)
	if error.is_empty() and aturdido_visto < 0.3:
		error = "el golpe frontal no aturdió (%f)" % aturdido_visto
	if error.is_empty() and nave.salud.vida + nave.salud.escudo >= antes - 10.0:
		error = "el golpe frontal no hizo daño grande"
	if error.is_empty() and not nave.activa:
		error = "un solo golpe frontal en Normal no debe matar"
	if error.is_empty() and int(mision.eventos[&"dentro_geometria"]) != 0:
		error = "quedó dentro de geometría"
	Base.cerrar(arbol, mision)
	return error


func test_roce_rasante_desvia_y_raspa(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 4)
	await _pared(arbol, mision, origen, Vector3(1, 0, 0), 8.0)
	var giro: float = deg_to_rad(12.0)
	var orientacion: Basis = Util3D.mirando(Vector3(sin(giro), 0.0, -cos(giro)))
	var nave: Nave = _preparar(mision, origen, orientacion, 52.0)
	var antes: float = nave.salud.vida + nave.salud.escudo
	var error: String = ""
	var primera: Dictionary = {}
	var rapidez_tras: float = 0.0
	var frente_x_tras: float = 9.0
	var aturdido_max: float = 0.0
	for _i: int in range(200):
		nave._physics_process(PASO)
		aturdido_max = maxf(aturdido_max, nave.aturdido)
		if primera.is_empty() and not nave.ultimo_choque.is_empty():
			primera = nave.ultimo_choque.duplicate()
			rapidez_tras = nave.vuelo.velocidad
			frente_x_tras = -nave.vuelo.orientacion.z.x
		if nave.global_position.x > origen.x + 8.0 + 0.2:
			error = "atravesó la pared (x %f)" % (nave.global_position.x - origen.x)
			break
	if error.is_empty() and primera.is_empty():
		error = "no llegó a rozar"
	if error.is_empty() and primera["clase"] != &"roce":
		error = "un ángulo de 12° debía ser un roce: %s" % str(primera)
	if error.is_empty() and rapidez_tras < 52.0 * 0.85:
		error = "el roce frenó demasiado: %f" % rapidez_tras
	if error.is_empty() and aturdido_max > 0.0:
		error = "el roce no debe aturdir"
	if error.is_empty() and nave.salud.vida + nave.salud.escudo < antes - 40.0:
		error = "el roce hizo un daño excesivo"
	if error.is_empty() and frente_x_tras >= sin(giro) - 0.01:
		# Tras rozar el morro debe apuntar menos hacia la pared (+X) que al principio.
		error = "el roce no desvió la nave de la pared"
	if error.is_empty() and not nave.activa:
		error = "un roce no mata"
	if error.is_empty() and int(mision.eventos[&"dentro_geometria"]) != 0:
		error = "quedó dentro de geometría"
	Base.cerrar(arbol, mision)
	return error


func test_atasco_se_libera_sola(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 5)
	await _pared(arbol, mision, origen, Vector3(0, 0, -1), 20.0)
	var nave: Nave = _preparar(mision, origen, Basis.IDENTITY, 40.0)
	# Un piloto (o un empuje externo) que insiste contra la pared: cada tick vuelve a apuntar a ella.
	var error: String = ""
	var liberada_en: int = -1
	for i: int in range(240):
		nave.vuelo.orientacion = Basis.IDENTITY
		nave.vuelo.velocidad = maxf(nave.vuelo.velocidad, 30.0)
		nave._physics_process(PASO)
		if nave.global_position.z < origen.z - 20.0 + 0.4:
			error = "atravesó la pared (z %f)" % nave.global_position.z
			break
		if liberada_en < 0 and nave.liberaciones > 0:
			liberada_en = i
	if error.is_empty() and liberada_en < 0:
		error = "quedó trabada y no se liberó"
	if error.is_empty() and nave.global_position.z > origen.z - 20.0 + 0.3 and nave.liberaciones == 0:
		error = "sigue pegada a la pared"
	if error.is_empty() and int(mision.eventos[&"dentro_geometria"]) != 0:
		error = "quedó dentro de geometría"
	Base.cerrar(arbol, mision)
	return error


func test_choque_no_mata_en_normal_pero_si_en_pesadilla(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	var res: Dictionary = {"clase": &"frontal", "cos": 1.0, "vn": 90.0, "dano": 9999.0, "velocidad": 0.2, "rebote": 0.7,
		"aturdir": 0.5, "trauma": 0.6, "chispas": 10}
	var error: String = ""
	Juego.dificultad = &"normal"
	nave._aplicar_choque(res, nave.global_position, Vector3.BACK)
	if not nave.activa or nave.salud.vida < 1.0:
		error = "en Normal un golpe a nave sana no debe matar (vida %f)" % nave.salud.vida
	elif nave.aturdido <= 0.0:
		error = "el golpe fuerte debe aturdir"
	if error.is_empty():
		# Nave ya muy dañada: un choque puede acabar con ella como cualquier otro daño.
		nave.salud.vida = 4.0
		nave.salud.escudo = 0.0
		nave._frontal_espera = 0.0
		nave._aplicar_choque(res, nave.global_position, Vector3.BACK)
		if nave.activa:
			error = "una nave casi destruida sí puede morir por un choque"
	if error.is_empty():
		var mision2: Mision = Base.crear_mision(arbol)
		Juego.dificultad = &"pesadilla"
		var nave2: Nave = mision2.nave
		nave2.set_physics_process(false)
		nave2._aplicar_choque(res, nave2.global_position, Vector3.BACK)
		if nave2.activa:
			error = "en Pesadilla el caso extremo sí mata"
		Juego.dificultad = &"normal"
		Base.cerrar(arbol, mision2)
	Juego.dificultad = &"normal"
	Base.cerrar(arbol, mision)
	return error


func test_ultima_nave_libre_no_cambia_fuera_de_choque(arbol: SceneTree) -> String:
	# Sin choques el vuelo libre es el de siempre: misma distancia recorrida que Vuelo calcula.
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 6)
	var nave: Nave = _preparar(mision, origen, Basis.IDENTITY, 52.0)
	for _i: int in range(60):
		nave._physics_process(PASO)
	var recorrido: float = origen.distance_to(nave.global_position)
	var error: String = ""
	if absf(recorrido - 52.0) > 2.5:
		error = "en un segundo a 52 m/s debe recorrer ~52 m (%f)" % recorrido
	if error.is_empty() and (nave.choques != 0 or nave.aturdido != 0.0 or nave.danos.hay_dano()):
		error = "sin choques no hay daño ni aturdimiento"
	Base.cerrar(arbol, mision)
	return error


func test_aturdimiento_reduce_controles(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 7)
	var nave: Nave = _preparar(mision, origen, Basis.IDENTITY, 52.0)
	nave.control.ejes = Vector2(1.0, 0.0)
	for _i: int in range(30):
		nave._physics_process(PASO)
	var giro_libre: float = absf(nave.vuelo.vel_angular.x)
	var nave_b: Nave = _preparar(mision, origen, Basis.IDENTITY, 52.0)
	nave_b.aturdido = 5.0
	nave_b.control.ejes = Vector2(1.0, 0.0)
	nave_b.control.turbo = true
	for _i: int in range(30):
		nave_b._physics_process(PASO)
	var giro_aturdido: float = absf(nave_b.vuelo.vel_angular.x)
	var error: String = ""
	if giro_aturdido > giro_libre * 0.45:
		error = "aturdido debe girar mucho menos (%f vs %f)" % [giro_aturdido, giro_libre]
	if error.is_empty() and nave_b.vuelo.turbo_activo:
		error = "aturdido no puede usar turbo"
	if error.is_empty() and nave_b.aturdido >= 5.0:
		error = "el aturdimiento debe consumirse"
	Base.cerrar(arbol, mision)
	return error


func test_derrape_visual_sutil_y_sin_cambiar_trayectoria(_arbol: SceneTree) -> String:
	var a: Vuelo = Vuelo.new(_ficha())
	var b: Vuelo = Vuelo.new(_ficha())
	var maximo: float = 0.0
	for _i: int in range(90):
		a.paso(PASO, Vector2(1.0, 0.0), 0.0, false, false, 0, false)
		b.paso(PASO, Vector2(1.0, 0.0), 0.0, false, false, 0, false)
		maximo = maxf(maximo, absf(a.derrape))
	var error: String = ""
	if maximo <= 0.01:
		error = "al girar fuerte debe haber derrape visual (%f)" % maximo
	if error.is_empty() and maximo > float(DatosColisiones.REALISMO["derrape_max"]) + 0.0001:
		error = "el derrape no es sutil: %f" % maximo
	if error.is_empty() and a.derrape >= 0.0:
		error = "girando a la derecha el morro del modelo se adelanta a la derecha (derrape negativo en Y)"
	# La trayectoria no depende del derrape (es solo visual): ambas copias son idénticas.
	b.derrape = 0.3
	a.paso(PASO, Vector2(1.0, 0.0), 0.0, false, false, 0, false)
	b.paso(PASO, Vector2(1.0, 0.0), 0.0, false, false, 0, false)
	if error.is_empty() and not a.orientacion.is_equal_approx(b.orientacion):
		error = "el derrape cambió la orientación de vuelo"
	var recto: Vuelo = Vuelo.new(_ficha())
	for _i: int in range(60):
		recto.paso(PASO, Vector2.ZERO, 0.0, false, false, 0, false)
	if error.is_empty() and absf(recto.derrape) > 0.0001:
		error = "sin girar no hay derrape"
	return error


func test_restos_persisten_y_el_pool_no_crece(_arbol: SceneTree) -> String:
	var restos: RestosPersistentes = RestosPersistentes.new()
	restos.emitir(Vector3.ZERO, Vector3(5, 2, 0), 6, 0.8, Paleta.TITANIO)
	var error: String = ""
	if restos.vivas() != 6:
		error = "deben quedar 6 piezas, hay %d" % restos.vivas()
	restos.avanzar(3.0)
	if error.is_empty() and restos.vivas() != 6:
		error = "a los 3 s siguen todas (persisten ~%f s)" % float(DatosColisiones.REALISMO["restos_vida"])
	restos.avanzar(float(DatosColisiones.REALISMO["restos_vida"]))
	if error.is_empty() and restos.vivas() != 0:
		error = "tras la vida de los restos no debe quedar ninguno (%d)" % restos.vivas()
	for _i: int in range(40):
		restos.emitir(Vector3.ZERO, Vector3.ZERO, 5, 0.5, Paleta.GRAFITO)
	if error.is_empty() and restos.vivas() > int(DatosColisiones.REALISMO["restos_max"]):
		error = "el pool de restos crece sin tope: %d" % restos.vivas()
	restos.free()
	return error


func test_estres_camara_y_efectos_seguros_en_headless(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	if nave.estres() != 0.0:
		error = "nave en reposo sin estrés"
	nave.vuelo.turbo_activo = true
	if error.is_empty() and absf(nave.estres() - float(DatosColisiones.REALISMO["estres_turbo"])) > 0.001:
		error = "el turbo da estrés leve"
	nave.vuelo.turbo_activo = false
	nave.aturdido = 0.4
	if error.is_empty() and nave.estres() < float(DatosColisiones.REALISMO["estres_aturdido"]) - 0.001:
		error = "aturdido da el mayor estrés"
	nave.aturdido = 0.0
	# Las funciones de efectos nuevas no fallan sin pantalla.
	Efectos.choque_nave(nave, &"frontal", nave.global_position, Vector3.UP, 0.6, 20)
	Efectos.liberar_nave(nave, Vector3.UP)
	Efectos.fallo_arma(nave)
	Efectos.reparacion_nave(nave)
	Efectos.pieza_nave(nave, DatosDanoZonas.MOTOR)
	Efectos.aviso_zona(nave, DatosDanoZonas.ALA_IZQ, 3)
	Efectos.emitir_restos(nave.global_position, Vector3.ZERO, 3, 0.5, Paleta.TITANIO)
	Efectos.humo_dano(nave.global_position, Vector3.ZERO, 1.0, true)
	Base.cerrar(arbol, mision)
	return error
