extends RefCounted
## Pruebas del guardado (ARQUITECTURA §2): ida y vuelta, escritura atómica con .bak, archivo dañado → .bak,
## versión futura, migración v1 → v2. Usa archivos propios en user://pruebas (nunca el guardado del jugador).

const CARPETA: String = "user://pruebas"


func _ruta(nombre: String) -> String:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var ruta: String = CARPETA.path_join(nombre)
	for extra: String in ["", ".bak", ".tmp", ".corrupto"]:
		if FileAccess.file_exists(ruta + extra):
			DirAccess.remove_absolute(ruta + extra)
	return ruta


func _escribir_texto(ruta: String, texto: String) -> void:
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(texto)
	archivo.close()


func test_ida_y_vuelta(_arbol: SceneTree) -> String:
	var ruta: String = _ruta("ida_vuelta.save")
	var datos: Dictionary = Guardado.nuevo()
	var p: Dictionary = datos["progreso"]
	p["creditos"] = 1234
	p["mejoras"]["escudo"] = 3
	Progreso.marcar_nucleo(p, &"m1", 2)
	Progreso.registrar_record(p, {"iniciales": "ABC", "puntaje": 999, "dificultad": "normal"})
	datos["ajustes"]["preset"] = "alto"
	if Guardado.escribir(datos, ruta) != OK:
		return "no se pudo escribir"
	if FileAccess.file_exists(ruta + ".tmp"):
		return "queda el temporal de la escritura atómica"
	var leidos: Dictionary = Guardado.leer(ruta)
	var lp: Dictionary = leidos["progreso"]
	if int(leidos["version"]) != Guardado.VERSION or int(lp["creditos"]) != 1234 or int(lp["mejoras"]["escudo"]) != 3:
		return "no vuelve igual: %s" % str(lp)
	if Progreso.total_nucleos(lp) != 1 or Progreso.records(lp, &"normal").size() != 1:
		return "se pierden núcleos o récords"
	if String(leidos["ajustes"]["preset"]) != "alto":
		return "se pierden los ajustes"
	# Segunda escritura: el anterior pasa a .bak.
	p["creditos"] = 2000
	Guardado.escribir(datos, ruta)
	if not FileAccess.file_exists(ruta + ".bak") or int(Guardado.leer(ruta + ".bak")["progreso"]["creditos"]) != 1234:
		return "la copia .bak no guarda la versión anterior"
	return ""


func test_danado_usa_bak(_arbol: SceneTree) -> String:
	var ruta: String = _ruta("danado.save")
	var datos: Dictionary = Guardado.nuevo()
	datos["progreso"]["creditos"] = 500
	Guardado.escribir(datos, ruta)
	datos["progreso"]["creditos"] = 800
	Guardado.escribir(datos, ruta)
	# Escritura interrumpida: el principal queda a medias.
	_escribir_texto(ruta, "{\"version\": 2, \"progreso\": {\"credi")
	var leidos: Dictionary = Guardado.leer(ruta)
	if int(leidos["progreso"]["creditos"]) != 500:
		return "no recupera el .bak: %s" % str(leidos["progreso"]["creditos"])
	if not FileAccess.file_exists(ruta + ".corrupto"):
		return "no aparta el archivo dañado"
	if int(Guardado.leer(ruta + ".bak")["progreso"]["creditos"]) != 500:
		return "el .bak bueno se pisó"
	# Versión del futuro: tampoco se usa el principal.
	_escribir_texto(ruta, JSON.stringify({"version": Guardado.VERSION + 1, "progreso": {}, "ajustes": {}}))
	if int(Guardado.leer(ruta)["progreso"]["creditos"]) != 500:
		return "acepta un guardado de una versión futura"
	# Los dos dañados: progreso nuevo.
	_escribir_texto(ruta + ".bak", "basura")
	_escribir_texto(ruta, "basura")
	var nuevo: Dictionary = Guardado.leer(ruta)
	if int(nuevo["progreso"]["creditos"]) != 0 or int(nuevo["version"]) != Guardado.VERSION:
		return "con todo dañado no empieza de cero"
	return ""


