extends RefCounted
## v1.5 · Jugar y Continuar (bloque 2 de la auditoría): sin guardado, con guardado, con guardado inválido y con varias
## ranuras, a través del menú, el selector de ranuras y el flujo reales. Jugar nunca pisa una partida.
## Todo en carpetas propias dentro de user://pruebas (ayudas de tests/test_ranuras.gd).

const R: GDScript = preload("res://tests/test_ranuras.gd")


func _flujo(arbol: SceneTree) -> Flujo:
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	return flujo


func _cerrar(arbol: SceneTree, flujo: Flujo, estado: Dictionary) -> void:
	flujo._abrir_menu()
	arbol.root.remove_child(flujo)
	flujo.queue_free()
	await arbol.process_frame
	await arbol.process_frame
	arbol.paused = false
	Sonido.parar_musica(0.0)
	Juego.limpiar_eleccion()
	R.call(&"_salir", estado)


## Escribe en disco una campaña con progreso en la ranura `id` (como la dejaría el juego) y devuelve su progreso en texto.
func _sembrar(id: String, creditos: int) -> String:
	var p: Dictionary = R.call(&"_vivido")
	p["creditos"] = creditos
	Guardado._almacen_escribir(id, p, {"creada": 100, "fecha": 200 + creditos, "tiempo": 60.0})
	return R.call(&"_progreso_en_disco", id)


func _boton(sel: SelectorRanuras, id: String) -> Button:
	return (sel._tarjetas[id] as Dictionary)["boton"] as Button


func test_sin_guardado_jugar_empieza_en_la_ranura_1(arbol: SceneTree) -> String:
	var estado: Dictionary = R.call(&"_entrar", "jc_sin_guardado")
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	if flujo._menu == null or flujo._menu._btn_continuar != null:
		error = "sin guardado el menú no debe ofrecer Continuar"
	elif not flujo._menu._botones[0] == flujo._menu._btn_nueva or not flujo._menu._btn_nueva.has_focus():
		error = "sin guardado el foco debe empezar en Jugar"
	if error.is_empty():
		flujo._menu._btn_nueva.pressed.emit()
		var sel: SelectorRanuras = flujo._selector_ranuras
		if sel == null or sel.modo != &"jugar" or sel._seleccion != "1" or sel._btn_principal.text != sel.tr("RAN_NUEVA"):
			error = "Jugar debe abrir las ranuras con el foco en la 1 (vacía) y el botón «Nueva campaña»"
		else:
			_boton(sel, "1").pressed.emit()
			# La escena inicial y el briefing se saltan solos sin pantalla; después se monta la Misión 1.
			for i: int in range(6):
				await arbol.process_frame
			if Guardado.ranura != "1" or not Guardado.existe_ranura("1") or flujo._mision == null or flujo._mision.id_mision != &"m1":
				error = "una ranura vacía debe empezar la campaña (escena inicial → Misión 1) en esa ranura"
			elif not Progreso.cinematica_vista(Guardado.datos["progreso"] as Dictionary, &"intro"):
				error = "la campaña nueva no pasó por la escena inicial"
	await _cerrar(arbol, flujo, estado)
	return error


func test_con_guardado_continuar_carga_sin_cambiar_nada(arbol: SceneTree) -> String:
	var estado: Dictionary = R.call(&"_entrar", "jc_con_guardado")
	var antes: String = _sembrar("2", 4321)
	# Como al abrir el juego: la última campaña usada es la 2.
	Guardado.ranura_campana = "2"
	Guardado.ranura = "2"
	Guardado._escribir_global()
	Guardado.cargar()
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	if flujo._menu._btn_continuar == null or not flujo._menu._btn_continuar.has_focus():
		error = "con una campaña guardada el menú debe ofrecer Continuar, con el foco en él"
	if error.is_empty():
		flujo._menu._btn_continuar.pressed.emit()
		var sel: SelectorRanuras = flujo._selector_ranuras
		if sel == null or sel._seleccion != "2" or sel._btn_principal.text != sel.tr("RAN_CARGAR"):
			error = "Continuar debe dejar el foco en la última campaña usada (la 2) con «Cargar campaña»"
		else:
			sel._btn_principal.pressed.emit()
			if flujo._hangar == null or Guardado.ranura != "2" or int((Guardado.datos["progreso"] as Dictionary).get("creditos", 0)) != 4321:
				error = "Continuar debe llevar al hangar con la campaña de la ranura 2"
			elif String(R.call(&"_progreso_en_disco", "2")) != antes:
				error = "cargar una campaña cambió su archivo"
	await _cerrar(arbol, flujo, estado)
	return error


