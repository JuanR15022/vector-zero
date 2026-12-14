extends RefCounted
## Pruebas de los logros (v1.2): catálogo coherente y alcanzable, evaluación contra el progreso, contadores (MANIOBRA),
## guardados viejos sin la clave, bloqueo en partidas del bot, capa de plataforma (nula, falsa y Steam simulado),
## pantalla de Logros (ocultos como "???", atrás, categorías) y entrada + versión en el menú principal.


## Plataforma falsa: apunta lo que Logros le pide.
class PlataformaFalsa extends Plataforma:
	var logros: Array[StringName] = []
	var presencias: Array[String] = []
	var guardadas: int = 0

	func disponible() -> bool:
		return true

	func desbloquear_logro(id: StringName) -> bool:
		logros.append(id)
		return true

	func guardar_estadisticas() -> void:
		guardadas += 1

	func presencia(clave: StringName, _texto: String) -> void:
		presencias.append(String(clave))


## Steam simulado: tiene los métodos de GodotSteam que usa el adaptador y apunta las llamadas.
class SteamFalso extends RefCounted:
	var llamadas: Array[String] = []

	func setAchievement(nombre: String) -> bool:
		llamadas.append("logro:" + nombre)
		return true

	func storeStats() -> bool:
		llamadas.append("guardar")
		return true

	func setRichPresence(clave: String, valor: String) -> bool:
		llamadas.append("presencia:%s=%s" % [clave, valor])
		return true


## Un objeto sin ningún método de Steam: el adaptador no debe fallar.
class SteamVacio extends RefCounted:
	pass


func _nuevo_logros() -> Node:
	var l: Node = (load("res://src/autoload/logros.gd") as GDScript).new() as Node
	l.set("avisos_activos", false)
	l.set("guardar_al_desbloquear", false)
	return l


func _csv() -> Dictionary:
	var mapa: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	while archivo != null and not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and fila[0] != "keys":
			mapa[fila[0]] = [fila[1], fila[2]]
	return mapa


func _resultado_m1() -> Dictionary:
	return {"mision": "m1", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": 26500,
		"medalla": "oro", "insignias": ["as", "archivista"], "nucleos": [1, 2, 3, 4, 5], "secretos": ["tunel_oeste", "cueva"],
		"creditos_secretos": {"tunel_oeste": 250}, "opcionales": ["extractores"], "rescates": ["orion_9"]}


func test_catalogo_coherente(_arbol: SceneTree) -> String:
	var n: int = DatosLogros.LOGROS.size()
	if n < 25 or n > 30:
		return "debe haber entre 25 y 30 logros, hay %d" % n
	var csv: Dictionary = _csv()
	var patron: RegEx = RegEx.new()
	patron.compile("^[A-Z][A-Z0-9_]*$")
	var vistos: Dictionary = {}
	var ocultos: int = 0
	for l: Dictionary in DatosLogros.LOGROS:
		var id: String = String(l["id"])
		if patron.search(id) == null or id.length() > 64:
			return "id no apto para Steam: " + id
		if vistos.has(id):
			return "id repetido: " + id
		vistos[id] = true
		if not DatosLogros.CATEGORIAS.has(l["cat"] as StringName):
			return "categoría desconocida en " + id
		if bool(l["oculto"]):
			ocultos += 1
		for clave: String in [DatosLogros.clave_nombre(l["id"] as StringName), DatosLogros.clave_desc(l["id"] as StringName)]:
			if not csv.has(clave) or String((csv[clave] as Array)[0]).is_empty() or String((csv[clave] as Array)[1]).is_empty():
				return "falta la traducción es/en de " + clave
		if (l["cond"] as Dictionary).size() != 1:
			return "la condición de %s debe tener una sola clave" % id
	if ocultos < 2:
		return "debe haber algunos logros ocultos"
	for cat: StringName in DatosLogros.CATEGORIAS:
		if not csv.has("LOGROS_CAT_" + String(cat).to_upper()):
			return "falta el nombre de la categoría " + String(cat)
	return ""


