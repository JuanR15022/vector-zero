extends RefCounted
## v1.2 · Stick izquierdo en los menús: ui_up/down/left/right lo incluyen, un empujón da UN paso, mantenido repite a ritmo
## cómodo, la diagonal no da dobles, no actúa sin foco de interfaz (vuelo) ni al remapear.


func _eje(eje: JoyAxis, valor: float) -> void:
	var evento: InputEventJoypadMotion = InputEventJoypadMotion.new()
	evento.device = 0
	evento.axis = eje
	evento.axis_value = valor
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _lista(arbol: SceneTree, n: int) -> Array[Button]:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.name = "CajaStick"
	arbol.root.add_child(caja)
	var botones: Array[Button] = []
	for i: int in range(n):
		var b: Button = Button.new()
		b.text = str(i)
		caja.add_child(b)
		botones.append(b)
	return botones


func _quitar(botones: Array[Button]) -> void:
	var caja: Node = botones[0].get_parent()
	caja.get_parent().remove_child(caja)
	caja.free()


func _foco_n(arbol: SceneTree) -> int:
	var f: Control = arbol.root.gui_get_focus_owner()
	return int(String((f as Button).text)) if f is Button else -1


func test_ui_tiene_stick_izquierdo(_arbol: SceneTree) -> String:
	var ejes: Dictionary = {&"ui_up": [JOY_AXIS_LEFT_Y, -1.0], &"ui_down": [JOY_AXIS_LEFT_Y, 1.0],
		&"ui_left": [JOY_AXIS_LEFT_X, -1.0], &"ui_right": [JOY_AXIS_LEFT_X, 1.0]}
	for accion: StringName in ejes:
		var ok: bool = false
		for e: InputEvent in InputMap.action_get_events(accion):
			if e is InputEventJoypadMotion and (e as InputEventJoypadMotion).axis == int(ejes[accion][0]) \
					and signf((e as InputEventJoypadMotion).axis_value) == float(ejes[accion][1]):
				ok = true
		if not ok:
			return "%s no incluye el stick izquierdo" % accion
		var zona: float = InputMap.action_get_deadzone(accion)
		if zona < 0.3 or zona > 0.7:
			return "%s: zona muerta poco razonable (%f)" % [accion, zona]
	return ""


func test_un_empujon_da_un_paso(arbol: SceneTree) -> String:
	RepetidorStick.instalar()
	await arbol.process_frame
	var b: Array[Button] = _lista(arbol, 8)
	await arbol.process_frame
	b[0].grab_focus()
	# Empujón con varias lecturas por encima de la zona muerta (como un stick real): un solo paso.
	for valor: float in [0.55, 0.7, 0.85, 1.0, 0.95, 0.9]:
		_eje(JOY_AXIS_LEFT_Y, valor)
	await arbol.process_frame
	var error: String = ""
	if _foco_n(arbol) != 1:
		error = "un empujón del stick dio %d pasos (debía dar 1)" % _foco_n(arbol)
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	# Soltar y volver a empujar da otro paso.
	_eje(JOY_AXIS_LEFT_Y, 1.0)
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	if error.is_empty() and _foco_n(arbol) != 2:
		error = "un segundo empujón no da el segundo paso"
	_quitar(b)
	return error


func test_stick_mantenido_repite_a_ritmo_comodo(arbol: SceneTree) -> String:
	RepetidorStick.instalar()
	await arbol.process_frame
	var b: Array[Button] = _lista(arbol, 40)
	await arbol.process_frame
	b[0].grab_focus()
	_eje(JOY_AXIS_LEFT_Y, 1.0)
	var error: String = ""
	var cuadros_retardo: int = int(RepetidorStick.RETARDO * 60.0) - 6
	for i: int in range(cuadros_retardo):
		await arbol.process_frame
	if _foco_n(arbol) != 1:
		error = "antes del retardo el stick mantenido ya repetía (foco %d)" % _foco_n(arbol)
	for i: int in range(60):
		await arbol.process_frame
	var pasos: int = _foco_n(arbol)
	var tiempo: float = float(cuadros_retardo + 60) / 60.0
	var esperados: float = 1.0 + (tiempo - RepetidorStick.RETARDO) / RepetidorStick.INTERVALO
	if error.is_empty() and (pasos < int(esperados) - 3 or pasos > int(esperados) + 3):
		error = "ritmo de repetición fuera de lo previsto: %d pasos (esperados ~%d)" % [pasos, int(esperados)]
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	var congelado: int = _foco_n(arbol)
	for i: int in range(30):
		await arbol.process_frame
	if error.is_empty() and _foco_n(arbol) != congelado:
		error = "al soltar el stick el foco sigue avanzando (pegado)"
	_quitar(b)
	return error


func test_diagonal_sin_dobles(arbol: SceneTree) -> String:
	RepetidorStick.instalar()
	await arbol.process_frame
	var b: Array[Button] = _lista(arbol, 6)
	await arbol.process_frame
	b[2].grab_focus()
	# Diagonal: gana el eje dominante (abajo); la componente horizontal débil no suma un paso.
	_eje(JOY_AXIS_LEFT_X, 0.6)
	_eje(JOY_AXIS_LEFT_Y, 0.95)
	var n: int = _foco_n(arbol)
	_eje(JOY_AXIS_LEFT_X, 0.0)
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	var error: String = ""
	if n != 3 and n != 2:
		error = "la diagonal dio un salto raro (foco %d)" % n
	_quitar(b)
	return error


func test_direccion_pura(_arbol: SceneTree) -> String:
	if RepetidorStick.direccion(0.3, 0.3) != &"":
		return "dentro de la zona muerta no debe haber dirección"
	if RepetidorStick.direccion(0.0, -0.9) != &"ui_up" or RepetidorStick.direccion(0.9, 0.1) != &"ui_right":
		return "direcciones básicas mal"
	if RepetidorStick.direccion(0.7, -0.75, &"ui_up") != &"ui_up":
		return "sin histéresis en la diagonal"
	if RepetidorStick.direccion(0.9, -0.4, &"ui_up") != &"ui_right":
		return "no cambia de dirección cuando el otro eje domina con claridad"
	return ""


func test_sin_foco_de_interfaz_no_actua(arbol: SceneTree) -> String:
	RepetidorStick.instalar()
	await arbol.process_frame
	var b: Array[Button] = _lista(arbol, 3)
	await arbol.process_frame
	var foco: Control = arbol.root.gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	_eje(JOY_AXIS_LEFT_Y, 1.0)
	var repetidor: Node = arbol.root.get_node("RepetidorStick")
	var error: String = ""
	if repetidor.get("_accion") != &"":
		error = "sin foco de interfaz (vuelo) el repetidor del stick no debe actuar"
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	_quitar(b)
	return error
