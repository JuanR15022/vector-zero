extends RefCounted
## v1.3 · Daño localizado: la zona sale de la dirección del golpe, el daño llega por Salud.recibir (solo si pasa al casco),
## consecuencias moderadas por zona (tirón lateral, empuje, turbo, atasco del cañón), reparación (punto de control,
## Célula de Reparación, entre tramos, habilidad, nueva misión), silueta del HUD y enemigos que humean, sueltan pieza y
## caen en espiral.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const PASO: float = 1.0 / 60.0


## Golpe de explosión (no se esquiva) en un punto local de la nave.
func _golpe_local(nave: Nave, local: Vector3, dano: float) -> Golpe:
	var g: Golpe = Golpe.new(dano, Golpe.EXPLOSION, null, nave.global_position + nave.global_basis * local)
	g.bando = Capas.BANDO_ENEMIGO
	return g


func _sin_escudo(nave: Nave) -> void:
	nave.salud.escudo = 0.0
	nave.salud.escudo_max = 0.0
	nave.salud.iframes = 0.0


func test_zona_segun_direccion_del_golpe(_arbol: SceneTree) -> String:
	var casos: Array = [
		[Vector3(-3, 0, 0), DatosDanoZonas.ALA_IZQ], [Vector3(3, 0.5, 0.5), DatosDanoZonas.ALA_DER],
		[Vector3(0, 0, 3), DatosDanoZonas.MOTOR], [Vector3(0.5, 0, 2), DatosDanoZonas.MOTOR],
		[Vector3(0, 0, -3), DatosDanoZonas.ARMAS], [Vector3(0.2, 0.3, -2), DatosDanoZonas.ARMAS],
		[Vector3(0, 1, -0.5), DatosDanoZonas.CABINA], [Vector3(0, -1, 0), DatosDanoZonas.CABINA],
		[Vector3.ZERO, DatosDanoZonas.CABINA],
	]
	for caso: Array in casos:
		var zona: StringName = DatosDanoZonas.zona_de(caso[0] as Vector3)
		if zona != caso[1]:
			return "%s debía ser %s y fue %s" % [str(caso[0]), caso[1], zona]
	return ""


