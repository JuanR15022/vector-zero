extends RefCounted
## Pruebas del progreso de campaña (GDD §5.2, §9, §10.3): créditos por misión, repeticiones, desbloqueo de naves,
## Pesadilla y vuelo libre.


func _resultado_m1() -> Dictionary:
	return {"mision": "m1", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": 26500,
		"medalla": "oro", "insignias": ["as", "archivista"], "nucleos": [1, 2, 3, 4, 5], "secretos": ["tunel_oeste", "cueva"],
		"creditos_secretos": {"tunel_oeste": 250}, "opcionales": ["extractores"], "rescates": ["orion_9"]}


func test_creditos_de_una_mision(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var c: Dictionary = Progreso.registrar(p, _resultado_m1())
	# 450 + floor(26500 / puntos_por_credito) + 5 x 100 + 250 + 220 + 180 + (120 + 250 + 450 + 350).
	var por_puntaje: int = floori(26500.0 / float(DatosCampana.ECONOMIA["puntos_por_credito"]))
	var esperado: Dictionary = {"base": 450, "puntaje": por_puntaje, "nucleos": 500, "secretos": 250, "opcional": 220,
		"rescate": 180, "medallas": 1170}
	for clave: String in esperado:
		if int(c[clave]) != int(esperado[clave]):
			return "%s: %d en vez de %d" % [clave, int(c[clave]), int(esperado[clave])]
	var total: int = 450 + por_puntaje + 500 + 250 + 220 + 180 + 1170
	if int(c["total"]) != total or int(p["creditos"]) != total:
		return "total %d" % int(c["total"])
	var f: Dictionary = Progreso.ficha(p, &"m1")
	if int(f["record"]) != 26500 or String(f["medalla"]) != "oro" or not Progreso.completada(p, &"m1"):
		return "la ficha de la misión no se actualiza"
	# Repetir: sin núcleos ni secretos ni medallas nuevas; opcional y rescate al 50 %.
	c = Progreso.registrar(p, _resultado_m1())
	if int(c["nucleos"]) != 0 or int(c["secretos"]) != 0 or int(c["medallas"]) != 0 or int(c["opcional"]) != 110 \
			or int(c["rescate"]) != 90 or int(c["total"]) != 450 + por_puntaje + 200:
		return "la repetición paga de más: %s" % str(c)
	return ""


func test_dificultad_y_fallos(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var r: Dictionary = _resultado_m1()
	r["dificultad"] = "dificil"
	var c: Dictionary = Progreso.registrar(p, r)
	var por_puntaje: int = roundi(float(floori(26500.0 / float(DatosCampana.ECONOMIA["puntos_por_credito"]))) * 1.35)
	if int(c["base"]) != 608 or int(c["puntaje"]) != por_puntaje:
		return "Difícil no multiplica x1,35 el pago y el puntaje: %s" % str(c)
	var fallida: Dictionary = _resultado_m1()
	fallida["completada"] = false
	var q: Dictionary = Progreso.nuevo()
	if int(Progreso.registrar(q, fallida)["total"]) != 0 or Progreso.completada(q, &"m1") or Progreso.total_nucleos(q) != 0:
		return "una misión fallida da créditos o progreso"
	var arcade: Dictionary = _resultado_m1()
	arcade["modo"] = "arcade"
	if int(Progreso.registrar(q, arcade)["total"]) != 0:
		return "el arcade da créditos"
	var libre: Dictionary = _resultado_m1()
	libre["modo"] = "vuelo_libre"
	libre["completada"] = false
	libre["nucleos"] = [2, 4]
	c = Progreso.registrar(q, libre)
	if int(c["total"]) != 200 or Progreso.total_nucleos(q) != 2 or Progreso.completada(q, &"m1"):
		return "vuelo libre: los núcleos deben contar (y nada más): %s" % str(c)
	return ""


func test_desbloqueo_de_naves(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	if Progreso.naves_desbloqueadas(p) != ([&"vector"] as Array[StringName]):
		return "al inicio solo debe estar la Albatros"
	if Progreso.elegir_nave(p, &"cernicalo"):
		return "deja elegir una nave bloqueada"
	# Cernícalo: completar M3...
	(Progreso.ficha(p, &"m3")["completada"] as Array).append("normal")
	if not &"cernicalo" in Progreso.naves_desbloqueadas(p) or &"bastion" in Progreso.naves_desbloqueadas(p):
		return "M3 no desbloquea (solo) la Cernícalo"
	# ... o 3 Platas.
	var q: Dictionary = Progreso.nuevo()
	for id: StringName in [&"m1", &"m2"]:
		Progreso.ficha(q, id)["medalla"] = "plata"
	if &"cernicalo" in Progreso.naves_desbloqueadas(q):
		return "2 Platas ya desbloquean la Cernícalo"
	Progreso.ficha(q, &"m4")["medalla"] = "oro"
	if not &"cernicalo" in Progreso.naves_desbloqueadas(q):
		return "3 Platas (u Oros) no desbloquean la Cernícalo"
	# Bastión: 18 Núcleos o M6 en Normal.
	var n: Dictionary = Progreso.nuevo()
	for id: StringName in [&"m1", &"m2", &"m3"]:
		for i: int in range(1, 6):
			Progreso.marcar_nucleo(n, id, i)
	Progreso.marcar_nucleo(n, &"m4", 1)
	Progreso.marcar_nucleo(n, &"m4", 2)
	if &"bastion" in Progreso.naves_desbloqueadas(n):
		return "17 núcleos ya desbloquean la Bastión"
	Progreso.marcar_nucleo(n, &"m4", 3)
	if not &"bastion" in Progreso.naves_desbloqueadas(n):
		return "18 núcleos no desbloquean la Bastión"
	var m: Dictionary = Progreso.nuevo()
	(Progreso.ficha(m, &"m6")["completada"] as Array).append("normal")
	Progreso.actualizar_naves(m)
	if not "bastion" in (m["naves"] as Array) or not Progreso.elegir_nave(m, &"bastion"):
		return "M6 en Normal no desbloquea la Bastión"
	return ""


func test_pesadilla_y_vuelo_libre(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	if Progreso.dificultades(p) != ([&"facil", &"normal", &"dificil"] as Array[StringName]):
		return "al inicio deben estar Fácil, Normal y Difícil: %s" % str(Progreso.dificultades(p))
	(Progreso.ficha(p, &"m6")["completada"] as Array).append("normal")
	if Progreso.dificultad_disponible(p, &"pesadilla"):
		return "M6 en Normal desbloquea Pesadilla"
	(Progreso.ficha(p, &"m6")["completada"] as Array).append("dificil")
	if not Progreso.dificultad_disponible(p, &"pesadilla"):
		return "M6 en Difícil no desbloquea Pesadilla"
	var q: Dictionary = Progreso.nuevo()
	if Progreso.vuelo_libre_disponible(q, &"m1"):
		return "vuelo libre sin completar la misión"
	Progreso.registrar(q, _resultado_m1())
	if not Progreso.vuelo_libre_disponible(q, &"m1") or Progreso.vuelo_libre_disponible(q, &"prueba"):
		return "vuelo libre mal desbloqueado"
	return ""


func test_naves_del_gdd(_arbol: SceneTree) -> String:
	var cernicalo: Dictionary = DatosNaves.nave(&"cernicalo")
	var bastion: Dictionary = DatosNaves.nave(&"bastion")
	if float(cernicalo["vida"]) != 75.0 or float(cernicalo["velocidad_base"]) != 62.0 or int(cernicalo["blancos_max"]) != 6:
		return "Cernícalo distinta del GDD"
	if float(bastion["vida"]) != 145.0 or float(bastion["escudo"]) != 150.0 or int(bastion["misiles_cargador"]) != 10:
		return "Bastión distinta del GDD"
	# Lo no listado se hereda de la Albatros.
	if float(bastion["rail_ancho"]) != float(DatosNaves.nave(&"vector")["rail_ancho"]):
		return "la Bastión no hereda el corredor"
	return ""
