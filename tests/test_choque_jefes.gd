extends RefCounted
## v1.5 · Colisiones jugables con TODOS los jefes (B-059): la nave ya no atraviesa su casco ni sus partes, llegue a la
## velocidad y con el ángulo que llegue; un jefe que se le echa encima (embestida, giro) la empuja en vez de pasarle por
## dentro; no se queda trabada contra el casco; los disparos siguen llegando a las partes; los enemigos lo esquivan.
## Física real (como tests/test_colisiones.gd), con el jefe quieto o movido a mano.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const PASO: float = 1.0 / 60.0
const JEFES: Array[StringName] = [&"jefe_j1", &"jefe_j2", &"jefe_j3", &"jefe_j4", &"jefe_j5", &"jefe_j6"]
const DIRECCIONES: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1),
	Vector3(0, 0, -1), Vector3(0.6, 0.5, 0.62), Vector3(-0.7, -0.3, 0.65)]
## Crucero, turbo, y dos velocidades que ninguna nave alcanza (margen contra el túnel físico).
const VELOCIDADES: Array[float] = [30.0, 95.0, 160.0, 260.0]


## Misión con el jefe montado, quieto (sin su tick) y sin ataques; la nave lista para moverla a mano.
func _montar(arbol: SceneTree, id: StringName) -> Mision:
	var mision: Mision = Base.crear_mision(arbol, id)
	var jefe: Jefe = mision.jefe
	if jefe != null:
		jefe.set_physics_process(false)
		for parte: ParteJefe in jefe.partes:
			parte.set_physics_process(false)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	nave.limites = null
	nave.carril = null
	nave.salud.inmortal = true
	await arbol.physics_frame
	await arbol.physics_frame
	return mision


## ¿El centro de la nave está metido en el casco del jefe? (consulta de punto contra la capa del casco)
func _dentro_del_casco(mision: Mision, punto: Vector3) -> bool:
	var consulta: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	consulta.position = punto
	consulta.collision_mask = Capas.CASCO_JEFE
	return not mision.get_world_3d().direct_space_state.intersect_point(consulta, 1).is_empty()


func _colocar(nave: Nave, donde: Vector3, hacia: Vector3, rapidez: float) -> void:
	var orientacion: Basis = Util3D.mirando(hacia)
	nave.global_position = donde
	nave.vuelo.reiniciar(orientacion, Vuelo.LIBRE)
	nave.vuelo.velocidad = rapidez
	nave.global_basis = orientacion
	nave.ultimo_seguro = donde
	nave.rebote_vel = Vector3.ZERO
	nave.aturdido = 0.0
	nave.choques = 0
	nave.reset_physics_interpolation()


func test_todos_los_jefes_tienen_casco_solido(arbol: SceneTree) -> String:
	var error: String = ""
	for id: StringName in JEFES:
		var mision: Mision = await _montar(arbol, id)
		var jefe: Jefe = mision.jefe
		if jefe == null or jefe.casco == null or jefe.casco.get_child_count() < 1:
			error = "%s no tiene casco físico" % id
		elif jefe.casco.collision_layer != Capas.CASCO_JEFE or jefe._radio_casco < 4.0:
			error = "%s: casco en otra capa o sin tamaño (%s)" % [id, jefe._radio_casco]
		elif mision.nave.collision_mask & Capas.CASCO_JEFE == 0 or mision.nave.collision_mask & Capas.PARTES_JEFE == 0:
			error = "la nave no choca con el casco o las partes de los jefes"
		elif Capas.BALAS_JUGADOR & Capas.CASCO_JEFE != 0:
			error = "los disparos del jugador no deben pararse en el casco (solo cuentan las partes)"
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			break
	return error


func test_la_nave_no_atraviesa_ningun_jefe(arbol: SceneTree) -> String:
	var error: String = ""
	for id: StringName in JEFES:
		var mision: Mision = await _montar(arbol, id)
		var jefe: Jefe = mision.jefe
		var nave: Nave = mision.nave
		var centro: Vector3 = jefe.casco.global_position
		for dir_cruda: Vector3 in DIRECCIONES:
			var dir: Vector3 = dir_cruda.normalized()
			for rapidez: float in VELOCIDADES:
				_colocar(nave, centro + dir * (jefe._radio_casco + 40.0), -dir, rapidez)
				var dentro: bool = false
				var ticks: int = int(ceilf((jefe._radio_casco + 40.0) / (rapidez * PASO))) + 90
				for i: int in range(ticks):
					# Un piloto que insiste: cada tick vuelve a apuntar al centro del jefe a esa velocidad.
					nave.vuelo.orientacion = Util3D.mirando(centro - nave.global_position)
					nave.vuelo.velocidad = rapidez
					nave._physics_process(PASO)
					# Ni un solo tick con el centro de la nave metido en el casco (un túnel físico pasaría por ahí).
					if _dentro_del_casco(mision, nave.global_position):
						dentro = true
						break
				if dentro:
					error = "%s: la nave se metió en el casco desde %s a %d m/s" % [id, dir.snappedf(0.01), int(rapidez)]
				elif nave.choques < 1:
					error = "%s: desde %s a %d m/s no llegó a chocar" % [id, dir.snappedf(0.01), int(rapidez)]
				elif int(mision.eventos[&"dentro_geometria"]) != 0:
					error = "%s: la nave quedó dentro del casco (desde %s a %d m/s)" % [id, dir.snappedf(0.01), int(rapidez)]
				if not error.is_empty():
					break
			if not error.is_empty():
				break
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			break
	return error


