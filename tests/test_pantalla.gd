extends RefCounted
## v1.1 · Modo de ventana y resolución (Opciones › Gráficos): por defecto pantalla completa sin bordes a la resolución
## nativa (también para los guardados de la v1), se guarda y se vuelve a leer, atajos Alt+Enter y F11, y las herramientas
## (bot, perf, capturas) conservan su ventana. Sin pantalla (headless) no se toca ninguna ventana: se prueba la lógica.


func _con_ajustes_de_prueba() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "datos": Guardado.datos}
	Guardado.persistir = false
	Guardado.datos = Guardado.nuevo()
	Ajustes.recargar_desde_guardado()
	return estado


func _restaurar(estado: Dictionary) -> void:
	Guardado.datos = estado["datos"]
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = bool(estado["persistir"])


func test_por_defecto_sin_bordes_nativa(_arbol: SceneTree) -> String:
	var estado: Dictionary = _con_ajustes_de_prueba()
	var error: String = ""
	if Ajustes.modo_ventana() != &"sin_bordes" or Ajustes.resolucion() != Ajustes.RESOLUCION_NATIVA or not Ajustes.pantalla_completa():
		error = "un guardado nuevo no arranca en pantalla completa sin bordes a la resolución nativa"
	# Guardado de la v1 (sin modo de ventana, con la casilla vieja en falso): al migrar queda el modo por defecto.
	var viejo: Dictionary = Guardado.nuevo()
	(viejo["ajustes"] as Dictionary).erase("modo_ventana")
	(viejo["ajustes"] as Dictionary).erase("resolucion")
	(viejo["ajustes"] as Dictionary)["pantalla_completa"] = false
	viejo["version"] = 3
	var migrado: Dictionary = Guardado.migrar(viejo)
	var ajustes: Dictionary = migrado["ajustes"]
	if error.is_empty() and (String(ajustes.get("modo_ventana", "")) != "sin_bordes" or String(ajustes.get("resolucion", "")) != "nativa"
			or ajustes.has("pantalla_completa")):
		error = "la migración de un guardado de la v1 no deja sin bordes + nativa"
	# Valores raros en el archivo: se cae al valor por defecto, nunca a un modo inexistente.
	Ajustes.valores["modo_ventana"] = "holograma"
	Ajustes.valores["resolucion"] = "123x45"
	if error.is_empty() and (Ajustes.modo_ventana() != &"sin_bordes" or Ajustes.resolucion() != "nativa"):
		error = "un modo o una resolución inválidos no caen al valor por defecto"
	_restaurar(estado)
	return error


func test_plan_de_pantalla(_arbol: SceneTree) -> String:
	var monitor: Vector2i = Vector2i(2560, 1440)
	var plan: Dictionary = Ajustes.plan_pantalla(&"sin_bordes", "nativa", monitor)
	if int(plan["modo"]) != DisplayServer.WINDOW_MODE_FULLSCREEN or plan["tam"] != monitor or not is_equal_approx(float(plan["escala"]), 1.0):
		return "sin bordes + nativa no es pantalla completa del tamaño del monitor a escala 1"
	plan = Ajustes.plan_pantalla(&"exclusiva", "1920x1080", monitor)
	if int(plan["modo"]) != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN or not is_equal_approx(float(plan["escala"]), 0.75):
		return "exclusiva a 1080p en un monitor 1440p no da modo exclusivo con el 3D al 75 %"
	plan = Ajustes.plan_pantalla(&"ventana", "1600x900", monitor)
	if int(plan["modo"]) != DisplayServer.WINDOW_MODE_WINDOWED or plan["tam"] != Vector2i(1600, 900) or not is_equal_approx(float(plan["escala"]), 1.0):
		return "ventana a 1600x900 no da una ventana de ese tamaño"
	plan = Ajustes.plan_pantalla(&"ventana", "nativa", monitor)
	if plan["tam"] != Vector2i(1920, 1080):
		return "ventana + nativa no elige la mayor resolución que cabe con bordes (%s)" % str(plan["tam"])
	# Una resolución mayor que el monitor (guardado de otro PC) no se aplica.
	plan = Ajustes.plan_pantalla(&"sin_bordes", "3840x2160", Vector2i(1920, 1080))
	if not is_equal_approx(float(plan["escala"]), 1.0):
		return "una resolución mayor que el monitor cambia la escala"
	plan = Ajustes.plan_pantalla(&"ventana", "3840x2160", Vector2i(1920, 1080))
	if (plan["tam"] as Vector2i).x > 1920 or (plan["tam"] as Vector2i).y > 1080:
		return "la ventana queda más grande que el monitor"
	var lista: Array[String] = Ajustes.resoluciones_disponibles(Vector2i(1920, 1080))
	if lista != (["nativa", "1280x720", "1280x800", "1600x900"] as Array[String]):
		return "resoluciones de un monitor 1080p: %s" % str(lista)
	if Ajustes.resoluciones_disponibles(Vector2i.ZERO) != (["nativa"] as Array[String]):
		return "sin monitor conocido solo debe ofrecer la nativa"
	return ""


