extends RefCounted
## Pruebas del pool de proyectiles: reutiliza ranuras, respeta la capacidad, caduca, golpea por rayo a Salud
## y el barrel roll desvía la bala al pool contrario.

const DT: float = 1.0 / 60.0
const Blanco: GDScript = preload("res://tests/blanco_prueba.gd")


func _pool(raiz: Node, capacidad: int, mascara: int, bando: int) -> PoolProyectiles:
	var pool: PoolProyectiles = PoolProyectiles.new()
	raiz.add_child(pool)
	pool.configurar(capacidad, mascara, bando, &"laser_jugador", 1.0)
	pool.set_physics_process(false)
	return pool


func test_capacidad_y_reutilizacion(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var pool: PoolProyectiles = _pool(raiz, 4, Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR)
	var error: String = ""
	for i: int in range(4):
		if pool.disparar(Vector3(0, 1000 + i, 0), Vector3(0, 0, -100), 5.0) < 0:
			error = "no cabe el disparo %d" % i
	if error.is_empty() and pool.disparar(Vector3.ZERO, Vector3.FORWARD, 5.0) != -1:
		error = "acepta más que su capacidad"
	# Caducan tras su vida (1 s) y las ranuras vuelven a estar libres.
	for i: int in range(61):
		pool.avanzar(DT, null)
	if error.is_empty() and pool.cantidad_activos() != 0:
		error = "no caducan: %d activos" % pool.cantidad_activos()
	var ranuras: Dictionary = {}
	for i: int in range(4):
		ranuras[pool.disparar(Vector3.ZERO, Vector3.FORWARD, 5.0)] = true
	if error.is_empty() and (ranuras.size() != 4 or ranuras.has(-1)):
		error = "no reutiliza las ranuras: %s" % str(ranuras.keys())
	pool.limpiar()
	if error.is_empty() and pool.cantidad_activos() != 0:
		error = "limpiar no vacía el pool"
	raiz.queue_free()
	return error


func test_golpea_por_rayo_y_desvia(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var blanco: StaticBody3D = Blanco.new()
	blanco.collision_layer = Capas.JUGADOR
	var forma: CollisionShape3D = CollisionShape3D.new()
	var esfera: SphereShape3D = SphereShape3D.new()
	esfera.radius = 2.0
	forma.shape = esfera
	blanco.add_child(forma)
	var salud: Salud = Salud.new()
	salud.configurar(100.0)
	blanco.add_child(salud)
	blanco.set("salud", salud)
	raiz.add_child(blanco)
	blanco.global_position = Vector3(0, 0, -50)
	var enemigas: PoolProyectiles = _pool(raiz, 8, Capas.BALAS_ENEMIGAS, Capas.BANDO_ENEMIGO)
	var propias: PoolProyectiles = _pool(raiz, 8, Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR)
	enemigas.reflejo = propias
	await arbol.physics_frame
	await arbol.physics_frame
	var espacio: PhysicsDirectSpaceState3D = raiz.get_world_3d().direct_space_state
	var error: String = ""
	# A 420 m/s recorre 7 m por tick: el rayo del segmento no puede saltarse el blanco.
	enemigas.disparar(Vector3.ZERO, Vector3(0, 0, -420), 12.0)
	for i: int in range(20):
		enemigas.avanzar(DT, espacio)
	if salud.vida != 88.0:
		error = "el láser no golpea por rayo: vida %f" % salud.vida
	if error.is_empty() and enemigas.cantidad_activos() != 0:
		error = "la bala sigue viva tras el impacto"
	salud.esquiva = 1.0
	salud.desvio = 1.0
	enemigas.disparar(Vector3.ZERO, Vector3(0, 0, -420), 12.0)
	for i: int in range(20):
		enemigas.avanzar(DT, espacio)
	if error.is_empty() and salud.vida != 88.0:
		error = "el barrel roll no esquiva la bala"
	if error.is_empty() and propias.cantidad_activos() != 1:
		error = "la bala del desvío perfecto no pasa al otro bando"
	elif error.is_empty() and not is_equal_approx(propias.danos[propias.activos[0]], 12.0 * salud.desvio_factor):
		error = "la bala desviada no lleva el daño reflejado"
	elif error.is_empty() and propias.velocidades[propias.activos[0]].z <= 0.0:
		error = "la bala desviada no rebota"
	raiz.queue_free()
	return error
