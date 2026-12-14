extends RefCounted
## Pruebas de las mejoras del hangar (GDD §5.1): costes, tope de nivel, compra y efectos aplicados a la nave.


func test_costes_y_tope(_arbol: SceneTree) -> String:
	var esperados: Array[int] = [350, 650, 1100, 1700, 2500]
	var total: int = 0
	for nivel: int in range(5):
		if DatosMejoras.coste(nivel) != esperados[nivel]:
			return "coste del nivel %d: %d" % [nivel + 1, DatosMejoras.coste(nivel)]
		total += DatosMejoras.coste(nivel)
	if total != 6300 or DatosMejoras.coste(DatosMejoras.NIVEL_MAX) != -1:
		return "rama completa %d o sin tope" % total
	return ""


func test_compra(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 1000
	if not Progreso.comprar_mejora(p, "armas") or int(p["creditos"]) != 650 or int(p["mejoras"]["armas"]) != 1:
		return "la compra no descuenta o no sube de nivel"
	if not Progreso.comprar_mejora(p, "armas") or int(p["creditos"]) != 0:
		return "segundo nivel mal cobrado: %d" % int(p["creditos"])
	if Progreso.comprar_mejora(p, "armas") or int(p["mejoras"]["armas"]) != 2:
		return "compra sin créditos"
	if Progreso.comprar_mejora(p, "laser"):
		return "acepta una rama que no existe"
	p["creditos"] = 100000
	for i: int in range(8):
		Progreso.comprar_mejora(p, "motor")
	if int(p["mejoras"]["motor"]) != 5 or int(p["creditos"]) != 100000 - 6300:
		return "pasa del nivel 5 o cobra de más: nivel %d" % int(p["mejoras"]["motor"])
	return ""


func test_efectos(_arbol: SceneTree) -> String:
	var base: Dictionary = DatosNaves.nave(&"vector")
	var d: Dictionary = DatosMejoras.aplicar(base, {"armas": 1})
	if not is_equal_approx(float(d["laser_dano"]), 14.0 * 1.12) or int(d["blancos_max"]) != 5:
		return "Armas Nv.1: láser %f blancos %d" % [float(d["laser_dano"]), int(d["blancos_max"])]
	d = DatosMejoras.aplicar(base, {"armas": 5})
	if int(d["misiles_cargador"]) != 8 or int(d["blancos_max"]) != 6 or not is_equal_approx(float(d["misil_factor"]), 1.3) \
			or not is_equal_approx(float(d["misil_recarga_factor"]), 0.75):
		return "Armas Nv.5 mal acumulado: %s" % str([d["misiles_cargador"], d["blancos_max"], d["misil_factor"]])
	d = DatosMejoras.aplicar(base, {"escudo": 5})
	if not is_equal_approx(float(d["escudo"]), 200.0) or not is_equal_approx(float(d["vida"]), 130.0) or not bool(d["salvaguarda"]):
		return "Escudo Nv.5: escudo %f casco %f" % [float(d["escudo"]), float(d["vida"])]
	if not is_equal_approx(float(d["escudo_espera"]), 3.5 - 0.8):
		return "la demora de recarga no baja: %f" % float(d["escudo_espera"])
	d = DatosMejoras.aplicar(base, {"motor": 4})
	if not is_equal_approx(float(d["velocidad_base"]), 52.0 * 1.3) or not is_equal_approx(float(d["giro_guinada"]), float(base["giro_guinada"]) * 1.2):
		return "Motor Nv.4: velocidad %f" % float(d["velocidad_base"])
	if not is_equal_approx(float(d["barrel_enfriamiento"]), float(base["barrel_enfriamiento"]) - 0.1):
		return "Motor: el barrel roll no enfría antes"
	# Los datos base no se tocan.
	if not is_equal_approx(float(DatosNaves.nave(&"vector")["laser_dano"]), 14.0):
		return "aplicar() modifica los datos de la nave"
	return ""


func test_efecto_en_la_nave_y_arcade(_arbol: SceneTree) -> String:
	var progreso: Dictionary = Guardado.datos["progreso"]
	var antes: Dictionary = (progreso["mejoras"] as Dictionary).duplicate()
	var modo: StringName = Juego.modo
	progreso["mejoras"] = {"armas": 2, "escudo": 3, "motor": 1}
	Juego.modo = &"campana"
	var campana: Dictionary = Juego.datos_nave()
	Juego.modo = &"arcade"
	var arcade: Dictionary = Juego.datos_nave()
	progreso["mejoras"] = antes
	Juego.modo = modo
	if not is_equal_approx(float(campana["laser_dano"]), 14.0 * 1.24) or not is_equal_approx(float(campana["vida"]), 115.0):
		return "las mejoras compradas no llegan a la nave: %f" % float(campana["laser_dano"])
	if not is_equal_approx(float(arcade["laser_dano"]), 14.0) or not is_equal_approx(float(arcade["vida"]), 100.0):
		return "en arcade la nave lleva mejoras"
	# Vuelo con las mejoras de motor: la velocidad de crucero sube.
	var vuelo: Vuelo = Vuelo.new(campana)
	if not is_equal_approx(vuelo.velocidad, 52.0 * 1.08):
		return "el vuelo no usa la velocidad mejorada: %f" % vuelo.velocidad
	return ""


func test_salvaguarda(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new()
	salud.configurar(50.0)
	salud.salvaguarda = true
	salud.recibir(Golpe.new(500.0, Golpe.EXPLOSION))
	var error: String = ""
	if salud.vida != 1.0 or not salud.viva():
		error = "la salvaguarda no deja 1 de vida: %f" % salud.vida
	salud.recibir(Golpe.new(500.0, Golpe.EXPLOSION))
	if error.is_empty() and salud.viva():
		error = "la salvaguarda se usa más de una vez"
	salud.free()
	return error