func test_migracion_v1(_arbol: SceneTree) -> String:
	var ruta: String = _ruta("v1.save")
	var v1: Dictionary = {
		"version": 1,
		"progreso": {"misiones": {}, "creditos": 750, "mejoras": {"armas": 2}, "naves": ["vector"],
			"arcade": [{"iniciales": "VZ0", "puntaje": 5000}]},
		"ajustes": {"vol_master": 0.5, "preset": "bajo"},
	}
	_escribir_texto(ruta, JSON.stringify(v1))
	var leidos: Dictionary = Guardado.leer(ruta)
	var p: Dictionary = leidos["progreso"]
	if int(leidos["version"]) != Guardado.VERSION:
		return "no sube a la versión actual"
	if int(p["creditos"]) != 750 or int(p["mejoras"]["armas"]) != 2 or int(p["mejoras"]["motor"]) != 0:
		return "migración pierde créditos o mejoras: %s" % str(p)
	if not p["arcade"] is Dictionary or Progreso.records(p, &"normal").size() != 1:
		return "los récords v1 no pasan a la tabla de Normal"
	if String(p["nave"]) != "vector" or not leidos["ajustes"].has("sensibilidad") or float(leidos["ajustes"]["vol_master"]) != 0.5:
		return "no completa los valores por defecto sin pisar los guardados"
	return ""


func test_normaliza_numeros_json(_arbol: SceneTree) -> String:
	# JSON devuelve los enteros como float y puede traer basura: el progreso se corrige al leer.
	var p: Dictionary = {"creditos": 120.0, "mejoras": {"armas": 9.0, "escudo": "x"}, "misiones": {"m1": {"record": 300.0,
		"nucleos": [true, 1, false]}}, "arcade": [], "naves": "?"}
	Progreso.normalizar(p)
	if not p["creditos"] is int or int(p["mejoras"]["armas"]) != 5 or int(p["mejoras"]["escudo"]) != 0:
		return "no corrige números: %s" % str(p["mejoras"])
	if (p["misiones"]["m1"]["nucleos"] as Array).size() != 5 or Progreso.total_nucleos(p) != 1:
		return "núcleos mal normalizados: %s" % str(p["misiones"]["m1"]["nucleos"])
	if not p["arcade"] is Dictionary or not "vector" in (p["naves"] as Array):
		return "arcade o naves sin corregir"
	return ""


func test_escribir_tras_recuperar_no_pisa_el_bak(_arbol: SceneTree) -> String:
	# Revisión fase 2 (P1): tras leer un principal dañado, la siguiente escritura no debe copiarlo sobre el .bak bueno.
	var ruta: String = _ruta("recupera.save")
	var datos: Dictionary = Guardado.nuevo()
	datos["progreso"]["creditos"] = 300
	Guardado.escribir(datos, ruta)
	datos["progreso"]["creditos"] = 400
	Guardado.escribir(datos, ruta)
	_escribir_texto(ruta, "{\"version\": 2, \"progreso\": {\"cre")
	var leidos: Dictionary = Guardado.leer(ruta)
	if int(leidos["progreso"]["creditos"]) != 300:
		return "no recupera el .bak"
	if FileAccess.file_exists(ruta):
		return "el principal dañado sigue en su sitio (se apartó copiándolo, no moviéndolo)"
	leidos["progreso"]["creditos"] = 350
	if Guardado.escribir(leidos, ruta) != OK:
		return "no escribe tras recuperar"
	var bak: Dictionary = Guardado.leer(ruta + ".bak")
	if int(bak["progreso"]["creditos"]) != 300:
		return "la escritura pisó el .bak bueno: %s" % str(bak["progreso"]["creditos"])
	if int(Guardado.leer(ruta)["progreso"]["creditos"]) != 350 or FileAccess.file_exists(ruta + ".tmp"):
		return "la escritura tras recuperar no quedó bien"
	return ""


