extends RefCounted
## Catálogo y estado lógico del sonido, comprobables sin dispositivo de audio.


func test_archivos_del_catalogo(_arbol: SceneTree) -> String:
	for id: StringName in DatosAudio.EFECTOS:
		var ficha: Array = DatosAudio.EFECTOS[id]
		var ruta: String = String(ficha[DatosAudio.CampoEfecto.RUTA])
		if not FileAccess.file_exists(ruta) and not ResourceLoader.exists(ruta):
			return "falta el efecto %s: %s" % [id, ruta]
	for id: StringName in DatosAudio.MISIONES:
		var pistas: Array = DatosAudio.MISIONES[id]
		if pistas.size() != 3:
			return "faltan capas en %s: se esperaban base, combate y jefe" % id
		for ruta: String in pistas:
			if not FileAccess.file_exists(ruta) and not ResourceLoader.exists(ruta):
				return "falta la capa %s" % ruta
	for id: StringName in DatosAudio.PISTAS:
		var ruta: String = String(DatosAudio.PISTAS[id])
		if not FileAccess.file_exists(ruta) and not ResourceLoader.exists(ruta):
			return "falta la pista %s: %s" % [id, ruta]
	return ""


func test_ids_de_efectos_usados_en_src(_arbol: SceneTree) -> String:
	# También cubre los avisos de enemigos y jefes elegidos desde datos.
	var patron: RegEx = RegEx.new()
	var expresion: String = r'(?:Sonido\.efecto\(\s*&?|\befecto\(\s*&|avisar_ataque\(\s*&?|"(?:sonido_aviso|sonido|sfx)"\s*:\s*&?|\.get\("(?:sonido_aviso|sonido)"\s*,\s*&?)"([a-z_0-9]+)"'
	if patron.compile(expresion) != OK:
		return "no se pudo preparar la búsqueda de IDs de sonido"
	return _revisar_llamadas("res://src", patron)


func _revisar_llamadas(carpeta: String, patron: RegEx) -> String:
	for archivo: String in DirAccess.get_files_at(carpeta):
		if not archivo.ends_with(".gd"):
			continue
		var ruta: String = carpeta.path_join(archivo)
		for llamada: RegExMatch in patron.search_all(FileAccess.get_file_as_string(ruta)):
			var id: StringName = StringName(llamada.get_string(1))
			if not DatosAudio.EFECTOS.has(id):
				return "%s usa el efecto ausente %s" % [ruta, id]
	for subcarpeta: String in DirAccess.get_directories_at(carpeta):
		var fallo: String = _revisar_llamadas(carpeta.path_join(subcarpeta), patron)
		if not fallo.is_empty():
			return fallo
	return ""


func test_intensidad_por_eventos_y_calma(_arbol: SceneTree) -> String:
	Sonido.parar_musica(0.0)
	Sonido.musica_mision(&"m1")
	Eventos.enemigo_destruido.emit(null, true)
	var tras_derribo: float = Sonido.intensidad
	Eventos.jugador_golpeado.emit(Golpe.new(10.0), 10.0)
	var tras_golpe: float = Sonido.intensidad
	Eventos.combo_cambio.emit(15, 4.0)
	var tras_combo: float = Sonido.intensidad
	Sonido._process(4.0)
	var tras_pausa: float = Sonido.intensidad
	Sonido._process(4.1)
	var tras_calma: float = Sonido.intensidad
	Sonido.parar_musica(0.0)
	Radio.reiniciar_mision()
	if tras_derribo <= 0.0 or tras_golpe <= tras_derribo or tras_combo <= tras_golpe:
		return "los derribos, el daño y el combo deben subir la intensidad"
	if tras_pausa <= 0.0 or tras_pausa >= tras_combo or not is_zero_approx(tras_calma):
		return "la intensidad debe bajar durante la calma y quedar en cero hacia los 8 s"
	return ""


func test_musica_de_mision_jefe_y_resultado(_arbol: SceneTree) -> String:
	var mision_previa: StringName = Juego.mision_actual
	Juego.mision_actual = &"m3"
	Eventos.tramo_iniciado.emit(0)
	var pista_tramo: StringName = Sonido.pista_actual
	var capa_jefe_previa: float = Sonido._objetivo_mezcla().z
	Eventos.jefe_fase.emit(2)
	var jefe_en_mision: bool = Sonido.modo_jefe and Sonido.pista_actual == &"m3"
	var capa_jefe_en_fase: float = Sonido._objetivo_mezcla().z
	Eventos.mision_terminada.emit({"completada": true})
	var pista_victoria: StringName = Sonido.pista_actual
	var jefe_tras_resultado: bool = Sonido.modo_jefe
	Juego.mision_actual = &"m4"
	Eventos.tramo_iniciado.emit(0)
	var pista_siguiente: StringName = Sonido.pista_actual
	Eventos.mision_terminada.emit({"completada": false})
	var pista_derrota: StringName = Sonido.pista_actual
	Sonido.parar_musica(0.0)
	Juego.mision_actual = mision_previa
	Radio.reiniciar_mision()
	if pista_tramo != &"m3" or not jefe_en_mision or jefe_tras_resultado or capa_jefe_en_fase <= capa_jefe_previa:
		return "el jefe debe activar su capa de misión y apagarla al terminar"
	if pista_victoria != &"victoria" or pista_siguiente != &"m4" or pista_derrota != &"derrota":
		return "las pistas de resultado y la siguiente misión no se encadenan"
	if Sonido.pista_actual != &"" or Sonido.intensidad != 0.0:
		return "parar la música debe limpiar el estado lógico"
	return ""


func test_headless_registra_efectos_sin_reproductores(_arbol: SceneTree) -> String:
	if DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy":
		return ""
	Sonido.efecto(&"laser", Vector3.ONE)
	var ultimo: StringName = Sonido.ultimo_efecto
	Sonido.beep_radio(520.0, 0.0, &"radio_beep_mateo")
	if ultimo != &"laser" or Sonido.ultimo_efecto != &"radio_beep_mateo":
		return "headless debe registrar los efectos y el beep de radio"
	if Sonido.activo or Sonido.get_child_count() != 0:
		return "headless creó reproductores de audio"
	return ""
