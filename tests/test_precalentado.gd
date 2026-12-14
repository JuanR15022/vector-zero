extends RefCounted


func test_marca_de_preparacion_es_por_ejecutable(_arbol: SceneTree) -> String:
	var ruta: String = "user://pruebas/precalentado_%d.cfg" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	if not Precalentado.marca_pendiente(ruta, "build-a"):
		return "un ejecutable sin marca debe preparar gráficos"
	if Precalentado.marcar_preparacion(ruta, "build-a") != OK:
		return "no se pudo guardar la marca de preparación"
	var error: String = ""
	if Precalentado.marca_pendiente(ruta, "build-a"):
		error = "la misma build no debe volver a preparar gráficos"
	elif not Precalentado.marca_pendiente(ruta, "build-b"):
		error = "otra build debe preparar gráficos"
	elif Precalentado.requiere_preparacion_inicial():
		error = "headless no debe arrancar una preparación gráfica"
	DirAccess.remove_absolute(ruta)
	return error


func test_texto_de_preparacion_en_ambos_idiomas(_arbol: SceneTree) -> String:
	var idioma: String = TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	var espanol: String = TranslationServer.translate("CARGA_GRAFICOS")
	TranslationServer.set_locale("en")
	var ingles: String = TranslationServer.translate("CARGA_GRAFICOS")
	TranslationServer.set_locale(idioma)
	if espanol != "Preparando gráficos…" or ingles != "Preparing graphics…":
		return "falta el texto de la preparación gráfica"
	return ""