func test_objetivos_alcanzables(_arbol: SceneTree) -> String:
	# Los números del catálogo no pueden pedir más de lo que el juego ofrece.
	var secretos: int = 0
	var rescates: int = 0
	for id: StringName in DatosCampana.ORDEN:
		for tramo: Dictionary in DatosCampana.definicion(id)["tramos"] as Array:
			secretos += (tramo.get("secretos", []) as Array).size()
			if tramo.has("rescate"):
				rescates += 1
	var tope: Dictionary = {
		"misiones": DatosCampana.ORDEN.size(),
		"nucleos": DatosCampana.ORDEN.size() * DatosCampana.NUCLEOS_POR_MISION,
		"secretos": secretos,
		"rescates": rescates,
		"desafios": DatosCampana.ORDEN.size() * DatosDesafios.IDS.size(),
		"jefes": DatosJefes.JEFES.size(),
		"pilotos": DatosPilotos.ORDEN.size(),
		"galeria": DatosGaleria.ORDEN.size(),
	}
	for l: Dictionary in DatosLogros.LOGROS:
		var cond: Dictionary = l["cond"] as Dictionary
		for clave: String in cond:
			if tope.has(clave) and int(cond[clave]) > int(tope[clave]):
				return "%s pide %d y el juego solo tiene %d (%s)" % [l["id"], int(cond[clave]), int(tope[clave]), clave]
			if clave in ["medalla_min", "insignia"] and int((cond[clave] as Array)[1]) > DatosCampana.ORDEN.size():
				return "%s pide más misiones de las que hay" % l["id"]
			if clave == "arma_rareza":
				var hay: int = 0
				for aid: StringName in DatosRareza.ORDEN:
					if String(DatosRareza.arma(aid).get("rareza", "")) == String((cond[clave] as Array)[0]):
						hay += 1
				if hay < int((cond[clave] as Array)[1]):
					return "%s pide armas %s que no existen" % [l["id"], (cond[clave] as Array)[0]]
			if clave == "jefe" and not DatosJefes.JEFES.has(StringName(String(cond[clave]))):
				return "jefe inexistente en " + String(l["id"])
			if clave == "mision" and not StringName(String(cond[clave])) in DatosCampana.ORDEN:
				return "misión inexistente en " + String(l["id"])
	return ""


func test_evaluar_y_plataforma(_arbol: SceneTree) -> String:
	var l: Node = _nuevo_logros()
	var falsa: PlataformaFalsa = PlataformaFalsa.new()
	l.set("plataforma", falsa)
	var raiz: Dictionary = {"progreso": Progreso.nuevo()}
	if not (l.call("evaluar", raiz) as Array).is_empty():
		l.free()
		return "un progreso vacío no da logros"
	Progreso.registrar(raiz["progreso"], _resultado_m1())
	var nuevos: Array = l.call("evaluar", raiz)
	for esperado: StringName in [&"PRIMERA_MISION", &"PRIMERA_MEDALLA", &"PRIMER_ORO", &"PRIMER_AS", &"ARCHIVISTA", &"PRIMER_RESCATE", &"PRIMER_SECRETO"]:
		if not esperado in nuevos:
			l.free()
			return "no se otorgó " + String(esperado)
	for no_esperado: StringName in [&"CAMPANA_COMPLETA", &"TODO_ORO", &"NUCLEOS_10", &"PRIMER_JEFE", &"MANIOBRA_1", &"PESADILLA_SUPERADA"]:
		if no_esperado in nuevos:
			l.free()
			return "no debía otorgarse " + String(no_esperado)
	if falsa.logros.size() != nuevos.size():
		l.free()
		return "la plataforma recibió %d de %d logros" % [falsa.logros.size(), nuevos.size()]
	# Idempotente: no se repite ni se vuelve a avisar.
	if not (l.call("evaluar", raiz) as Array).is_empty() or falsa.logros.size() != nuevos.size():
		l.free()
		return "los logros se otorgan una sola vez"
	var guardado: Dictionary = (raiz["logros"] as Dictionary)["conseguidos"] as Dictionary
	if int(guardado["PRIMERA_MISION"]) <= 0:
		l.free()
		return "falta la marca de tiempo"
	if int(l.call("total_conseguidos", raiz)) != nuevos.size():
		l.free()
		return "el total conseguido no cuadra"
	# Sobrevive a un viaje por JSON (el guardado real).
	var json: JSON = JSON.new()
	json.parse(JSON.stringify(raiz))
	if not bool(l.call("conseguido_en", json.data, &"PRIMER_ORO")):
		l.free()
		return "no sobrevive a JSON"
	l.free()
	return ""


