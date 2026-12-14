extends RefCounted
## v1.2 · Rendimiento para la mayoría de los PCs: detección del preset por la GPU (con nombres simulados), primer
## arranque y guardado recuperado, límite de fps, escala 3D propia, brillo/contraste, contador de fps, respaldo a OpenGL
## (Compatibilidad: nada de lo que no existe ahí), "bajo" sin nada caro y versión 1.3.0.

const CASOS_GPU: Array[Array] = [
	# nombre, proveedor, tipo, preset esperado, escala esperada, fps esperado
	["NVIDIA GeForce RTX 4060 Laptop GPU", "NVIDIA", 2, &"ultra", 1.0, 0],
	["NVIDIA GeForce RTX 5070", "NVIDIA", 2, &"ultra", 1.0, 0],
	["NVIDIA GeForce RTX 3060", "NVIDIA", 2, &"alto", 1.0, 0],
	["NVIDIA GeForce RTX 2060", "NVIDIA", 2, &"alto", 1.0, 0],
	["NVIDIA GeForce GTX 1650", "NVIDIA", 2, &"medio", 1.0, 0],
	["NVIDIA GeForce GTX 1050 Ti", "NVIDIA", 2, &"medio", 0.85, 60],
	["NVIDIA GeForce MX150", "NVIDIA", 2, &"bajo", 0.85, 60],
	["AMD Radeon RX 7900 XTX", "AMD", 2, &"ultra", 1.0, 0],
	["AMD Radeon RX 6700 XT", "AMD", 2, &"alto", 1.0, 0],
	["AMD Radeon RX 580", "AMD", 2, &"medio", 1.0, 0],
	["Intel(R) Arc(TM) A770 Graphics", "Intel", 2, &"alto", 1.0, 0],
	["Intel(R) Arc(TM) A380 Graphics", "Intel", 2, &"medio", 0.85, 60],
	["Intel(R) Iris(R) Xe Graphics", "Intel", 1, &"bajo", 0.85, 60],
	["Intel(R) Arc(TM) Graphics", "Intel", 1, &"bajo", 0.85, 60],
	["AMD Radeon(TM) 680M", "AMD", 1, &"bajo", 0.85, 60],
	["AMD Radeon 780M Graphics", "AMD", 1, &"bajo", 0.85, 60],
	["Intel(R) UHD Graphics 620", "Intel", 1, &"bajo", 0.6, 60],
	["Intel(R) HD Graphics 4000", "Intel", 1, &"bajo", 0.6, 60],
	["AMD Radeon(TM) Graphics", "AMD", 1, &"bajo", 0.6, 60],
	["llvmpipe (LLVM 15.0.7, 256 bits)", "Mesa", 4, &"bajo", 0.5, 30],
	["Microsoft Basic Render Driver", "Microsoft", 4, &"bajo", 0.5, 30],
	["GPU desconocida", "Fabricante", 2, &"medio", 1.0, 0],
	["Integrada desconocida", "Fabricante", 1, &"bajo", 0.75, 60],
	["", "", 0, &"medio", 1.0, 0],
]


func _estado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "ajustes": Guardado.datos["ajustes"], "lectura": Guardado.ultima_lectura,
		"preset": Ajustes._preset_forzado}
	Guardado.persistir = false
	Guardado.datos["ajustes"] = (estado["ajustes"] as Dictionary).duplicate(true)
	Ajustes.recargar_desde_guardado()
	return estado


func _restaurar(estado: Dictionary) -> void:
	Ajustes.metodo_simulado = ""
	Ajustes._preset_forzado = estado["preset"]
	Guardado.datos["ajustes"] = estado["ajustes"]
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = bool(estado["persistir"])
	Guardado.ultima_lectura = estado["lectura"]


