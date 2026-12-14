extends RefCounted


func test_entradas_de_mando(_arbol: SceneTree) -> String:
	var error: String = ""
	for accion: StringName in Ajustes.ACCIONES_REMAP:
		var encontrados: int = 0
		for enlace: InputEvent in InputMap.action_get_events(accion):
			if not Ajustes.es_evento_mando(enlace):
				continue
			encontrados += 1
			_enviar(enlace, true, 1)
			if not Input.is_action_pressed(accion):
				error = "evento de mando no activa %s" % accion
			_enviar(enlace, false, 1)
			if Input.is_action_pressed(accion):
				error = "soltar el mando dejó activa %s" % accion
			if not error.is_empty():
				return error
		if encontrados == 0:
			return "falta enlace de mando: %s" % accion
	return ""


func test_zona_y_gatillos(_arbol: SceneTree) -> String:
	var original: Dictionary = Ajustes.valores.duplicate(true)
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	Ajustes.cambiar("zona_muerta_mando", 0.4)
	var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eje.axis = JOY_AXIS_LEFT_X
	eje.axis_value = 0.3
	_simular(eje)
	var error: String = ""
	if ControlJugador.ejes_vuelo_mando() != Vector2.ZERO:
		error = "deriva dentro de la zona muerta izquierda"
	eje.axis_value = 0.7
	_simular(eje)
	if not is_equal_approx(ControlJugador.ejes_vuelo_mando().x, 0.5):
		error = "el eje izquierdo no se reescala al salir de la zona muerta"
	_enviar(eje, false)
	eje.axis = JOY_AXIS_RIGHT_Y
	eje.axis_value = -0.3
	_simular(eje)
	if ControlJugador.ejes_mira_mando() != Vector2.ZERO:
		error = "deriva dentro de la zona muerta derecha"
	eje.axis_value = -0.7
	_simular(eje)
	if not is_equal_approx(ControlJugador.ejes_mira_mando().y, 0.5):
		error = "el eje derecho no se reescala al salir de la zona muerta"
	_enviar(eje, false)
	for par: Array in [[JOY_AXIS_TRIGGER_LEFT, &"freno"], [JOY_AXIS_TRIGGER_RIGHT, &"disparo"]]:
		eje.axis = int(par[0]) as JoyAxis
		eje.axis_value = 0.5
		_simular(eje)
		var parcial: float = Input.get_action_strength(par[1])
		eje.axis_value = 1.0
		_simular(eje)
		var total: float = Input.get_action_strength(par[1])
		_enviar(eje, false)
		if parcial <= 0.0 or parcial >= total or not is_equal_approx(total, 1.0):
			error = "%s no conserva la presión analógica" % par[1]
	Guardado.datos["ajustes"] = original
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = persistir
	return error


func test_gatillos_cambian_freno_y_cadencia(_arbol: SceneTree) -> String:
	var nave: Nave = Nave.new()
	nave.datos = Juego.datos_nave()
	nave.vuelo = Vuelo.new(nave.datos)
	var control: ControlJugador = ControlJugador.new()
	var freno_base: float = float(nave.datos["velocidad_freno"])
	var crucero: float = float(nave.datos["velocidad_base"])
	var cadencia_base: float = float(nave.datos["laser_cadencia"])
	var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eje.axis = JOY_AXIS_TRIGGER_LEFT
	eje.axis_value = 0.5
	_simular(eje)
	eje.axis = JOY_AXIS_TRIGGER_RIGHT
	_simular(eje)
	for _paso: int in range(60):
		control.actualizar(1.0 / 60.0, nave)
		nave.vuelo.paso(1.0 / 60.0, control.ejes, 0.0, control.turbo, control.freno, 0, false)
	var error: String = ""
	if nave.vuelo.velocidad <= freno_base or nave.vuelo.velocidad >= crucero:
		error = "L2 parcial no produce una velocidad intermedia"
	if nave.armas.cadencia <= 0.0 or nave.armas.cadencia >= cadencia_base:
		error = "R2 parcial no reduce la cadencia del láser"
	if float(nave.datos["velocidad_freno"]) != freno_base:
		error = "el gatillo modificó la ficha base de la nave"
	_enviar(eje, false)
	eje.axis = JOY_AXIS_TRIGGER_LEFT
	_enviar(eje, false)
	control.actualizar(1.0 / 60.0, nave)
	if nave.armas.cadencia != cadencia_base or float(nave.vuelo.datos["velocidad_freno"]) != freno_base:
		error = "soltar ambos gatillos no recupera la configuración base"
	control.free()
	nave.free()
	return error