func test_se_guarda_y_se_lee(_arbol: SceneTree) -> String:
	var estado: Dictionary = _con_ajustes_de_prueba()
	var ruta: String = "user://pruebas/pantalla.save"
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	Ajustes.cambiar("modo_ventana", "exclusiva")
	Ajustes.cambiar("resolucion", "1920x1080")
	var error: String = ""
	if Guardado.escribir(Guardado.datos, ruta) != OK:
		error = "no se pudo escribir el guardado de prueba"
	Guardado.datos = Guardado.nuevo()
	Ajustes.recargar_desde_guardado()
	if error.is_empty() and Ajustes.modo_ventana() != &"sin_bordes":
		error = "el guardado nuevo no volvió al modo por defecto"
	Guardado.datos = Guardado.leer(ruta)
	Ajustes.recargar_desde_guardado()
	if error.is_empty() and (Ajustes.modo_ventana() != &"exclusiva" or Ajustes.resolucion() != "1920x1080"):
		error = "modo de ventana y resolución no sobreviven a guardar y leer"
	for sufijo: String in ["", ".bak"]:
		if FileAccess.file_exists(ruta + sufijo):
			DirAccess.remove_absolute(ruta + sufijo)
	_restaurar(estado)
	return error


func _tecla(codigo: Key, alt: bool = false) -> void:
	for pulsada: bool in [true, false]:
		var evento: InputEventKey = InputEventKey.new()
		evento.physical_keycode = codigo
		evento.keycode = codigo
		evento.alt_pressed = alt
		evento.pressed = pulsada
		Input.parse_input_event(evento)
		Input.flush_buffered_events()