func test_reglas_de_la_tabla_son_validas(_arbol: SceneTree) -> String:
	for i: int in range(DatosGpu.REGLAS.size()):
		var regla: Dictionary = DatosGpu.REGLAS[i]
		var expresion: RegEx = RegEx.create_from_string(String(regla["patron"]))
		if expresion == null or not expresion.is_valid():
			return "la regla %d no es una expresión regular válida: %s" % [i, regla["patron"]]
		if not Ajustes.GRAFICOS.has(StringName(regla["preset"])):
			return "la regla %d apunta a un preset que no existe: %s" % [i, regla["preset"]]
		var escala: float = float(regla["escala"])
		if escala < float(DatosGpu.ESCALA_3D_MIN) / 100.0 or escala > 1.0 or not int(regla["fps"]) in DatosGpu.LIMITES_FPS:
			return "la regla %d tiene una escala o un límite de fps fuera de las opciones de Opciones" % i
		if TranslationServer.translate(String(regla["motivo"])) == String(regla["motivo"]):
			return "la regla %d no tiene su motivo traducido (%s)" % [i, regla["motivo"]]
	if not 0 in DatosGpu.LIMITES_FPS or DatosGpu.LIMITES_FPS.size() != 6:
		return "los límites de fps no son 30, 60, 90, 120, 144 y sin límite"
	return ""


func test_deteccion_con_nombres_de_gpu_simulados(_arbol: SceneTree) -> String:
	for caso: Array in CASOS_GPU:
		var perfil: Dictionary = DatosGpu.perfil(String(caso[0]), String(caso[1]), int(caso[2]))
		if StringName(perfil["preset"]) != StringName(caso[3]) or not is_equal_approx(float(perfil["escala"]), float(caso[4])) \
				or int(perfil["fps"]) != int(caso[5]):
			return "'%s' (tipo %d): salió %s/%.2f/%d y se esperaba %s/%.2f/%d" % [caso[0], caso[2], perfil["preset"], perfil["escala"],
				perfil["fps"], caso[3], caso[4], caso[5]]
	return ""