func test_json_valido_sin_secciones_usa_bak(_arbol: SceneTree) -> String:
	# Revisión fase 2 (P2): {"version": 2} es JSON válido pero no un guardado; se recurre al .bak.
	var ruta: String = _ruta("sin_secciones.save")
	var datos: Dictionary = Guardado.nuevo()
	datos["progreso"]["creditos"] = 120
	Guardado.escribir(datos, ruta)
	Guardado.escribir(datos, ruta)
	_escribir_texto(ruta, JSON.stringify({"version": 2}))
	if int(Guardado.leer(ruta)["progreso"]["creditos"]) != 120:
		return "acepta un guardado sin progreso ni ajustes"
	return ""


## v1.5 (revisión Codex): apartar un archivo dañado nunca destruye el que se apartó antes (.corrupto, .corrupto.2...).
func test_apartar_danado_no_borra_el_anterior(_arbol: SceneTree) -> String:
	var ruta: String = "user://prueba_apartar.save"
	for extra: String in ["", ".corrupto", ".corrupto.2", ".corrupto.3"]:
		DirAccess.remove_absolute(ruta + extra)
	for contenido: String in ["primero", "segundo"]:
		var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
		f.store_string(contenido)
		f.close()
		Guardado.call("_apartar_si_danado", ruta)
	var error: String = ""
	if FileAccess.file_exists(ruta):
		error = "el dañado sigue en su sitio"
	elif FileAccess.get_file_as_string(ruta + ".corrupto") != "primero" or FileAccess.get_file_as_string(ruta + ".corrupto.2") != "segundo":
		error = "se perdió una copia apartada: .corrupto='%s' .corrupto.2='%s'" % [FileAccess.get_file_as_string(ruta + ".corrupto"), FileAccess.get_file_as_string(ruta + ".corrupto.2")]
	for extra: String in ["", ".corrupto", ".corrupto.2", ".corrupto.3"]:
		DirAccess.remove_absolute(ruta + extra)
	return error


## v1.5 (revisión Codex, 2.ª): escribir encima de un principal dañado lo aparta antes (.corrupto); nunca lo pisa.
func test_escribir_sobre_danado_lo_aparta(_arbol: SceneTree) -> String:
	var ruta: String = "user://prueba_pisar.save"
	for extra: String in ["", ".bak", ".tmp", ".corrupto", ".corrupto.2"]:
		DirAccess.remove_absolute(ruta + extra)
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string("{roto")
	f.close()
	var r: Error = Guardado.escribir({"progreso": Progreso.nuevo(), "ajustes": {}}, ruta)
	var error: String = ""
	if r != OK:
		error = "no escribió (%d)" % r
	elif FileAccess.get_file_as_string(ruta + ".corrupto") != "{roto":
		error = "el principal dañado no se apartó antes de escribir encima"
	for extra: String in ["", ".bak", ".tmp", ".corrupto", ".corrupto.2"]:
		DirAccess.remove_absolute(ruta + extra)
	return error


## v1.5 (revisión Codex): al reemplazar un principal válido, primero pasa a .bak (también en los reintentos).
func test_reemplazar_principal_valido_lo_respalda(_arbol: SceneTree) -> String:
	var ruta: String = "user://prueba_respaldo.save"
	for extra: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ruta + extra)
	var error: String = ""
	if Guardado.escribir({"version": Guardado.VERSION, "progreso": Progreso.nuevo(), "ajustes": {"n": 1}}, ruta) != OK \
			or Guardado.escribir({"version": Guardado.VERSION, "progreso": Progreso.nuevo(), "ajustes": {"n": 2}}, ruta) != OK:
		error = "no escribe una ruta normal"
	elif not FileAccess.get_file_as_string(ruta + ".bak").contains("\"n\": 1"):
		error = "el principal válido no pasó a .bak antes de reemplazarlo"
	for extra: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ruta + extra)
	return error

