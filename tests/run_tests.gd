extends SceneTree

## Las pruebas que pasan de este tiempo se señalan para acelerarlas.
const LENTO_MS: int = 2000

func _initialize() -> void:
	call_deferred("_ejecutar")


func _ejecutar() -> void:
	# v1.5 (B-045): las pruebas escriben ajustes y guardados. Nunca contra la carpeta real del jugador: solo con el
	# APPDATA aparte que pone tools/check.sh (…/logs/appdata). Fuera de Windows, o a propósito: VZ_PRUEBAS_SIN_AISLAR=1.
	var carpeta: String = OS.get_user_data_dir().replace("\\", "/")
	if not "/logs/appdata/" in carpeta and not OS.has_environment("VZ_PRUEBAS_SIN_AISLAR"):
		print("PRUEBAS ABORTADAS: la carpeta de datos es la real del jugador (", carpeta,
			"). Usa bash tools/check.sh o pon APPDATA=<repo>/logs/appdata antes de correrlas.")
		quit(2)
		return
	var total: int = 0
	var fallas: int = 0
	var archivos: PackedStringArray = DirAccess.get_files_at("res://tests")
	# Opcional: -- --solo=test_armas,test_hub para correr solo esos archivos.
	var solo: PackedStringArray = []
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--solo="):
			solo = argumento.get_slice("=", 1).split(",")
	for archivo: String in archivos:
		if not archivo.begins_with("test_") or not archivo.ends_with(".gd"):
			continue
		if not solo.is_empty() and not archivo.get_basename() in solo:
			continue
		var guion: GDScript = load("res://tests/" + archivo) as GDScript
		if guion == null or not guion.can_instantiate():
			total += 1
			print("FALLA ", archivo, " (carga)")
			fallas += 1
			continue
		var prueba: RefCounted = guion.new()
		var inicio: int = Time.get_ticks_msec()
		for metodo: Dictionary in guion.get_script_method_list():
			var nombre: String = metodo["name"]
			if not nombre.begins_with("test_"):
				continue
			total += 1
			var inicio_metodo: int = Time.get_ticks_msec()
			var resultado: Variant = await prueba.call(nombre, self)
			var tardanza: int = Time.get_ticks_msec() - inicio_metodo
			if tardanza >= LENTO_MS:
				print("Lento ", archivo, " / ", nombre, ": ", tardanza, " ms")
			if resultado is String and resultado.is_empty():
				print("PASA ", archivo, " / ", nombre)
			else:
				fallas += 1
				print("FALLA ", archivo, " / ", nombre, ": ", resultado)
		print("Tiempo ", archivo, ": ", Time.get_ticks_msec() - inicio, " ms")
	print("Pruebas: ", total - (min(total, fallas)), "/", total, " | fallos: ", fallas)
	quit(0 if total > 0 and fallas == 0 else 1)
