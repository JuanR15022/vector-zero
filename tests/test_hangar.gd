extends RefCounted
## Pruebas de humo del hangar y el flujo principal: compra mejoras con sus botones y recorre Menú → Hangar →
## Misión → Resultados → Hangar sin errores. No toca el disco (Guardado.persistir = false mientras duran).


func test_hangar_compra(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var p: Dictionary = Guardado.datos["progreso"]
	p["creditos"] = 400
	p["mejoras"] = {"armas": 0, "escudo": 0, "motor": 0}
	var hangar: Hangar = Hangar.new()
	arbol.root.add_child(hangar)
	var armas: Button = (hangar._ramas["armas"] as Array)[1] as Button
	var motor: Button = (hangar._ramas["motor"] as Array)[1] as Button
	var error: String = ""
	if armas.disabled or not "350" in armas.text:
		error = "el botón de Armas Nv.1 no ofrece la compra: %s" % armas.text
	armas.pressed.emit()
	if error.is_empty() and (int(p["mejoras"]["armas"]) != 1 or int(p["creditos"]) != 50):
		error = "el botón no compra: %s" % str(p["mejoras"])
	if error.is_empty() and (not armas.disabled or not motor.disabled):
		error = "deja comprar sin créditos"
	if error.is_empty() and not "50" in hangar._creditos.text:
		error = "no refresca los créditos: %s" % hangar._creditos.text
	hangar.queue_free()
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func test_flujo_hangar_mision_resultados(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	var modo: StringName = Juego.modo
	Guardado.persistir = false
	Juego.modo = &"campana"
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	var error: String = ""
	if flujo._menu == null:
		error = "el flujo no abre el menú principal"
	else:
		flujo._menu._btn_hangar.pressed.emit()
	if error.is_empty() and flujo._hangar == null:
		error = "el menú no abre el hangar"
	if error.is_empty():
		flujo._hangar.despegar.emit(&"prueba")
	await arbol.physics_frame
	if error.is_empty() and (flujo._mision == null or flujo._hangar != null):
		error = "despegar no crea la misión"
	if error.is_empty():
		flujo._mision._terminar(true)
		if flujo._resultados == null:
			error = "al terminar no salen los resultados"
		elif not tr("RES_COMPLETADA") in flujo._resultados._texto.text:
			error = "resultados sin título: %s" % flujo._resultados._texto.text
	flujo._continuar()
	await arbol.process_frame
	if error.is_empty() and (flujo._mision != null or flujo._hangar == null):
		error = "continuar no vuelve al hangar"
	flujo.queue_free()
	await arbol.process_frame
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	Juego.modo = modo
	return error