func test_condiciones_de_progreso(_arbol: SceneTree) -> String:
	var l: Node = _nuevo_logros()
	var p: Dictionary = Progreso.nuevo()
	var raiz: Dictionary = {"progreso": p}
	# Jefe derrotado, arma legendaria y pilotos / galería salen de la lista guardada.
	(p["derrotados"] as Array).append("j1")
	if (l.call("progreso_id", raiz, &"PRIMER_JEFE") as Vector2i).x != 1:
		l.free()
		return "PRIMER_JEFE no cuenta j1"
	var legendaria: StringName = &""
	for aid: StringName in DatosRareza.ORDEN:
		if String(DatosRareza.arma(aid).get("rareza", "")) == "legendaria":
			legendaria = aid
			break
	(p["armas"] as Array).append(String(legendaria))
	if (l.call("progreso_id", raiz, &"ARMA_LEGENDARIA") as Vector2i).x != 1:
		l.free()
		return "ARMA_LEGENDARIA no cuenta"
	# Contador de MANIOBRA acumulado entre partidas.
	l.call("registrar_resultado", raiz, {"maniobras": 3})
	l.call("registrar_resultado", raiz, {"maniobras": 0})
	l.call("registrar_resultado", raiz, {"maniobras": 22})
	if int(l.call("contador", raiz, "maniobras")) != 25:
		l.free()
		return "el contador de maniobras suma %d" % int(l.call("contador", raiz, "maniobras"))
	var nuevos: Array = l.call("evaluar", raiz)
	if not &"MANIOBRA_1" in nuevos or not &"MANIOBRA_25" in nuevos or not &"PRIMER_JEFE" in nuevos:
		l.free()
		return "faltan logros de contador / jefe"
	# Campaña completa en Difícil y Pesadilla.
	for id: StringName in DatosCampana.ORDEN:
		var f: Dictionary = Progreso.ficha(p, id)
		(f["completada"] as Array).append("normal")
	(Progreso.ficha(p, &"m6")["completada"] as Array).append("pesadilla")
	nuevos = l.call("evaluar", raiz)
	if not &"CAMPANA_COMPLETA" in nuevos or not &"PESADILLA_SUPERADA" in nuevos:
		l.free()
		return "faltan CAMPANA_COMPLETA / PESADILLA_SUPERADA"
	l.free()
	return ""


func test_guardado_viejo_sin_clave(_arbol: SceneTree) -> String:
	var l: Node = _nuevo_logros()
	# Guardado de la v1.1: ni rastro de "logros".
	var viejo: Dictionary = Guardado.nuevo()
	viejo.erase("logros")
	if bool(l.call("conseguido_en", viejo, &"PRIMERA_MISION")) or int(l.call("total_conseguidos", viejo)) != 0:
		l.free()
		return "un guardado viejo debe valer 0 logros"
	if not viejo["logros"] is Dictionary:
		l.free()
		return "no creó el almacén"
	# Datos dañados: se reparan sin fallar.
	var roto: Dictionary = Guardado.nuevo()
	roto["logros"] = "basura"
	l.call("almacen", roto)
	if not (roto["logros"] as Dictionary)["conseguidos"] is Dictionary:
		l.free()
		return "no reparó un almacén dañado"
	var roto2: Dictionary = Guardado.nuevo()
	roto2["logros"] = {"conseguidos": 5, "contadores": []}
	l.call("evaluar", roto2)
	var migrado: Dictionary = Guardado.migrar(JSON.parse_string(JSON.stringify({"version": 3, "progreso": Progreso.nuevo(), "ajustes": {}, "logros": {"conseguidos": {"PRIMER_ORO": 1}}})))
	if not bool(l.call("conseguido_en", migrado, &"PRIMER_ORO")):
		l.free()
		return "la migración pierde la clave de logros"
	l.free()
	return ""


func test_bot_e_inmortal_no_dan_logros(_arbol: SceneTree) -> String:
	var l: Node = _nuevo_logros()
	var guardado_previo: Dictionary = Guardado.datos
	var persistia: bool = Guardado.persistir
	var raiz: Dictionary = Guardado.nuevo()
	Progreso.registrar(raiz["progreso"], _resultado_m1())
	Guardado.datos = raiz
	# Bot / pruebas: Guardado.persistir apagado.
	Guardado.persistir = false
	var permitido_bot: bool = bool(l.call("permitido"))
	l.call("_al_guardar", "")
	l.call("_al_terminar_mision", {"mision": "m1", "maniobras": 9})
	var dio_logros: bool = int(l.call("total_conseguidos", raiz)) > 0 or int(l.call("contador", raiz, "maniobras")) > 0
	Guardado.persistir = persistia
	if permitido_bot or dio_logros:
		Guardado.datos = guardado_previo
		l.free()
		return "el bot (persistir apagado) no debe dar logros"
	# Una partida normal sí (sin escribir disco: guardar_al_desbloquear apagado).
	Guardado.persistir = true
	var permitido_normal: bool = bool(l.call("permitido"))
	l.call("_al_guardar", "")
	var dio_normal: int = int(l.call("total_conseguidos", raiz))
	Guardado.persistir = persistia
	Guardado.datos = guardado_previo
	l.free()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--bot" in args or "--inmortal" in args or "--perf" in args or "--jefe" in args:
		return ""
	if not permitido_normal or dio_normal == 0:
		return "una partida normal debe dar logros (permitido=%s, %d)" % [permitido_normal, dio_normal]
	return ""


