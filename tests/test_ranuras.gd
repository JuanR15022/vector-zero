extends RefCounted
## Pruebas de las campañas guardadas (v1.4, Guardado versión 6): archivo global + una ranura por campaña + la ranura
## PRUEBA; migración desde v5 (y v1) sin perder nada y con copia intacta; copiar y borrar (a la papelera, nunca se
## destruye nada); el MODO PRUEBA jamás pisa una campaña ni lo que carga "Continuar"; tiempo jugado; selector de ranuras.
## Todo en carpetas propias dentro de user://pruebas (nunca el guardado del jugador).

const CARPETA: String = "user://pruebas/ranuras"


static func _borrar_carpeta(ruta: String) -> void:
	if not DirAccess.dir_exists_absolute(ruta):
		return
	for sub: String in DirAccess.get_directories_at(ruta):
		_borrar_carpeta(ruta.path_join(sub))
	for archivo: String in DirAccess.get_files_at(ruta):
		DirAccess.remove_absolute(ruta.path_join(archivo))
	DirAccess.remove_absolute(ruta)


## Deja el autoload Guardado apuntando a una carpeta vacía propia del caso. Devuelve el estado para _salir().
static func _entrar(caso: String, persistir: bool = true) -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "raiz": Guardado.raiz, "datos": Guardado.datos, "ranura": Guardado.ranura,
		"campana": Guardado.ranura_campana, "meta": Guardado.meta, "creada": Guardado._creada, "lectura": Guardado.ultima_lectura,
		"memoria": Guardado._memoria, "modo": Juego.modo, "dificultad": Juego.dificultad}
	var raiz: String = CARPETA.path_join(caso) + "/"
	_borrar_carpeta(raiz)
	DirAccess.make_dir_recursive_absolute(raiz)
	Guardado.raiz = raiz
	Guardado.persistir = persistir
	Guardado._memoria = {}
	Guardado.cargar()
	return estado


static func _salir(estado: Dictionary) -> void:
	ModoPrueba.olvidar()
	Guardado.persistir = bool(estado["persistir"])
	Guardado.raiz = String(estado["raiz"])
	Guardado.datos = estado["datos"]
	Guardado.ranura = String(estado["ranura"])
	Guardado.ranura_campana = String(estado["campana"])
	Guardado.meta = estado["meta"]
	Guardado._creada = bool(estado["creada"])
	Guardado.ultima_lectura = estado["lectura"]
	Guardado._memoria = estado["memoria"]
	Guardado._huellas.clear()
	Juego.modo = estado["modo"]
	Juego.dificultad = estado["dificultad"]


## Texto canónico tras un viaje por JSON (como queda en el disco: los números vuelven como float): dos valores iguales
## dan exactamente el mismo texto.
static func _json(valor: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(valor)), "", true, true)


static func _escribir_texto(ruta: String, texto: String) -> void:
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(texto)
	archivo.close()


static func _leer_dic(ruta: String) -> Dictionary:
	var crudo: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return crudo as Dictionary if crudo is Dictionary else {}


## Progreso del archivo de una ranura, como texto (para comparar "byte a byte").
static func _progreso_en_disco(id: String) -> String:
	return _json(_leer_dic(Guardado.ruta_ranura(id)).get("progreso", {}))


static func _creditos(id: String) -> int:
	return int((Guardado.resumen(id)["progreso"] as Dictionary).get("creditos", -1))


static func _papelera() -> PackedStringArray:
	var lista: PackedStringArray = PackedStringArray()
	if DirAccess.dir_exists_absolute(Guardado.ruta_papelera()):
		for archivo: String in DirAccess.get_files_at(Guardado.ruta_papelera()):
			if archivo.ends_with(".save"):
				lista.append(archivo)
	return lista


## Un progreso con cosas ganadas de verdad.
static func _vivido() -> Dictionary:
	var p: Dictionary = Progreso.nuevo()
	Progreso.registrar(p, {"mision": "m1", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": 27000,
		"nucleos": [0, 2], "medalla": "oro", "insignias": [], "derrotados": ["caza", "j1"]})
	p["creditos"] = 1234
	p["mejoras"]["escudo"] = 2
	return Progreso.normalizar(p)


