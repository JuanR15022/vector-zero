extends RefCounted
## Pruebas del sistema de efectos y pools:
## - Trauma agrega y decae a 0.
## - Límites por preset (bajo / medio / alto) respetan GDD §13.1.
## - Pools fijos (explosiones, EfectosMundo, números flotantes) no crecen tras 500 explosiones.
## - En headless todo es no-op seguro y Engine.time_scale nunca queda alterado.
## - Pulido de pantalla: el destello tiene tope y es corto; la viñeta de daño se apaga en ~0,6 s, crece con el casco
##   bajo y es 0 sin daño.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_trauma_agrega_y_decae(_arbol: SceneTree) -> String:
	Efectos.trauma = 0.0
	Efectos.agregar_trauma(0.4)
	Efectos.agregar_trauma(0.9)
	if not is_equal_approx(Efectos.trauma, 1.0):
		return "trauma no se clampa a 1.0 (%.2f)" % Efectos.trauma
	Efectos._process(0.25)
	if Efectos.trauma >= 1.0 or Efectos.trauma <= 0.0:
		return "trauma no decae correctamente (%.2f)" % Efectos.trauma
	Efectos._process(1.0)
	if not is_equal_approx(Efectos.trauma, 0.0):
		return "trauma no llega a 0.0 (%.2f)" % Efectos.trauma
	return ""


func test_limites_por_preset(_arbol: SceneTree) -> String:
	var bajo: Dictionary = Efectos.limites_preset(&"bajo")
	var medio: Dictionary = Efectos.limites_preset(&"medio")
	var alto: Dictionary = Efectos.limites_preset(&"alto")
	if int(bajo["luces_max"]) != 4 or int(medio["luces_max"]) != 10 or int(alto["luces_max"]) != 20:
		return "luces_max por preset no coincide con GDD §13.1"
	if bool(bajo["motion_blur"]) or not bool(medio["motion_blur"]) or not bool(alto["motion_blur"]):
		return "motion_blur por preset incorrecto"
	if int(bajo["escombros_max"]) >= int(medio["escombros_max"]) or int(medio["escombros_max"]) >= int(alto["escombros_max"]):
		return "escombros_max no escala por preset"
	if int(bajo["explosiones_max"]) >= int(medio["explosiones_max"]) or int(medio["explosiones_max"]) >= int(alto["explosiones_max"]):
		return "explosiones_max no escala por preset"
	if Efectos.limites_preset(&"ultra") != alto:
		return "Ultra debe conservar el presupuesto de efectos del preset alto"
	return ""