func test_jugar_con_guardado_no_pisa_la_partida(arbol: SceneTree) -> String:
	var estado: Dictionary = R.call(&"_entrar", "jc_no_pisa")
	var antes: String = _sembrar("1", 777)
	Guardado.cargar()
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	flujo._menu._btn_nueva.pressed.emit()
	var sel: SelectorRanuras = flujo._selector_ranuras
	if sel == null or sel._seleccion != "2":
		error = "Jugar con la ranura 1 ocupada debe dejar el foco en la primera libre (la 2), no en la partida guardada"
	if error.is_empty():
		# Pulsar la ranura ocupada desde Jugar la CARGA (nunca empieza otra encima).
		_boton(sel, "1").pressed.emit()
		if flujo._hangar == null or Guardado.ranura != "1" or String(R.call(&"_progreso_en_disco", "1")) != antes:
			error = "pulsar una ranura ocupada desde Jugar debe cargarla intacta"
	if error.is_empty():
		# Guardado.crear_ranura se niega sobre una ranura ocupada, se llame desde donde se llame.
		if Guardado.crear_ranura("1"):
			error = "crear_ranura aceptó una ranura ocupada"
	if error.is_empty():
		flujo._abrir_ranuras(&"jugar")
		_boton(flujo._selector_ranuras, "2").pressed.emit()
		for i: int in range(6):
			await arbol.process_frame
		if Guardado.ranura != "2" or String(R.call(&"_progreso_en_disco", "1")) != antes:
			error = "empezar una campaña en la ranura 2 tocó la ranura 1"
	await _cerrar(arbol, flujo, estado)
	return error


func test_cuatro_ranuras_llenas_jugar_no_empieza_encima(arbol: SceneTree) -> String:
	var estado: Dictionary = R.call(&"_entrar", "jc_llenas")
	var antes: Array[String] = []
	for id: String in Guardado.RANURAS:
		antes.append(_sembrar(id, 100 * int(id)))
	Guardado.ranura_campana = "3"
	Guardado.ranura = "3"
	Guardado._escribir_global()
	Guardado.cargar()
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	flujo._menu._btn_nueva.pressed.emit()
	var sel: SelectorRanuras = flujo._selector_ranuras
	if sel == null or sel._seleccion != "3" or sel._btn_principal.text != sel.tr("RAN_CARGAR"):
		error = "con las cuatro ranuras llenas, Jugar debe dejar el foco en la última usada con «Cargar campaña»"
	elif sel._aviso.text != sel.tr("RAN_AVISO_LLENO"):
		error = "con las cuatro ranuras llenas, Jugar debe explicar cómo hacer sitio"
	if error.is_empty():
		sel._btn_principal.pressed.emit()
		if flujo._hangar == null or Guardado.ranura != "3":
			error = "el botón principal debe cargar la campaña elegida"
	if error.is_empty():
		for i: int in range(Guardado.RANURAS.size()):
			if String(R.call(&"_progreso_en_disco", Guardado.RANURAS[i])) != antes[i]:
				error = "la ranura %s cambió en disco" % Guardado.RANURAS[i]
		# Cambiar de campaña: cada una sigue con lo suyo.
		flujo._abrir_ranuras(&"continuar")
		_boton(flujo._selector_ranuras, "1").pressed.emit()
		if error.is_empty() and (Guardado.ranura != "1" or int((Guardado.datos["progreso"] as Dictionary).get("creditos", 0)) != 100):
			error = "cambiar a la ranura 1 no cargó su progreso"
	await _cerrar(arbol, flujo, estado)
	return error