func test_choque_con_dano_y_rebote_segun_la_velocidad(arbol: SceneTree) -> String:
	var mision: Mision = await _montar(arbol, &"jefe_j1")
	var jefe: Jefe = mision.jefe
	var nave: Nave = mision.nave
	nave.salud.inmortal = false
	var centro: Vector3 = jefe.casco.global_position
	var dir: Vector3 = Vector3(1, 0, 0)
	var error: String = ""
	var danos: Array[float] = []
	for rapidez: float in [20.0, 95.0]:
		nave.salud.vida = nave.salud.vida_max
		nave.salud.escudo = nave.salud.escudo_max
		_colocar(nave, centro + dir * (jefe._radio_casco + 30.0), -dir, rapidez)
		nave._raspado = 0.0
		nave._frontal_espera = 0.0
		var antes: float = nave.salud.vida + nave.salud.escudo
		var alejandose: bool = false
		for i: int in range(200):
			nave.vuelo.velocidad = rapidez if nave.choques == 0 else nave.vuelo.velocidad
			nave._physics_process(PASO)
			if nave.choques > 0 and nave.velocidad_mundo.dot(dir) > 0.5:
				alejandose = true
				break
		danos.append(antes - (nave.salud.vida + nave.salud.escudo))
		if nave.choques < 1:
			error = "a %d m/s no chocó con el casco" % int(rapidez)
		elif rapidez > 90.0 and not alejandose:
			error = "tras el golpe frontal contra el casco la nave no rebota hacia fuera"
		if not error.is_empty():
			break
	if error.is_empty() and (danos[0] <= 0.0 or danos[1] <= danos[0]):
		error = "el choque con el jefe debe hacer daño, y más a más velocidad (%s)" % str(danos)
	if error.is_empty() and not nave.activa:
		error = "un choque con el jefe no debe matar de un toque a una nave sana en Normal"
	Base.cerrar(arbol, mision)
	return error


func test_el_jefe_que_embiste_empuja_a_la_nave(arbol: SceneTree) -> String:
	var error: String = ""
	for id: StringName in JEFES:
		var mision: Mision = await _montar(arbol, id)
		var jefe: Jefe = mision.jefe
		var nave: Nave = mision.nave
		for rapidez: float in [45.0, 140.0, 320.0]:
			var dir: Vector3 = Vector3(0.0, 0.0, -1.0)
			var inicio: Vector3 = jefe.global_position
			# Nave quieta delante del jefe, en su camino.
			_colocar(nave, jefe.casco.global_position + dir * (jefe._radio_casco + 30.0), -dir, 0.0)
			nave.velocidad_mundo = Vector3.ZERO
			jefe._choque_espera = 0.0
			var recorrido: float = 0.0
			var total: float = jefe._radio_casco * 2.0 + 60.0
			var dentro: bool = false
			while recorrido < total:
				var mov: Vector3 = dir * rapidez * PASO
				jefe.global_position += mov
				jefe.velocidad_mundo = dir * rapidez
				jefe.force_update_transform()
				jefe.casco.force_update_transform()
				await arbol.physics_frame
				jefe._separar_nave(nave, mov, PASO)
				recorrido += rapidez * PASO
				# Ni un tick con la nave metida en el casco, ni por detrás del centro del jefe (le habría pasado por dentro).
				if _dentro_del_casco(mision, nave.global_position) or (nave.global_position - jefe.casco.global_position).dot(dir) < 0.0:
					dentro = true
					break
			if dentro:
				error = "%s embistiendo a %d m/s le pasó por dentro a la nave" % [id, int(rapidez)]
			elif nave.global_position.distance_to(jefe.casco.global_position + dir * (jefe._radio_casco + 30.0) - dir * total) < 1.0 \
					or (nave.global_position - inicio).dot(dir) < jefe._radio_casco * 0.5:
				error = "%s embistiendo a %d m/s no empujó a la nave" % [id, int(rapidez)]
			elif nave.choques < 1:
				error = "%s embistiendo a %d m/s no le dio ningún golpe a la nave" % [id, int(rapidez)]
			jefe.global_position = inicio
			jefe.force_update_transform()
			await arbol.physics_frame
			if not error.is_empty():
				break
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			break
	return error