func test_plataforma_nula_y_steam(_arbol: SceneTree) -> String:
	var nula: Plataforma = Plataforma.new()
	if nula.disponible() or nula.desbloquear_logro(&"X") or nula.nombre() != "nula":
		return "la plataforma nula no debe actuar"
	nula.guardar_estadisticas()
	nula.presencia(&"menu", "x")
	# Sin singleton "Steam" la detección da la nula (en CI y en esta máquina no hay GodotSteam).
	var detector: Node = _nuevo_logros()
	var detectada: Plataforma = detector.call("detectar_plataforma") as Plataforma
	detector.free()
	if not Engine.has_singleton("Steam") and (detectada.disponible() or detectada.nombre() != "nula"):
		return "sin Steam debe salir la nula"
	var sin_nada: SteamOpcional = SteamOpcional.new()
	if not Engine.has_singleton("Steam"):
		if sin_nada.disponible() or sin_nada.desbloquear_logro(&"X"):
			return "SteamOpcional sin singleton no debe actuar"
		sin_nada.guardar_estadisticas()
		sin_nada.presencia(&"menu", "x")
	var vacio: SteamOpcional = SteamOpcional.new(SteamVacio.new())
	if vacio.desbloquear_logro(&"X"):
		return "sin los métodos de Steam no debe devolver éxito"
	vacio.guardar_estadisticas()
	vacio.presencia(&"menu", "x")
	var falso: SteamFalso = SteamFalso.new()
	var steam: SteamOpcional = SteamOpcional.new(falso)
	if not steam.disponible() or not steam.desbloquear_logro(&"PRIMER_ORO"):
		return "con Steam simulado debe desbloquear"
	steam.presencia(&"vuelo", "En vuelo")
	var esperado: Array[String] = ["logro:PRIMER_ORO", "guardar", "presencia:status=En vuelo", "presencia:pantalla=vuelo"]
	if falso.llamadas != esperado:
		return "llamadas a Steam: %s" % str(falso.llamadas)
	# Logros usa la plataforma que tenga puesta.
	var l: Node = _nuevo_logros()
	l.set("plataforma", SteamOpcional.new(falso))
	falso.llamadas.clear()
	l.call("desbloquear", {"progreso": Progreso.nuevo()}, &"PRIMER_JEFE")
	var ok: bool = falso.llamadas.has("logro:PRIMER_JEFE")
	l.free()
	return "" if ok else "Logros no llamó a la plataforma"


