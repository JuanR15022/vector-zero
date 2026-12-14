extends RefCounted
## v1.2 · Pestaña Accesibilidad de Opciones y sus efectos: texto, subtítulos de radio, daltonismo (Ajustes.color_bando), reducir
## destellos, sacudida de cámara, modo asistido, invertir X, pausa automática (señal del mando) y el recorrido de la pestaña.

## Matrices de Machado 2009 (severidad 1,0) para ver cómo se distinguen los colores de bando en cada tipo de daltonismo.
const SIMULACION: Dictionary = {
	&"protanopia": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
	&"deuteranopia": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
	&"tritanopia": [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
}


func _estado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "ajustes": Guardado.datos["ajustes"], "trauma": Efectos.trauma}
	Guardado.persistir = false
	Guardado.datos["ajustes"] = (estado["ajustes"] as Dictionary).duplicate(true)
	Ajustes.recargar_desde_guardado()
	return estado


func _restaurar(estado: Dictionary) -> void:
	Guardado.datos["ajustes"] = estado["ajustes"]
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = bool(estado["persistir"])
	Efectos.trauma = float(estado["trauma"])


static func _simular(color: Color, modo: StringName) -> Vector3:
	var m: Array = SIMULACION[modo]
	var v: Array[float] = [color.r, color.g, color.b]
	var salida: Array[float] = []
	for i: int in range(3):
		var fila: Array = m[i]
		salida.append(clampf(float(fila[0]) * v[0] + float(fila[1]) * v[1] + float(fila[2]) * v[2], 0.0, 1.0))
	return Vector3(salida[0], salida[1], salida[2])


## Distancia mínima entre los cuatro colores de bando de un modo, vistos con la simulación `como_se_ve`.
static func _minima_distancia(modo: StringName, como_se_ve: StringName) -> float:
	var minima: float = 99.0
	for i: int in range(DatosAccesibilidad.BANDOS.size()):
		for j: int in range(i + 1, DatosAccesibilidad.BANDOS.size()):
			var a: Vector3 = _simular(DatosAccesibilidad.color_bando(modo, DatosAccesibilidad.BANDOS[i]), como_se_ve)
			var b: Vector3 = _simular(DatosAccesibilidad.color_bando(modo, DatosAccesibilidad.BANDOS[j]), como_se_ve)
			minima = minf(minima, a.distance_to(b))
	return minima


