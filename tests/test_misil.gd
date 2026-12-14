extends RefCounted
## Pruebas de Misil / PoolMisiles (B-001): la proximidad no se salta con blancos rápidos, el misil choca con otros
## enemigos en su trayectoria (impacto directo a lo que tocó) y el barrel roll lo deja pasar. Pool: reutiliza nodos.

const DT: float = 1.0 / 60.0
const Blanco: GDScript = preload("res://tests/blanco_prueba.gd")
const DATOS: Dictionary = {"dano": 10.0, "velocidad": 155.0, "giro": 0.0, "vida": 4.0, "proximidad": 4.0}


## Cuenta los reinicios de interpolación física que recibe (NOTIFICATION_RESET_PHYSICS_INTERPOLATION).
class MisilEspia extends Misil:
	var reinicios: int = 0

	func _notification(que: int) -> void:
		if que == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
			reinicios += 1


class BombaEspia extends BombaEmp:
	var reinicios: int = 0

	func _notification(que: int) -> void:
		if que == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
			reinicios += 1


func _blanco(raiz: Node3D, posicion: Vector3, con_forma: bool) -> StaticBody3D:
	var blanco: StaticBody3D = Blanco.new()
	blanco.collision_layer = Capas.ENEMIGOS if con_forma else 0
	if con_forma:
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
	blanco.global_position = posicion
	return blanco


func test_proximidad_contra_blanco_rapido(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var error: String = ""
	# Kamikaze cargando (243 m/s) de frente contra un misil a 155 m/s, a 3,5 m del eje: cierran 6,6 m por tick, más
	# que la cuerda de la esfera de 4 m. Se prueban varias fases de llegada.
	for fase: int in range(12):
		var misil: Misil = Misil.new()
		raiz.add_child(misil)
		misil.set_physics_process(false)
		var blanco: StaticBody3D = _blanco(raiz, Vector3(3.5, 0, -100.0 - float(fase) * 0.55), false)
		blanco.set("velocidad_mundo", Vector3(0, 0, 243.0))
		var detonaciones: Array[Vector3] = []
		misil.detonado.connect(func(_m: Misil, donde: Vector3) -> void: detonaciones.append(donde))
		misil.lanzar(Vector3.ZERO, Vector3.FORWARD, blanco, DATOS, null)
		for tick: int in range(60):
			blanco.global_position += Vector3(0, 0, 243.0) * DT
			misil._physics_process(DT)
			if not detonaciones.is_empty():
				break
		if detonaciones.is_empty():
			error = "fase %d: el misil se salta al blanco rápido" % fase
			break
		if detonaciones[0].distance_to(blanco.global_position) > float(DATOS["proximidad"]) + 0.01:
			error = "fase %d: detona lejos del blanco" % fase
			break
	raiz.queue_free()
	return error


func test_choca_con_otros_y_esquiva(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var en_medio: StaticBody3D = _blanco(raiz, Vector3(0, 0, -30), true)
	var lejano: StaticBody3D = _blanco(raiz, Vector3(0, 0, -200), false)
	await arbol.physics_frame
	await arbol.physics_frame
	var pool: PoolMisiles = PoolMisiles.new()
	raiz.add_child(pool)
	pool.configurar(2, Capas.BANDO_JUGADOR, Capas.BALAS_JUGADOR)
	for misil: Misil in pool.misiles:
		misil.set_physics_process(false)
	var tocados: Array[Object] = []
	var lugares: Array[Vector3] = []
	pool.detonado.connect(func(m: Misil, donde: Vector3) -> void:
		tocados.append(m.tocado)
		lugares.append(donde))
	var primero: Misil = pool.lanzar(Vector3.ZERO, Vector3.FORWARD, lejano, DATOS, null)
	for tick: int in range(40):
		primero._physics_process(DT)
	var error: String = ""
	if tocados.size() != 1 or tocados[0] != en_medio:
		error = "el misil atraviesa al enemigo del medio: %s" % str(tocados)
	elif lugares[0].z < -30.0:
		error = "detona detrás del enemigo del medio"
	if error.is_empty() and primero.activo:
		error = "el misil sigue activo tras detonar"
	# Con barrel roll (esquiva) el del medio lo deja pasar y el misil sigue hasta su blanco.
	(en_medio.get("salud") as Salud).esquiva = 10.0
	var segundo: Misil = pool.lanzar(Vector3.ZERO, Vector3.FORWARD, lejano, DATOS, null)
	if error.is_empty() and segundo != primero:
		error = "el pool no reutiliza el misil libre"
	for tick: int in range(120):
		if segundo.activo:
			segundo._physics_process(DT)
	if error.is_empty() and (tocados.size() != 2 or tocados[1] != null or lugares[1].distance_to(lejano.global_position) > 4.01):
		error = "el misil no esquiva o no llega a su blanco: %s" % str(lugares)
	if error.is_empty() and pool.vivos() != 0:
		error = "quedan misiles vivos"
	raiz.queue_free()
	return error


## Revisión final (P3): un misil del pool (y la bomba EMP, que también se reutiliza) reinicia la interpolación física al
## lanzarse; si no, con ventana se veía un frame viajando desde donde detonó la vez anterior.
func test_reutilizar_reinicia_interpolacion(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var misil: MisilEspia = MisilEspia.new()
	raiz.add_child(misil)
	misil.set_physics_process(false)
	var bomba: BombaEspia = BombaEspia.new()
	raiz.add_child(bomba)
	bomba.set_physics_process(false)
	await arbol.physics_frame
	var error: String = ""
	if not arbol.is_physics_interpolation_enabled():
		error = "la interpolación física del proyecto está apagada (la prueba no mide nada)"
	misil.lanzar(Vector3(500, 0, 0), Vector3.FORWARD, null, DATOS, null)
	misil.apagar()
	var antes: int = misil.reinicios
	misil.lanzar(Vector3.ZERO, Vector3.FORWARD, null, DATOS, null)
	if error.is_empty() and misil.reinicios <= antes:
		error = "el misil reutilizado no reinicia la interpolación al lanzarse"
	var antes_b: int = bomba.reinicios
	bomba.lanzar(Vector3(0, 0, -10), Vector3.FORWARD, null, null)
	if error.is_empty() and bomba.reinicios <= antes_b:
		error = "la bomba EMP reutilizada no reinicia la interpolación al lanzarse"
	raiz.queue_free()
	await arbol.process_frame
	return error