## El guardado real de Juan (v5): sin misiones completadas, preset "ultra", tres escenas vistas y el tutorial de overshoot.
static func _guardado_v5_de_juan() -> Dictionary:
	var p: Dictionary = Progreso.nuevo()
	p["misiones"] = {}
	p["misiones_desbloqueadas"] = ["m1"]
	p["cinematicas_vistas"] = ["intro", "brief_m1", "brief_m6"]
	p["creditos"] = 0
	p["nave"] = "vector"
	p["piloto"] = "mateo"
	var ajustes: Dictionary = (Guardado.nuevo()["ajustes"] as Dictionary).duplicate(true)
	ajustes["preset"] = "ultra"
	return {"version": 5, "progreso": p, "ajustes": ajustes, "tutoriales": {"overshoot": true}}


func test_migracion_v5_a_ranura_1_sin_perder_nada(_arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("migra_v5")
	var error: String = _comprobar_migracion_v5()
	_salir(estado)
	return error


func _comprobar_migracion_v5() -> String:
	var ruta: String = Guardado.ruta_global()
	var viejo: Dictionary = _guardado_v5_de_juan()
	var texto_viejo: String = JSON.stringify(viejo, "\t", true, true)
	_escribir_texto(ruta, texto_viejo)
	# Lo que debe quedar en la ranura: el mismo progreso pasado por el lector de siempre.
	var referencia: String = _json(Progreso.normalizar((JSON.parse_string(texto_viejo) as Dictionary)["progreso"] as Dictionary))
	Guardado.cargar()
	if not FileAccess.file_exists(ruta + ".v5") or FileAccess.get_file_as_string(ruta + ".v5") != texto_viejo:
		return "no queda una copia intacta del archivo v5 (vector_zero.save.v5)"
	if Guardado.ranura != "1" or Guardado.ranura_campana != "1":
		return "el progreso migrado no queda en la ranura 1 (%s)" % Guardado.ranura
	if not FileAccess.file_exists(Guardado.ruta_ranura("1")):
		return "no se escribe ranuras/ranura_1.save"
	if _progreso_en_disco("1") != referencia or _json(Guardado.datos["progreso"]) != referencia:
		return "el progreso de la ranura 1 no es el del guardado v5"
	var p: Dictionary = Guardado.datos["progreso"]
	if _json(p["cinematicas_vistas"]) != _json(["intro", "brief_m1", "brief_m6"]) or _json(p["misiones_desbloqueadas"]) != _json(["m1"]) \
			or String(p["nave"]) != "vector" or String(p["piloto"]) != "mateo" or int(p["creditos"]) != 0:
		return "se pierde algo del progreso de Juan: %s" % _json(p)
	var global: Dictionary = _leer_dic(ruta)
	if int(global.get("version", 0)) != Guardado.VERSION or global.has("progreso"):
		return "el archivo global no queda en v6 sin progreso"
	if String((global.get("ajustes", {}) as Dictionary).get("preset", "")) != "ultra" or String(Guardado.datos["ajustes"]["preset"]) != "ultra":
		return "se pierde el preset gráfico (ultra)"
	if not bool((global.get("tutoriales", {}) as Dictionary).get("overshoot", false)) \
			or not bool((Guardado.datos.get("tutoriales", {}) as Dictionary).get("overshoot", false)):
		return "se pierde el tutorial ya visto (overshoot)"
	if String(global.get("ranura", "")) != "1":
		return "el global no recuerda la ranura activa"
	if not Guardado.hay_campanas() or bool(Guardado.resumen("1")["vacia"]):
		return "la campaña migrada no aparece en la ranura 1 (no habría Continuar)"
	# Segundo arranque: ya es v6, no se migra otra vez ni se duplica la campaña.
	Guardado.cargar()
	if Guardado.ranura != "1" or _json(Guardado.datos["progreso"]) != referencia or Guardado.existe_ranura("2"):
		return "el segundo arranque cambia la campaña o la duplica"
	if FileAccess.get_file_as_string(ruta + ".v5") != texto_viejo:
		return "el segundo arranque toca la copia .v5"
	# Si el global se daña y se recupera el .bak viejo (v5), tampoco se vuelve a importar el progreso antiguo.
	(Guardado.datos["progreso"] as Dictionary)["creditos"] = 700
	Guardado.guardar()
	_escribir_texto(ruta, "{roto")
	_escribir_texto(ruta + ".bak", texto_viejo)
	Guardado.cargar()
	if Guardado.existe_ranura("2") or int(Guardado.datos["progreso"]["creditos"]) != 700:
		return "leer un .bak viejo vuelve a importar el progreso antiguo (%d cr)" % int(Guardado.datos["progreso"]["creditos"])
	return ""


func test_migracion_v1_y_progreso_ganado(_arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("migra_v1")
	var v1: Dictionary = {"version": 1, "progreso": {"misiones": {}, "creditos": 750, "mejoras": {"armas": 2}, "naves": ["vector"],
		"arcade": [{"iniciales": "VZ0", "puntaje": 5000}]}, "ajustes": {"vol_master": 0.5, "preset": "bajo"}}
	var texto: String = JSON.stringify(v1)
	_escribir_texto(Guardado.ruta_global(), texto)
	Guardado.cargar()
	var error: String = ""
	var p: Dictionary = Guardado.datos["progreso"]
	if FileAccess.get_file_as_string(Guardado.ruta_global() + ".v1") != texto:
		error = "no queda la copia intacta del v1"
	elif int(p["creditos"]) != 750 or int(p["mejoras"]["armas"]) != 2 or Progreso.records(p, &"normal").size() != 1:
		error = "la cadena de migraciones pierde créditos, mejoras o récords"
	elif int((_leer_dic(Guardado.ruta_ranura("1"))["progreso"] as Dictionary)["creditos"]) != 750:
		error = "la ranura 1 no recibe el progreso del v1"
	elif float(Guardado.datos["ajustes"]["vol_master"]) != 0.5:
		error = "se pierden los ajustes"
	_salir(estado)
	return error


func test_ranuras_independientes_y_ajustes_globales(_arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("independientes")
	var error: String = ""
	if Guardado.hay_campanas() or Guardado.ranura_libre() != "1":
		error = "un guardado recién creado no debería tener campañas"
	if error.is_empty() and (not Guardado.crear_ranura("1") or not FileAccess.file_exists(Guardado.ruta_ranura("1"))):
		error = "crear una campaña no escribe su ranura"
	Guardado.datos["progreso"]["creditos"] = 500
	Guardado.guardar()
	if error.is_empty() and (not Guardado.crear_ranura("2") or int(Guardado.datos["progreso"]["creditos"]) != 0):
		error = "la campaña nueva de la ranura 2 no empieza limpia"
	Guardado.datos["progreso"]["creditos"] = 900
	Guardado.datos["ajustes"]["preset"] = "alto"
	Guardado.guardar()
	if error.is_empty() and Guardado.crear_ranura("2"):
		error = "crear_ranura pisa una ranura ocupada"
	if error.is_empty() and (not Guardado.usar_ranura("1") or int(Guardado.datos["progreso"]["creditos"]) != 500):
		error = "al volver a la ranura 1 no está su progreso"
	if error.is_empty() and String(Guardado.datos["ajustes"]["preset"]) != "alto":
		error = "los ajustes no son globales (cambian con la ranura)"
	if error.is_empty() and (_creditos("2") != 900 or bool(Guardado.resumen("2")["vacia"]) or not bool(Guardado.resumen("3")["vacia"])):
		error = "el resumen de las ranuras no dice la verdad"
	# "Salir y volver a entrar": se abre la última campaña usada, con todo.
	Guardado.usar_ranura("2")
	Guardado.cargar()
	if error.is_empty() and (Guardado.ranura != "2" or int(Guardado.datos["progreso"]["creditos"]) != 900 or _creditos("1") != 500):
		error = "al reabrir no vuelve la última campaña usada (ranura %s)" % Guardado.ranura
	if error.is_empty() and String(Guardado.datos["ajustes"]["preset"]) != "alto":
		error = "los ajustes no sobreviven al reinicio"
	# Una ranura dañada se recupera de su .bak.
	Guardado.datos["progreso"]["creditos"] = 950
	Guardado.guardar()
	_escribir_texto(Guardado.ruta_ranura("2"), "{\"version\": 6, \"progr")
	Guardado.cargar()
	if error.is_empty() and int(Guardado.datos["progreso"]["creditos"]) != 900:
		error = "una ranura dañada no se recupera de su .bak (%d cr)" % int(Guardado.datos["progreso"]["creditos"])
	_salir(estado)
	return error


func test_copiar_y_borrar_mandan_a_la_papelera(_arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("copiar_borrar")
	var error: String = ""
	Guardado.crear_ranura("1")
	Guardado.datos["progreso"]["creditos"] = 500
	Guardado.guardar()
	Guardado.crear_ranura("2")
	Guardado.datos["progreso"]["creditos"] = 900
	Guardado.guardar()
	Guardado.usar_ranura("1")
	if Guardado.copiar_ranura("1", "3") != OK or _creditos("3") != 500 or _creditos("1") != 500:
		error = "copiar a una ranura vacía no deja la misma campaña en las dos"
	if error.is_empty() and not _papelera().is_empty():
		error = "copiar a una ranura vacía no debería usar la papelera"
	if error.is_empty() and (Guardado.copiar_ranura("1", "2") != OK or _creditos("2") != 500):
		error = "copiar encima de una ranura ocupada no la reemplaza"
	var tirados: PackedStringArray = _papelera()
	if error.is_empty() and (tirados.size() != 1 or not tirados[0].begins_with("ranura_2_")
			or int((_leer_dic(Guardado.ruta_papelera().path_join(tirados[0]))["progreso"] as Dictionary)["creditos"]) != 900):
		error = "la campaña reemplazada no está intacta en la papelera: %s" % str(tirados)
	if error.is_empty() and (Guardado.copiar_ranura("1", "1") == OK or Guardado.copiar_ranura("4", "2") == OK
			or Guardado.copiar_ranura("1", Guardado.RANURA_PRUEBA) == OK or Guardado.copiar_ranura(Guardado.RANURA_PRUEBA, "4") == OK):
		error = "se permite una copia sin sentido (misma ranura, origen vacío o ranura PRUEBA)"
	# Borrar la ranura activa: su archivo pasa a la papelera y queda activa otra campaña.
	if error.is_empty() and (Guardado.borrar_ranura("1") != OK or Guardado.existe_ranura("1") or FileAccess.file_exists(Guardado.ruta_ranura("1"))):
		error = "borrar no quita la ranura de la lista"
	tirados = _papelera()
	var hallada: bool = false
	for archivo: String in tirados:
		if archivo.begins_with("ranura_1_") and int((_leer_dic(Guardado.ruta_papelera().path_join(archivo))["progreso"] as Dictionary)["creditos"]) == 500:
			hallada = true
	if error.is_empty() and (tirados.size() != 2 or not hallada):
		error = "la campaña borrada no está intacta en la papelera: %s" % str(tirados)
	if error.is_empty() and (Guardado.ranura == "1" or not Guardado.existe_ranura(Guardado.ranura) or int(Guardado.datos["progreso"]["creditos"]) != 500):
		error = "tras borrar la activa no queda activa otra campaña existente (ranura %s)" % Guardado.ranura
	if error.is_empty() and Guardado.borrar_ranura("4") == OK:
		error = "borrar una ranura vacía debería fallar"
	# Borrar todas: no queda ninguna campaña y el menú ya no ofrecería Continuar; nada se destruyó.
	Guardado.borrar_ranura("2")
	Guardado.borrar_ranura("3")
	if error.is_empty() and (Guardado.hay_campanas() or _papelera().size() != 4):
		error = "tras borrarlas todas siguen saliendo campañas o falta alguna en la papelera (%d)" % _papelera().size()
	_salir(estado)
	return error


## OBLIGATORIA: el código "juanjose" / MODO PRUEBA → guardar → salir (Guardado recreado desde el disco) → Continuar carga
## la campaña normal intacta, byte a byte en lo que es progreso. Y la ranura PRUEBA nunca es la que abre Continuar.
func test_modo_prueba_nunca_pisa_la_campana(_arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("modo_prueba")
	var error: String = _comprobar_modo_prueba()
	_salir(estado)
	return error


## Un Guardado nuevo leído del mismo disco (lo que pasa al cerrar y volver a abrir el juego).
static func _reabrir() -> Node:
	var otro: Node = (load("res://src/autoload/guardado.gd") as GDScript).new()
	otro.set("raiz", Guardado.raiz)
	otro.set("persistir", true)
	otro.call("cargar")
	return otro


func _comprobar_modo_prueba() -> String:
	Guardado.crear_ranura("1")
	Guardado.datos["progreso"] = _vivido()
	Guardado.guardar()
	var antes: String = _progreso_en_disco("1")
	if antes != _json(Guardado.datos["progreso"]) or int(Guardado.datos["progreso"]["creditos"]) != 1234:
		return "la campaña de partida no se guardó bien"
	# 1) Código en plena campaña, se guarda varias veces y se "juega" con todo.
	if not ModoPrueba.activar(null) or int(Guardado.datos["progreso"]["creditos"]) != DatosCodigoPrueba.CREDITOS:
		return "el código no activa el modo prueba"
	Guardado.guardar()
	(Guardado.datos["progreso"] as Dictionary)["nave"] = String(DatosNaves.ORDEN[DatosNaves.ORDEN.size() - 1])
	Progreso.comprar_mejora(Guardado.datos["progreso"], "armas")
	Guardado.guardar()
	if _progreso_en_disco("1") != antes:
		return "el MODO PRUEBA llegó al archivo de la campaña"
	if FileAccess.get_file_as_string(Guardado.ruta_ranura("1")).contains(DatosCodigoPrueba.CLAVE_FOTO):
		return "el archivo de la campaña guarda rastro del modo prueba"
	# 2) Salir con el modo activo y volver a abrir: Continuar = la campaña normal, intacta.
	var otro: Node = _reabrir()
	var p_otro: Dictionary = (otro.get("datos") as Dictionary)["progreso"]
	var fallo: String = ""
	if String(otro.get("ranura")) != "1":
		fallo = "al reabrir no se carga la campaña normal (ranura %s)" % String(otro.get("ranura"))
	elif _json(p_otro) != antes or ModoPrueba.en_progreso(p_otro):
		fallo = "al reabrir, Continuar no carga la campaña intacta (%d cr)" % int(p_otro["creditos"])
	otro.free()
	if not fallo.is_empty():
		return fallo
	# 3) Desactivar el código devuelve la campaña exacta también en memoria y en disco.
	ModoPrueba.desactivar(null)
	if _json(Guardado.datos["progreso"]) != antes or _progreso_en_disco("1") != antes:
		return "desactivar el código no devuelve la campaña exacta"
	# 4) La ranura PRUEBA: todo desbloqueado, marcada, aparte. Nunca es la campaña normal ni lo que abre Continuar.
	if not Guardado.usar_ranura(Guardado.RANURA_PRUEBA) or not ModoPrueba.activo() or not ModoPrueba.cartel_visible():
		return "la ranura PRUEBA no abre en modo prueba (con su cartel)"
	if int(Guardado.datos["progreso"]["creditos"]) != DatosCodigoPrueba.CREDITOS or Guardado.ranura_campana != "1":
		return "la ranura PRUEBA no da todo o se queda como campaña normal"
	Progreso.comprar_mejora(Guardado.datos["progreso"], "escudo")
	Guardado.guardar()
	if _progreso_en_disco("1") != antes:
		return "jugar en la ranura PRUEBA cambió la campaña normal"
	var ficha: Dictionary = Guardado.resumen(Guardado.RANURA_PRUEBA)
	if bool(ficha["vacia"]) or not bool(ficha["prueba"]) or not FileAccess.file_exists(Guardado.ruta_ranura(Guardado.RANURA_PRUEBA)):
		return "la ranura PRUEBA no queda guardada aparte y marcada"
	otro = _reabrir()
	p_otro = (otro.get("datos") as Dictionary)["progreso"]
	if String(otro.get("ranura")) != "1" or _json(p_otro) != antes:
		fallo = "tras jugar en PRUEBA, Continuar no carga la campaña normal intacta (ranura %s)" % String(otro.get("ranura"))
	otro.free()
	if not fallo.is_empty():
		return fallo
	# 5) De PRUEBA a la campaña: sin modo prueba, sin cartel y con su progreso.
	ModoPrueba.activar(null)
	if not Guardado.usar_ranura("1") or ModoPrueba.activo() or ModoPrueba.cartel_visible() or _json(Guardado.datos["progreso"]) != antes:
		return "al volver de PRUEBA a la campaña queda algo del modo prueba"
	return ""


func test_sin_persistir_las_ranuras_viven_en_memoria(_arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("memoria", false)
	var error: String = ""
	Guardado.datos["progreso"]["creditos"] = 300
	if Guardado.guardar() != OK:
		error = "guardar sin persistir debe devolver OK"
	if error.is_empty() and (not Guardado.crear_ranura("2") or int(Guardado.datos["progreso"]["creditos"]) != 0):
		error = "sin persistir no se puede abrir otra campaña en memoria"
	Guardado.datos["progreso"]["creditos"] = 800
	if error.is_empty() and (not Guardado.usar_ranura("1") or int(Guardado.datos["progreso"]["creditos"]) != 300):
		error = "sin persistir se pierde la campaña anterior al cambiar de ranura"
	if error.is_empty() and (_creditos("2") != 800 or Guardado.copiar_ranura("2", "3") != OK or _creditos("3") != 800):
		error = "sin persistir no funcionan el resumen o la copia"
	if error.is_empty() and (Guardado.borrar_ranura("3") != OK or Guardado.existe_ranura("3") or Guardado._papelera_memoria.size() != 1):
		error = "sin persistir, borrar no manda a la papelera (en memoria)"
	if error.is_empty() and (FileAccess.file_exists(Guardado.ruta_global()) or DirAccess.dir_exists_absolute(Guardado.raiz.path_join(Guardado.CARPETA_RANURAS))):
		error = "sin persistir se escribió en el disco"
	_salir(estado)
	return error


func test_tiempo_jugado_y_fecha(_arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("tiempo")
	var error: String = ""
	Guardado.crear_ranura("1")
	Guardado.sumar_tiempo(125.0)
	Guardado.sumar_tiempo(-5.0)
	Guardado.guardar()
	Guardado.cargar()
	var m: Dictionary = Guardado.resumen("1")["meta"]
	if absf(float(m["tiempo"]) - 125.0) > 0.01:
		error = "el tiempo jugado no se guarda (%.1f s)" % float(m["tiempo"])
	elif int(m["fecha"]) < int(Time.get_unix_time_from_system()) - 120 or int(m["creada"]) <= 0:
		error = "la ranura no guarda la fecha de la última partida"
	elif SelectorRanuras.texto_tiempo(125.0) != "2 min" or SelectorRanuras.texto_tiempo(3725.0) != "1 h 02 min":
		error = "tiempo mal escrito: %s / %s" % [SelectorRanuras.texto_tiempo(125.0), SelectorRanuras.texto_tiempo(3725.0)]
	elif SelectorRanuras.texto_fecha(0) != "—" or SelectorRanuras.texto_fecha(int(m["fecha"])).length() != 16:
		error = "fecha mal escrita: %s" % SelectorRanuras.texto_fecha(int(m["fecha"]))
	_salir(estado)
	return error


func test_mapa_estelar_de_la_ranura(_arbol: SceneTree) -> String:
	var lista: Array[Dictionary] = MapaRanura.estado(_vivido())
	if lista.size() != DatosCampana.ORDEN.size():
		return "el mapa no tiene un sistema por misión"
	if not bool(lista[0]["completada"]) or String(lista[0]["medalla"]) != "oro" or not bool(lista[0]["jefe"]):
		return "m1 completada con oro y jefe vencido no se ve en el mapa: %s" % str(lista[0])
	if bool(lista[1]["completada"]) or not bool(lista[1]["abierta"]) or bool(lista[2]["abierta"]) or bool(lista[1]["jefe"]):
		return "m2 (siguiente) o m3 (cerrada) mal en el mapa"
	if MapaRanura.completadas(_vivido()) != 1 or MapaRanura.jefes_vencidos(_vivido()) != 1 or MapaRanura.completadas({}) != 0:
		return "cuentas del mapa mal"
	for id: StringName in DatosCampana.ORDEN:
		if MapaRanura.jefe_de(id).is_empty():
			return "no se encuentra el jefe de %s" % id
	if SelectorRanuras.texto_medallas(_vivido()).find("1") < 0:
		return "el resumen de medallas no cuenta el oro"
	return ""


func test_selector_cargar_nueva_copiar_y_borrar_con_foco(arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("selector", false)
	Guardado.crear_ranura("1")
	Guardado.datos["progreso"] = _vivido()
	var sel: SelectorRanuras = SelectorRanuras.new()
	sel.modo = &"continuar"
	arbol.root.add_child(sel)
	var error: String = _comprobar_selector(sel)
	arbol.root.remove_child(sel)
	sel.free()
	_salir(estado)
	return error


func test_continuar_exige_una_campana_legible(arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("continuar_legible")
	var ruta: String = Guardado.ruta_ranura("2")
	_escribir_texto(ruta, "incompleto")
	var menu: MenuPrincipal = MenuPrincipal.new()
	arbol.root.add_child(menu)
	var error: String = ""
	if menu._btn_continuar != null or not FileAccess.file_exists(ruta) or not Guardado.existe_ranura("2"):
		error = "un archivo ilegible no debe ofrecer Continuar, moverse ni dejar de reservar su ranura"
	menu.free()
	_escribir_texto(ruta + ".bak", _json({"version": Guardado.VERSION, "progreso": _vivido()}))
	menu = MenuPrincipal.new()
	arbol.root.add_child(menu)
	if error.is_empty() and (menu._btn_continuar == null or not FileAccess.file_exists(ruta)):
		error = "un respaldo válido debe ofrecer Continuar sin mover el principal desde el menú"
	menu.free()
	var selector: SelectorRanuras = SelectorRanuras.new()
	selector.modo = &"continuar"
	arbol.root.add_child(selector)
	if error.is_empty() and (selector._seleccion != "2" or selector._btn_principal.text != selector.tr("RAN_CARGAR")):
		error = "Continuar debe enfocar la campaña recuperable"
	selector.free()
	_salir(estado)
	return error


func _comprobar_selector(sel: SelectorRanuras) -> String:
	var pedidas: Array[String] = []
	sel.cargar.connect(func(id: String) -> void: pedidas.append("cargar:" + id))
	sel.nueva.connect(func(id: String) -> void: pedidas.append("nueva:" + id))
	if sel._tarjetas.size() != 5 or not sel._tarjetas.has(Guardado.RANURA_PRUEBA):
		return "el selector no tiene 4 ranuras + PRUEBA"
	var tarjeta_1: Button = (sel._tarjetas["1"] as Dictionary)["boton"]
	if sel._seleccion != "1" or not tarjeta_1.has_focus():
		return "Continuar no deja el foco en la última campaña usada"
	if not ((sel._tarjetas["1"] as Dictionary)["a"] as Label).text.contains("1/6") or sel._btn_principal.text != sel.tr("RAN_CARGAR"):
		return "la tarjeta de la campaña no enseña su progreso (%s)" % ((sel._tarjetas["1"] as Dictionary)["a"] as Label).text
	if ((sel._tarjetas["2"] as Dictionary)["a"] as Label).text != sel.tr("RAN_VACIA") or not sel._btn_copiar.focus_mode == Control.FOCUS_ALL:
		return "la ranura vacía no dice Nueva campaña"
	# Mando/teclado: abajo recorre las ranuras y llega a las acciones; desde ellas, arriba vuelve a la ranura elegida.
	var actual: Control = tarjeta_1
	for _i: int in range(4):
		actual = actual.get_node(actual.focus_neighbor_bottom) as Control
	if actual != (sel._tarjetas[Guardado.RANURA_PRUEBA] as Dictionary)["boton"] or actual.get_node(actual.focus_neighbor_bottom) != sel._btn_principal:
		return "con abajo no se recorren las ranuras hasta las acciones"
	if sel._btn_borrar.get_node(sel._btn_borrar.focus_neighbor_top) != tarjeta_1:
		return "desde las acciones, arriba no vuelve a la ranura elegida"
	tarjeta_1.pressed.emit()
	sel._enfocar("2")
	((sel._tarjetas["2"] as Dictionary)["boton"] as Button).pressed.emit()
	sel._enfocar(Guardado.RANURA_PRUEBA)
	sel._btn_principal.pressed.emit()
	if pedidas != ["cargar:1", "nueva:2", "cargar:prueba"]:
		return "pulsar las ranuras no pide cargar / nueva / prueba: %s" % str(pedidas)
	if not sel._btn_copiar.disabled or sel._btn_borrar.disabled == false and not Guardado.existe_ranura(Guardado.RANURA_PRUEBA):
		return "la ranura PRUEBA vacía deja copiar o borrar"
	# Copiar 1 → 3 (vacía: sin confirmación).
	sel._enfocar("1")
	sel._btn_copiar.pressed.emit()
	if sel._copiando != "1" or sel._seleccion != "2" or sel._btn_principal.text != sel.tr("RAN_COPIAR_AQUI"):
		return "Copiar no pasa a elegir destino (foco en la primera libre)"
	sel._enfocar("3")
	sel._btn_principal.pressed.emit()
	if not Guardado.existe_ranura("3") or _creditos("3") != 1234 or not sel._copiando.is_empty() or pedidas.size() != 3:
		return "la copia a una ranura vacía no se hace"
	# Copiar 1 → 3 otra vez (ocupada): pide confirmación con el foco en Cancelar; cancelar no copia.
	sel._enfocar("1")
	sel._btn_copiar.pressed.emit()
	sel._enfocar("3")
	sel._btn_principal.pressed.emit()
	if not sel._confirmacion.visible or not sel._btn_conf_no.has_focus():
		return "pisar una ranura ocupada no pide confirmación (con el foco en Cancelar)"
	sel._btn_conf_no.pressed.emit()
	if sel._confirmacion.visible or Guardado._papelera_memoria.size() != 0:
		return "cancelar la confirmación copió igualmente"
	sel._atras()
	if not sel._copiando.is_empty():
		return "Atrás no cancela la copia"
	# Borrar 3: confirmación (foco en Cancelar) y a la papelera.
	sel._enfocar("3")
	sel._btn_borrar.pressed.emit()
	if not sel._confirmacion.visible or not sel._btn_conf_no.has_focus():
		return "borrar no pide confirmación con el foco en Cancelar"
	sel._btn_conf_si.pressed.emit()
	if Guardado.existe_ranura("3") or Guardado._papelera_memoria.size() != 1 or ((sel._tarjetas["3"] as Dictionary)["a"] as Label).text != sel.tr("RAN_VACIA"):
		return "borrar no vacía la ranura (o no pasa por la papelera)"
	var volvio: Array[bool] = [false]
	sel.volver.connect(func() -> void: volvio[0] = true)
	sel._atras()
	if not volvio[0]:
		return "Atrás no vuelve al menú"
	return ""


func test_menu_jugar_y_continuar_abren_las_ranuras(arbol: SceneTree) -> String:
	var estado: Dictionary = _entrar("menu", false)
	var error: String = ""
	var pedidos: Array[StringName] = []
	var menu: MenuPrincipal = MenuPrincipal.new()
	arbol.root.add_child(menu)
	menu.abrir_ranuras.connect(func(modo_r: StringName) -> void: pedidos.append(modo_r))
	if menu._btn_continuar != null:
		error = "sin campañas guardadas no debería haber Continuar"
	menu._btn_nueva.pressed.emit()
	arbol.root.remove_child(menu)
	menu.free()
	Guardado.crear_ranura("2")
	menu = MenuPrincipal.new()
	arbol.root.add_child(menu)
	menu.abrir_ranuras.connect(func(modo_r: StringName) -> void: pedidos.append(modo_r))
	if error.is_empty() and menu._btn_continuar == null:
		error = "con una campaña guardada falta Continuar"
	elif error.is_empty():
		menu._btn_continuar.pressed.emit()
		if pedidos != [&"jugar", &"continuar"]:
			error = "Jugar y Continuar no abren la selección de ranura: %s" % str(pedidos)
	arbol.root.remove_child(menu)
	menu.free()
	# El flujo: cargar deja activa la ranura elegida; una vacía empieza campaña nueva en ella.
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	flujo._abrir_ranuras(&"jugar")
	if error.is_empty() and (flujo._selector_ranuras == null or flujo._selector_ranuras._seleccion != "1"):
		error = "Jugar no abre el selector con el foco en la primera ranura libre"
	if error.is_empty():
		flujo._selector_ranuras.nueva.emit("3")
		if Guardado.ranura != "3" or not Guardado.existe_ranura("3") or Juego.modo != &"campana":
			error = "elegir una ranura vacía no empieza una campaña en ella"
	flujo._abrir_ranuras(&"continuar")
	if error.is_empty():
		flujo._selector_ranuras.cargar.emit("2")
		if Guardado.ranura != "2" or Guardado.ranura_campana != "2":
			error = "cargar una ranura no la deja activa"
	flujo.queue_free()
	await arbol.process_frame
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Juego.limpiar_eleccion()
	_salir(estado)
	return error
