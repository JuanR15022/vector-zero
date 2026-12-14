extends RefCounted
## Pruebas de Fijacion (lock-on de misiles) y ArmasNave (láser gemelo con cadencia y asistencia de puntería).

const DT: float = 1.0 / 60.0


func _enemigo(raiz: Node3D, posicion: Vector3) -> Enemigo:
	var enemigo: Enemigo = EnemigoCaza.new()
	enemigo.configurar(&"caza", null, 0)
	raiz.add_child(enemigo)
	enemigo.set_physics_process(false)
	enemigo.global_position = posicion
	return enemigo


func test_fijacion(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var centrado: Enemigo = _enemigo(raiz, Vector3(0, 0, -200))
	var desviado: Enemigo = _enemigo(raiz, Vector3(20, 0, -200))
	var fuera_cono: Enemigo = _enemigo(raiz, Vector3(150, 0, -200))
	var lejos: Enemigo = _enemigo(raiz, Vector3(0, 0, -900))
	var candidatos: Array[Enemigo] = [fuera_cono, desviado, lejos, centrado]
	var fijacion: Fijacion = Fijacion.new()
	fijacion.maximo = 4
	var error: String = ""
	# Primer tick: fija el más centrado; luego uno cada 0,2 s y nunca los de fuera del cono o del alcance.
	fijacion.actualizar(DT, true, Vector3.ZERO, Vector3.FORWARD, candidatos)
	if fijacion.blancos != ([centrado] as Array[Enemigo]):
		error = "no fija primero al más centrado"
	for i: int in range(60):
		fijacion.actualizar(DT, true, Vector3.ZERO, Vector3.FORWARD, candidatos)
	if error.is_empty() and fijacion.blancos != ([centrado, desviado] as Array[Enemigo]):
		error = "fija fuera del cono o del alcance: %d" % fijacion.blancos.size()
	var lanzados: Array[Enemigo] = fijacion.actualizar(DT, false, Vector3.ZERO, Vector3.FORWARD, candidatos)
	if error.is_empty() and (lanzados.size() != 2 or not fijacion.soltado or not fijacion.blancos.is_empty()):
		error = "al soltar no devuelve los blancos"
	# Intervalo con el rasgo de la Cernícalo (x0,75) y tope de blancos.
	var rapida: Fijacion = Fijacion.new()
	rapida.intervalo_factor = 0.75
	rapida.maximo = 1
	var muchos: Array[Enemigo] = [centrado, desviado]
	rapida.actualizar(DT, true, Vector3.ZERO, Vector3.FORWARD, muchos)
	for i: int in range(30):
		rapida.actualizar(DT, true, Vector3.ZERO, Vector3.FORWARD, muchos)
	if error.is_empty() and rapida.blancos.size() != 1:
		error = "pasa del máximo de blancos"
	# Un enemigo muerto no se fija y se suelta.
	centrado.salud.recibir(Golpe.new(1000.0, Golpe.LASER))
	var otra: Fijacion = Fijacion.new()
	otra.actualizar(DT, true, Vector3.ZERO, Vector3.FORWARD, [centrado] as Array[Enemigo])
	if error.is_empty() and not otra.blancos.is_empty():
		error = "fija un enemigo muerto"
	raiz.queue_free()
	return error


func test_armas_cadencia_y_asistencia(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var pool: PoolProyectiles = PoolProyectiles.new()
	raiz.add_child(pool)
	pool.configurar(64, Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR, &"laser_jugador", 0.5)
	pool.set_physics_process(false)
	var armas: ArmasNave = ArmasNave.new()
	armas.configurar(DatosNaves.nave(&"vector"))
	var nadie: Array[Enemigo] = []
	var error: String = ""
	for i: int in range(60):
		armas.actualizar(DT, true, Transform3D.IDENTITY, Vector3.ZERO, nadie, pool, null)
	# 6,5 disparos/s: en 1 s salen 7 ráfagas (la primera en el instante 0), 2 haces cada una.
	if armas.disparos < 6 or armas.disparos > 7 or pool.cantidad_activos() != armas.disparos * 2:
		error = "cadencia mal: %d ráfagas, %d haces" % [armas.disparos, pool.cantidad_activos()]
	if error.is_empty() and not is_equal_approx(pool.danos[pool.activos[0]], 14.0):
		error = "daño del láser de la Albatros: %f" % pool.danos[pool.activos[0]]
	var en_cono: Enemigo = _enemigo(raiz, Vector3(5, 0, -150))
	var fuera: Enemigo = _enemigo(raiz, Vector3(60, 0, -150))
	var candidatos: Array[Enemigo] = [fuera, en_cono]
	if error.is_empty() and armas.elegir_asistido(Vector3.ZERO, Vector3.FORWARD, candidatos) != en_cono:
		error = "la asistencia no elige al enemigo dentro del cono"
	if error.is_empty() and armas.elegir_asistido(Vector3.ZERO, Vector3.FORWARD, [fuera] as Array[Enemigo]) != null:
		error = "la asistencia curva hacia un enemigo fuera del cono"
	raiz.queue_free()
	return error
