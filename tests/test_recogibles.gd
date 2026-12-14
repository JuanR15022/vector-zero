extends RefCounted
## Pruebas de los recogibles de misión (GDD §3.2), el equipo temporal de la nave, la cápsula en el mundo y la onda del
## barrel roll de la Bastión (GDD §4).

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_sobrecarga_sube_y_llena(_arbol: SceneTree) -> String:
	var equipo: EquipoNave = EquipoNave.new(DatosNaves.nave(&"vector"))
	if equipo.laser != 0 or equipo.emp != int(DatosArmas.EMP["iniciales"]):
		return "estado inicial incorrecto"
	equipo.aplicar(&"sobrecarga")
	if equipo.laser != 1 or equipo.laser_restante <= 0.0:
		return "la sobrecarga no sube a Reforzado con duración"
	equipo.aplicar(&"sobrecarga")
	var efecto: Dictionary = equipo.aplicar(&"sobrecarga")
	if equipo.laser != EquipoNave.laser_max():
		return "no llega a Hiperplasma"
	if int(efecto["puntos"]) != 500 or not is_equal_approx(float(efecto["escudo_fraccion"]), 0.35):
		return "en Hiper no da +500 y 35 %% de escudo: %s" % str(efecto)
	return ""


func test_laser_caduca_y_baja_con_casco(_arbol: SceneTree) -> String:
	var equipo: EquipoNave = EquipoNave.new(DatosNaves.nave(&"vector"))
	equipo.aplicar(&"hiperplasma")
	if equipo.laser != 2:
		return "el hiperplasma no va directo al escalón 2"
	equipo.golpe_casco()
	if equipo.laser != 1:
		return "el daño al casco no baja un escalón"
	equipo.avanzar(float(DatosArmas.LASER_NIVELES[1]["duracion"]) + 0.1)
	if equipo.laser != 0:
		return "el Reforzado no caduca"
	equipo.golpe_casco()
	if equipo.laser != 0:
		return "baja por debajo de la base"
	return ""


func test_emp_limite_y_enfriamiento(_arbol: SceneTree) -> String:
	var equipo: EquipoNave = EquipoNave.new(DatosNaves.nave(&"cernicalo"))
	equipo.aplicar(&"emp")
	if equipo.emp != 2:
		return "la carga EMP no suma"
	var efecto: Dictionary = equipo.aplicar(&"emp")
	if equipo.emp != 2 or int(efecto["puntos"]) != 600:
		return "lleno no da +600 o pasa del máximo de la nave"
	if not equipo.usar_emp() or equipo.usar_emp():
		return "el enfriamiento no frena la segunda bomba"
	equipo.avanzar(float(DatosArmas.EMP["enfriamiento"]) + 0.1)
	if not equipo.usar_emp() or equipo.emp != 0 or equipo.usar_emp():
		return "las cargas no se gastan bien"
	return ""


func test_capsula_en_mision_repara_y_se_recoge(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	nave.salud.vida = 40.0
	nave.salud.escudo = 0.0
	nave.misiles = 0
	var lejos: Vector3 = Base.lejos(mision, 0)
	var capsula: Recogible = mision.soltar_recogible(&"reparacion", lejos)
	if mision.soltar_recogible(&"no_existe", lejos) != null:
		error = "suelta un tipo que no existe"
	mision._avanzar_recogibles(0.1, nave.global_position)
	if error.is_empty() and (capsula.recogido or not mision.recogibles.has(capsula)):
		error = "se recoge desde lejos"
	var iman: Vector3 = nave.global_position + Vector3(0, 0, -50.0)
	capsula.global_position = iman
	mision._avanzar_recogibles(0.1, nave.global_position)
	if error.is_empty() and capsula.global_position.distance_to(nave.global_position) >= 50.0:
		error = "el imán no acerca la cápsula"
	capsula.global_position = nave.global_position + Vector3(0, 0, -2.0)
	mision._avanzar_recogibles(0.1, nave.global_position)
	if error.is_empty() and (not is_equal_approx(nave.salud.vida, 70.0) or not is_equal_approx(nave.salud.escudo, 50.0)):
		error = "la reparación no da +30 de casco y +50 de escudo (%.0f / %.0f)" % [nave.salud.vida, nave.salud.escudo]
	if error.is_empty() and (not mision.recogibles.is_empty() or mision.recogidos != (["reparacion"] as Array[String])):
		error = "la cápsula no se retira al recogerla"
	mision.soltar_recogible(&"misiles", nave.global_position)
	mision._avanzar_recogibles(0.1, nave.global_position)
	if error.is_empty() and nave.misiles != int(nave.datos["misiles_cargador"]):
		error = "la caja de misiles no llena el cargador"
	var estado: Dictionary = nave.estado_equipo()
	if error.is_empty() and (int(estado["emp_max"]) != 3 or String(estado["laser_clave"]) != "HUD_LASER_BASE"):
		error = "estado del equipo para el HUD incorrecto: %s" % str(estado)
	Base.cerrar(arbol, mision)
	return error


func test_secreto_suelta_su_recogible(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var donde: Vector3 = Base.lejos(mision, 1)
	mision.secreto_encontrado(&"caja_x", {"recogible": &"emp", "posicion": donde})
	mision.secreto_encontrado(&"caja_x", {"recogible": &"emp", "posicion": donde})
	var error: String = ""
	if mision.recogibles.size() != 1 or mision.recogibles[0].tipo != &"emp" \
			or mision.recogibles[0].global_position.distance_to(donde) > 0.01:
		error = "el secreto no suelta una cápsula (y solo una) en su sitio"
	Base.cerrar(arbol, mision)
	return error


func test_onda_de_la_bastion(arbol: SceneTree) -> String:
	Juego.nave_elegida = &"vector"
	var mision: Mision = Base.crear_mision(arbol)
	var error: String = ""
	var cerca: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, mision.nave.global_position + Vector3(0, 400, 0)), 0)
	mision.nave.global_position = cerca.global_position + Vector3(8.0, 0, 0)
	if mision.nave.onda_barrel() != 0:
		error = "la Albatros también emite la onda"
	# Misma nave con los datos de la Bastión.
	mision.nave.datos = DatosNaves.nave(&"bastion")
	var vida: float = cerca.salud.vida
	if error.is_empty() and mision.nave.onda_barrel() != 1:
		error = "la onda no toca al enemigo a 8 m"
	if error.is_empty() and not is_equal_approx(vida - cerca.salud.vida, 25.0):
		error = "la onda no hace 25 de daño (%.1f)" % (vida - cerca.salud.vida)
	mision.nave.global_position = cerca.global_position + Vector3(40.0, 0, 0)
	if error.is_empty() and mision.nave.onda_barrel() != 0:
		error = "la onda llega a 40 m"
	Base.cerrar(arbol, mision)
	return error