func test_atajos_alt_enter_y_f11(arbol: SceneTree) -> String:
	var estado: Dictionary = _con_ajustes_de_prueba()
	var error: String = ""
	_tecla(KEY_F11)
	if Ajustes.modo_ventana() != &"ventana":
		error = "F11 no pasa de pantalla completa a ventana"
	_tecla(KEY_ENTER, true)
	if error.is_empty() and Ajustes.modo_ventana() != &"sin_bordes":
		error = "Alt+Enter no vuelve a pantalla completa"
	# Vuelve al último modo de pantalla completa usado (exclusiva), no siempre a sin bordes.
	Ajustes.cambiar("modo_ventana", "exclusiva")
	_tecla(KEY_ENTER, true)
	_tecla(KEY_F11)
	if error.is_empty() and Ajustes.modo_ventana() != &"exclusiva":
		error = "el atajo no recuerda el último modo de pantalla completa"
	# Alt+Enter no cuenta como "Aceptar" del botón enfocado; Enter solo, sí. Y con el árbol en pausa también funciona.
	var boton: Button = Button.new()
	var pulsado: Array[int] = [0]
	boton.pressed.connect(func() -> void: pulsado[0] += 1)
	arbol.root.add_child(boton)
	boton.grab_focus()
	arbol.paused = true
	_tecla(KEY_ENTER, true)
	arbol.paused = false
	if error.is_empty() and (pulsado[0] != 0 or Ajustes.modo_ventana() != &"ventana"):
		error = "Alt+Enter pulsa el botón enfocado o no funciona en pausa"
	_tecla(KEY_ENTER)
	if error.is_empty() and pulsado[0] != 1:
		error = "Enter solo dejó de aceptar"
	boton.free()
	# Mientras Opciones captura una tecla para remapear, F11 no alterna la pantalla (se puede asignar a una acción).
	var modo_antes: StringName = Ajustes.modo_ventana()
	Ajustes.atajos_pantalla = false
	_tecla(KEY_F11)
	Ajustes.atajos_pantalla = true
	if error.is_empty() and Ajustes.modo_ventana() != modo_antes:
		error = "F11 alterna la pantalla durante la captura de una tecla"
	_restaurar(estado)
	return error


func test_opciones_selectores_de_ventana(arbol: SceneTree) -> String:
	var estado: Dictionary = _con_ajustes_de_prueba()
	var opciones: Opciones = Opciones.new()
	arbol.root.add_child(opciones)
	await arbol.process_frame
	var error: String = ""
	if opciones._sel_modo.item_count != 3 or String(opciones._sel_modo.meta_actual()) != "sin_bordes":
		error = "el selector de modo de ventana no tiene las 3 opciones o no muestra la actual"
	if error.is_empty() and (opciones._sel_res.item_count < 1 or String(opciones._sel_res.meta_actual()) != "nativa"):
		error = "el selector de resolución no muestra la nativa"
	# Con el mando: derecha sobre el selector pasa a "exclusiva" y se guarda en los ajustes.
	opciones._mostrar_tab(&"graficos")
	opciones._sel_modo.grab_focus()
	var derecha: InputEventJoypadButton = InputEventJoypadButton.new()
	derecha.button_index = JOY_BUTTON_DPAD_RIGHT
	for pulsado: bool in [true, false]:
		derecha.pressed = pulsado
		Input.parse_input_event(derecha.duplicate() as InputEvent)
		Input.flush_buffered_events()
	if error.is_empty() and (Ajustes.modo_ventana() != &"exclusiva" or not opciones._sel_modo.has_focus()):
		error = "derecha en el selector de modo no cambia a exclusiva (o pierde el foco)"
	# El atajo con Opciones abierta deja el selector al día.
	_tecla(KEY_F11)
	if error.is_empty() and String(opciones._sel_modo.meta_actual()) != "ventana":
		error = "F11 con Opciones abierta no actualiza el selector"
	opciones.free()
	_restaurar(estado)
	return error


func test_herramientas_conservan_su_ventana(_arbol: SceneTree) -> String:
	if not Ajustes.ventana_fija_por_args(PackedStringArray(["--path", ".", "--windowed", "--resolution", "1280x720"]), PackedStringArray()):
		return "--windowed/--resolution del motor no fijan la ventana"
	for argumento: String in ["--bot", "--perf", "--jefe=j1", "--cine=intro", "--capturas=logs/x"]:
		if not Ajustes.ventana_fija_por_args(PackedStringArray(), PackedStringArray([argumento])):
			return "%s no fija la ventana" % argumento
	if Ajustes.ventana_fija_por_args(PackedStringArray(["--path", "."]), PackedStringArray(["--mision=m1"])):
		return "el juego normal no debe fijar la ventana"
	if not is_equal_approx(Ajustes.escala_resolucion(), 1.0):
		return "sin pantalla la escala de resolución debe ser 1"
	return ""