func test_actualiza_glifos_en_caliente(arbol: SceneTree) -> String:
	if (Dispositivos.tipo_mando("DualSense Wireless Controller") != Dispositivos.PLAYSTATION
			or Dispositivos.tipo_mando("DualShock 4") != Dispositivos.PLAYSTATION
			or Dispositivos.tipo_mando("Wireless Controller", "030000004c050000e60c000000000000") != Dispositivos.PLAYSTATION
			or Dispositivos.tipo_mando("XInput Controller") != Dispositivos.XBOX
			or Dispositivos.tipo_mando("Mando genérico") != Dispositivos.XBOX):
		return "clasificación incorrecta por nombre o GUID"
	var aviso: IconosEntrada = IconosEntrada.aviso(&"ui_accept", "CINE_GLIFO_MANTENER")
	arbol.root.add_child(aviso)
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_A
	Dispositivos._cambiar(Dispositivos.PLAYSTATION, 0)
	var glifo_ps: Texture2D = aviso._icono.texture
	_enviar(boton, true, 1)
	_enviar(boton, false, 1)
	var glifo_xbox: Texture2D = aviso._icono.texture
	var error: String = ""
	if glifo_ps == null or glifo_xbox == null or glifo_ps == glifo_xbox:
		error = "el aviso no cambia la textura con el último mando"
	var tecla: InputEventKey = InputEventKey.new()
	tecla.physical_keycode = KEY_K
	tecla.pressed = true
	_simular(tecla)
	tecla.pressed = false
	_simular(tecla)
	if Dispositivos.tipo_actual != Dispositivos.TECLADO or not aviso._tecla.visible or aviso._icono.visible:
		error = "el aviso no volvió al teclado con una tecla real"
	aviso.free()
	return error


func test_remapeo_mando_guardado(_arbol: SceneTree) -> String:
	var copia: Dictionary = Guardado.datos
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	Guardado.datos = Guardado.nuevo()
	Ajustes.recargar_desde_guardado()
	var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eje.axis = JOY_AXIS_RIGHT_X
	eje.axis_value = -1.0
	var conflicto: StringName = Ajustes.remapear(&"turbo", eje, true)
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_MISC1
	Ajustes.remapear(&"especial", boton, true)
	var raton: InputEventMouseButton = InputEventMouseButton.new()
	raton.button_index = MOUSE_BUTTON_XBUTTON1
	Ajustes.remapear(&"mira_der", raton, false)
	Ajustes.cambiar("zona_muerta_mando", 0.31)
	Ajustes.cambiar("vibracion_mando", false)
	Ajustes.cambiar("fuerza_vibracion_mando", 0.6)
	var ruta: String = "user://pruebas/mandos_%d_%d.save" % [OS.get_process_id(), Time.get_ticks_usec()]
	var error: String = ""
	if conflicto != &"mira_izq":
		error = "no detectó el conflicto con el eje izquierdo de mira"
	elif Guardado.escribir(Guardado.datos, ruta) != OK:
		error = "no se pudo escribir el guardado de prueba"
	else:
		Ajustes.restaurar_controles()
		Guardado.datos = Guardado.leer(ruta)
		Ajustes.recargar_desde_guardado()
		_enviar(eje, true, 2)
		if not Input.is_action_pressed(&"turbo") or Input.is_action_pressed(&"mira_izq"):
			error = "no se cargó el eje remapeado o quedó duplicado"
		_enviar(eje, false, 2)
		_enviar(boton, true, 2)
		if not Input.is_action_pressed(&"especial"):
			error = "no se cargó el botón MISC1 remapeado"
		_enviar(boton, false, 2)
		if Ajustes.serializar_evento(Ajustes.evento_actual(&"mira_der", false)) != Ajustes.serializar_evento(raton):
			error = "no se cargó el botón adicional del ratón"
		if (not is_equal_approx(Ajustes.zona_muerta_mando(), 0.31)
				or not is_equal_approx(Ajustes.fuerza_vibracion_mando(), 0.6) or Ajustes.vibracion_mando()):
			error = "los ajustes de mando no sobrevivieron al guardado"
		DirAccess.remove_absolute(ruta)
	Guardado.datos = copia
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = persistir
	return error