func test_colores_de_bando_por_modo(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	var normales: Dictionary = {&"enemigo": Paleta.ROJO_AMENAZA, &"aliado": Paleta.VERDE_VITAL, &"objetivo": Paleta.AMARILLO_BALIZA,
		&"peligro": Paleta.NARANJA_AVISO}
	for bando: StringName in normales:
		if not Ajustes.color_bando(bando).is_equal_approx(normales[bando] as Color):
			error = "sin modo, %s no es su color de siempre" % bando
	for modo: StringName in DatosAccesibilidad.DALTONISMO_MODOS:
		if not error.is_empty():
			break
		Ajustes.cambiar("daltonismo", String(modo))
		if Ajustes.daltonismo() != modo:
			error = "el modo %s no se guarda" % modo
		# Los cuatro colores se distinguen entre sí y de los del modo normal cuando cambian.
		for i: int in range(DatosAccesibilidad.BANDOS.size()):
			for j: int in range(i + 1, DatosAccesibilidad.BANDOS.size()):
				var a: Color = Ajustes.color_bando(DatosAccesibilidad.BANDOS[i])
				var b: Color = Ajustes.color_bando(DatosAccesibilidad.BANDOS[j])
				if Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.3:
					error = "%s: %s y %s casi iguales" % [modo, DatosAccesibilidad.BANDOS[i], DatosAccesibilidad.BANDOS[j]]
		if error.is_empty() and modo != &"ninguno":
			# Visto con la simulación de ese daltonismo, el reparto nuevo separa más los colores que el de siempre.
			var nuevo: float = _minima_distancia(modo, modo)
			var viejo: float = _minima_distancia(&"ninguno", modo)
			if nuevo < 0.45 or nuevo < viejo:
				error = "%s: la distancia mínima simulada es %.2f (la paleta normal da %.2f)" % [modo, nuevo, viejo]
	Ajustes.valores["daltonismo"] = "sinsentido"
	if error.is_empty() and Ajustes.daltonismo() != &"ninguno":
		error = "un modo inválido debe valer 'ninguno'"
	_restaurar(estado)
	return error


func test_reducir_destellos(_arbol: SceneTree) -> String:
	var normal: Vector2 = Efectos.parametros_destello(0.0, 0.55, 0.45, false)
	var reducido: Vector2 = Efectos.parametros_destello(0.0, 0.55, 0.45, true)
	if reducido.x > DatosAccesibilidad.DESTELLO_REDUCIDO_MAX + 0.0001 or reducido.x >= normal.x * 0.5:
		return "el destello reducido sigue siendo opaco (%.2f frente a %.2f)" % [reducido.x, normal.x]
	if reducido.y >= normal.y:
		return "el destello reducido no cae más despacio (%.2f frente a %.2f)" % [reducido.y, normal.y]
	# Sin la opción, un destello suave queda exactamente como siempre.
	var igual: Vector2 = Efectos.parametros_destello(0.0, 0.1, 0.12, false)
	if not is_equal_approx(igual.x, 0.1):
		return "sin reducir, el destello cambia"
	var estado: Dictionary = _estado()
	Ajustes.cambiar("reducir_destellos", true)
	var activo: bool = Ajustes.reducir_destellos()
	_restaurar(estado)
	return "" if activo else "reducir_destellos no se guarda"


func test_sacudida_de_camara(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	Efectos.trauma = 0.0
	Efectos.agregar_trauma(0.4)
	if not is_equal_approx(Efectos.trauma, 0.4):
		error = "con la sacudida al 100 %% el trauma cambió (%.2f)" % Efectos.trauma
	Ajustes.cambiar("sacudida_camara", 50)
	Efectos.trauma = 0.0
	Efectos.agregar_trauma(0.4)
	if error.is_empty() and not is_equal_approx(Efectos.trauma, 0.2):
		error = "con la sacudida al 50 %% el trauma debe ser la mitad (%.2f)" % Efectos.trauma
	Ajustes.cambiar("sacudida_camara", 0)
	Efectos.trauma = 0.0
	Efectos.agregar_trauma(1.0)
	if error.is_empty() and Efectos.trauma != 0.0:
		error = "con la sacudida a 0 la cámara se sacude"
	_restaurar(estado)
	return error


func test_modo_asistido_reduce_el_dano(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	if not is_equal_approx(Ajustes.factor_dano_recibido(), 1.0):
		error = "sin modo asistido el daño recibido cambia"
	var salud: Salud = Salud.new()
	salud.configurar(100.0, 0.0)
	salud.recibir(Golpe.new(20.0))
	if error.is_empty() and not is_equal_approx(salud.vida, 80.0):
		error = "sin factor un golpe de 20 deja %.1f de vida" % salud.vida
	Ajustes.cambiar("modo_asistido", true)
	salud.configurar(100.0, 0.0)
	salud.factor_recibido = Ajustes.factor_dano_recibido()
	salud.recibir(Golpe.new(20.0))
	if error.is_empty() and (not Ajustes.modo_asistido() or not is_equal_approx(salud.vida, 100.0 - 20.0 * DatosAccesibilidad.ASISTIDO_FACTOR_DANO)):
		error = "el modo asistido no reduce el daño (vida %.1f)" % salud.vida
	salud.free()
	_restaurar(estado)
	return error


func test_tamano_de_texto_mueve_el_tema(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var tema: Theme = TemaUI.obtener()
	var base: int = tema.default_font_size
	var error: String = ""
	for porcentaje: int in [115, 130]:
		Ajustes.cambiar("tamano_texto", porcentaje)
		var esperado: int = roundi(float(TemaUI.TAM_BASE_TEXTO) * float(porcentaje) / 100.0)
		if tema.default_font_size != esperado or tema.get_font_size("font_size", "Button") <= TemaUI.TAM_BASE_BOTON:
			error = "al %d %% el tema tiene letra %d (se esperaba %d)" % [porcentaje, tema.default_font_size, esperado]
			break
	Ajustes.valores["tamano_texto"] = 117
	if error.is_empty() and not is_equal_approx(Ajustes.escala_texto(), 1.15):
		error = "un tamaño intermedio no pasa al más cercano de la lista"
	_restaurar(estado)
	if error.is_empty() and tema.default_font_size != base:
		error = "al restaurar los ajustes el texto no vuelve a su tamaño"
	return error


func test_subtitulos_de_radio(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	var panel: RadioPanel = RadioPanel.new()
	arbol.root.add_child(panel)
	await arbol.process_frame
	panel._aplicar_escala(1.0)
	var base: int = panel._texto_lbl.get_theme_font_size("font_size")
	Ajustes.cambiar("subtitulos_tamano", 130)
	panel._aplicar_escala(1.0)
	var grande: int = panel._texto_lbl.get_theme_font_size("font_size")
	if grande <= base or not is_equal_approx(Ajustes.subtitulos_escala(), 1.3):
		error = "los subtítulos al 130 %% no crecen (%d frente a %d)" % [grande, base]
	if error.is_empty():
		Ajustes.cambiar("subtitulos_fondo", true)
		if not Ajustes.subtitulos_fondo_opaco():
			error = "el fondo opaco de los subtítulos no se guarda"
		panel.queue_redraw()
		await arbol.process_frame
	panel.free()
	_restaurar(estado)
	return error


func test_invertir_x(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	if Ajustes.invertir_x():
		error = "invertir X debe empezar apagado"
	Ajustes.cambiar("invertir_x", true)
	if error.is_empty() and not Ajustes.invertir_x():
		error = "invertir X no se guarda"
	Ajustes.restaurar_controles()
	if error.is_empty() and Ajustes.invertir_x():
		error = "restaurar controles no apaga invertir X"
	_restaurar(estado)
	return error


func test_pausa_automatica_y_mando_desconectado(_arbol: SceneTree) -> String:
	# Sin pantalla (headless, bot, perf, capturas) la pausa automática nunca está permitida.
	if Ajustes.pausa_automatica_permitida():
		return "la pausa automática está permitida en headless"
	var estado: Dictionary = _estado()
	var error: String = ""
	if not Ajustes.pausa_automatica():
		error = "la pausa automática debe venir activada"
	Ajustes.cambiar("pausa_automatica", false)
	if error.is_empty() and Ajustes.pausa_automatica():
		error = "la pausa automática no se puede apagar"
	# El mando en uso que se desconecta avisa antes de volver al teclado; otro mando cualquiera no avisa.
	var avisos: Array[int] = [0]
	var al_avisar: Callable = func() -> void: avisos[0] += 1
	Dispositivos.mando_en_uso_desconectado.connect(al_avisar)
	var mando_antes: int = Dispositivos.mando_actual
	var tipo_antes: StringName = Dispositivos.tipo_actual
	Dispositivos._cambiar(Dispositivos.XBOX, 7)
	Dispositivos._al_conectar(3, false)
	if error.is_empty() and avisos[0] != 0:
		error = "avisa al desconectarse un mando que no se usaba"
	Dispositivos._al_conectar(7, false)
	if error.is_empty() and (avisos[0] != 1 or Dispositivos.mando_actual != -1):
		error = "no avisa al desconectarse el mando en uso o no vuelve al teclado"
	Dispositivos.mando_en_uso_desconectado.disconnect(al_avisar)
	Dispositivos._cambiar(tipo_antes, mando_antes)
	_restaurar(estado)
	return error


func test_pestana_accesibilidad_en_opciones(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var opciones: Opciones = Opciones.new()
	arbol.root.add_child(opciones)
	await arbol.process_frame
	var error: String = ""
	if not Opciones.TABS.has(&"accesibilidad") or Opciones.TABS.back() != &"idioma":
		error = "la pestaña Accesibilidad no está (o Idioma dejó de ser la última)"
	if error.is_empty():
		opciones._mostrar_tab(&"accesibilidad")
		await arbol.process_frame
		if not (opciones._paneles[&"accesibilidad"] as Control).visible or (opciones._paneles[&"graficos"] as Control).visible:
			error = "la pestaña Accesibilidad no se muestra"
	if error.is_empty():
		opciones._sel_texto.mover(1)
		opciones._sel_subtitulos.mover(2)
		opciones._chk_subt_fondo.button_pressed = true
		opciones._sel_dalt.mover(1)
		opciones._chk_destellos.button_pressed = true
		opciones._slider_sacudida.value = 40.0
		opciones._chk_asistido.button_pressed = true
		opciones._chk_pausa_auto.button_pressed = false
		if Ajustes.escala_texto() != 1.15 or Ajustes.subtitulos_escala() != 1.3 or not Ajustes.subtitulos_fondo_opaco() \
				or Ajustes.daltonismo() != &"protanopia" or not Ajustes.reducir_destellos() or not is_equal_approx(Ajustes.sacudida_camara(), 0.4) \
				or not Ajustes.modo_asistido() or Ajustes.pausa_automatica():
			error = "los controles de Accesibilidad no llegan a Ajustes"
	if error.is_empty():
		# Las muestras de color siguen al modo elegido.
		var muestra: Label = opciones._fila_muestras.get_node(^"enemigo") as Label
		if not muestra.get_theme_color("font_color").is_equal_approx(Ajustes.color_bando(&"enemigo")):
			error = "las muestras de color no siguen al modo de daltonismo"
	if error.is_empty():
		# Controles y Audio: invertir X y el volumen de interfaz también están, con su estado al abrir.
		opciones._chk_invertir_x.button_pressed = true
		(opciones._sliders_audio["vol_interfaz"] as HSlider).value = 0.3
		if not Ajustes.invertir_x() or not is_equal_approx(Ajustes.volumen_interfaz(), 0.3):
			error = "invertir X o el volumen de interfaz no llegan a Ajustes"
	if error.is_empty():
		# Gráficos: límite de fps, escala 3D, brillo, contraste y contador.
		opciones._sel_fps.mover(1)
		opciones._slider_escala.value = 70.0
		opciones._slider_brillo.value = 1.15
		opciones._slider_contraste.value = 0.9
		opciones._chk_fps.button_pressed = true
		# Por defecto está en "sin límite" (el último); Aceptar/derecha da la vuelta y pasa al primero (30).
		if Ajustes.limite_fps() != DatosGpu.LIMITES_FPS[0] or Ajustes.escala_3d_porcentaje() != 70 or not is_equal_approx(Ajustes.brillo(), 1.15) \
				or not is_equal_approx(Ajustes.contraste(), 0.9) or not Ajustes.mostrar_fps():
			error = "los controles nuevos de Gráficos no llegan a Ajustes"
	if error.is_empty():
		opciones._refrescar_valores()
		if opciones._sel_texto.meta_actual() != 115 or opciones._sel_dalt.meta_actual() != "protanopia" or not opciones._chk_asistido.button_pressed \
				or opciones._slider_escala.value != 70.0 or int(opciones._sel_fps.meta_actual()) != DatosGpu.LIMITES_FPS[0]:
			error = "al refrescar, los controles no muestran lo guardado"
	opciones.free()
	_restaurar(estado)
	return error


func test_textos_nuevos_de_la_v12_en_el_csv(_arbol: SceneTree) -> String:
	var claves: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return "no se pudo leer textos.csv"
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and not fila[1].is_empty() and not fila[2].is_empty():
			claves[fila[0]] = true
	archivo.close()
	var necesarias: Array[String] = ["OPC_TAB_ACCESIBILIDAD", "OPC_VOL_INTERFAZ", "OPC_REDETECTAR", "OPC_DETECTADO", "OPC_FPS_LIMITE",
		"OPC_FPS_SIN_LIMITE", "OPC_FPS_MOSTRAR", "OPC_FPS_CONTADOR", "OPC_ESCALA_3D", "OPC_ESCALA_3D_NOTA", "OPC_BRILLO", "OPC_CONTRASTE",
		"OPC_GPU_COMPAT", "OPC_INVERTIR_X", "OPC_ACC_TEXTO", "OPC_ACC_SUBTITULOS", "OPC_ACC_SUBT_FONDO", "OPC_ACC_DALTONISMO",
		"OPC_ACC_DESTELLOS", "OPC_ACC_SACUDIDA", "OPC_ACC_ASISTIDO", "OPC_ACC_ASISTIDO_NOTA", "OPC_ACC_PAUSA_AUTO", "AVISO_GUARDADO_BAK"]
	for modo: StringName in DatosAccesibilidad.DALTONISMO_MODOS:
		necesarias.append("OPC_DALT_" + String(modo).to_upper())
	for bando: StringName in DatosAccesibilidad.BANDOS:
		necesarias.append("OPC_BANDO_" + String(bando).to_upper())
	for regla: Dictionary in DatosGpu.REGLAS:
		necesarias.append(String(regla["motivo"]))
	necesarias.append("GPU_MOTIVO_DESCONOCIDA")
	for clave: String in necesarias:
		if not claves.has(clave):
			return "falta en textos.csv (es y en): %s" % clave
	return ""