func test_pools_no_crecen_tras_500_explosiones(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var exp_hijos_ini: int = mision.explosiones.get_child_count()
	var mundo: EfectosMundo = Efectos.mundo
	var mundo_hijos_ini: int = mundo.get_child_count() if is_instance_valid(mundo) else 0
	var fuego_ini: int = mundo.capacidad_fuego() if is_instance_valid(mundo) else 0
	var flot_ini: int = Efectos.flotantes.size()
	var tamanos: Array[StringName] = [&"pequena", &"mediana", &"grande", &"jefe"]

	for i: int in range(500):
		var pos: Vector3 = Vector3(float(i % 20) * 5.0, 10.0, -float(i) * 0.5)
		mision.explosiones.crear_tipo(pos, tamanos[i % tamanos.size()])
		Efectos.numero_puntaje(pos, 150, i % 25)
		if i % 10 == 0:
			Efectos.detonacion_emp(pos, 38.0)
			Efectos.recogida(pos, Paleta.CIAN_PULSO, i % 20 == 0)

	if is_instance_valid(mundo):
		mundo._process(0.05)
	Efectos._process(0.05)

	var error: String = ""
	if mision.explosiones.get_child_count() != exp_hijos_ini:
		error = "pool Explosiones creció: %d -> %d" % [exp_hijos_ini, mision.explosiones.get_child_count()]
	elif Efectos.flotantes.size() != flot_ini or flot_ini != Efectos.MAX_FLOTANTES:
		error = "pool flotantes creció: %d -> %d" % [flot_ini, Efectos.flotantes.size()]
	elif Efectos.es_headless():
		if is_instance_valid(mundo) or is_instance_valid(Efectos.fx_nave) or mision.nave.estela != null or exp_hijos_ini != 0:
			error = "la misión reservó nodos de efectos en headless"
	elif fuego_ini <= 0 or mundo.capacidad_fuego() != fuego_ini or mundo.get_child_count() != mundo_hijos_ini:
		error = "el pool gráfico de explosiones no conservó su capacidad"
	elif mundo.llamas_activas() != fuego_ini:
		error = "la ráfaga no reutilizó todas las llamas del pool (%d de %d)" % [mundo.llamas_activas(), fuego_ini]
	else:
		mundo._process(3.0)
		if mundo.llamas_activas() != 0:
			error = "quedaron %d llamas vivas al expirar" % mundo.llamas_activas()

	Base.cerrar(arbol, mision)
	return error


func test_estela_responde_al_empuje(_arbol: SceneTree) -> String:
	var crucero: Vector3 = EstelaMotor.perfil_empuje(0.0, false, false)
	var acelera: Vector3 = EstelaMotor.perfil_empuje(0.4, false, false)
	var turbo_inicio: Vector3 = EstelaMotor.perfil_empuje(0.0, true, false)
	var turbo: Vector3 = EstelaMotor.perfil_empuje(1.0, true, false)
	var freno: Vector3 = EstelaMotor.perfil_empuje(0.0, false, true)
	for eje: int in range(3):
		if not (freno[eje] < crucero[eje] and crucero[eje] < acelera[eje] and
				crucero[eje] < turbo_inicio[eje] and turbo_inicio[eje] < turbo[eje]):
			return "largo, ancho y brillo deben responder a velocidad, freno y turbo"
	return ""


func test_headless_noop_y_hitstop_seguro(_arbol: SceneTree) -> String:
	if not Efectos.es_headless():
		return ""
	var prev_mision: Mision = Efectos.mision_actual if is_instance_valid(Efectos.mision_actual) else null
	var prev_mundo: EfectosMundo = Efectos.mundo if is_instance_valid(Efectos.mundo) else null
	var prev_fx: FxNave = Efectos.fx_nave if is_instance_valid(Efectos.fx_nave) else null
	Efectos.mision_actual = null
	Efectos.mundo = null
	Efectos.fx_nave = null

	Efectos.hit_stop(0.08)
	Efectos.camara_lenta(0.3, 0.5)
	if not is_equal_approx(Engine.time_scale, 1.0):
		return "Engine.time_scale cambió en headless/bot: %.2f" % Engine.time_scale

	Efectos.disparo_laser(Transform3D.IDENTITY, 2, 1.1, DatosArmas.LASER_NIVELES[0])
	Efectos.lanzar_misil(Vector3.ZERO, Basis.IDENTITY)
	Efectos.desvio_perfecto(Vector3.ZERO)
	Efectos.impacto_proyectil(Vector3.ZERO, null, 0.0)
	Efectos.abrir_contenedor(Vector3.ZERO)
	Efectos.secreto(Vector3.ZERO)
	Efectos.rescate_aliado(Vector3.ZERO)
	Efectos.explosion(Vector3.ZERO, 8.0)

	Efectos.mision_actual = prev_mision
	Efectos.mundo = prev_mundo
	Efectos.fx_nave = prev_fx
	return ""


func test_destello_corto_y_vineta_se_apaga(_arbol: SceneTree) -> String:
	var previo_alfa: float = Efectos.destello_alfa
	# El tope y la caída se prueban sobre el estado (en headless destello_pantalla no hace nada a propósito).
	Efectos.destello_alfa = 0.0
	Efectos.destello_pantalla(Color.WHITE, 2.0, 5.0)
	if Efectos.es_headless():
		if Efectos.destello_alfa != 0.0:
			return "destello_pantalla debe ser no-op en headless"
	elif Efectos.destello_alfa > Efectos.DESTELLO_MAX + 0.001:
		return "el destello supera su tope (%.2f)" % Efectos.destello_alfa
	Efectos.destello_alfa = previo_alfa
	Efectos.vineta_dano = 1.0
	Efectos._process(0.3)
	if Efectos.vineta_dano <= 0.0 or Efectos.vineta_dano >= 1.0:
		return "la viñeta debe ir cayendo (%.2f a los 0,3 s)" % Efectos.vineta_dano
	Efectos._process(0.35)
	if Efectos.vineta_dano > 0.0:
		return "la viñeta debe apagarse en ~0,6 s (queda %.2f)" % Efectos.vineta_dano
	return ""


func test_intensidad_vineta(_arbol: SceneTree) -> String:
	if VinetaDano.intensidad(0.0, 1.0, 0.0) != 0.0:
		return "sin daño y con casco lleno la viñeta debe ser 0"
	if not is_equal_approx(VinetaDano.intensidad(0.7, 1.0, 0.0), 0.7):
		return "la viñeta debe seguir al daño reciente"
	var poco: float = VinetaDano.intensidad(0.0, 0.2, 0.0)
	var casi_nada: float = VinetaDano.intensidad(0.0, 0.02, 0.0)
	if poco <= 0.0 or casi_nada <= poco or casi_nada > 0.5:
		return "con casco bajo la viñeta debe crecer al bajar el casco sin tapar la pantalla (%.2f, %.2f)" % [poco, casi_nada]
	if VinetaDano.intensidad(3.0, 0.0, 1.0) > 1.0:
		return "la viñeta no se clampa a 1"
	return ""


func test_brillo_laser_noop_en_headless(_arbol: SceneTree) -> String:
	var nodo: Node3D = Node3D.new()
	var dibujo: MeshInstance3D = MeshInstance3D.new()
	nodo.add_child(dibujo)
	var puesto: bool = BrilloLaser.aplicar(nodo, &"bala")
	var error: String = ""
	if Efectos.es_headless() and (puesto or dibujo.material_overlay != null):
		error = "BrilloLaser no debe tocar nada en headless"
	elif not Efectos.es_headless() and (not puesto or dibujo.material_overlay != BrilloLaser.material(&"bala")):
		error = "BrilloLaser no puso el halo en la geometría del haz"
	nodo.free()
	return error


## Patrón de la revisión final: las ranuras de pool de EfectosMundo (luces, ondas, avisos, saltos, haces, nave en
## caída) se colocan de golpe y se animan en _process: sin interpolación física, o se ven viajar desde su sitio anterior.
func test_pools_fx_sin_interpolacion(_arbol: SceneTree) -> String:
	var mundo: EfectosMundo = EfectosMundo.new()
	mundo._crear_luces(2)
	mundo._crear_ondas(2)
	mundo._crear_auxiliares()
	var error: String = ""
	var revisados: int = 0
	for hijo: Node in mundo.get_children():
		if hijo is VisualInstance3D:
			revisados += 1
			if hijo.physics_interpolation_mode != Node.PHYSICS_INTERPOLATION_MODE_OFF:
				error = "%s del pool de efectos se interpola" % hijo.get_class()
				break
	if error.is_empty() and revisados < 6:
		error = "no se crearon las ranuras del pool (%d)" % revisados
	mundo.free()
	return error
