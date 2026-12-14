extends RefCounted
## Pruebas del puntaje final y las medallas (Medallas, GDD §8): fórmula, topes, umbrales exactos, insignias y dificultad.


## Resultado base: misión completada muy por encima del tiempo (0 pts de tiempo) y con el casco destrozado (0 de salud),
## para que el total sea solo lo que cada prueba ponga.
func _resultado(combate: int) -> Dictionary:
	return {"completada": true, "puntaje_combate": combate, "puntaje_jefe": 0, "tiempo": 2000.0, "casco": 0.0,
		"casco_max": 100.0, "dano_casco": 100.0, "reinicios": 0, "nucleos": [], "secretos": [], "opcionales": [], "rescates": []}


func test_puntos_de_tiempo(_arbol: SceneTree) -> String:
	if Medallas.puntos_tiempo(600.0, 630.0) != 3000 or Medallas.puntos_tiempo(630.0, 630.0) != 3000:
		return "bajo el tiempo objetivo no da 3000"
	if Medallas.puntos_tiempo(631.0, 630.0) != 2990:
		return "1 s de más no resta 10: %d" % Medallas.puntos_tiempo(631.0, 630.0)
	if Medallas.puntos_tiempo(630.0 + 299.0, 630.0) != 10 or Medallas.puntos_tiempo(630.0 + 300.0, 630.0) != 0:
		return "no llega a 0 a los +5 min"
	if Medallas.puntos_tiempo(5000.0, 630.0) != 0:
		return "el tiempo da puntos negativos"
	return ""


func test_formula_completa_m1(_arbol: SceneTree) -> String:
	var r: Dictionary = {"completada": true, "puntaje_combate": 10000, "puntaje_jefe": 4500, "tiempo": 600.0, "casco": 100.0,
		"casco_max": 100.0, "dano_casco": 0.0, "reinicios": 0, "nucleos": [1, 2, 3, 4, 5],
		"secretos": [&"a", &"b", &"c"], "opcionales": [&"x"], "rescates": [&"y"]}
	var c: Dictionary = Medallas.calcular(r, &"m1", &"normal")
	# 10000 + 4500 + 3000 + (2000 + 1500) + (2500 + 1200 + 1000 + 800) = 26500 -> Oro (26000).
	if int(c["tiempo"]) != 3000 or int(c["salud"]) != 3500 or int(c["exploracion"]) != 5500:
		return "desglose mal: %s" % str(c)
	if int(c["total"]) != 26500 or c["medalla"] != &"oro":
		return "total %d medalla %s" % [int(c["total"]), c["medalla"]]
	for insignia: StringName in [&"as", &"archivista", &"relampago", &"heroe"]:
		if not insignia in (c["insignias"] as Array):
			return "falta la insignia %s" % insignia
	return ""


func test_umbrales_exactos(_arbol: SceneTree) -> String:
	var ficha: Dictionary = DatosCampana.ficha(&"m1")
	var casos: Array = [[11999, &""], [12000, &"bronce"], [18499, &"bronce"], [18500, &"plata"], [25999, &"plata"],
		[26000, &"oro"]]
	if int(ficha["bronce"]) != 12000 or int(ficha["plata"]) != 18500 or int(ficha["oro"]) != 26000:
		return "umbrales de M1 distintos del GDD"
	for caso: Array in casos:
		var c: Dictionary = Medallas.calcular(_resultado(int(caso[0])), &"m1", &"normal")
		if int(c["total"]) != int(caso[0]) or c["medalla"] != caso[1]:
			return "%d puntos dan medalla '%s' (total %d)" % [int(caso[0]), c["medalla"], int(c["total"])]
		if not (c["insignias"] as Array).is_empty():
			return "insignias sin merecerlas: %s" % str(c["insignias"])
	return ""


func test_topes_y_condiciones(_arbol: SceneTree) -> String:
	var r: Dictionary = _resultado(0)
	r["nucleos"] = 7
	r["secretos"] = 5
	var c: Dictionary = Medallas.calcular(r, &"m1", &"normal")
	if int(c["exploracion"]) != DatosPuntaje.NUCLEO_MAX + DatosPuntaje.SECRETO_MAX:
		return "los topes de núcleos/secretos no se respetan: %d" % int(c["exploracion"])
	# As: sin daño al casco pero con un reinicio no vale.
	r = _resultado(0)
	r["dano_casco"] = 0.0
	r["reinicios"] = 1
	c = Medallas.calcular(r, &"m1", &"normal")
	if &"as" in (c["insignias"] as Array) or int(c["salud"]) != DatosPuntaje.SIN_DANO:
		return "la medalla de As ignora los reinicios"
	# Héroe exige opcional Y rescate.
	r = _resultado(0)
	r["opcionales"] = [&"x"]
	if &"heroe" in (Medallas.calcular(r, &"m1", &"normal")["insignias"] as Array):
		return "Héroe sin rescate"
	# Sin completar: ni tiempo, ni salud, ni medalla.
	r = _resultado(30000)
	r["completada"] = false
	r["tiempo"] = 10.0
	c = Medallas.calcular(r, &"m1", &"normal")
	if c["medalla"] != &"" or int(c["tiempo"]) != 0 or not (c["insignias"] as Array).is_empty():
		return "una misión fallida da medalla o bonos"
	return ""


func test_multiplicador_de_dificultad(_arbol: SceneTree) -> String:
	var c: Dictionary = Medallas.calcular(_resultado(10000), &"m1", &"dificil")
	if int(c["total"]) != 12500 or c["medalla"] != &"bronce":
		return "Difícil no multiplica x1,25: %d" % int(c["total"])
	c = Medallas.calcular(_resultado(10000), &"m1", &"pesadilla")
	if int(c["total"]) != 16000:
		return "Pesadilla no multiplica x1,6: %d" % int(c["total"])
	return ""
