extends RefCounted
## Pruebas de las 6 pinturas (GDD §10.3): condiciones de desbloqueo, equipar y migración del guardado v2 -> v3.


func _completar(p: Dictionary, id: String, dificultad: String = "normal", insignias: Array = []) -> void:
	Progreso.registrar(p, {"mision": id, "modo": "campana", "dificultad": dificultad, "completada": true, "puntaje": 0,
		"medalla": "", "insignias": insignias, "nucleos": [], "secretos": [], "opcionales": [], "rescates": []})


## Las 6 del GDD se ganan jugando; la fase 9C añade 4 estilos con precio (hangar o comerciante).
func test_datos_de_las_seis(_arbol: SceneTree) -> String:
	if DatosNaves.PINTURAS_ORDEN.size() != 10:
		return "no hay 10 pinturas (6 de logros + 4 estilos de la 9C)"
	var con_precio: int = 0
	for id: StringName in DatosNaves.PINTURAS_ORDEN:
		var def: Dictionary = DatosNaves.PINTURAS[id]
		for clave: String in ["nombre", "casco", "acento", "oscuro", "desbloqueo"]:
			if not def.has(clave):
				return "%s sin %s" % [id, clave]
		if int(def.get("precio", 0)) > 0:
			con_precio += 1
		elif DatosNaves.PINTURAS_ORDEN.find(id) >= 6:
			return "%s (estilo 9C) sin precio" % id
	if con_precio != 4:
		return "los estilos con precio no son 4: %d" % con_precio
	for id: StringName in DatosNaves.PINTURAS_ORDEN.slice(0, 6):
		if int(DatosNaves.PINTURAS[id].get("precio", 0)) > 0:
			return "%s es de logro y tiene precio" % id
	return ""


func test_desbloqueos(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	if Progreso.pinturas_desbloqueadas(p) != ([&"estandar"] as Array[StringName]) or Progreso.pintura_equipada(p) != &"estandar":
		return "al empezar solo está la estándar"
	if Progreso.equipar_pintura(p, &"ambar"):
		return "se equipa una pintura bloqueada"
	# 10 Núcleos -> Ámbar de Kaelor.
	for id: String in ["m1", "m2"]:
		Progreso.registrar(p, {"mision": id, "modo": "vuelo_libre", "nucleos": [1, 2, 3, 4, 5]})
	if not &"ambar" in Progreso.pinturas_desbloqueadas(p):
		return "10 Núcleos no desbloquean Ámbar"
	# 6 desafíos -> Cian Ártico.
	for id: StringName in [&"m1", &"m2", &"m3"]:
		Progreso.cobrar_desafio(p, id, &"anillos")
		Progreso.cobrar_desafio(p, id, &"balizas")
	if not &"artico" in Progreso.pinturas_desbloqueadas(p):
		return "6 desafíos no desbloquean Cian Ártico"
	# Completar M5 (derrotar a Krane) -> Obsidiana.
	_completar(p, "m5")
	if not &"obsidiana" in Progreso.pinturas_desbloqueadas(p) or &"cromo" in Progreso.pinturas_desbloqueadas(p):
		return "M5 no desbloquea Obsidiana (o desbloquea Cromo)"
	# M6 en Normal no basta para Cromo; en Difícil sí.
	_completar(p, "m6")
	if &"cromo" in Progreso.pinturas_desbloqueadas(p):
		return "M6 en Normal desbloquea Cromo Solar"
	_completar(p, "m6", "dificil")
	if not &"cromo" in Progreso.pinturas_desbloqueadas(p) or &"dorado" in Progreso.pinturas_desbloqueadas(p):
		return "M6 en Difícil no desbloquea Cromo (o desbloquea Dorado)"
	# 6 Medallas de As -> Dorado As.
	for id: String in ["m1", "m2", "m3", "m4", "m5", "m6"]:
		_completar(p, id, "normal", ["as"])
	if not &"dorado" in Progreso.pinturas_desbloqueadas(p):
		return "6 Medallas de As no desbloquean Dorado"
	if not Progreso.equipar_pintura(p, &"dorado") or Progreso.pintura_equipada(p) != &"dorado":
		return "no se equipa una pintura desbloqueada"
	return ""


func test_arcade_completo_y_pesadilla(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	Progreso.registrar_record(p, {"iniciales": "ABC", "puntaje": 1, "dificultad": "normal", "completa": false})
	if &"cromo" in Progreso.pinturas_desbloqueadas(p):
		return "una corrida arcade incompleta desbloquea Cromo"
	Progreso.registrar_record(p, {"iniciales": "ABC", "puntaje": 2, "dificultad": "normal", "completa": true})
	if not &"cromo" in Progreso.pinturas_desbloqueadas(p):
		return "el arcade completo no desbloquea Cromo Solar"
	_completar(p, "m6", "pesadilla")
	if not &"dorado" in Progreso.pinturas_desbloqueadas(p):
		return "terminar en Pesadilla no desbloquea Dorado As"
	return ""


func test_migracion_v2_a_v3(_arbol: SceneTree) -> String:
	var ruta: String = "user://pruebas/v2_pinturas.save"
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var nucleos: Array = [true, true, true, true, true]
	var v2: Dictionary = {"version": 2, "ajustes": {}, "progreso": {"creditos": 10, "misiones": {
		"m1": {"completada": ["normal"], "nucleos": nucleos}, "m2": {"completada": ["normal"], "nucleos": nucleos}}}}
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(v2))
	archivo.close()
	var leidos: Dictionary = Guardado.leer(ruta)
	DirAccess.remove_absolute(ruta)
	var p: Dictionary = leidos["progreso"]
	if int(leidos["version"]) != Guardado.VERSION or Guardado.VERSION < 3:
		return "no sube a v3"
	if String(p["pintura"]) != "estandar" or not "ambar" in (p["pinturas"] as Array):
		return "la migración no recalcula las pinturas ya ganadas: %s" % str(p["pinturas"])
	if not ((p["misiones"]["m1"] as Dictionary)["desafios"] is Array) or not p["galeria"] is Array:
		return "faltan campos v3"
	return ""