func test_no_se_queda_trabada_contra_el_casco(arbol: SceneTree) -> String:
	var error: String = ""
	for id: StringName in [&"jefe_j1", &"jefe_j3", &"jefe_j6"]:
		var mision: Mision = await _montar(arbol, id)
		var jefe: Jefe = mision.jefe
		var nave: Nave = mision.nave
		var centro: Vector3 = jefe.casco.global_position
		var dir: Vector3 = Vector3(0.3, 0.2, 1.0).normalized()
		_colocar(nave, centro + dir * (jefe._radio_casco + 20.0), -dir, 40.0)
		var liberada: bool = false
		for i: int in range(300):
			# Insiste contra el casco: cada tick vuelve a apuntarle con velocidad.
			nave.vuelo.orientacion = Util3D.mirando(centro - nave.global_position)
			nave.vuelo.velocidad = maxf(nave.vuelo.velocidad, 30.0)
			nave._physics_process(PASO)
			liberada = liberada or nave.liberaciones > 0
			if (nave.global_position - centro).dot(dir) < 0.0:
				error = "%s: insistiendo contra el casco acabó atravesándolo" % id
				break
		if error.is_empty() and not liberada:
			error = "%s: la nave quedó trabada contra el casco y no se liberó sola" % id
		if error.is_empty() and int(mision.eventos[&"dentro_geometria"]) != 0:
			error = "%s: la nave quedó dentro del casco" % id
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			break
	return error


func test_los_disparos_llegan_a_las_partes(arbol: SceneTree) -> String:
	var error: String = ""
	for id: StringName in JEFES:
		var mision: Mision = await _montar(arbol, id)
		var jefe: Jefe = mision.jefe
		var espacio: PhysicsDirectSpaceState3D = mision.get_world_3d().direct_space_state
		for parte: ParteJefe in jefe.partes:
			if parte.es_nucleo:
				continue
			# Desde fuera de frente a la parte, desde el otro lado del jefe (el casco no para los disparos) y desde los ejes;
			# solo cuentan los sitios sin mundo (pilares, rocas) entre medias: ahí el disparo TIENE que llegar.
			var fuera: Vector3 = (parte.global_position - jefe.casco.global_position).normalized()
			var origenes: Array[Vector3] = [parte.global_position + fuera * 90.0, parte.global_position - fuera * (jefe._radio_casco * 2.0 + 60.0)]
			for eje: Vector3 in DIRECCIONES:
				origenes.append(parte.global_position + eje.normalized() * 70.0)
			var despejados: int = 0
			for origen: Vector3 in origenes:
				var rayo: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origen, parte.global_position, Capas.MUNDO)
				if not espacio.intersect_ray(rayo).is_empty():
					continue
				# Otra parte del jefe por delante también lo para (es correcto): solo vale si esta es la primera.
				var rayo_partes: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origen, parte.global_position,
					Capas.PARTES_JEFE | Capas.ENEMIGOS)
				var primero: Dictionary = espacio.intersect_ray(rayo_partes)
				if primero.is_empty() or primero["collider"] != parte:
					continue
				despejados += 1
				for rapidez: float in [220.0, 1400.0]:
					var antes: float = parte.salud.vida
					parte.salud.iframes = 0.0
					mision.pool_jugador.limpiar()
					mision.pool_jugador.disparar(origen, (parte.global_position - origen).normalized() * rapidez, 5.0, mision.nave)
					for i: int in range(120):
						mision.pool_jugador.avanzar(PASO, espacio)
						if parte.salud.vida < antes or mision.pool_jugador.cantidad_activos() == 0:
							break
					if parte.salud.vida >= antes:
						error = "%s: un disparo a %d m/s no llegó a la parte %s" % [id, int(rapidez), parte.id_parte]
						break
				if not error.is_empty():
					break
			if error.is_empty() and despejados < 1:
				error = "%s: la parte %s no tiene ningún ángulo de tiro despejado" % [id, parte.id_parte]
			if not error.is_empty():
				break
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			break
	return error


func test_los_enemigos_esquivan_el_casco(arbol: SceneTree) -> String:
	var mision: Mision = await _montar(arbol, &"jefe_j1")
	var jefe: Jefe = mision.jefe
	var centro: Vector3 = jefe.casco.global_position
	var lado: Vector3 = jefe.global_basis.x
	var donde: Vector3 = centro + lado * (jefe._radio_casco * 0.5 + 25.0)
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Util3D.mirando(-lado), donde), mision.tramo)
	caza.set_physics_process(false)
	await arbol.physics_frame
	var error: String = ""
	if caza.evasion(-lado) == Vector3.ZERO and caza.sondear(-lado, 80.0) == Vector3.ZERO:
		error = "un caza que va de frente al casco del jefe no lo ve como obstáculo"
	elif caza.sondear(lado, 80.0) != Vector3.ZERO:
		error = "el caza ve un obstáculo donde no hay nada"
	Base.cerrar(arbol, mision)
	return error