func test_deteccion_se_aplica_y_se_muestra_en_opciones(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	# Una integrada moderna: bajo, con la escala propia del preset (0,85), sin tocar la escala guardada, límite de 60 fps.
	var perfil: Dictionary = Ajustes.aplicar_deteccion(Ajustes.deteccion_de("Intel(R) Iris(R) Xe Graphics", "Intel", 1))
	if Ajustes.preset_grafico() != &"bajo" or Ajustes.valores.has("escala_3d") or Ajustes.limite_fps() != 60 \
			or String(Ajustes.valores.get("gpu_detectada", "")) != "Intel(R) Iris(R) Xe Graphics":
		error = "Iris Xe no deja bajo / escala del preset / 60 fps"
	# Una gráfica media con el 3D reducido: medio y escala propia al 85 %.
	if error.is_empty():
		Ajustes.aplicar_deteccion(Ajustes.deteccion_de("NVIDIA GeForce GTX 1050 Ti", "NVIDIA", 2))
		if Ajustes.preset_grafico() != &"medio" or Ajustes.escala_3d_porcentaje() != 85:
			error = "GTX 1050 Ti no deja medio con el 3D al 85 %%: %s %d" % [Ajustes.preset_grafico(), Ajustes.escala_3d_porcentaje()]
	# Opciones › Gráficos: "Detectado: <GPU> → preset X" y el botón "Volver a detectar".
	if error.is_empty():
		var texto: String = Opciones.texto_deteccion(perfil)
		var esperado: String = TranslationServer.translate("OPC_DETECTADO") % ["Intel(R) Iris(R) Xe Graphics",
			TranslationServer.translate("OPC_PRESET_BAJO")]
		if not texto.begins_with(esperado) or not esperado.contains("Intel(R) Iris(R) Xe Graphics") or not esperado.contains(" → "):
			error = "el texto de detección no es 'Detectado: <GPU> → preset X': %s" % texto
	if error.is_empty():
		var opciones: Opciones = Opciones.new()
		arbol.root.add_child(opciones)
		await arbol.process_frame
		if opciones._btn_detectar == null or opciones._lbl_deteccion.text.is_empty():
			error = "Opciones › Gráficos no muestra la detección o el botón"
		else:
			# Sin pantalla no hay GPU que identificar: el botón vuelve a "medio" sin tocar nada más.
			Ajustes.cambiar("preset", "bajo")
			opciones._btn_detectar.pressed.emit()
			if Ajustes.preset_grafico() != &"medio" or not opciones._lbl_deteccion.text.contains("Medio") and not opciones._lbl_deteccion.text.contains("Medium"):
				error = "'Volver a detectar' no aplica ni muestra la detección"
		opciones.free()
	_restaurar(estado)
	return error


func test_primer_arranque_y_guardado_recuperado(_arbol: SceneTree) -> String:
	var ruta: String = "user://pruebas/rendimiento.save"
	var estado: Dictionary = _estado()
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	for sufijo: String in ["", ".bak", ".corrupto", ".tmp"]:
		if FileAccess.file_exists(ruta + sufijo):
			DirAccess.remove_absolute(ruta + sufijo)
	var error: String = ""
	Guardado.leer(ruta)
	if Guardado.ultima_lectura != &"nuevo":
		error = "sin archivos no es un primer arranque (%s)" % Guardado.ultima_lectura
	if error.is_empty():
		Guardado.escribir(Guardado.nuevo(), ruta)
		Guardado.escribir(Guardado.nuevo(), ruta)
		Guardado.leer(ruta)
		if Guardado.ultima_lectura != &"principal":
			error = "un guardado sano no se lee como principal (%s)" % Guardado.ultima_lectura
	if error.is_empty():
		var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
		archivo.store_string("{ esto no es json")
		archivo.close()
		var datos: Dictionary = Guardado.leer(ruta)
		if Guardado.ultima_lectura != &"bak" or not datos.has("progreso"):
			error = "con el principal dañado no se recupera del .bak (%s)" % Guardado.ultima_lectura
	for sufijo2: String in ["", ".bak", ".corrupto", ".tmp"]:
		if FileAccess.file_exists(ruta + sufijo2):
			DirAccess.remove_absolute(ruta + sufijo2)
	# Sin pantalla Ajustes nunca cambia el preset solo, aunque sea el primer arranque.
	var antes: StringName = Ajustes.preset_grafico()
	Guardado.primer_arranque = true
	if Ajustes.deteccion_actual().is_empty() or Ajustes.preset_grafico() != antes:
		error = "la detección cambia el preset sin pedirlo"
	Guardado.primer_arranque = false
	_restaurar(estado)
	return error


func test_escala_3d_unificada(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var vista: SubViewport = SubViewport.new()
	var error: String = ""
	Ajustes.cambiar("preset", "medio")
	if not is_equal_approx(Ajustes.escala_base(), 1.0) or Ajustes.escala_3d_porcentaje() != 100:
		error = "sin tocar la escala debe valer la del preset"
	if error.is_empty():
		Ajustes.cambiar("escala_3d", 70)
		Ajustes.aplicar_escala_3d(vista)
		if not is_equal_approx(vista.scaling_3d_scale, 0.7) or vista.scaling_3d_mode != Viewport.SCALING_3D_MODE_FSR:
			error = "70 %% debe dar escala 0,7 con FSR 1 (%.2f, modo %d)" % [vista.scaling_3d_scale, vista.scaling_3d_mode]
	if error.is_empty():
		Ajustes.cambiar("escala_3d", 100)
		Ajustes.aplicar_escala_3d(vista)
		if not is_equal_approx(vista.scaling_3d_scale, 1.0) or vista.scaling_3d_mode != Viewport.SCALING_3D_MODE_BILINEAR:
			error = "100 %% debe dar escala 1 sin FSR"
	if error.is_empty():
		Ajustes.valores["escala_3d"] = 10
		if not is_equal_approx(Ajustes.escala_base(), 0.5):
			error = "una escala guardada por debajo del 50 %% no se limita"
	if error.is_empty():
		# Elegir un preset devuelve la escala a la del preset; un preset forzado por argumento manda sobre la escala elegida.
		Ajustes.valores["escala_3d"] = 60
		Ajustes.cambiar("preset", "bajo")
		if Ajustes.valores.has("escala_3d") or not is_equal_approx(Ajustes.escala_base(), float(Ajustes.GRAFICOS[&"bajo"]["escala"])):
			error = "elegir un preset no devuelve la escala 3D a la suya"
		Ajustes.valores["escala_3d"] = 60
		Ajustes._preset_forzado = &"alto"
		if not is_equal_approx(Ajustes.escala_base(), 1.0):
			error = "un preset forzado por argumento no manda sobre la escala elegida"
	vista.free()
	_restaurar(estado)
	return error


func test_compatibilidad_apaga_lo_que_no_existe(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	Ajustes.metodo_simulado = Ajustes.METODO_COMPATIBILIDAD
	if not Ajustes.es_compatibilidad():
		error = "no se reconoce gl_compatibility"
	for nivel: StringName in Ajustes.PRESETS_GRAFICOS:
		if not error.is_empty():
			break
		Ajustes._preset_forzado = nivel
		var ficha: Dictionary = Ajustes.ficha_grafica()
		for clave: String in ["vol", "ssao", "ssil", "sdfgi", "ssr", "taa"]:
			if bool(ficha[clave]):
				error = "%s: en Compatibilidad queda encendido %s" % [nivel, clave]
		if error.is_empty() and not is_zero_approx(float(ficha["vol_factor"])):
			error = "%s: la niebla volumétrica conserva densidad en Compatibilidad" % nivel
		var vista: SubViewport = SubViewport.new()
		var entorno: Environment = Environment.new()
		Ajustes.aplicar_preset(entorno, vista)
		if error.is_empty() and (entorno.volumetric_fog_enabled or entorno.ssao_enabled or entorno.ssil_enabled or entorno.sdfgi_enabled
				or entorno.ssr_enabled):
			error = "%s: el Environment tiene efectos que OpenGL no tiene" % nivel
		if error.is_empty() and vista.scaling_3d_scale < 1.0 and vista.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR:
			error = "%s: pide FSR en Compatibilidad (solo existe en Forward+/Mobile)" % nivel
		vista.free()
	# En Forward+ todo sigue como siempre (ultra con sus efectos, bajo con FSR a 0,85).
	Ajustes.metodo_simulado = "forward_plus"
	Ajustes._preset_forzado = &"ultra"
	if error.is_empty() and (not bool(Ajustes.ficha_grafica()["vol"]) or not bool(Ajustes.ficha_grafica()["ssil"])):
		error = "en Forward+ ultra perdió sus efectos"
	var vista2: SubViewport = SubViewport.new()
	Ajustes._preset_forzado = &"bajo"
	Ajustes.aplicar_escala_3d(vista2)
	if error.is_empty() and vista2.scaling_3d_mode != Viewport.SCALING_3D_MODE_FSR:
		error = "en Forward+ bajo debe reescalar con FSR"
	vista2.free()
	_restaurar(estado)
	return error


func test_shaders_con_profundidad_tienen_variante_para_opengl(_arbol: SceneTree) -> String:
	var carpeta: String = "res://src/arte/shaders/"
	var revisados: int = 0
	for archivo: String in DirAccess.get_files_at(carpeta):
		if not archivo.ends_with(".gdshader"):
			continue
		var texto: String = FileAccess.get_file_as_string(carpeta + archivo)
		for sufijo: String in ["hint_depth_texture", "hint_normal_roughness_texture"]:
			var posicion: int = texto.find(sufijo)
			while posicion >= 0:
				revisados += 1
				var abre: int = texto.rfind("#if CURRENT_RENDERER != RENDERER_COMPATIBILITY", posicion)
				var cierra_previo: int = texto.rfind("#endif", posicion)
				var cierra: int = texto.find("#endif", posicion)
				if abre < 0 or cierra < 0 or cierra_previo > abre:
					return "%s usa %s sin quedar dentro de '#if CURRENT_RENDERER != RENDERER_COMPATIBILITY' (rompe en OpenGL)" % [archivo, sufijo]
				posicion = texto.find(sufijo, posicion + 1)
	if revisados == 0:
		return "ningún shader declara la textura de profundidad (¿se renombró mundo_nube?)"
	return ""


func test_bajo_no_deja_nada_caro_encendido(arbol: SceneTree) -> String:
	var ficha: Dictionary = Ajustes.GRAFICOS[&"bajo"]
	for clave: String in ["vol", "ssao", "ssil", "sdfgi", "ssr", "taa", "glow_bicubico"]:
		if bool(ficha[clave]):
			return "bajo tiene encendido %s" % clave
	if int(ficha["msaa"]) != 0 or int(ficha["cascadas"]) != 0 or int(ficha["sombras"]) > 1024 or float(ficha["vol_factor"]) > 0.0:
		return "bajo conserva sombras, MSAA, atlas grande o niebla volumétrica"
	if float(ficha["escala"]) >= 1.0 or float(ficha["lod"]) < 1.0:
		return "bajo no reduce la escala 3D ni el detalle de las mallas"
	var limites: Dictionary = Efectos.limites_preset(&"bajo")
	if bool(limites["motion_blur"]) or int(limites["luces_max"]) > 4 or float(limites["particulas_factor"]) > 0.5:
		return "bajo deja efectos de partículas, luces o motion blur caros"
	# Y en una misión real: la luz principal sin sombras y el Environment sin volumétrica.
	var previo: StringName = Ajustes._preset_forzado
	Ajustes._preset_forzado = &"bajo"
	var padre: Node3D = Node3D.new()
	arbol.root.add_child(padre)
	var mundo: WorldEnvironment = Entorno.crear(padre, DatosCampana.definicion(&"m1")["entorno"])
	var luz: DirectionalLight3D = padre.get_node(^"LuzPrincipal") as DirectionalLight3D
	var error: String = ""
	if luz.shadow_enabled or mundo.environment.volumetric_fog_enabled or mundo.environment.ssao_enabled or mundo.environment.ssil_enabled:
		error = "en bajo la misión tiene sombras o efectos de pantalla caros"
	padre.free()
	Ajustes._preset_forzado = previo
	return error


func test_limite_de_fps_y_contador(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	for limite: int in DatosGpu.LIMITES_FPS:
		Ajustes.cambiar("limite_fps", limite)
		if Ajustes.limite_fps() != limite:
			error = "el límite %d no se conserva" % limite
	Ajustes.valores["limite_fps"] = 77
	if error.is_empty() and Ajustes.limite_fps() != 0:
		error = "un límite inválido debe valer 'sin límite'"
	if error.is_empty():
		Ajustes.cambiar("mostrar_fps", true)
		if Ajustes._capa_fps == null or not Ajustes._capa_fps.visible or not Ajustes.is_processing():
			error = "el contador de fps no aparece al activarlo"
		else:
			Ajustes._process(0.3)
			if not Ajustes._etiqueta_fps.text.contains("FPS"):
				error = "el contador de fps no escribe su lectura"
	if error.is_empty():
		Ajustes.cambiar("mostrar_fps", false)
		if Ajustes._capa_fps.visible or Ajustes.is_processing():
			error = "el contador de fps sigue visible o activo al apagarlo"
	_restaurar(estado)
	return error


func test_brillo_y_contraste(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	var entorno: Environment = Environment.new()
	Ajustes.valores["brillo"] = 1.2
	Ajustes.valores["contraste"] = 1.1
	Ajustes.registrar_entorno(entorno, 1.05, true)
	if not is_equal_approx(entorno.adjustment_brightness, 1.2) or not is_equal_approx(entorno.adjustment_contrast, 1.05 * 1.1) \
			or not entorno.adjustment_enabled:
		error = "brillo y contraste no se aplican sobre el contraste de la misión"
	# En vivo desde Opciones: el mismo Environment se actualiza; el ajuste propio de la misión sigue encendido.
	if error.is_empty():
		Ajustes.cambiar("brillo", 1.0)
		Ajustes.cambiar("contraste", 1.0)
		if not is_equal_approx(entorno.adjustment_brightness, 1.0) or not is_equal_approx(entorno.adjustment_contrast, 1.05) \
				or not entorno.adjustment_enabled:
			error = "el cambio en vivo no llega al Environment"
	var neutro: Environment = Environment.new()
	if error.is_empty():
		Ajustes.registrar_entorno(neutro, 1.0, false)
		if neutro.adjustment_enabled:
			error = "con los valores por defecto el ajuste de color debe quedar apagado (coste cero)"
	if error.is_empty():
		Ajustes.cambiar("brillo", 1.3)
		if not neutro.adjustment_enabled or not is_equal_approx(neutro.adjustment_brightness, 1.3):
			error = "subir el brillo no enciende el ajuste de color"
	# Una misión real lo recibe al crearse.
	if error.is_empty():
		var padre: Node3D = Node3D.new()
		arbol.root.add_child(padre)
		var mundo: WorldEnvironment = Entorno.crear(padre, DatosCampana.definicion(&"m1")["entorno"])
		if not is_equal_approx(mundo.environment.adjustment_brightness, 1.3) or not mundo.environment.adjustment_enabled:
			error = "Entorno.crear no aplica el brillo de Opciones"
		padre.free()
	Ajustes.valores["brillo"] = 9.0
	if error.is_empty() and not is_equal_approx(Ajustes.brillo(), Ajustes.IMAGEN_MAX):
		error = "el brillo no se limita"
	_restaurar(estado)
	return error


func test_volumen_de_interfaz(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	if not is_zero_approx(Ajustes.volumen_interfaz_db()):
		error = "por defecto la interfaz suena a volumen completo"
	Ajustes.cambiar("vol_interfaz", 0.5)
	if error.is_empty() and absf(Ajustes.volumen_interfaz_db() - linear_to_db(0.5)) > 0.01:
		error = "el volumen de interfaz no pasa a decibelios"
	Ajustes.cambiar("vol_interfaz", 0.0)
	if error.is_empty() and Ajustes.volumen_interfaz_db() > -60.0:
		error = "interfaz a 0 debe silenciar los ui_*"
	_restaurar(estado)
	return error


func test_version_y_resoluciones_steam_deck(_arbol: SceneTree) -> String:
	if Ajustes.version() != "1.8.0":
		return "Ajustes.version() = %s" % Ajustes.version()
	var presets: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	if not presets.contains('application/file_version="1.8.0.0"') or not presets.contains('application/product_version="1.8.0.0"'):
		return "export_presets.cfg no tiene la versión 1.8.0.0"
	if Vector2i(1280, 800) not in Ajustes.RESOLUCIONES:
		return "falta 1280x800 (Steam Deck) en la lista de resoluciones"
	var lista: Array[String] = Ajustes.resoluciones_disponibles(Vector2i(1280, 800))
	if lista != (["nativa", "1280x720"] as Array[String]):
		return "en un monitor de 1280x800 se ofrece %s" % str(lista)
	if Ajustes.leer_resolucion("1280x800") != Vector2i(1280, 800):
		return "1280x800 no se lee como resolución válida"
	var plan: Dictionary = Ajustes.plan_pantalla(&"sin_bordes", "nativa", Vector2i(1280, 800))
	if plan["tam"] != Vector2i(1280, 800) or not is_equal_approx(float(plan["escala"]), 1.0):
		return "la Steam Deck en sin bordes nativa no va a 1280x800 sin escala"
	return ""


func test_renderizador_de_respaldo_en_project_godot(_arbol: SceneTree) -> String:
	for ajuste: String in ["fallback_to_vulkan", "fallback_to_d3d12", "fallback_to_opengl3"]:
		if not bool(ProjectSettings.get_setting("rendering/rendering_device/" + ajuste, false)):
			return "rendering/rendering_device/%s no está activado" % ajuste
	var texto: String = FileAccess.get_file_as_string("res://project.godot")
	if not texto.contains("rendering_device/fallback_to_opengl3=true"):
		return "project.godot no declara el respaldo a OpenGL de forma explícita"
	return ""