func test_navegacion_y_captura_desde_opciones(arbol: SceneTree) -> String:
	var copia: Dictionary = Ajustes.valores.duplicate(true)
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	var opciones: Opciones = Opciones.new()
	arbol.root.add_child(opciones)
	await arbol.process_frame
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_DPAD_RIGHT
	for _i: int in range(2):
		_enviar(boton, true)
		_enviar(boton, false)
	boton.button_index = JOY_BUTTON_A
	_enviar(boton, true)
	_enviar(boton, false)
	var error: String = ""
	if opciones._tab_actual != &"controles":
		error = "la cruceta y A no abrieron Controles desde la primera pestaña"
	else:
		boton.button_index = JOY_BUTTON_DPAD_DOWN
		_enviar(boton, true)
		_enviar(boton, false)
		if not opciones._slider_sens.has_focus():
			error = "no se puede bajar de la pestaña al primer control con la cruceta"
		opciones._iniciar_captura(&"barrel", true)
		boton.button_index = JOY_BUTTON_TOUCHPAD
		_enviar(boton, true)
		_enviar(boton, false)
		var asignado: InputEventJoypadButton = Ajustes.evento_actual(&"barrel", true) as InputEventJoypadButton
		if opciones._capturando or asignado == null or asignado.button_index != JOY_BUTTON_TOUCHPAD:
			error = "la captura de mando no reasignó el botón táctil"
	opciones.free()
	Guardado.datos["ajustes"] = copia
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = persistir
	return error


func test_remapeo_anterior_tiene_prioridad_sobre_nuevos_predeterminados(_arbol: SceneTree) -> String:
	var original: Dictionary = Ajustes.valores.duplicate(true)
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_RIGHT_STICK
	Ajustes.cambiar("teclas", {"turbo": {"mando": Ajustes.serializar_evento(boton)}})
	_enviar(boton, true)
	var entrada_correcta: bool = Input.is_action_pressed(&"turbo") and not Input.is_action_pressed(&"especial")
	_enviar(boton, false)
	Guardado.datos["ajustes"] = original
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = persistir
	return "" if entrada_correcta else "un nuevo enlace predeterminado duplicó un remapeo anterior"


func test_vibracion_no_arranca_en_headless(_arbol: SceneTree) -> String:
	var mando_anterior: int = Dispositivos.mando_actual
	var familia_anterior: StringName = Dispositivos.tipo_actual
	Dispositivos._cambiar(Dispositivos.XBOX, 0)
	var activada: bool = Dispositivos.vibrar(&"muerte")
	Dispositivos._cambiar(familia_anterior, mando_anterior)
	return "se intentó iniciar vibración desde headless" if activada else ""


func test_captura_mando_cancela_sin_teclado(arbol: SceneTree) -> String:
	var copia: Dictionary = Ajustes.valores.duplicate(true)
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	var opciones: Opciones = Opciones.new()
	arbol.root.add_child(opciones)
	await arbol.process_frame
	opciones._iniciar_captura(&"barrel", true)
	opciones._process(Opciones.CAPTURA_TIMEOUT + 0.1)
	var error: String = ""
	if opciones._capturando:
		error = "el timeout de captura de mando no canceló la espera"
	opciones._iniciar_captura(&"barrel", true)
	var start_ev: InputEventJoypadButton = InputEventJoypadButton.new()
	start_ev.button_index = JOY_BUTTON_START
	start_ev.pressed = true
	opciones._input(start_ev)
	opciones._start_desde = Time.get_ticks_msec() - 550
	start_ev.pressed = false
	opciones._input(start_ev)
	if error.is_empty() and opciones._capturando:
		error = "mantener Start no canceló la captura de mando"
	opciones.free()
	Guardado.datos["ajustes"] = copia
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = persistir
	return error


## Habilidad del piloto con botón propio: está en el remapeo, tiene enlace sin conflictos en teclado y mando, su
## texto de acción y un glifo distinto para PlayStation, Xbox y teclado (aviso y ranura del HUD).
func test_habilidad_en_remapeo_con_glifos(arbol: SceneTree) -> String:
	if not &"habilidad" in Ajustes.ACCIONES_REMAP or not InputMap.has_action(&"habilidad"):
		return "la acción habilidad no está en el InputMap ni en el remapeo"
	if TranslationServer.translate("ACC_HABILIDAD") == "ACC_HABILIDAD":
		return "falta ACC_HABILIDAD en i18n"
	var textos: Dictionary = {}
	for familia: StringName in [Dispositivos.PLAYSTATION, Dispositivos.XBOX, Dispositivos.TECLADO]:
		var evento: InputEvent = IconosEntrada.evento_para(&"habilidad", familia)
		if evento == null:
			return "habilidad sin enlace para %s" % familia
		var mando: bool = familia != Dispositivos.TECLADO
		if Ajustes.buscar_conflicto(&"habilidad", evento, mando) != &"":
			return "el enlace de habilidad (%s) choca con %s" % [familia, Ajustes.buscar_conflicto(&"habilidad", evento, mando)]
		var texto: String = IconosEntrada.texto_evento(evento, familia)
		if texto.is_empty() and IconosEntrada.textura_evento(evento, familia) == null:
			return "habilidad sin glifo para %s" % familia
		textos[familia] = texto
	if textos[Dispositivos.PLAYSTATION] == textos[Dispositivos.XBOX]:
		return "el glifo de PlayStation y Xbox es el mismo (%s)" % textos[Dispositivos.XBOX]
	# El aviso (IconosEntrada) y la ranura del HUD muestran el enlace del dispositivo activo.
	var anterior: StringName = Dispositivos.tipo_actual
	var mando_anterior: int = Dispositivos.mando_actual
	var aviso: IconosEntrada = IconosEntrada.aviso(&"habilidad", "ACC_HABILIDAD")
	arbol.root.add_child(aviso)
	var error: String = ""
	for familia: StringName in [Dispositivos.PLAYSTATION, Dispositivos.XBOX]:
		Dispositivos._cambiar(familia, 0)
		var glifo: Dictionary = PanelesHud.glifo_accion(&"habilidad")
		if String(glifo.get("texto", "")) != String(textos[familia]) or not aviso.visible:
			error = "el glifo del HUD no sigue al mando %s" % familia
	Dispositivos._cambiar(anterior, mando_anterior)
	aviso.free()
	return error