func test_pantalla_logros(arbol: SceneTree) -> String:
	var l: Node = _nuevo_logros()
	var raiz: Dictionary = Guardado.nuevo()
	l.call("desbloquear", raiz, &"PRIMER_ORO")
	var pantalla: PantallaLogros = PantallaLogros.new()
	pantalla._raiz = raiz
	var cerrada: Array[bool] = [false]
	pantalla.volver.connect(func() -> void: cerrada[0] = true)
	arbol.root.add_child(pantalla)
	await arbol.process_frame
	var filas: Array = pantalla._filas.get_children()
	if filas.size() != DatosLogros.LOGROS.size():
		pantalla.queue_free()
		l.free()
		return "la lista muestra %d de %d" % [filas.size(), DatosLogros.LOGROS.size()]
	if not (pantalla._progreso_lbl.text.contains("1") and pantalla._progreso_lbl.text.contains(str(DatosLogros.LOGROS.size()))):
		var texto: String = pantalla._progreso_lbl.text
		pantalla.queue_free()
		l.free()
		return "contador de progreso: " + texto
	# Un logro oculto sin conseguir sale como "???" y no revela su descripción.
	var oculto: Node = pantalla._filas.get_node_or_null("Logro_PESADILLA_SUPERADA")
	var etiquetas: Array[String] = []
	_textos(oculto, etiquetas)
	if oculto == null or not "???" in etiquetas or etiquetas.has(arbol.root.tr(DatosLogros.clave_nombre(&"PESADILLA_SUPERADA"))):
		pantalla.queue_free()
		l.free()
		return "el logro oculto debe verse como ???: %s" % str(etiquetas)
	var conseguido: Node = pantalla._filas.get_node_or_null("Logro_PRIMER_ORO")
	etiquetas.clear()
	_textos(conseguido, etiquetas)
	if conseguido == null or not arbol.root.tr("LOGROS_CONSEGUIDO") in etiquetas:
		pantalla.queue_free()
		l.free()
		return "el logro conseguido debe marcarse"
	# Categorías: filtran la lista.
	pantalla.elegir_categoria(&"flota")
	var en_flota: int = 0
	for ficha: Dictionary in DatosLogros.LOGROS:
		if ficha["cat"] == &"flota":
			en_flota += 1
	if pantalla._filas.get_child_count() != en_flota:
		pantalla.queue_free()
		l.free()
		return "el filtro de categoría muestra %d de %d" % [pantalla._filas.get_child_count(), en_flota]
	# Atrás (Círculo / B / Esc) vuelve.
	var atras: InputEventAction = InputEventAction.new()
	atras.action = &"ui_cancel"
	atras.pressed = true
	pantalla._unhandled_input(atras)
	var volvio: bool = cerrada[0]
	# L1 / R1 cambian de categoría.
	var antes: StringName = pantalla._categoria
	var sig: InputEventAction = InputEventAction.new()
	sig.action = &"ui_tab_next"
	sig.pressed = true
	pantalla._unhandled_input(sig)
	var cambio: bool = pantalla._categoria != antes
	pantalla.queue_free()
	l.free()
	if not volvio:
		return "ui_cancel no emite volver"
	if not cambio:
		return "ui_tab_next no cambia de categoría"
	return ""


func _textos(nodo: Node, salida: Array[String]) -> void:
	if nodo == null:
		return
	if nodo is Label:
		salida.append((nodo as Label).text)
	for h: Node in nodo.get_children():
		_textos(h, salida)


func test_aviso_se_construye(arbol: SceneTree) -> String:
	var tarjeta: PanelContainer = AvisoLogro.tarjeta(&"PRIMER_ORO", 460.0)
	arbol.root.add_child(tarjeta)
	await arbol.process_frame
	var etiquetas: Array[String] = []
	_textos(tarjeta, etiquetas)
	tarjeta.queue_free()
	if not arbol.root.tr(DatosLogros.clave_nombre(&"PRIMER_ORO")) in etiquetas:
		return "el aviso no muestra el nombre: %s" % str(etiquetas)
	# En headless el autoload no muestra avisos ni deja cola.
	var l: Node = (load("res://src/autoload/logros.gd") as GDScript).new() as Node
	l.set("guardar_al_desbloquear", false)
	l.call("desbloquear", {"progreso": Progreso.nuevo()}, &"PRIMER_ORO")
	var cola: Array = l.get("_cola")
	var vacia: bool = cola.is_empty() or DisplayServer.get_name() != "headless"
	l.free()
	return "" if vacia else "en headless no debe quedar cola de avisos"


func test_menu_con_logros_y_version(arbol: SceneTree) -> String:
	var menu: MenuPrincipal = MenuPrincipal.new()
	arbol.root.add_child(menu)
	await arbol.process_frame
	var boton: Button = menu._btn_logros
	if boton == null or boton.text != arbol.root.tr("MENU_LOGROS"):
		menu.queue_free()
		return "falta el botón Logros"
	var version: Label = menu.get_node_or_null("Version") as Label
	var esperada: String = MenuPrincipal.version_texto()
	if esperada.is_empty() or version == null or not version.text.contains(esperada):
		menu.queue_free()
		return "falta la versión visible (%s)" % esperada
	if esperada != String(ProjectSettings.get_setting("application/config/version", "")) and not Ajustes.has_method(&"version"):
		menu.queue_free()
		return "la versión no sale de application/config/version"
	boton.pressed.emit()
	await arbol.process_frame
	var abierta: bool = menu._pantalla_logros != null and menu._pantalla_logros.is_inside_tree()
	if abierta:
		menu._pantalla_logros.volver.emit()
		await arbol.process_frame
	var cerrada: bool = menu._pantalla_logros == null
	menu.queue_free()
	if not abierta:
		return "el botón no abre la pantalla de logros"
	return "" if cerrada else "no se cierra la pantalla de logros"