func test_el_golpe_ensucia_la_zona_correcta_y_solo_si_llega_al_casco(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	nave.global_basis = Basis.IDENTITY
	var error: String = ""
	# Con escudo, el golpe se lo come el escudo y no ensucia ninguna zona.
	nave.salud.recibir(_golpe_local(nave, Vector3(0, 0, 3), 30.0))
	if nave.danos.hay_dano():
		error = "con escudo no debe haber daño de zona"
	_sin_escudo(nave)
	if error.is_empty():
		nave.salud.recibir(_golpe_local(nave, Vector3(0, 0, 3), 20.0))
		if nave.danos.valor(DatosDanoZonas.MOTOR) <= 0.0:
			error = "un golpe por detrás debe dañar el motor"
		elif nave.danos.valor(DatosDanoZonas.ALA_IZQ) > 0.0 or nave.danos.valor(DatosDanoZonas.CABINA) > 0.0 \
				or nave.danos.valor(DatosDanoZonas.ARMAS) > 0.0:
			error = "solo debe dañarse la zona del golpe"
	if error.is_empty():
		nave.salud.recibir(_golpe_local(nave, Vector3(-3, 0, 0), 20.0))
		nave.salud.recibir(_golpe_local(nave, Vector3(0, 0, -3), 20.0))
		nave.salud.recibir(_golpe_local(nave, Vector3(3, 0, 0), 5.0))
		nave.salud.recibir(_golpe_local(nave, Vector3(0, 2, -0.5), 5.0))
		if nave.danos.valor(DatosDanoZonas.ALA_IZQ) <= 0.0 or nave.danos.valor(DatosDanoZonas.ARMAS) <= 0.0 \
				or nave.danos.valor(DatosDanoZonas.ALA_DER) <= 0.0 or nave.danos.valor(DatosDanoZonas.CABINA) <= 0.0:
			error = "los golpes laterales, de frente y por arriba deben dañar alas, armas y cabina"
	# Todo el daño pasó por Salud.recibir: el casco bajó y las zonas suman ~ lo recibido.
	if error.is_empty() and nave.salud.vida >= nave.salud.vida_max:
		error = "el casco no bajó"
	Base.cerrar(arbol, mision)
	return error


## Una nave inmortal (bot --inmortal) nunca reaparece ni repara: no debe acumular daño de zonas (m6 inmortal se pasaba de
## tiempo en la v1.2 con las cuatro zonas destruidas para siempre).
func test_nave_inmortal_no_acumula_dano_de_zonas(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	nave.global_basis = Basis.IDENTITY
	_sin_escudo(nave)
	nave.salud.inmortal = true
	var error: String = ""
	for i: int in 12:
		nave.salud.iframes = 0.0
		nave.salud.recibir(_golpe_local(nave, Vector3(0, 0, 3), 30.0))
	if nave.danos.hay_dano():
		error = "la nave inmortal no debe acumular daño de zonas"
	elif nave.salud.vida > 1.0:
		error = "la nave inmortal debía quedar en 1 de casco tras los golpes"
	Base.cerrar(arbol, mision)
	return error


func test_estados_y_efectos_son_moderados(_arbol: SceneTree) -> String:
	var danos: DanosZonas = DanosZonas.new()
	var cambios: Array[int] = []
	danos.estado_cambiado.connect(func(_z: StringName, e: int) -> void: cambios.append(e))
	for _i: int in range(8):
		danos.registrar(Vector3(0, 0, 3), 10.0, 100.0)
	var error: String = ""
	if danos.estado(DatosDanoZonas.MOTOR) < 2:
		error = "con 80 de casco en el motor debe arder (%f)" % danos.valor(DatosDanoZonas.MOTOR)
	elif cambios.size() < 2 or cambios[0] != 1 or cambios[1] != 2:
		error = "los estados deben subir de uno en uno: %s" % str(cambios)
	for _i: int in range(10):
		danos.registrar(Vector3(0, 0, 3), 10.0, 100.0)
	if error.is_empty() and (danos.estado(DatosDanoZonas.MOTOR) != 3 or cambios.back() != 3):
		error = "el motor debe acabar destruido"
	if error.is_empty() and absf(danos.factor_empuje() - (1.0 - float(DatosDanoZonas.EFECTOS["motor_empuje"]))) > 0.001:
		error = "motor destruido: pierde el empuje de los datos, hay %f" % danos.factor_empuje()
	# v1.4: notorio pero manejable (antes -12 % y +30 %: no se notaba).
	if error.is_empty() and (danos.factor_empuje() < 0.6 or danos.factor_empuje() > 0.8 or danos.factor_gasto_turbo() <= 1.0 or danos.factor_gasto_turbo() > 1.6):
		error = "el turbo gasta más pero no absurdo: %f" % danos.factor_gasto_turbo()
	if error.is_empty() and danos.sesgo() != 0.0:
		error = "el motor no tira hacia un lado"
	var alas: DanosZonas = DanosZonas.new()
	for _i: int in range(20):
		alas.registrar(Vector3(-3, 0, 0), 10.0, 100.0)
	if error.is_empty() and (alas.sesgo() >= 0.0 or absf(alas.sesgo()) < 0.12 or absf(alas.sesgo()) > 0.3):
		error = "ala izquierda caída: tirón claro (no extremo) a la izquierda (%f)" % alas.sesgo()
	var der: DanosZonas = DanosZonas.new()
	for _i: int in range(20):
		der.registrar(Vector3(3, 0, 0), 10.0, 100.0)
	if error.is_empty() and der.sesgo() <= 0.0:
		error = "ala derecha caída tira a la derecha"
	var cabina: DanosZonas = DanosZonas.new()
	for _i: int in range(20):
		cabina.registrar(Vector3(0, 0, -3), 10.0, 100.0)
	if error.is_empty() and (cabina.prob_fallo() <= 0.0 or cabina.prob_fallo() > 0.5):
		error = "armas (morro) destruidas: el cañón se encasquilla a veces (%f)" % cabina.prob_fallo()
	var sano: DanosZonas = DanosZonas.new()
	if error.is_empty() and (sano.sesgo() != 0.0 or sano.factor_empuje() != 1.0 or sano.prob_fallo() != 0.0 or sano.hay_dano()):
		error = "nave sana sin consecuencias"
	# La dificultad acelera el daño de zonas.
	var normal: DanosZonas = DanosZonas.new()
	var pesadilla: DanosZonas = DanosZonas.new()
	normal.registrar(Vector3(0, 0, 3), 20.0, 100.0, float(DatosDificultad.nivel(&"normal")["dano_zonas"]))
	pesadilla.registrar(Vector3(0, 0, 3), 20.0, 100.0, float(DatosDificultad.nivel(&"pesadilla")["dano_zonas"]))
	if error.is_empty() and pesadilla.valor(DatosDanoZonas.MOTOR) <= normal.valor(DatosDanoZonas.MOTOR):
		error = "Pesadilla debe dañar más rápido las zonas"
	return error


func test_consecuencias_en_el_vuelo(_arbol: SceneTree) -> String:
	var ficha: Dictionary = DatosNaves.nave(&"vector")
	var error: String = ""
	# Ala dañada: tira hacia ese lado aunque no se toque nada.
	var vuelo: Vuelo = Vuelo.new(ficha)
	vuelo.sesgo = -0.075
	for _i: int in range(60):
		vuelo.paso(PASO, Vector2.ZERO, 0.0, false, false, 0, false)
	if vuelo.vel_angular.x >= -0.05:
		error = "ala izquierda dañada: la nave debe girar a la izquierda (%f)" % vuelo.vel_angular.x
	# ...y el piloto lo compensa con el stick (leve, no frustra).
	if error.is_empty():
		var compensa: Vuelo = Vuelo.new(ficha)
		compensa.sesgo = -0.075
		for _i: int in range(60):
			compensa.paso(PASO, Vector2(0.075, 0.0), 0.0, false, false, 0, false)
		if absf(compensa.vel_angular.x) > 0.01:
			error = "con 7,5 %% de stick se compensa el tirón (%f)" % compensa.vel_angular.x
	# Motor tocado: menos velocidad y el turbo dura menos.
	if error.is_empty():
		var sano: Vuelo = Vuelo.new(ficha)
		var tocado: Vuelo = Vuelo.new(ficha)
		tocado.factor_empuje = 0.85
		tocado.factor_gasto_turbo = 1.35
		for _i: int in range(60):
			sano.paso(PASO, Vector2.ZERO, 0.0, true, false, 0, false)
			tocado.paso(PASO, Vector2.ZERO, 0.0, true, false, 0, false)
		if tocado.velocidad >= sano.velocidad * 0.9 or tocado.velocidad < sano.velocidad * 0.8:
			error = "motor tocado: ~-15 %% de velocidad (%f vs %f)" % [tocado.velocidad, sano.velocidad]
		elif tocado.turbo_barra >= sano.turbo_barra - 0.05:
			error = "motor tocado: el turbo debe gastarse antes"
	return error


func test_atasco_del_canon_con_cabina_danada(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	for _i: int in range(20):
		nave.danos.registrar(Vector3(0, 0, -3), 10.0, 100.0)
	nave.control.disparo = true
	var atascos: int = 0
	var antes: bool = false
	for _i: int in range(1800):
		nave._actualizar_fallo_arma(PASO)
		var ahora: bool = nave.fallo_arma_t > 0.0
		if ahora and not antes:
			atascos += 1
		antes = ahora
	var error: String = ""
	if atascos < 3:
		error = "con la cabina destruida el cañón debe atascarse de vez en cuando (%d en 30 s)" % atascos
	elif atascos > 25:
		error = "demasiados atascos: %d" % atascos
	# Sin disparar no hay atascos que mostrar y la nave sana nunca falla.
	nave.danos.reparar_todo()
	nave.fallo_arma_t = 0.0
	for _i: int in range(600):
		nave._actualizar_fallo_arma(PASO)
	if error.is_empty() and nave.fallo_arma_t > 0.0:
		error = "la nave reparada no falla"
	Base.cerrar(arbol, mision)
	return error


func test_reparacion_punto_de_control_recogible_tramo_y_mision(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	var error: String = ""
	var estropear: Callable = func() -> void:
		for z: Vector3 in [Vector3(-3, 0, 0), Vector3(3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
			for _i: int in range(6):
				nave.danos.registrar(z, 10.0, 100.0)
	estropear.call()
	if nave.danos.peor_estado() < 2:
		return "no se estropeó la nave para la prueba"
	# 1. Punto de control (reaparecer).
	nave.revivir(nave.global_transform)
	if nave.danos.hay_dano() or nave.aturdido != 0.0:
		error = "reaparecer en un punto de control repara todo"
	# 2. Recogible de reparación.
	if error.is_empty():
		estropear.call()
		nave.recoger(&"reparacion")
		if nave.danos.hay_dano():
			error = "la Célula de Reparación arregla las zonas"
	# 3. Entre tramos: la mitad en Normal.
	if error.is_empty():
		estropear.call()
		var antes: float = nave.danos.valor(DatosDanoZonas.MOTOR)
		Juego.dificultad = &"normal"
		if not Eventos.tramo_iniciado.is_connected(nave._al_tramo):
			return "la nave debe escuchar el inicio de cada tramo"
		nave._al_tramo(1)
		var despues: float = nave.danos.valor(DatosDanoZonas.MOTOR)
		if absf(despues - antes * 0.5) > 0.001:
			error = "entre tramos se arregla la mitad en Normal (%f -> %f)" % [antes, despues]
	if error.is_empty():
		Juego.dificultad = &"pesadilla"
		var antes_p: float = nave.danos.valor(DatosDanoZonas.MOTOR)
		nave._al_tramo(2)
		Juego.dificultad = &"normal"
		if nave.danos.valor(DatosDanoZonas.MOTOR) != antes_p:
			error = "en Pesadilla no se repara entre tramos"
	# 4. Habilidad de reparación del piloto (mitad).
	if error.is_empty():
		var antes_h: float = nave.danos.valor(DatosDanoZonas.ALA_IZQ)
		nave.danos.reparar_fraccion(DatosDanoZonas.REPARA_HABILIDAD)
		if absf(nave.danos.valor(DatosDanoZonas.ALA_IZQ) - antes_h * 0.5) > 0.001:
			error = "la reparación parcial quita la fracción pedida"
	Base.cerrar(arbol, mision)
	# 5. Entre misiones: una nave nueva siempre empieza entera (y el hangar puede leer el estado).
	if error.is_empty():
		var siguiente: Mision = Base.crear_mision(arbol)
		var resumen: Dictionary = siguiente.nave.estado_danos()
		for zona: StringName in DatosDanoZonas.ZONAS:
			if int((resumen[zona] as Dictionary)["estado"]) != 0 or not (resumen[zona] as Dictionary).has("nombre"):
				error = "la nave de la misión siguiente debe empezar intacta"
		if not resumen.has("escudo"):
			error = "el estado expone también el escudo"
		Base.cerrar(arbol, siguiente)
	if error.is_empty() and float(DatosRecogibles.tipo(&"reparacion").get("zonas", 0.0)) <= 0.0:
		error = "el recogible de reparación debe declarar `zonas`"
	return error


func test_silueta_hud_refleja_el_estado(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	var lectura: Dictionary = SiluetaDano.leer(nave)
	for zona: StringName in DatosDanoZonas.ZONAS:
		if int((lectura[zona] as Dictionary)["estado"]) != 0 or (lectura[zona] as Dictionary)["color"] != Paleta.VERDE_VITAL:
			error = "nave sana: todo en verde"
	if error.is_empty() and (bool(lectura["dano"]) or float(lectura["escudo"]) < 0.99):
		error = "nave sana: sin daño y con escudo lleno"
	if error.is_empty():
		for _i: int in range(4):
			nave.danos.registrar(Vector3(0, 0, 3), 10.0, 100.0)
		for _i: int in range(10):
			nave.danos.registrar(Vector3(-3, 0, 0), 10.0, 100.0)
		nave.salud.escudo = nave.salud.escudo_max * 0.5
		lectura = SiluetaDano.leer(nave)
		var motor: Dictionary = lectura[DatosDanoZonas.MOTOR] as Dictionary
		var ala: Dictionary = lectura[DatosDanoZonas.ALA_IZQ] as Dictionary
		if int(motor["estado"]) != 1 or motor["color"] != Paleta.AMARILLO_BALIZA:
			error = "motor humeante en amarillo (estado %d)" % int(motor["estado"])
		elif int(ala["estado"]) != 3 or ala["color"] != Paleta.ROJO_AMENAZA:
			error = "ala destruida en rojo (estado %d)" % int(ala["estado"])
		elif not bool(lectura["dano"]) or absf(float(lectura["escudo"]) - 0.5) > 0.01:
			error = "la silueta no refleja el escudo o el daño"
		elif int((lectura[DatosDanoZonas.CABINA] as Dictionary)["estado"]) != 0:
			error = "la cabina sigue intacta"
	if error.is_empty():
		var sin_nave: Dictionary = SiluetaDano.leer(null)
		if bool(sin_nave["dano"]):
			error = "sin nave no hay daño"
	Base.cerrar(arbol, mision)
	return error


func test_silueta_no_pisa_otros_bloques_del_hud(_arbol: SceneTree) -> String:
	for tam: Vector2 in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3840, 2160)]:
		var r: Rect2 = SiluetaDano.rect_hud(tam)
		if not Rect2(Vector2.ZERO, tam).encloses(r):
			return "la silueta se sale de la pantalla a %s" % str(tam)
		var rects: Dictionary = DisposicionHud.calcular(tam, true, true)
		for clave: Variant in rects:
			if (rects[clave] as Rect2).intersects(r):
				return "la silueta pisa '%s' a %s" % [clave, str(tam)]
	return ""


func test_caza_humea_suelta_pieza_y_cae_en_espiral(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Base.lejos(mision, 8)), 0)
	var vigilante: DanoVisible = caza.get_node_or_null("DanoVisible") as DanoVisible
	var error: String = ""
	if vigilante == null:
		error = "el caza debe llevar su vigilante de daño visible"
	elif vigilante.humea:
		error = "un caza sano no humea"
	if error.is_empty():
		caza.salud.escudo = 0.0
		caza.salud.recibir(Base.golpe(caza.salud.vida_max * 0.55, caza.global_position))
		if not vigilante.humea:
			error = "a media vida el caza humea"
		elif vigilante.pieza_soltada:
			error = "todavía no debe soltar pieza"
	if error.is_empty():
		caza.salud.recibir(Base.golpe(caza.salud.vida_max * 0.2, caza.global_position))
		if not vigilante.pieza_soltada:
			error = "con poca vida suelta una pieza"
	if error.is_empty():
		var antes: int = DanoVisible.ruinas_vivas
		var modelo: Node3D = caza.modelo
		caza.salud.recibir(Base.golpe(100000.0, caza.global_position))
		if caza.vivo():
			error = "el caza debía morir"
		elif DanoVisible.ruinas_vivas != antes + 1:
			error = "al derribarlo debe quedar una ruina cayendo en espiral"
		elif not is_instance_valid(modelo) or modelo.get_parent() == null or modelo.get_parent().name != &"RuinaCaza":
			error = "el casco pasa a la ruina (sin copiar el modelo)"
		else:
			var ruina: DanoVisible.Ruina = modelo.get_parent() as DanoVisible.Ruina
			var y0: float = ruina.global_position.y
			var rumbo0: Vector3 = ruina.vel
			for _i: int in range(40):
				ruina._process(PASO)
			if ruina.global_position.y >= y0 or ruina.vel.y >= 0.0:
				error = "la ruina debe caer"
			elif absf(angle_difference(Vector2(rumbo0.x, rumbo0.z).angle(), Vector2(ruina.vel.x, ruina.vel.z).angle())) < 0.5:
				error = "la ruina debe girar en espiral"
			else:
				for _i: int in range(60):
					ruina._process(PASO)
				if not ruina.is_queued_for_deletion():
					error = "la ruina revienta y desaparece al final"
	Base.cerrar(arbol, mision)
	if error.is_empty() and DanoVisible.ruinas_vivas < 0:
		error = "cuenta de ruinas negativa"
	return error


func test_paso_espiral_gira_y_cae(_arbol: SceneTree) -> String:
	var pos: Vector3 = Vector3.ZERO
	var vel: Vector3 = Vector3(0, 0, -40)
	var rumbo_inicial: float = Vector2(vel.x, vel.z).angle()
	for _i: int in range(60):
		var r: Array = DanoVisible.paso_espiral(pos, vel, PASO)
		pos = r[0] as Vector3
		vel = r[1] as Vector3
	if pos.y >= -5.0:
		return "tras 1 s debe haber caído varios metros (%f)" % pos.y
	var giro: float = absf(angle_difference(rumbo_inicial, Vector2(vel.x, vel.z).angle()))
	if giro < 1.5:
		return "tras 1 s el rumbo debe haber girado en espiral (%f rad)" % giro
	return ""


func test_enemigos_pesados_y_otros_tipos_no_caen(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var torreta: Enemigo = mision.crear_enemigo(&"torreta", Transform3D(Basis.IDENTITY, Base.lejos(mision, 9)), 0)
	var error: String = ""
	if torreta.get_node_or_null("DanoVisible") != null:
		error = "la torreta no humea ni suelta piezas"
	var antes: int = DanoVisible.ruinas_vivas
	torreta.salud.recibir(Base.golpe(100000.0, torreta.global_position))
	if error.is_empty() and DanoVisible.ruinas_vivas != antes:
		error = "la torreta no cae en espiral"
	# Tope de ruinas simultáneas.
	if error.is_empty():
		var maximo: int = int(DatosDanoZonas.ESPIRAL["maximas"])
		for k: int in range(maximo + 4):
			var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Base.lejos(mision, 10 + k)), 0)
			caza.salud.recibir(Base.golpe(100000.0, caza.global_position))
		if DanoVisible.ruinas_vivas > maximo:
			error = "demasiadas ruinas a la vez: %d" % DanoVisible.ruinas_vivas
	Base.cerrar(arbol, mision)
	return error