func _enviar(enlace: InputEvent, activo: bool, dispositivo: int = 0) -> void:
	var evento: InputEvent = enlace.duplicate() as InputEvent
	evento.device = dispositivo
	if evento is InputEventJoypadButton:
		(evento as InputEventJoypadButton).pressed = activo
	elif evento is InputEventJoypadMotion and not activo:
		(evento as InputEventJoypadMotion).axis_value = 0.0
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _simular(evento: InputEvent) -> void:
	Input.parse_input_event(evento.duplicate() as InputEvent)
	Input.flush_buffered_events()


## v1.5 (B-064): la B que cierra la pausa o la tienda es también el tonel. Al volver al vuelo, esa pulsación no hace
## un tonel (ni las demás acciones de un toque); con el vuelo corriendo, la B sí hace su tonel.
func test_boton_que_cierra_menu_no_actua_al_volver(_arbol: SceneTree) -> String:
	if not ControlJugador.tras_paron(100, 90) or ControlJugador.tras_paron(100, 99) or ControlJugador.tras_paron(5, ControlJugador.SIN_LECTURA):
		return "tras_paron mal calculado"
	var nave: Nave = Nave.new()
	nave.datos = Juego.datos_nave()
	nave.vuelo = Vuelo.new(nave.datos)
	var control: ControlJugador = ControlJugador.new()
	var b: InputEventJoypadButton = InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	Input.parse_input_event(b)
	Input.flush_buffered_events()
	var error: String = ""
	if not Input.is_action_just_pressed(&"barrel"):
		error = "la prueba no logró simular la B"
	control.barrel = 0
	control.set("_ultimo_frame", Engine.get_physics_frames() - 30)
	control.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and control.barrel != 0:
		error = "la B que cierra un menú hizo un tonel al volver al vuelo"
	control.barrel = 0
	control.set("_ultimo_frame", Engine.get_physics_frames())
	control.actualizar(1.0 / 60.0, nave)
	if error.is_empty() and control.barrel == 0:
		error = "con el vuelo corriendo la B debe hacer el tonel"
	var suelta: InputEventJoypadButton = InputEventJoypadButton.new()
	suelta.button_index = JOY_BUTTON_B
	suelta.pressed = false
	Input.parse_input_event(suelta)
	Input.flush_buffered_events()
	control.free()
	nave.free()
	return error


func test_b_cierra_pausa_dentro_del_mismo_tick_sin_tonel(arbol: SceneTree) -> String:
	var nave: Nave = Nave.new()
	nave.datos = Juego.datos_nave()
	nave.vuelo = Vuelo.new(nave.datos)
	var control: ControlJugador = ControlJugador.new()
	var pausa: Pausa = Pausa.new()
	arbol.root.add_child(pausa)
	var frame: int = Engine.get_physics_frames()
	control.actualizar(1.0 / 60.0, nave)
	control.consumir()
	pausa.abrir(false)
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_B
	boton.pressed = true
	_simular(boton)
	var cerro_en_el_tick: bool = not pausa.visible and not arbol.paused and Engine.get_physics_frames() == frame
	var pulso_tonel: bool = Input.is_action_just_pressed(&"barrel")
	control.actualizar(1.0 / 60.0, nave)
	var hizo_tonel: bool = control.barrel != 0
	boton.pressed = false
	_simular(boton)
	if pausa.visible:
		pausa.cerrar()
	pausa.free()
	control.free()
	nave.free()
	if not cerro_en_el_tick or not pulso_tonel:
		return "la prueba no cerró la pausa con B dentro del mismo tick"
	return "la B que cerró la pausa hizo un tonel en el mismo tick" if hizo_tonel else ""