func test_guardado_invalido_se_aparta_y_se_avisa(arbol: SceneTree) -> String:
	var estado: Dictionary = R.call(&"_entrar", "jc_invalido")
	var buena: String = _sembrar("1", 555)
	# Ranura 2: archivo roto y sin copia. Ranura 3: archivo roto con copia buena (650 créditos).
	R.call(&"_escribir_texto", Guardado.ruta_ranura("2"), "{esto no es json")
	_sembrar("3", 650)
	DirAccess.copy_absolute(Guardado.ruta_ranura("3"), Guardado.ruta_ranura("3") + ".bak")
	R.call(&"_escribir_texto", Guardado.ruta_ranura("3"), "basura que no es un guardado")
	Guardado.cargar()
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	flujo._menu._btn_nueva.pressed.emit()
	var sel: SelectorRanuras = flujo._selector_ranuras
	if Guardado.existe_ranura("2") or not bool(Guardado.resumen("2")["vacia"]) or not "2" in Guardado.ranuras_danadas:
		error = "una ranura ilegible debe quedar libre y marcada como dañada"
	elif not FileAccess.file_exists(Guardado.ruta_ranura("2") + ".corrupto") \
			or FileAccess.get_file_as_string(Guardado.ruta_ranura("2") + ".corrupto") != "{esto no es json":
		error = "el archivo dañado debe quedar apartado tal cual (.corrupto), nunca destruido"
	elif ((sel._tarjetas["2"] as Dictionary)["b"] as Label).text != sel.tr("RAN_DANADA_NOTA"):
		error = "la tarjeta de la ranura dañada no lo avisa"
	elif sel._seleccion != "2":
		error = "Jugar debe ofrecer la ranura que quedó libre"
	if error.is_empty():
		var ficha: Dictionary = Guardado.resumen("3")
		if bool(ficha["vacia"]) or int((ficha["progreso"] as Dictionary).get("creditos", 0)) != 650 or not "3" in Guardado.ranuras_recuperadas:
			error = "una ranura con el archivo roto y la copia buena debe abrirse desde la copia y avisarlo"
		elif not ((sel._tarjetas["3"] as Dictionary)["b"] as Label).text.contains(sel.tr("RAN_RECUPERADA_NOTA")):
			error = "la tarjeta de la ranura recuperada no lo avisa"
	if error.is_empty():
		_boton(sel, "2").pressed.emit()
		for i: int in range(6):
			await arbol.process_frame
		if Guardado.ranura != "2" or flujo._mision == null:
			error = "en la ranura que quedó libre debe poder empezarse una campaña nueva (con su escena inicial)"
		elif String(R.call(&"_progreso_en_disco", "1")) != buena:
			error = "la ranura sana cambió"
	await _cerrar(arbol, flujo, estado)
	return error


func test_global_invalido_no_pierde_las_campanas(arbol: SceneTree) -> String:
	var estado: Dictionary = R.call(&"_entrar", "jc_global")
	var antes: String = _sembrar("2", 888)
	R.call(&"_escribir_texto", Guardado.ruta_global(), "no es un guardado")
	DirAccess.remove_absolute(Guardado.ruta_global() + ".bak")
	Guardado.cargar()
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	if flujo._menu._btn_continuar == null:
		error = "con el archivo global ilegible pero campañas en disco, debe seguir habiendo Continuar"
	else:
		flujo._menu._btn_continuar.pressed.emit()
		var sel: SelectorRanuras = flujo._selector_ranuras
		if sel == null or sel._seleccion != "2":
			error = "Continuar debe dejar el foco en una campaña que existe (la 2), no en una ranura vacía"
		else:
			sel._btn_principal.pressed.emit()
			if Guardado.ranura != "2" or String(R.call(&"_progreso_en_disco", "2")) != antes:
				error = "la campaña no se cargó intacta"
	await _cerrar(arbol, flujo, estado)
	return error


func test_continuar_sin_haber_visto_la_presentacion_la_muestra(arbol: SceneTree) -> String:
	var estado: Dictionary = R.call(&"_entrar", "jc_presentacion")
	# Campaña creada y cerrada antes de ver nada (con créditos de vuelo libre, para que tenga archivo).
	var p: Dictionary = Progreso.normalizar(Progreso.nuevo())
	p["creditos"] = 50
	Guardado._almacen_escribir("1", p, {"creada": 1, "fecha": 2, "tiempo": 0.0})
	Guardado.cargar()
	var error: String = ""
	if not Flujo.falta_presentacion(Guardado.datos["progreso"] as Dictionary, "1"):
		error = "una campaña sin escena inicial ni misiones debe pedir la presentación"
	elif Flujo.falta_presentacion(R.call(&"_vivido"), "1") or Flujo.falta_presentacion(p, Guardado.RANURA_PRUEBA):
		error = "una campaña con misiones completadas (o la ranura PRUEBA) no debe repetir la presentación"
	var flujo: Flujo = _flujo(arbol)
	if error.is_empty():
		flujo._abrir_ranuras(&"continuar")
		_boton(flujo._selector_ranuras, "1").pressed.emit()
		for i: int in range(6):
			await arbol.process_frame
		if not Progreso.cinematica_vista(Guardado.datos["progreso"] as Dictionary, &"intro") or flujo._hangar == null:
			error = "Continuar debe pasar por la escena inicial y acabar en el hangar"
	await _cerrar(arbol, flujo, estado)
	return error
