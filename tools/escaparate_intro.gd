extends Node
## v1.4 · Escaparate de la cinemática inicial (o de cualquier otra): la reproduce tal cual la ve el jugador, con voces,
## música y subtítulos, o guarda capturas de cada plano. Nunca toca el guardado (Guardado.persistir = false;
## tools/capturas_intro.sh además aísla APPDATA). Necesita ventana (no entra en check.sh).
##
## Verla entera (se cierra sola al terminar; Aceptar mantenido la salta):
##   godot --path . tools/escaparate_intro.tscn
## Capturas (3 por plano: al 15 %, 50 % y 85 %; sin audio; la ventana se cierra sola):
##   godot --path . --windowed --resolution 1920x1080 tools/escaparate_intro.tscn -- --capturas=<carpeta> [--cine=intro]
## Mejor con tools/capturas_intro.sh, que arma la línea y aísla los datos de usuario.

const FRACCIONES: Array[float] = [0.15, 0.5, 0.85]

var _id: StringName = &"intro"
var _carpeta: String = ""


func _ready() -> void:
	Guardado.persistir = false
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--capturas="):
			_carpeta = argumento.get_slice("=", 1)
		elif argumento.begins_with("--cine="):
			_id = StringName(argumento.get_slice("=", 1))
	if not DatosCinematicas.existe(_id):
		printerr("Cinemática desconocida: ", _id)
		get_tree().quit(1)
		return
	if DisplayServer.get_name() == "headless":
		print("El escaparate de cinemáticas necesita ventana (sin --headless).")
		get_tree().quit(0)
		return
	if _carpeta.is_empty():
		_reproducir()
	else:
		_capturar.call_deferred()


func _reproducir() -> void:
	var cine: Cinematica = Cinematica.new()
	cine.name = "Cinematica"
	cine.forzar_reproduccion = true
	cine.configurar(_id, false)
	cine.terminada.connect(func(_cine_id: StringName, _saltada: bool) -> void:
		Sonido.parar_musica(0.3)
		get_tree().quit(0)
	)
	add_child(cine)


func _capturar() -> void:
	if not _carpeta.is_absolute_path():
		_carpeta = "res://" + _carpeta
	DirAccess.make_dir_recursive_absolute(_carpeta)
	var cine: Cinematica = Cinematica.new()
	cine.name = "CineCaptura"
	cine.forzar_reproduccion = true
	cine.modo_manual = true
	cine.configurar(_id, false)
	add_child(cine)
	await get_tree().process_frame
	var planos: Array = DatosCinematicas.obtener(_id).get("planos", []) as Array
	var inicio: float = 0.0
	var guardadas: int = 0
	for i: int in range(planos.size()):
		var duracion: float = float((planos[i] as Dictionary).get("duracion", 1.0))
		for k: int in range(FRACCIONES.size()):
			cine.ir_a_tiempo(inicio + duracion * FRACCIONES[k])
			for _f: int in range(4):
				await get_tree().process_frame
			var textura: ViewportTexture = get_viewport().get_texture()
			var imagen: Image = textura.get_image() if textura != null else null
			if imagen != null and not imagen.is_empty():
				imagen.save_png(_carpeta.path_join("%s_p%02d_%d.png" % [String(_id), i + 1, k + 1]))
				guardadas += 1
		inicio += duracion
	print("Escaparate de cinemática: ", guardadas, " capturas de ", planos.size(), " planos en ", _carpeta)
	remove_child(cine)
	cine.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)